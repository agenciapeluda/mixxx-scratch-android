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
    bad=$(git ls-files 'res/qml/*.qml' | xargs -n 40 pyside6-qmllint 2>&1 | grep '\[syntax\]' || true)
    if [ -n "$bad" ]; then echo "$bad"; echo "SYNTAX BAD"; exit 1; fi
    echo "SYNTAX OK"
fi
