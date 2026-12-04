// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.9: the FX panel on the grid (phone, sideways). Row 1: one
// strip of effects (rhythm, then ambience), scrolled by hand and snapped to
// the pads; when the effect changes from the controller the strip moves to
// show it. Side column: the category (a tap jumps to the next one), BEAT
// (cycles), HOLD and ON. Rows 2-4: the XY surface. Plays through the
// FxEngine of the deck, the same as the big FX pad.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

GridPanel {
    id: root

    readonly property var engine: Shots.engineFor(root.group)
    readonly property string effect: engine ? engine.effect : Shots.effectFor(root.group)
    readonly property bool playing: engine ? engine.playing : false
    readonly property bool hold: engine ? engine.hold : false
    readonly property real fraction: engine ? engine.fraction : 0.5
    readonly property real liveFraction: engine ? engine.liveFraction : 0.5
    readonly property var liveFractions: [0.0625, 0.125, 0.25, 0.5, 1]
    readonly property bool rhythm: effect === "roll" || effect === "trans" || effect === "gater" || effect === "glitch"
    function fractionText(beats) {
        return beats >= 1 ? String(beats) : "1/" + Math.round(1 / beats);
    }
    readonly property var effects: [
        {id: "roll", name: "ROLL", cat: 0},
        {id: "trans", name: "TRANS", cat: 0},
        {id: "gater", name: "GATER", cat: 0},
        {id: "glitch", name: "GLITCH", cat: 0},
        {id: "echo", name: "ECHO", cat: 1},
        {id: "filter", name: "FILTRO", cat: 1},
        {id: "flanger", name: "FLANGER", cat: 1},
        {id: "reverb", name: "REVERB", cat: 1},
        {id: "bitcrush", name: "CRUSH", cat: 1},
        {id: "phaser", name: "PHASER", cat: 1},
        {id: "tremolo", name: "TREMOLO", cat: 1},
        {id: "autopan", name: "AUTOPAN", cat: 1},
        {id: "distortion", name: "DISTOR.", cat: 1},
        {id: "ladder", name: "LADDER", cat: 1},
        {id: "noise", name: "RUIDO", cat: 1}
    ]
    readonly property var cats: ["RITMO", "AMBIENTE"]
    readonly property var beats: [0.25, 0.5, 1, 2, 4]
    readonly property int selected: {
        for (let i = 0; i < root.effects.length; i++) {
            if (root.effects[i].id === root.effect) {
                return i;
            }
        }
        return 0;
    }
    readonly property real pitch: root.pad + root.gutter

    function beatText(b) {
        return b >= 1 ? String(b) : "1/" + Math.round(1 / b);
    }
    function firstOfCat(cat) {
        for (let i = 0; i < root.effects.length; i++) {
            if (root.effects[i].cat === cat) {
                return i;
            }
        }
        return 0;
    }
    // Leave the picked effect in view (it changed from the controller)
    function showSelected() {
        const x0 = root.selected * root.pitch;
        if (x0 < strip.contentX) {
            strip.contentX = x0;
        } else if (x0 + root.pad > strip.contentX + strip.width) {
            strip.contentX = Math.min(strip.contentWidth - strip.width, Math.ceil((x0 + root.pad - strip.width) / root.pitch) * root.pitch);
        }
    }
    onSelectedChanged: root.showSelected()

    Mixxx.ControlProxy {
        id: beatActive

        group: root.group
        key: "beat_active"
    }

    // ---- Side column ----
    // The category of the first effect in view (the picked one if seen)
    GridCell {
        id: catCell

        readonly property int first: Math.round(strip.contentX / root.pitch)
        readonly property bool selVisible: root.selected >= first && root.selected < first + 4
        readonly property int cat: root.effects[Math.max(0, Math.min(root.effects.length - 1, selVisible ? root.selected : first))].cat

        panel: root
        col: 0
        row: 0
        // 1.33.12: the prototype: name 8 bold over 3 dots (the current in
        // the deck color), 5 apart
        text: ""
        onClicked: strip.contentX = Math.min(strip.contentWidth - strip.width, root.firstOfCat((cat + 1) % root.cats.length) * root.pitch)

        Column {
            anchors.centerIn: parent
            spacing: 5

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Style.text
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Bold
                font.letterSpacing: 0.16
                text: root.cats[catCell.cat]
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2

                Repeater {
                    model: root.cats.length

                    Rectangle {
                        required property int index

                        width: 3
                        height: 3
                        radius: 1.5
                        color: index === catCell.cat ? root.deckColor : "#4a4c60"
                    }
                }
            }
        }
    }
    GridCell {
        readonly property int index: Math.max(0, root.beats.indexOf(root.fraction))

        panel: root
        col: 0
        row: 1
        sub: "BEAT"
        subSize: 7
        text: root.beatText(root.beats[index])
        fontSize: 13
        onClicked: if (root.engine) root.engine.fraction = root.beats[(index + 1) % root.beats.length]
    }
    GridCell {
        panel: root
        col: 0
        row: 2
        look: root.hold ? "on" : ""
        text: "HOLD"
        fontSize: 9
        fontWeight: Font.Bold
        onClicked: {
            if (!root.engine) {
                return;
            }
            root.engine.hold = !root.engine.hold;
            if (!root.engine.hold) {
                root.engine.stop();
            }
        }
    }
    GridCell {
        panel: root
        col: 0
        row: 3
        look: root.playing ? "on" : ""
        text: root.playing ? "ON" : "OFF"
        fontSize: 10
        fontWeight: Font.Bold
        onClicked: {
            if (!root.engine) {
                return;
            }
            if (root.playing) {
                root.engine.engagedPlaying = false;
                root.engine.stop();
            } else {
                root.engine.engage();
            }
        }
    }

    // ---- Row 1: the strip of effects ----
    ListView {
        id: strip

        x: root.colX(1)
        y: root.rowY(0)
        width: root.colW(1, 4)
        height: root.rowH(1)
        orientation: ListView.Horizontal
        spacing: root.gutter
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        model: root.effects
        Component.onCompleted: root.showSelected()

        delegate: GridCell {
            required property var modelData
            required property int index

            panel: root
            x: 0
            y: 0
            width: root.pad
            height: root.rowH(1)
            look: index === root.selected ? "on" : ""
            text: modelData.name
            fontSize: 11
            onClicked: if (root.engine) root.engine.pick(modelData.id)

            // A line where the category changes
            Rectangle {
                visible: index > 0 && root.effects[index - 1].cat !== modelData.cat
                x: 0
                width: 3
                height: parent.height
                color: Qt.rgba(1, 1, 1, 0.13)
            }
        }
    }

    // ---- Rows 2-4: the XY surface ----
    Rectangle {
        id: surface

        x: root.colX(1)
        y: root.rowY(1)
        width: root.colW(1, 4)
        height: root.rowH(3)
        radius: root.radius
        color: "#0f1020"
        border.width: 1.5
        border.color: root.deckColor
        clip: true

        Repeater {
            model: 3

            Rectangle {
                required property int index

                x: (index + 1) * surface.width / 4
                width: 1
                height: surface.height
                color: Qt.rgba(1, 1, 1, 0.05)
            }
        }
        Repeater {
            model: 2

            Rectangle {
                required property int index

                y: (index + 1) * surface.height / 3
                width: surface.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.05)
            }
        }
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.23: the rhythm zones of the big pad, back on the grid
        // (ROLL, TRANS, GATER, GLITCH): five columns, 1/16 to 1 beat, the
        // one under the finger lit in the deck color with its fraction.
        // [AI-generated text, Claude (Anthropic) — end]
        Row {
            anchors.fill: parent
            visible: root.rhythm

            Repeater {
                model: root.liveFractions

                Item {
                    required property var modelData
                    required property int index
                    readonly property bool live: root.playing && root.liveFraction === modelData

                    width: surface.width / root.liveFractions.length
                    height: surface.height

                    Rectangle {
                        anchors.fill: parent
                        color: root.deckColor
                        opacity: parent.live ? 0.18 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 90
                            }
                        }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        width: 1
                        height: parent.height
                        color: Qt.rgba(1, 1, 1, 0.08)
                        visible: parent.index < root.liveFractions.length - 1
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        color: parent.live ? "#f1f1f6" : "#5d6080"
                        font.family: Style.font
                        font.pixelSize: 13
                        font.weight: Font.ExtraBold
                        text: root.fractionText(parent.modelData)
                    }
                }
            }
        }
        FxVisuals {
            anchors.fill: parent
            effect: root.effect
            active: root.playing
            fingerX: touch.mouseX
            fingerY: touch.mouseY
            beat: beatActive.value > 0
            color: root.deckColor
            lite: Mixxx.Application.configValue("[Cutlab]", "fx_visuals_lite", "0") === "1"
        }
        Text {
            x: 9
            y: 7
            color: root.deckColor
            font.family: Style.font
            font.pixelSize: 10
            font.weight: Font.Bold
            font.letterSpacing: 0.4
            text: root.effects[root.selected].name
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 9
            y: 7
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: 8
            font.weight: Font.Bold
            text: qsTr("↑ INTENSIDAD")
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: 8
            font.weight: Font.Bold
            text: qsTr("MEZCLA →")
        }
        // The finger
        Rectangle {
            visible: root.playing
            x: touch.mouseX - width / 2
            y: touch.mouseY - height / 2
            width: 22
            height: 22
            radius: 11
            color: root.deckColor
            border.width: 8
            border.color: Qt.rgba(root.deckColor.r, root.deckColor.g, root.deckColor.b, 0.2)
        }
        MouseArea {
            id: touch

            function report() {
                const x = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
                const y = Math.max(0, Math.min(1, 1 - mouseY / Math.max(1, height)));
                if (root.engine) {
                    root.engine.start(x, y, false);
                }
            }

            anchors.fill: parent
            preventStealing: true
            onPressed: {
                if (root.hold && root.playing) {
                    root.engine.stop();
                    return;
                }
                report();
            }
            onPositionChanged: {
                if (pressed && (root.playing || !root.hold)) {
                    report();
                }
            }
            onReleased: if (root.engine) root.engine.fingerUp()
            onCanceled: if (root.engine) root.engine.fingerUp()
        }
    }
}
