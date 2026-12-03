// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.9: the grid inside a deck's panel on the phone (sideways).
// 5 columns: the side column (48) and the 4 pads (77), gutter 7; 4 rows
// of (height - 3 gutters) / 4. Column 0 is the side column (outside of the
// deck: left on A, right on B); columns 1-4 always read left to right.
// dp = the scale of the grid (screen width / 891). The panels FADER, FX,
// samples and DVS are built on it.
// [AI-generated text, Claude (Anthropic) — end]
import QtQuick

Item {
    id: root

    required property string group
    property bool mirrored: group === "[Channel2]"
    property real dp: 1
    readonly property color deckColor: Style.deckColor(root.group)
    readonly property real gutter: 7 * root.dp
    readonly property real side: 48 * root.dp
    readonly property real pad: 77 * root.dp
    readonly property real rowHeight: (root.height - 3 * root.gutter) / 4
    readonly property real radius: 9 * root.dp

    function colX(col) {
        if (col === 0) {
            return root.mirrored ? root.width - root.side : 0;
        }
        return (root.mirrored ? 0 : root.side + root.gutter) + (col - 1) * (root.pad + root.gutter);
    }
    function colW(col, span) {
        if (col === 0) {
            return root.side;
        }
        return span * root.pad + (span - 1) * root.gutter;
    }
    function rowY(row) {
        return row * (root.rowHeight + root.gutter);
    }
    function rowH(span) {
        return span * root.rowHeight + (span - 1) * root.gutter;
    }
    // Half a pad (two per pad), h = 0 left half, 1 right half
    function halfX(col, h) {
        return root.colX(col) + h * (root.pad + root.gutter) / 2;
    }
    readonly property real halfWidth: (root.pad - root.gutter) / 2

    // The ground of the panel
    Rectangle {
        anchors.fill: parent
        z: -1
        radius: root.radius
        color: "#0a0b13"
    }
}
