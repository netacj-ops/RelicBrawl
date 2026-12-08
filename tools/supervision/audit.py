"""Supervisor audit for Relic Brawl. Read-only on the project: it only writes its own report.

Usage (from the project root, bash):  python tools/supervision/audit.py [--tests]
Writes docs/supervision/audits/<YYYY-MM-DD_HHMM>.md and docs/supervision/audits/last.json,
and prints the summary. --tests also runs the GUT suite (about 10 s; skip it while another
agent is mid-build in this folder, since a half-written file fails the run for reasons that
are not a finding).

Checks, each with a level (HIGH / MED / LOW / OK):
  1. Tests: pass count against the last audit (never lower).
  2. core/ determinism: forbidden words (MVP.md §13), and every public Fighter var in FIELDS.
  3. Spending: credits per asset file; every job id appears in docs/ai_assets.md; spend since the last audit.
  4. Git: big binaries committed since the last audit, untracked big files, .git size.
  5. MVP progress: which files of MVP.md §11 exist.
  6. Plan drift: known stale phrases in docs/PLAN.md.
  7. Hand-offs: notes in docs/handoff/; stray probe_* folders and root images.
  8. Ownership: files changed since the last audit, grouped by MVP.md §11 track.
"""
import glob, json, os, re, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'docs', 'supervision', 'audits')
os.makedirs(OUT, exist_ok=True)
LAST = os.path.join(OUT, 'last.json')
last = json.load(open(LAST)) if os.path.exists(LAST) else {}
now = {}
rows = []  # (level, area, text)


def add(level, area, text):
    rows.append((level, area, text))


def git(*args):
    return subprocess.run(['git', '-C', ROOT, *args], capture_output=True, text=True, encoding='utf-8', errors='replace').stdout


def read(p):
    return open(os.path.join(ROOT, p), encoding='utf-8', errors='replace').read()


# 1. Tests
if '--tests' in sys.argv:
    godot = os.path.expandvars(r'%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe')
    subprocess.run([godot, '--headless', '--path', ROOT, '--import'], capture_output=True)
    r = subprocess.run([godot, '--headless', '--path', ROOT, '-s', 'res://addons/gut/gut_cmdln.gd'], capture_output=True, text=True, encoding='utf-8', errors='replace')
    out = re.sub(r'\x1b\[[0-9;]*m', '', r.stdout + r.stderr)
    tests = re.search(r'Tests\s+(\d+)', out); passing = re.search(r'Passing Tests\s+(\d+)', out)
    t, p = int(tests.group(1)) if tests else 0, int(passing.group(1)) if passing else 0
    now['tests'] = p
    prev = last.get('tests')
    if p < t:
        add('HIGH', 'Tests', f'{t - p} of {t} tests fail. Run the suite and read the failures before accepting any work.')
    elif prev and p < prev:
        add('HIGH', 'Tests', f'Passing tests went down from {prev} to {p}. A test was deleted or a test file disappeared.')
    else:
        add('OK', 'Tests', f'{p} of {t} pass' + (f' (was {prev})' if prev else ''))
else:
    now['tests'] = last.get('tests')

# 2. core/ determinism
BAD = r'\b(float|randf|randi|randomize|sin|cos|tan|atan|atan2|sqrt|pow|lerp|round|floor|ceil|abs|sign|min|max|clamp|Vector2|Vector3|Rect2|Time|OS|Engine|Input)\b'
hits = []
for f in sorted(glob.glob(os.path.join(ROOT, 'core', '*.gd'))):
    for i, line in enumerate(open(f, encoding='utf-8'), 1):
        code = re.sub(r'#.*', '', re.sub(r'"[^"]*"', '', line))
        found = re.findall(BAD, code) + re.findall(r'\d\.\d', code)
        if 'static var' in code: found.append('static var')
        if re.search(r'\.sort(_custom)?\(', code): found.append('sort()')
        if re.search(r'for \w+ in \w+\.(keys|values)\(', code): found.append('loop over a Dictionary')
        if found:
            hits.append(f'{os.path.basename(f)}:{i} {sorted(set(found))}')
