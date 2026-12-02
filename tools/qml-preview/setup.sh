#!/bin/sh
# Copy res/qml to /tmp/qmlcopy and swap the heavy parts for stand-ins
set -e
here=$(cd "$(dirname "$0")" && pwd)
rm -rf /tmp/qmlcopy
cp -r "$here/../../res/qml" /tmp/qmlcopy
cp "$here/WaveformDisplay.stub.qml" /tmp/qmlcopy/WaveformDisplay.qml
cp "$here/LibraryBrowser.stub.qml" /tmp/qmlcopy/Cutlab/LibraryBrowser.qml
echo "listo: /tmp/qmlcopy"
