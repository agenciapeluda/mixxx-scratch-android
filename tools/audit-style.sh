#!/bin/sh
# Informe (no falla): colores hex sueltos fuera de Style.qml, por archivo.
# Meta: bajar a cero. Todo color sale de Cutlab.Style.
cd "$(dirname "$0")/../res/qml" || exit 1
grep -rcE "\"#[0-9a-fA-F]{6,8}\"" --include=*.qml . | grep -v ":0$" | grep -v "Cutlab/Style.qml" | sort -t: -k2 -nr