if hits:
    add('HIGH', 'Determinism', 'core/ uses forbidden words (MVP §13): ' + '; '.join(hits[:12]) + (' …' if len(hits) > 12 else ''))
else:
    add('OK', 'Determinism', 'No forbidden words in core/')
for f in sorted(glob.glob(os.path.join(ROOT, 'core', 'fighter*.gd'))):
    src = open(f, encoding='utf-8').read()
    m = re.search(r'const FIELDS[^=]*=\s*\[(.*?)\]', src, re.S)
    if not m:
        continue
    fields = set(re.findall(r'&"(\w+)"', m.group(1)))
    pub = set(re.findall(r'^var ([a-z]\w*)', src, re.M))
    missing = sorted(pub - fields)
    if missing:
        add('HIGH', 'Determinism', f'{os.path.basename(f)}: public vars not in FIELDS (rollback would lose them): {", ".join(missing)}')
    else:
        add('OK', 'Determinism', f'{os.path.basename(f)}: every public var is saved')

# 3. Spending
log = read('docs/ai_assets.md') if os.path.exists(os.path.join(ROOT, 'docs/ai_assets.md')) else ''
spent, unlogged = {}, []
for f in sorted(glob.glob(os.path.join(ROOT, 'art', 'models', '*', 'assets.json'))):
    name = os.path.basename(os.path.dirname(f))
    try:
        data = json.load(open(f, encoding='utf-8'))
    except Exception as e:
        add('MED', 'Spending', f'{name}/assets.json does not parse: {e}')
        continue
    items = data if isinstance(data, list) else data.get('assets', [])
    # A failed job whose credit came back is marked "refunded" in its text: it cost nothing.
    spent[name] = round(sum(float(i.get('credits') or 0) for i in items if isinstance(i, dict) and 'refund' not in json.dumps(i).lower()), 2)
    unlogged += [f'{name}:{i.get("job_id")}' for i in items if isinstance(i, dict) and i.get('job_id') and i['job_id'] not in log]
total = round(sum(spent.values()), 2)
now['credits'] = total
since = round(total - last['credits'], 2) if 'credits' in last else None
add('MED' if since and since > 0 else 'OK', 'Spending', f'{total} credits recorded in art/models (per warrior: ' + ', '.join(f'{k} {v}' for k, v in spent.items()) + ')' + (f'; +{since} since the last audit: check the owner approved it (P0 rule 5)' if since and since > 0 else ''))
if unlogged:
    add('HIGH', 'Spending', f'{len(unlogged)} job ids are missing from docs/ai_assets.md (PLAN §1), e.g. ' + ', '.join(unlogged[:4]))

# 4. Git
head = git('rev-parse', 'HEAD').strip()
now['head'] = head
base = last.get('head')
if base and base != head:
    big = []
    for line in git('log', '--numstat', '--format=%h %s', f'{base}..HEAD').splitlines():
        if line.startswith('-\t-\t') and re.search(r'\.(glb|blend|png|gif|zip|wav|ogg)$', line):
            big.append(line.split('\t')[2])
    if any(p.endswith('.blend') for p in big):  # owner 2026-12-08: .glb goes in plain git
        add('MED', 'Git', f'{sum(p.endswith(".blend") for p in big)} .blend files committed since the last audit (P0 rule 7: ask first)')
    commits = git('log', '--format=%h %s', f'{base}..HEAD').strip()
    if commits:
        add('OK', 'Git', 'New commits: ' + ' | '.join(commits.splitlines()[:8]))
untracked = [p for p in git('ls-files', '--others', '--exclude-standard').splitlines() if os.path.exists(os.path.join(ROOT, p)) and os.path.getsize(os.path.join(ROOT, p)) > 2_000_000]
if untracked:
    add('LOW', 'Git', f'{len(untracked)} untracked files over 2 MB, not backed up: ' + ', '.join(untracked[:5]))
gsize = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(os.path.join(ROOT, '.git')) for f in fs) // 1_000_000
now['git_mb'] = gsize
add('MED' if gsize > 500 else 'OK', 'Git', f'.git is {gsize} MB' + (f' (was {last["git_mb"]})' if 'git_mb' in last else ''))

