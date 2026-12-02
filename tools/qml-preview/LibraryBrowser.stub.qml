import QtQuick
Item {
    property string targetGroup: ""
    signal closeRequested
    signal settingsRequested
    signal autoDJRequested
    signal foldersRequested
    function open(g) {}
    function close() {}
    function showSection(s) {}
    function knobMoveAfterOpen(o) {}
    function loadPicked(g) { return false }
    function browsePress() {}
    function browseMove(o) {}
}
