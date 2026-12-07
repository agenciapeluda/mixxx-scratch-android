#!/bin/sh
# [AI-generated text, Claude (Anthropic)] Cutlab 1.33.20: run before every push.
# A QML type error in any file makes the app close on the splash, and qmllint
# does not catch these. Run from the repo root.
set -e
python3 tools/qmlcheck/intcheck.py | tail -n 5
python3 tools/qmlcheck/typecheck.py | tail -n 20
git ls-files 'res/qml/*.qml' | xargs python3 tools/qmlcheck/dupprops.py
# [AI-generated text, Claude (Anthropic)] Cutlab 1.33.36: syntax errors (a
# missing brace closed 1.33.32–1.33.35 on the splash) with pyside6-qmllint.
if command -v pyside6-qmllint >/dev/null 2>&1; then
    bad=$( (git ls-files 'res/qml/*.qml'; git ls-files -o --exclude-standard 'res/qml/*.qml') | sort -u | xargs -n 40 pyside6-qmllint 2>&1 | grep '\[syntax\]' || true)
    if [ -n "$bad" ]; then echo "$bad"; echo "SYNTAX BAD"; exit 1; fi
    echo "SYNTAX OK"
fi

# [AI-generated text, Claude (Anthropic) — start]
# 1.33.37: a file with a +android twin is replaced by it on the phone. Any
# property the desktop file declares and the twin lacks breaks the screens
# that set it (1.33.36 did not open for this). Fails on any such gap.
python3 - <<'PY'
import os, re, sys
root = "res/qml"
bad = 0
for dirpath, _, files in os.walk(root):
    if "+android" not in dirpath.split(os.sep):
        continue
    for f in files:
        if not f.endswith(".qml"):
            continue
        twin = os.path.join(dirpath, f)
        base = os.path.join(os.path.dirname(dirpath), f)
        if not os.path.exists(base):
            continue
        pat = re.compile(r"^    (?:readonly\s+|required\s+|default\s+)*property\s+\S+\s+(\w+)", re.M)
        a = set(pat.findall(open(base).read()))
        b = set(pat.findall(open(twin).read()))
        # only the gaps some other file sets (name: value), the ones that break
        used = set()
        for d2, _, fs in os.walk(root):
            for g in fs:
                if g.endswith(".qml"):
                    t = open(os.path.join(d2, g)).read()
                    used |= set(n for n in a - b if re.search(r"^\s+" + n + r"\s*:", t, re.M))
        missing = sorted(used)
        if missing:
            print("TWIN GAP", twin, missing)
            bad += 1
print("TWINS OK" if bad == 0 else "TWINS BAD %d" % bad)
sys.exit(1 if bad else 0)
PY
# [AI-generated text, Claude (Anthropic) — end]
# 1.33.37: properties set on local types must exist (AI-generated, Claude)
python3 tools/qmlcheck/propcheck.py res/qml tools/qmlcheck/props-baseline.txt || exit 1
# [AI-generated text, Claude (Anthropic)] 1.33.48: logic tests of QML
# components run with node (tools/qmltest), when node is there.
if command -v node >/dev/null 2>&1; then
    for t in tools/qmltest/*.test.js; do node "$t" || exit 1; done
fi