# 5. MVP progress (MVP.md §11)
TRACKS = {
    'A sim': ['core/tuning.gd', 'core/moves.gd', 'core/fixed.gd', 'core/combat.gd', 'tests/core/combat_fixture.gd', 'tests/core/test_tuning.gd', 'tests/core/test_combat_math.gd', 'tests/core/test_attacks.gd', 'tests/core/test_hits.gd', 'tests/core/test_defence.gd', 'tests/core/test_match.gd'],
    'B data': ['content/moves/short_sword.json', 'content/tuning.json', 'tests/core/test_content.gd'],
    'D view': ['view/hud.gd', 'view/effects.gd', 'view/bot.gd', 'tests/view/test_bot.gd'],
    'E tweak': ['view/tuning_panel.gd', 'docs/HOW_TO_TWEAK.md'],
}
prog = {k: sum(os.path.exists(os.path.join(ROOT, p)) for p in v) for k, v in TRACKS.items()}
now['mvp'] = prog
add('OK' if all(prog[k] == len(TRACKS[k]) for k in TRACKS) else 'LOW', 'MVP', 'Files present: ' + ', '.join(f'{k} {prog[k]}/{len(v)}' for k, v in TRACKS.items()))

# 6. Plan drift
plan = read('docs/PLAN.md')
STALE = {'This is the key technical choice': '§2.1 still calls the paper doll the key choice',
         '2.5 left': '§12.6 credit balance is old', 'about 0.5 credits': '§2.4 credit balance is old',
         'trial ending 2026-12-10': '§2.4 trial note is old',
         'the paper-doll rig makes a new item a cut': '§18 risk row describes the old art route'}
stale = [v for k, v in STALE.items() if k in plan]
add('MED' if stale else 'OK', 'Plan', ('Stale lines (send P6): ' + '; '.join(stale)) if stale else 'No known stale lines')

# 7. Hand-offs and strays
notes = sorted(os.path.basename(p) for p in glob.glob(os.path.join(ROOT, 'docs', 'handoff', '*.md')))
newnotes = sorted(set(notes) - set(last.get('handoffs', [])))
now['handoffs'] = notes
add('OK' if notes else 'LOW', 'Hand-offs', (f'{len(notes)} notes' + (f'; new: {", ".join(newnotes)} (read them)' if newnotes else '')) if notes else 'No hand-off notes yet (P0 rule 8)')
strays = [os.path.basename(p) for p in glob.glob(os.path.join(ROOT, 'probe_*'))]
if strays:
    add('LOW', 'Strays', 'Probe folders left behind: ' + ', '.join(strays))

# 8. Ownership: what changed since the last audit
AREAS = [('core/', 'Track A'), ('tests/core/test_content', 'Track B'), ('tests/core/', 'Track A'), ('content/', 'Track B'),
         ('view/tuning_panel', 'Track E'), ('docs/HOW_TO_TWEAK', 'Track E'), ('view/doll', 'Track C'), ('view/frame_player', 'Track C'),
         ('view/move_viewer', 'Track C'), ('tests/view/test_doll', 'Track C'), ('view/', 'Track D'), ('tests/view/', 'Track D'),
         ('art/', 'Art'), ('tools/', 'Tools'), ('docs/MVP.md', 'Contract (MVP.md)'), ('docs/', 'Docs'), ('project.godot', 'Nobody (MVP §11)'),
         ('run_tests.ps1', 'Nobody (MVP §11)'), ('.gutconfig.json', 'Nobody (MVP §11)')]
changed = set()
if base and base != head:
    changed |= set(git('diff', '--name-only', base, 'HEAD').split())
changed |= {l[3:] for l in git('status', '--porcelain').splitlines() if len(l) > 3}
groups = {}
for p in sorted(changed):
    a = next((n for pre, n in AREAS if p.startswith(pre)), 'Other')
    groups.setdefault(a, []).append(p)
if groups:
    add('OK', 'Changes', '; '.join(f'{k}: {len(v)}' for k, v in groups.items()))
