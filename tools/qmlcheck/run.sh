#!/bin/sh
# [AI-generated text, Claude (Anthropic)] Cutlab 1.33.20: run before every push.
# A QML type error in any file makes the app close on the splash, and qmllint
# does not catch these. Run from the repo root.
set -e
python3 tools/qmlcheck/intcheck.py | tail -n 5
python3 tools/qmlcheck/typecheck.py | tail -n 20
git ls-files 'res/qml/*.qml' | xargs python3 tools/qmlcheck/dupprops.py
