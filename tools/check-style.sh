#!/bin/sh
# Falla si hay valores sueltos de radio/tipografía/padding en QML de Cutlab (usar Style.*)
cd "$(dirname "$0")/../res/qml/Cutlab" || exit 1
out=$(grep -nE "(Font\.(Bold|DemiBold|Medium|Normal)|radius: [6-9]|radius: [1-9][0-9]|pixelSize: [0-9]|padding: [0-9])" *.qml | grep -v "^Style.qml")
if [ -n "$out" ]; then echo "$out"; echo "check-style: hay valores fuera de Style.*"; exit 1; fi
echo "check-style: OK"