for k in ('Nobody (MVP §11)', 'Contract (MVP.md)'):
    if k in groups:
        add('MED', 'Ownership', f'{k} changed: {", ".join(groups[k])}. Check who changed it and why')

# 9. Stalled or dead workflows (any Claude session's, launched in the last 24 h)
#    A step is open when it started and has no result. Open with an agent that ended on a usage-limit
#    message = dead (it never comes back on its own). Open with nothing written for 30 min = stalled.
WF = os.path.expanduser('~/.claude/projects')
wf_seen = set(last.get('wf_reported', []))
IGN = os.path.join(OUT, 'ignore.json')  # {"wf_id": "why it is no longer expected to finish"}
wf_ignore = json.load(open(IGN, encoding='utf-8')) if os.path.exists(IGN) else {}
for j in glob.glob(os.path.join(WF, '*', '*', 'subagents', 'workflows', '*', 'journal.jsonl')):
    d = os.path.dirname(j)
    agents = glob.glob(os.path.join(d, 'agent-*.jsonl'))
    newest = max([os.path.getmtime(a) for a in agents] + [os.path.getmtime(j)])
    if time.time() - newest > 86400:
        continue
    started, done = {}, set()
    for line in open(j, encoding='utf-8', errors='replace'):
        try:
            e = json.loads(line)
        except Exception:
            continue
        if e.get('type') == 'started':
            started[e['key']] = e.get('label', '?')
        elif e.get('type') == 'result':
            done.add(e['key'])
    # A step retried under a new key (a resumed run with an edited script) counts as done once any try has a result.
    done_labels = {v for k, v in started.items() if k in done}
    open_steps = sorted({v for k, v in started.items() if k not in done and v not in done_labels})
    if not open_steps:
        continue
    wid = os.path.basename(d)
    if wid in wf_ignore:
        continue
    limited, interrupted = [], False
    for a in agents:
        with open(a, 'rb') as fh:
            fh.seek(max(0, os.path.getsize(a) - 1500))
            tail = fh.read().decode('utf-8', 'replace')
        if 'interrupted by user' in tail:
            interrupted = True
        if re.search(r"hit your [\w -]*limit", tail):
            limited.append(re.search(r"hit your [\w -]*limit[^\"]{0,40}", tail).group(0))
    idle = int((time.time() - newest) / 60)
    if interrupted and not limited and idle >= 30:
        if wid not in wf_seen:
            add('LOW', 'Workflows', f'{wid} was stopped by the user {idle} min ago with open steps: {", ".join(open_steps[:4])}. Add it to audits/ignore.json if it is not coming back')
        wf_seen.add(wid)
    elif limited and idle > 5:
        add('MED' if wid in wf_seen else 'HIGH', 'Workflows', f'{wid} is dead: {len(limited)} agents stopped on "{limited[0]}"; open steps: {", ".join(open_steps[:6])}. Resume with resumeFromRunId after the reset, or switch its model')
        wf_seen.add(wid)
    elif idle >= 30:
        add('HIGH', 'Workflows', f'{wid} has written nothing for {idle} min with open steps: {", ".join(open_steps[:6])}. Check whether it is stuck')
    else:
        add('OK', 'Workflows', f'{wid} running ({len(open_steps)} open steps, last write {idle} min ago)')
now['wf_reported'] = sorted(wf_seen)

# Report
order ={'HIGH': 0, 'MED': 1, 'LOW': 2, 'OK': 3}
rows.sort(key=lambda r: order[r[0]])
stamp = time.strftime('%Y-%m-%d_%H%M')
counts = {k: sum(r[0] == k for r in rows) for k in order}
lines = [f'# Audit {stamp.replace("_", " ")}', '', f'HEAD {head[:7]}; last audit at {last.get("stamp", "never")}. '
         + ', '.join(f'{v} {k}' for k, v in counts.items() if v), '', '| Level | Area | Finding |', '|---|---|---|']
lines += [f'| {l} | {a} | {t} |' for l, a, t in rows]
open(os.path.join(OUT, stamp + '.md'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
now['stamp'] = stamp
json.dump(now, open(LAST, 'w'), indent=1)
print('\n'.join(lines))
