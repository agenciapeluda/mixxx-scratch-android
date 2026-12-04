import ".." as Skin
import Mixxx 1.0 as Mixxx
import Mixxx.Controls 1.0 as MixxxControls
import QtQuick

// The top of a deck: cover, artist and title, key, remaining time and the
// overview of the whole track. Tapping the cover or the title opens the
// library to load a track into this deck.
Item {
    id: root

    required property string group
    // The cover sits on the outer side: left for deck 1, right for deck 2
    property bool coverOnRight: false
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.9: the grid of the phone. The header is a panel with
    // rounded lower corners; the cover is as wide as the side column (48 dp)
    // and sits over it, centered in the height; the text starts over the
    // first pad. Left at -1, the old sizes.
    // [AI-generated text, Claude (Anthropic) — end]
    property real coverSize: -1
    property real gutter: 8
    property real panelRadius: 0
    readonly property var deckPlayer: Mixxx.PlayerManager.getPlayer(group)
    readonly property var currentTrack: deckPlayer ? deckPlayer.currentTrack : null
    readonly property bool loaded: trackLoaded.value > 0
    // Cutlab 1.33.12: the type of the prototype on the grid (t-artist 10 px
    // #9a9cb0, t-title 13 px #f1f1f6, t-key 10 px 500 #d8dc5a, t-time 13 px)
    readonly property bool grid: root.coverSize > 0
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.25: the grid of the text block, as the prototype (Guías):
    // row 1 artist | key (12 high), row 2 title | DROP | time (15 high), 1
    // free, the strip (13), a gutter to the edge. Nothing overlaps.
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property real stripY: root.height - root.gutter - 13
    readonly property real row2Y: root.stripY - 1 - 15
    readonly property real row1Y: root.row2Y - 13

    signal browseRequested

    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }
    // The shared position reader (15 times a second)
    QtObject {
        id: playPosition

        readonly property real value: Clock.position(root.group)
    }
    Mixxx.ControlProxy {
        id: rateRatio

        group: root.group
        key: "rate_ratio"
    }
    TrackSections {
        id: trackSections

        group: root.group
    }
    Mixxx.ControlProxy {
        id: beatActive

        group: root.group
        key: "beat_active"
    }
    Mixxx.ControlProxy {
        id: endOfTrack

        group: root.group
        key: "end_of_track"
    }

    Rectangle {
        anchors.fill: parent
        visible: root.coverSize > 0
        color: Style.panel
        radius: root.panelRadius

        Rectangle {
            width: parent.width
            height: parent.radius
            color: parent.color
        }
    }

    Rectangle {
        id: cover

        anchors.top: root.coverSize > 0 ? undefined : parent.top
        anchors.topMargin: Style.spaceSm
        anchors.bottom: root.coverSize > 0 ? undefined : parent.bottom
        anchors.bottomMargin: Style.spaceSm
        anchors.verticalCenter: root.coverSize > 0 ? parent.verticalCenter : undefined
        x: root.coverSize > 0 ? (root.coverOnRight ? root.width - width : 0) : (root.coverOnRight ? root.width - width - 8 : 8)
        height: root.coverSize > 0 ? root.coverSize : implicitHeight
        width: height
        radius: Style.radiusControl
        color: "#1d1d1f"
        clip: true

        Image {
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            source: root.loaded && root.currentTrack ? root.currentTrack.coverArtUrl : ""
            visible: status === Image.Ready
        }
        Image {
            anchors.centerIn: parent
            width: parent.width * 0.42
            height: width
            opacity: 0.35
            source: "icons/note.svg"
            sourceSize.width: 64
            sourceSize.height: 64
            visible: !root.loaded || !root.currentTrack || root.currentTrack.coverArtUrl.toString() === ""
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.browseRequested()
        }
    }

    Item {
        id: info

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: root.coverOnRight ? parent.left : cover.right
        anchors.right: root.coverOnRight ? cover.left : parent.right
        anchors.leftMargin: root.coverSize > 0 ? root.gutter : (root.coverOnRight ? 8 : 14)
        anchors.rightMargin: root.coverSize > 0 ? root.gutter : (root.coverOnRight ? 14 : 8)

        readonly property real remaining: Math.max(0, duration.value * (1 - playPosition.value)) / Math.max(0.01, rateRatio.value)

        Text {
            id: artist

            anchors.left: parent.left
            anchors.right: keyText.left
            anchors.rightMargin: Style.spaceSm
            y: root.grid ? root.row1Y : parent.height * 0.08
            height: root.grid ? 12 : implicitHeight
            verticalAlignment: Text.AlignVCenter
            color: root.grid ? "#9a9cb0" : Style.textSecondary
            elide: Text.ElideRight
            font.family: Style.font
            font.pixelSize: root.grid ? 10 : Math.max(10, Math.round(root.height * 0.17))
            text: root.loaded && root.currentTrack ? root.currentTrack.artist : ""
        }
        Text {
            id: title

            anchors.left: parent.left
            // 1.33.6: the title stops where the DROP badge starts (or the
            // time), so the badge never covers it
            anchors.right: dropBadge.visible ? dropBadge.left : timeText.left
            anchors.rightMargin: Style.spaceSm
            anchors.top: root.grid ? undefined : artist.bottom
            y: root.grid ? root.row2Y : 0
            height: root.grid ? 15 : implicitHeight
            verticalAlignment: Text.AlignVCenter
            color: root.grid ? "#f1f1f6" : Style.text
            elide: Text.ElideRight
            font.family: Style.font
            font.pixelSize: root.grid ? 13 : Math.max(12, Math.round(root.height * 0.22))
            text: root.loaded && root.currentTrack ? root.currentTrack.title : qsTr("Tap to load a track")
            opacity: root.loaded ? 1 : 0.5
        }
        Text {
            id: keyText

            anchors.right: parent.right
            anchors.baseline: artist.baseline
            width: Math.min(implicitWidth, parent.width * 0.34)
            elide: Text.ElideRight
            color: root.grid ? "#d8dc5a" : Style.keyColor(text.replace("♪ ", "").split(" ")[0])
            font.family: Style.font
            font.pixelSize: artist.font.pixelSize
            font.weight: Style.weightMedium
            // The key as it sounds now, with the pitch applied; 1.32.6: moved
            // by Key Shift / Pitch Play it shows the semitones and a tap
            // brings it back
            readonly property int shift: Math.round(pitchAdjustControl.value)
            text: root.loaded && Mixxx.KeyUtils.keyIsValid(keyControl.value)
                ? "♪ " + Mixxx.KeyUtils.keyToString(keyControl.value) + (shift !== 0 ? (shift > 0 ? "  +" : "  ") + shift : "")
                : ""

            Rectangle {
                visible: keyText.shift !== 0 && keyText.text !== ""
                anchors.fill: parent
                anchors.margins: -3
                z: -1
                radius: Style.radiusControl
                color: "transparent"
                border.width: 1
                border.color: keyText.color
            }
            TapHandler {
                enabled: keyText.text !== ""
                onTapped: keyAdjust.show()
            }
            Mixxx.ControlProxy {
                id: keyControl

                group: root.group
                key: "key"
            }
            Mixxx.ControlProxy {
                id: pitchAdjustControl

                group: root.group
                key: "pitch_adjust"
            }
            Mixxx.ControlProxy {
                id: resetKeyControl

                group: root.group
                key: "reset_key"
            }
        }
        // Made when it is needed (see DeckInfoStrip)
        Loader {
            id: keyAdjust

            function show() {
                keyAdjust.active = true;
            }

            active: false
            sourceComponent: KeyAdjustPopup {
                group: root.group
                onClosed: keyAdjust.active = false
            }
            onLoaded: item.open()
        }
        DropCountdown {
            id: dropBadge

            // [AI-generated text, Claude (Anthropic) — start]
            // 1.33.12 (grid): the pill of the prototype, 68x18 and 38 in from
            // the right edge of the text block
            // 1.33.25: 62x15 in row 2, 6 before the time (40 wide)
            anchors.right: root.grid ? parent.right : timeText.left
            anchors.rightMargin: root.grid ? 46 : Style.spaceSm
            compact: root.grid
            // [AI-generated text, Claude (Anthropic) — end]
            anchors.verticalCenter: root.grid ? title.verticalCenter : timeText.verticalCenter
            bars: trackSections.barsToDrop
            beat: beatActive.value > 0
        }
        Text {
            id: timeText

            anchors.right: parent.right
            anchors.verticalCenter: title.verticalCenter
            color: endOfTrack.value > 0 ? Style.danger : (root.grid ? "#f1f1f6" : Style.text)
            font.family: Style.mono
            font.pixelSize: title.font.pixelSize
            text: root.loaded ? "-" + Style.formatTime(info.remaining) : ""
        }

        Item {
            id: overview

            anchors.left: parent.left
            anchors.right: parent.right
            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.23: on the grid, the strip of the prototype: 13 px
            // high, its foot one gutter above the panel's edge (top at
            // headerH - gutter - 13). Hung from the title it was left about
            // 5 px high, under the drop flag, and looked hidden.
            // [AI-generated text, Claude (Anthropic) — end]
            anchors.top: root.grid ? undefined : title.bottom
            anchors.topMargin: Style.spaceXs
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.grid ? root.gutter : 8
            height: root.grid ? 13 : undefined
            // 1.33.25: the flags and marks stay inside the strip
            clip: true

            // The whole track in the same colors as the scrolling waveforms
            // (RGB Cutlab, the deck color or Clásico), drawn the way of their
            // type: RGB and HSV mixed, the rest in bands. Drops and breaks
            // show at a glance.
            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Style.panelDark
                visible: root.loaded

                MixxxControls.WaveformOverview {
                    anchors.fill: parent
                    group: root.group
                    channels: Mixxx.WaveformOverview.Channels.BothChannels
                    readonly property int type: Mixxx.Config.waveformType
                    readonly property var colorSet: Style.waveColorSet(Style.waveColors, type, root.group)

                    renderer: type === Mixxx.WaveformDisplay.Type.RGB ? Mixxx.WaveformOverview.Renderer.RGB
                        : (type === Mixxx.WaveformDisplay.Type.HSV ? Mixxx.WaveformOverview.Renderer.HSV : Mixxx.WaveformOverview.Renderer.Filtered)
                    normalized: true
                    // [AI-generated text, Claude (Anthropic) — start]
                    // Cutlab 1.33.23: full (mirrored around the middle, like
                    // the scrolling waveforms) or half, from the settings.
                    // [AI-generated text, Claude (Anthropic) — end]
                    stereo: Style.overviewFull
                    hotcueFlags: true
                    minuteMarkers: false
                    colorLow: type === Mixxx.WaveformDisplay.Type.Simple ? colorSet.simple : colorSet.low
                    colorMid: type === Mixxx.WaveformDisplay.Type.Simple ? colorSet.simple : colorSet.mid
                    colorHigh: type === Mixxx.WaveformDisplay.Type.Simple ? colorSet.simple : colorSet.high
                }
            }
            SectionMarks {
                anchors.fill: parent
                visible: root.loaded
                sections: trackSections.sections
                barsToDrop: trackSections.barsToDrop
                nextDropStart: trackSections.nextDropStart
                beat: beatActive.value > 0
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: Style.tick
                visible: !root.loaded
            }

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.32.0: tapping or dragging the whole-track waveform
            // moves the playback there; it no longer opens the library
            // (that stays on the cover and the title). Empty deck: opens it.
            // [AI-generated text, Claude (Anthropic) — end]
            Mixxx.ControlProxy {
                id: overviewPosition

                group: root.group
                key: "playposition"
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true

                function seek(mouseX) {
                    overviewPosition.value = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
                }
                onPressed: mouse => {
                    if (root.loaded) {
                        seek(mouse.x);
                    }
                }
                onPositionChanged: mouse => {
                    if (root.loaded && pressed) {
                        seek(mouse.x);
                    }
                }
                onClicked: {
                    if (!root.loaded) {
                        root.browseRequested();
                    }
                }
            }
        }

        MouseArea {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: overview.top
            // 1.33.44 (Lui): with a track loaded the title no longer opens
            // the library (it got in the way of seeking on the overview):
            // the cover, the dial and the platter do (AI-generated, Claude)
            enabled: !root.loaded
            onClicked: root.browseRequested()
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.44 (Lui): the overview is thin, so its touch zone reaches a
        // bit above and below the drawing: seeking never lands on the title
        MouseArea {
            x: overview.x
            width: overview.width
            y: overview.y - 12
            height: overview.height + 18
            enabled: root.loaded
            preventStealing: true

            function seek(mouseX) {
                overviewPosition.value = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
            }
            onPressed: mouse => seek(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) {
                    seek(mouse.x);
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]
    }
}
