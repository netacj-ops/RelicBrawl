"""The test suite on GitHub (.github/workflows/tests.yml), with the rules of the PC's suite.py: a red file runs once more
alone, a file without a result is red, a full run needs $MinTests tests.
  ci_suite.py split <game> [test files...]   the parts, as JSON for the workflow's matrix
  ci_suite.py run <game> <godot> <out> <at once> <test files...>
  ci_suite.py sum <game> <results> <parts JSON> <full: true|false>
  ci_suite.py check   tests this file's own rules"""
import concurrent.futures as cf, glob, json, os, re, subprocess as sp, sys, time, xml.etree.ElementTree as ET
PARTS = 12
LIMIT = 6000  # measuring run: seconds for one file
# These files run in a part of their own, one at a time. The named tests measure the machine: information, never red.
SPEED = {
    'tests/core/test_match.gd': {'test_step_with_fighting_fits_the_budget'},
    'tests/core/test_sim.gd': {'test_step_fits_rollback_budget'},
    'tests/net/test_net_game.gd': {'test_the_host_sets_the_input_delay', 'test_the_ping_leaves_out_the_tick_waits'},
}

def split(game, asked):
    every = sorted(os.path.relpath(f, game).replace('\\', '/') for f in glob.glob(game + '/tests/**/test_*.gd', recursive=True))
    files = sorted(set(asked)) or every
    unknown = [f for f in files if f not in every]
    if unknown or not files: sys.exit('no such test file: ' + ' '.join(unknown))
    times = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/suite_times.json'))
    normal = [f for f in files if f not in SPEED]
    # shortcut: a short list still gets a job per 90 s of work; every job takes half a minute to set up
    work = sum(times.get(f, 10) for f in normal)
    parts = [[0, []] for _ in range(len(normal))]
    for f in sorted(normal, key=lambda f: -times.get(f, 10)):
        p = min(parts, key=lambda p: p[0]); p[0] += times.get(f, 10) + 1; p[1].append(f)
    out = [dict(name=str(i + 1), at_once=1, files=' '.join(p[1])) for i, p in enumerate(parts)]
    speed = [f for f in files if f in SPEED]
    return out + ([dict(name='speed', at_once=1, files=' '.join(speed))] if speed else [])

def judge(file, cases, code, log):
    """cases: [(test, failure text or None)]. Returns the file's result."""
    info = {t: m for t, m in cases if m is not None and t in SPEED.get(file, ())}
    red = {t: m for t, m in cases if m is not None and t not in info}
    errors = [l.strip()[:260] for l in log.splitlines() if re.search(r'SCRIPT ERROR|Parse Error', l)][:5]
    if not cases: red = {'(no result)': f'exit code {code}. ' + ' | '.join(errors)}
    elif code and not red and not info: red = {'(exit code)': f'{code}, though no test failed. ' + ' | '.join(errors)}
    return dict(file=file, tests=len(cases), red=red, info=info)

def one(game, godot, out, file, again=False):
    d = os.path.abspath(f'{out}/{os.path.basename(file)[:-3]}{"_again" if again else ""}'); os.makedirs(d + '/user')
    json.dump(dict(dirs=[], tests=['res://' + file], should_exit=True, log_level=1, junit_xml_file=d + '/junit.xml'), open(d + '/conf.json', 'w'))
    env = dict(os.environ, HOME=d + '/user', XDG_DATA_HOME=d + '/user', XDG_CONFIG_HOME=d + '/user', XDG_CACHE_HOME=d + '/user')
    t0 = time.time()
    with open(d + '/log.txt', 'wb') as log:
        try: code = sp.run([godot, '--headless', '--path', game, '-s', 'res://addons/gut/gut_cmdln.gd', f'-gconfig={d}/conf.json'], stdout=log, stderr=sp.STDOUT, env=env, timeout=LIMIT).returncode
        except sp.TimeoutExpired: code = f'none, stopped after {LIMIT} s'
    text = re.sub(r'\x1b\[[0-9;]*m', '', open(d + '/log.txt', encoding='utf-8', errors='replace').read())
    try: cases = [(c.get('name'), None if c.find('failure') is None else ' '.join(((c.find('failure').get('message') or '') + ' ' + (c.find('failure').text or '')).split())[:600]) for c in ET.parse(d + '/junit.xml').getroot().iter('testcase')]
    except (OSError, ET.ParseError): cases = []
    r = judge(file, cases, code, text); r['seconds'] = round(time.time() - t0)
    r['speeds'] = re.findall(r'sim step[^\n]*us', text)
    print(f'{"RED  " if r["red"] else "ok   "}{r["seconds"]:5} s {r["tests"]:4} tests  {file}{"  (again, alone)" if again else ""}', flush=True)
    for t, m in r['red'].items(): print(f'      {t}: {m}', flush=True)
    return r

