import "../Deck" as DeckComponent
import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Shapes

// The deck as a big dial, laid out on one grid around the centre: the key
// on top, the tempo as it plays big in the middle with the track's own and
// the pitch below it, the time left at the bottom. Around the face a thin
// ring fills with the play position, and a dot turns on the edge with the
// track (nothing crosses the numbers). Drag the ring to scratch.
Item {
    id: root

    required property string group
    signal libraryRequested
    property bool mirrored: false
    // The sections of the track (TrackSections), for the drop radar
    property var trackSections: null
    readonly property real diameter: Math.max(80, Math.min(width - 16, height - 8))
    // The numbers are read with the shared position reader (15 times a
    // second), not on every update of the engine
    property real elapsed: 0
    property real remaining: 0
    property real bpmNow: 0
    property real pitch: 0
    // The play position around the face, in half degree steps: the ring is
    // drawn again only when it moves that much
    property real ringPosition: 0
    function read() {
        const position = Math.max(0, Math.min(1, Clock.position(root.group)));
        root.elapsed = duration.value * position;
        root.remaining = Math.max(0, duration.value - root.elapsed);
        root.bpmNow = bpm.value;
        root.pitch = (rateRatio.value - 1) * 100;
        root.ringPosition = Math.round(position * 720) / 720;
    }
    Connections {
        target: Clock
        enabled: root.visible && root.loaded

        function onTick() {
            root.read();
        }
    }
    onLoadedChanged: root.read()
    readonly property bool loaded: trackLoaded.value > 0
    readonly property bool warning: loaded && endOfTrack.value > 0

    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: bpm

        group: root.group
        key: "bpm"
    }
    Mixxx.ControlProxy {
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }
    Mixxx.ControlProxy {
        id: fileBpm

        group: root.group
        key: "file_bpm"
    }
    // Cutlab 1.32.11: the semitones the deck is shifted (Key Shift, Pitch Play)
    Mixxx.ControlProxy {
        id: shiftControl

        group: root.group
        key: "pitch_adjust"
    }
    Mixxx.ControlProxy {
        id: keyControl

        group: root.group
        key: "key"
    }
    Mixxx.ControlProxy {
        id: endOfTrack

        group: root.group
        key: "end_of_track"
    }

    function clock(seconds) {
        if (!isFinite(seconds) || seconds < 0) {
            seconds = 0;
        }
        const m = Math.floor(seconds / 60);
        const whole = Math.floor(seconds - m * 60);
        return "-" + m + ":" + (whole < 10 ? "0" : "") + whole;
    }


    Item {
        id: dial

        anchors.centerIn: parent
        width: root.diameter
        height: root.diameter

        // Sizes, all from the diameter
        readonly property real ringWidth: Math.max(10, width * 0.11)
        readonly property real progressWidth: Math.max(2, width * 0.016)

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.12: the dial of the prototype, to the letter: #14151f
        // ring (a 2 px red edge when the track is ending), a 3 px progress
        // arc in the deck color, the #f2f2f5 face; inside, one centered
        // column (2 apart): the key chip (amber #e7a23c with dark text when
        // shifted, grey #b9bccb with white text when not), the BPM in black
        // 900 at 19 % of the dial with the decimal at 45 %, "orig." 7 px
        // #6d6f7c and the time in 900 at 8 % of the dial.
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#14151f"
            border.color: Style.danger
            border.width: root.warning ? 2 : 0
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: root.loaded

            ShapePath {
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                strokeColor: Style.deckColor(root.group)
                strokeWidth: 3

                PathAngleArc {
                    centerX: dial.width / 2
                    centerY: dial.height / 2
                    radiusX: dial.width / 2 - 3.5
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360 * root.ringPosition
                }
            }
        }
        Rectangle {
            id: face

            anchors.centerIn: parent
            width: parent.width - 2 * dial.ringWidth
            height: width
            radius: width / 2
            color: "#f2f2f5"
            enabled: false

            Column {
                anchors.centerIn: parent
                spacing: 2

                Rectangle {
                    id: keyChip

                    readonly property int shift: Math.round(shiftControl.value)
                    readonly property string keyText: root.loaded && Mixxx.KeyUtils.keyIsValid(keyControl.value) ? Mixxx.KeyUtils.keyToString(keyControl.value) + (shift !== 0 ? " " + (shift > 0 ? "+" : "−") + Math.abs(shift) : "") : ""

                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: keyText !== ""
                    width: Math.max(22, keyLabel.implicitWidth + 12)
                    height: 15
                    radius: 8
                    color: shift !== 0 ? "#e7a23c" : "#b9bccb"

                    Text {
                        id: keyLabel

                        anchors.centerIn: parent
                        color: keyChip.shift !== 0 ? "#2a1a05" : "#ffffff"
                        font.family: Style.font
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        text: keyChip.keyText
                    }
                }
                Row {
                    id: tempo

                    anchors.horizontalCenter: parent.horizontalCenter

                    Text {
                        id: bpmWhole

                        color: "#111111"
                        font.family: Style.font
                        font.pixelSize: Math.round(dial.width * 0.19)
                        font.weight: Font.Black
                        // 1.33.31: no font inside font (binding loop) (AI-generated, Claude)
                        font.letterSpacing: -Math.round(dial.width * 0.19) * 0.02
                        text: root.bpmNow > 0 ? Math.floor(root.bpmNow).toString() : "--"
                    }
                    Text {
                        anchors.baseline: bpmWhole.baseline
                        color: "#111111"
                        font.family: Style.font
                        font.pixelSize: Math.round(dial.width * 0.19 * 0.45)
                        font.weight: Font.Black
                        text: root.bpmNow > 0 ? "." + Math.floor((root.bpmNow * 10) % 10) : ""
                    }
                }
                Text {
                    id: origText

                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#6d6f7c"
                    font.family: Style.font
                    font.pixelSize: 7
                    text: root.loaded && fileBpm.value > 0
                        ? qsTr("orig. %1 · %2%3%").arg(fileBpm.value.toFixed(1)).arg(root.pitch >= 0 ? "+" : "").arg(root.pitch.toFixed(1))
                        : ""
                }
                Text {
                    id: timeLeft

                    anchors.horizontalCenter: parent.horizontalCenter
                    color: root.warning ? Style.danger : "#111111"
                    font.family: Style.font
                    font.pixelSize: Math.round(dial.width * 0.08)
                    font.weight: Font.Black
                    text: root.loaded ? root.clock(root.remaining) : ""
                }
            }
        }
        // The DROP EN pill of the prototype, on the lower edge of the face
        DropCountdown {
            x: (dial.width - width) / 2
            y: dial.height - dial.ringWidth - 8
            z: 2
            implicitHeight: 16
            width: 62
            bars: root.trackSections ? root.trackSections.barsToDrop : -1
            beat: dialBeat.value > 0
        }
        Mixxx.ControlProxy {
            id: dialBeat

            group: root.group
            key: "beat_active"
        }
        // [AI-generated text, Claude (Anthropic) — end]

        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.44 (Lui): a short tap, without dragging, on the centre opens
        // the library to load this deck; the rest stays for the scratch
        TapHandler {
            gesturePolicy: TapHandler.DragThreshold
            onTapped: eventPoint => {
                const p = eventPoint.position;
                const c = spinny.width / 2;
                if (Math.hypot(p.x - c, p.y - c) < c * 0.4) {
                    root.libraryRequested();
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]

        DeckComponent.TouchSpinny {
            id: spinny

            anchors.fill: parent
            group: root.group
            indicatorVisible: root.loaded

            // A dot on the ring turning with the track; it never crosses
            // the numbers
            indicator: Item {
                width: spinny.width
                height: spinny.height

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (dial.ringWidth - height) / 2
                    // 1.33.12: the r 4 dot of the prototype, 1.5 deck border
                    width: 8
                    height: width
                    radius: width / 2
                    antialiasing: true
                    color: Style.white
                    border.width: 1.5
                    border.color: Style.deckColor(root.group)
                }
            }
        }
    }

    // DVS mode and timecode signal, when the deck follows a turntable
    // EN VIVO (the turntable through the channel) next to it
    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.spaceXs
        x: root.mirrored ? 8 : parent.width - width - 8
        spacing: 6
        layoutDirection: root.mirrored ? Qt.LeftToRight : Qt.RightToLeft

        DvsBadge {
            group: root.group
        }
        PassthroughButton {
            group: root.group
        }
    }
    DropRadar {
        anchors.centerIn: parent
        width: root.diameter
        height: root.diameter
        group: root.group
        trackSections: root.trackSections
    }
}
