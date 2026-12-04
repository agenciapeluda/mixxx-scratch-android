import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Controls

// What the dial shows, in a strip, for the extended waveforms with the pads
// hidden: the BPM as it plays (big), the track's own BPM and the pitch, the
// key, the time left, and whether loop and sync are on. Deck B is
// mirrored. The numbers are read 10 times a second, not on every frame.
Rectangle {
    id: root

    required property string group
    property bool mirrored: false
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12 (grid): the first row of the footer of the prototype.
    // BPM over the side column + pad 1, key over time on pad 2, the loop on
    // pads 3-4. The sizes come from the grid (side, pad, gutter in dp).
    property bool grid: false
    property real gridSide: 48
    property real gridPad: 77
    property real gridGap: 7
    // [AI-generated text, Claude (Anthropic) — end]

    readonly property bool loaded: trackLoaded.value > 0
    // Read by the timer
    property real bpmNow: 0
    property real bpmFile: 0
    property real pitch: 0
    property real remaining: 0
    // Cutlab 1.33.6: also by the width, so BPM, key, time and loop never
    // run over each other on a narrow half (about 446 dp on a phone)
    readonly property real u: Math.max(0.6, Math.min(1.5, height / 70, width / 360))

    radius: Style.radiusControl
    color: root.grid ? "#15162a" : Style.raised
    border.width: root.grid ? 1 : 0
    border.color: "#26284a"

    function read() {
        root.bpmNow = bpm.value;
        root.bpmFile = fileBpm.value;
        root.pitch = (rateRatio.value - 1) * 100;
        root.remaining = Math.max(0, duration.value * (1 - Clock.position(root.group))) / Math.max(0.01, rateRatio.value);
    }
    // With the shared position reader, 15 times a second
    Connections {
        target: Clock
        enabled: root.visible && root.loaded

        function onTick() {
            root.read();
        }
    }
    onLoadedChanged: root.read()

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
        id: fileBpm

        group: root.group
        key: "file_bpm"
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
        id: loopEnabled

        group: root.group
        key: "loop_enabled"
    }
    Mixxx.ControlProxy {
        id: loopSize

        group: root.group
        key: "beatloop_size"
    }
    Mixxx.ControlProxy {
        id: loopActivate

        group: root.group
        key: "beatloop_activate"
    }
    Mixxx.ControlProxy {
        id: reloop

        group: root.group
        key: "reloop_toggle"
    }
    Mixxx.ControlProxy {
        id: loopHalve

        group: root.group
        key: "loop_halve"
    }
    Mixxx.ControlProxy {
        id: loopDouble

        group: root.group
        key: "loop_double"
    }
    Mixxx.ControlProxy {
        id: scratchActive

        group: "[Cutlab]"
        key: `scratch_active${root.group === "[Channel2]" ? 2 : 1}`
    }
    Mixxx.ControlProxy {
        id: syncEnabled

        group: root.group
        key: "sync_enabled"
    }
    Mixxx.ControlProxy {
        id: endOfTrack

        group: root.group
        key: "end_of_track"
    }

    // Cutlab 1.33.6: three zones that use the whole strip: BPM (big) on the
    // deck's outer side, key over time in the middle, the loop at the inner
    // side. Deck B is mirrored.
    readonly property real pad: root.grid ? 0 : Math.round(12 * root.u)
    // Upright, each deck has about half the width: the tempo takes less, the
    // key and time a little more, so the loop arrows get room
    readonly property bool narrow: root.width < 340
    readonly property real bpmW: root.grid ? root.gridSide + root.gridGap + root.gridPad : Math.round((root.width - 2 * pad) * (root.narrow ? 0.36 : 0.38))
    readonly property real midW: root.grid ? root.gridPad + root.gridGap : Math.round((root.width - 2 * pad) * (root.narrow ? 0.26 : 0.22))
    readonly property real loopW: root.width - 2 * pad - bpmW - midW

    // The tempo back to the track's own, a little at a time (tap "orig.")
    Mixxx.ControlProxy {
        id: rateControl

        group: root.group
        key: "rate"
    }
    NumberAnimation {
        id: rateBack

        target: rateControl
        property: "value"
        to: 0
        duration: 700
        easing.type: Easing.InOutQuad
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12 (grid): sizes of the prototype footer: BPM 22, "BPM" 9,
    // orig. 9 in the deck color, key 11, time 16
    // [AI-generated text, Claude (Anthropic) — end]
    // BPM now, big; below it the track's own and the pitch (tap: back to orig.)
    Column {
        id: bpmCol

        x: root.mirrored ? root.width - root.pad - root.bpmW : root.pad + (root.grid ? 10 : 0)
        width: root.bpmW - (root.grid ? 10 : 0)
        anchors.verticalCenter: parent.verticalCenter
        // 1.33.26 (Lui): orig. right under the BPM, aligned with it; the
        // lines are as tall as their type, without the mono font's air
        // (AI-generated, Claude)
        // 1.33.29 (Lui): the fixed line heights of 1.33.26 drew the BPM below
        // its own box, so the block sat low and orig. touched the bottom edge.
        // Natural heights again (the space above the digits and under them is
        // the same, so the block is centered), and orig. pulled up into the
        // empty descent of the digits (AI-generated, Claude)
        spacing: root.grid ? -Math.round(bpmText.font.pixelSize * 0.22) : Math.round(2 * root.u)

        Row {
            anchors.left: root.mirrored ? undefined : parent.left
            anchors.right: root.mirrored ? parent.right : undefined
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            spacing: Math.round(5 * root.u)

            Text {
                id: bpmText

                color: Style.text
                font.family: Style.mono
                font.pixelSize: root.grid ? 22 : Math.round(36 * root.u)
                font.weight: Style.weightBold
                text: root.loaded && root.bpmNow > 0 ? root.bpmNow.toFixed(1) : "--"
            }
            Text {
                anchors.baseline: bpmText.baseline
                color: Style.textDim
                font.family: Style.font
                font.pixelSize: root.grid ? 9 : Math.round(12 * root.u)
                font.weight: Style.weightStrong
                text: "BPM"
            }
        }
        Text {
            id: origText

            anchors.left: root.mirrored ? undefined : parent.left
            anchors.right: root.mirrored ? parent.right : undefined
            color: root.grid || Math.abs(root.pitch) >= 0.05 ? Style.deckColor(root.group) : Style.textSecondary
            font.family: Style.mono
            font.pixelSize: root.grid ? 9 : Math.round(13 * root.u)
            font.weight: Style.weightStrong
            text: root.loaded && root.bpmFile > 0
                ? qsTr("orig. %1 · %2%3%").arg(root.bpmFile.toFixed(1)).arg(root.pitch >= 0 ? "+" : "").arg(root.pitch.toFixed(1))
                : ""

            MouseArea {
                anchors.fill: parent
                anchors.margins: -Math.round(10 * root.u)
                enabled: root.loaded && Math.abs(root.pitch) >= 0.05
                onClicked: {
                    syncEnabled.value = 0;
                    rateBack.stop();
                    rateBack.from = rateControl.value;
                    rateBack.start();
                }
            }
        }
    }

    // Key (colored text, tap = Key Adjust) over the time left
    Column {
        id: midCol

        readonly property string keyText: root.loaded && Mixxx.KeyUtils.keyIsValid(keyControl.value) ? Mixxx.KeyUtils.keyToString(keyControl.value) + (Math.round(shiftControl.value) !== 0 ? " " + (shiftControl.value > 0 ? "+" : "−") + Math.abs(Math.round(shiftControl.value)) : "") : ""

        x: root.mirrored ? root.loopW + root.pad : root.pad + root.bpmW
        width: root.midW
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(2 * root.u)

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Style.keyColor(midCol.keyText)
            font.family: Style.font
            font.pixelSize: root.grid ? 11 : Math.round(26 * root.u)
            font.weight: Style.weightBold
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            text: midCol.keyText

            MouseArea {
                anchors.fill: parent
                anchors.margins: -Math.round(8 * root.u)
                enabled: midCol.keyText !== ""
                onClicked: keyPopup.show()
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: endOfTrack.value > 0 ? Style.danger : Style.text
            font.family: Style.mono
            font.pixelSize: root.grid ? 16 : Math.round(20 * root.u)
            font.weight: Style.weightBold
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            text: root.loaded ? "-" + Style.formatTime(root.remaining) : ""
        }
    }

    // The loop, like djay: ‹ the loop icon with its size inside ›, no box.
    // The icon toggles the loop (green when on); the arrows halve and double
    Row {
        id: loopRow

        readonly property real cell: Math.round(root.loopW * 0.31)
        readonly property real cellHeight: root.height - 6

        anchors.verticalCenter: parent.verticalCenter
        x: root.mirrored ? root.pad : root.width - root.pad - root.loopW
        width: root.loopW
        spacing: 0
        enabled: root.loaded && scratchActive.value <= 0
        opacity: enabled ? 1 : 0.4

        Item {
            width: loopRow.cell
            height: loopRow.cellHeight

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.pixelSize: Math.min(Math.round(36 * root.u), loopRow.cell * 0.9)
                font.weight: Style.weightBold
                text: "‹"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    loopHalve.value = 1;
                    loopHalve.value = 0;
                }
            }
        }
        Item {
            width: root.loopW - 2 * loopRow.cell
            height: loopRow.cellHeight

            // The size sits inside the icon, as in the reference footer
            Image {
                anchors.centerIn: parent
                width: Math.min(Math.round(60 * root.u), parent.width - 4, loopRow.cellHeight)
                height: width
                source: loopEnabled.value > 0 ? "icons/loop_on.svg" : "icons/loop.svg"
                sourceSize.width: 128
                sourceSize.height: 128
                opacity: loopEnabled.value > 0 ? 1 : 0.85
            }
            Text {
                anchors.centerIn: parent
                width: Math.min(Math.round(40 * root.u), parent.width * 0.62)
                horizontalAlignment: Text.AlignHCenter
                color: loopEnabled.value > 0 ? Style.ok : Style.text
                font.family: Style.mono
                font.pixelSize: Math.round(18 * root.u)
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 8
                font.weight: Style.weightBold
                text: Style.beatsText(loopSize.value)
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (loopEnabled.value > 0) {
                        reloop.value = 1;
                        reloop.value = 0;
                    } else {
                        loopActivate.value = 1;
                        loopActivate.value = 0;
                    }
                }
                // Hold: pick the size from a list (1/2 to 32 beats)
                onPressAndHold: loopPicker.open()
            }
        }
        Item {
            width: loopRow.cell
            height: loopRow.cellHeight

            Text {
                anchors.centerIn: parent
                color: Style.text
                font.pixelSize: Math.min(Math.round(36 * root.u), loopRow.cell * 0.9)
                font.weight: Style.weightBold
                text: "›"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    loopDouble.value = 1;
                    loopDouble.value = 0;
                }
            }
        }
    }

    // ---- Key Adjust (tap the key) ----
    // Made when it is needed, not with the screen: a Popup built while the
    // whole screen is still incubating failed on some starts (the buttons of
    // it didn't find their parent) and took the app down
    Loader {
        id: keyPopup

        function show() {
            keyPopup.active = true;
        }

        active: false
        sourceComponent: KeyAdjustPopup {
            group: root.group
            onClosed: keyPopup.active = false
        }
        onLoaded: item.open()
    }

    // ---- Loop size picker (hold the loop icon): 1/2 to 32 beats ----
    Mixxx.ControlProxy {
        id: loopSizeKey

        group: root.group
        key: "beatloop_4_activate"
    }
    Popup {
        id: loopPicker

        parent: Overlay.overlay
        anchors.centerIn: Overlay.overlay
        modal: true
        padding: Style.spaceMd
        margins: Style.spaceSm
        width: Math.min(120, parent.width - 2 * Style.spaceSm)
        height: Math.min(implicitHeight, parent.height - 2 * Style.spaceSm)
        background: Rectangle {
            color: Style.panel
            radius: Style.radiusSheet
            border.width: 1
            border.color: Style.buttonBorder
        }
        Overlay.modal: Rectangle {
            color: Qt.rgba(0.03, 0.02, 0.06, 0.6)
        }
        contentItem: Column {
            spacing: 6

            Repeater {
                model: [0.5, 1, 2, 4, 8, 16, 32]

                Rectangle {
                    required property real modelData
                    readonly property bool on: Math.abs(loopSize.value - modelData) < 0.001

                    width: loopPicker.width - 20
                    height: 36
                    radius: Style.radiusControl
                    color: on ? Style.activeFill : Style.raised
                    border.width: on ? 2 : 1
                    border.color: on ? Style.activeBorder : Style.buttonBorder

                    Text {
                        anchors.centerIn: parent
                        color: Style.text
                        font.family: Style.mono
                        font.pixelSize: Style.textBody
                        font.weight: Style.weightBold
                        text: modelData === 0.5 ? "1/2" : String(modelData)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            loopSizeKey.key = "beatloop_" + parent.modelData + "_activate";
                            loopSizeKey.value = 1;
                            loopSizeKey.value = 0;
                            loopPicker.close();
                        }
                    }
                }
            }
        }
    }
}