def run(game, godot, out, at_once, files):
    with cf.ThreadPoolExecutor(at_once) as pool: got = list(pool.map(lambda f: one(game, godot, out, f), files))
    for i, r in enumerate(got):
        if False:  # measuring run: no second go
            got[i] = one(game, godot, out, r['file'], True); got[i]['first'] = r['red']
    json.dump(got, open(out + '/result.json', 'w'), indent=1)

def total(files, got, least):
    """(green?, the lines of the summary)"""
    by = {r['file']: r for r in got}; n = sum(r['tests'] for r in got)
    red = {f: by[f]['red'] if f in by else {'(no result)': 'its job did not finish'} for f in files if f not in by or by[f]['red']}
    ok = not red and n >= least
    out = [f'## {"GREEN" if ok else "RED"}: {n} tests in {len(files)} files, {len(red)} red files']
    if n < least: out.append(f'- only {n} tests ran, at least {least} expected')
    for f, tests in red.items(): out += [f'- **RED** `{f}` `{t}`: {m}' for t, m in tests.items()]
    for r in got:
        out += [f'- ok on the second run, alone: `{r["file"]}` `{t}`: {m}' for t, m in r.get('first', {}).items() if not r['red']]
        out += [f'- information, a speed on this machine: `{r["file"]}` `{t}`: {m}' for t, m in r['info'].items()]
        out += [f'- information: {s}' for s in r.get('speeds', [])]
    slow = sorted(got, key=lambda r: -r['seconds'])[:5]
    return ok, out + ['- slowest: ' + ', '.join(f'{os.path.basename(r["file"])} {r["seconds"]} s' for r in slow)]

def check():
    f, s = 'tests/a.gd', 'tests/core/test_sim.gd'; speed = 'test_step_fits_rollback_budget'
    ok = lambda r, least=0: total([r['file']], [dict(r, seconds=1)], least)[0]
    assert ok(judge(f, [('t', None)], 0, '')) and not ok(judge(f, [('t', None)], 0, ''), 2)
    assert not ok(judge(f, [('t', 'bad')], 1, '')) and not ok(judge(f, [], 0, '')) and not ok(judge(f, [('t', None)], 139, ''))
    assert ok(judge(s, [(speed, 'slow')], 1, '')) and not ok(judge(s, [(speed, 'slow'), ('t', 'bad')], 1, ''))
    assert not total([f, s], [dict(judge(f, [('t', None)], 0, ''), seconds=1)], 0)[0]

if __name__ == '__main__':
    what, a = sys.argv[1], sys.argv[2:]
    if what == 'check': check()
    elif what == 'split': print(json.dumps(split(a[0], a[1:])))
    elif what == 'run': run(os.path.abspath(a[0]), os.path.abspath(a[1]), a[2], int(a[3]), a[4:])
    elif what == 'sum':
        files = ' '.join(p['files'] for p in json.loads(a[2])).split()
        m = re.search(r'^\$MinTests\s*=\s*(\d+)', open(a[0] + '/run_tests.ps1', encoding='utf-8').read(), re.M)
        got = [r for p in sorted(glob.glob(a[1] + '/**/result.json', recursive=True)) for r in json.load(open(p))]
        ok, lines = total(files, got, int(m.group(1)) if m and a[3] == 'true' else 0)
        print('\n'.join(lines)); sys.exit(not ok)
