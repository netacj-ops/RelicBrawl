"""Says which kind of web build this is: all in one pack, or title first with the packs that come behind it."""
import json, re, sys
found = re.search(r"LATER = JSON\.parse\('(.*?)'\)", open(sys.argv[1], encoding="utf-8").read())
later = json.loads(found.group(1)) if found else []  # before update 14 the page has no such list
print("build:", "title first, behind it: " + " ".join(p[0] for p in later) if later else "all in one pack", "| 8 lives each")
