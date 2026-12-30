"""golden_diff.py <old folder> <new folder>: where each recorded match first plays differently."""
import json, os, sys
for n in sorted(os.listdir(sys.argv[2])):
    a, b = (json.load(open(f'{d}/{n}')) for d in sys.argv[1:3])
    first = lambda k: next((i for i, (x, y) in enumerate(zip(a[k], b[k])) if x != y), None)
    h, i = first('hashes'), first('inputs')
    print(f"{n}: {len(b['hashes'])} frames, build {a['build']} -> {b['build']}; " + ('plays exactly as before' if h is None else
        f"state differs from frame {h}" + (' (from the very start: a new or changed saved value, not proof of other play)' if h == 0 else '') +
        (f', the bots\' presses from frame {i}' if i is not None else ', the presses are all the same')))
