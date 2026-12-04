import Mixxx 1.0 as Mixxx
import QtQuick

// Hot cues of a deck. [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.26 (Lui): 8 fixed cues, no sideways swipe (to swipe you
// touched a pad and made a cue). Holding the side HOT CUE button enters the
// edit mode: the same 8 with an X to clear them, the time only on the four
// orange ones (5-8). Holding a set cue does nothing.
// [AI-generated text, Claude (Anthropic) — end]
// Before: 16 pads (A: 1-8, B: 9-16), with no buttons on top. The first
// four are INTRO, VERSO, DROP and OUTRO, each with its color; from the
// fifth on they are orange and carry no label. An empty pad sets the cue
// where the deck is; holding an empty pad fills the empty ones from the
// structure of the track. A tap on a set pad jumps to it. Holding a set pad
// opens its colors and the button to clear it.
Item {
    id: root

    required property string group
    property int count: 8
    // Edit mode, from the side HOT CUE button (AI-generated, Claude)
    property bool editing: false
    readonly property int perPage: 8
    property real spacing: Style.padGap
    // Size of a color swatch: two rows of five that always fit the pads area
    readonly property real swatch: Math.max(22, Math.min(56, (pages.height - 3 * Math.max(4, Math.round(pages.height * 0.06))) / 2, (width - 6 * Math.max(4, Math.round(pages.height * 0.06))) / 5.8))
    property int columns: 4
    readonly property int rows: Math.ceil(perPage / columns)
    // The cue whose colors are open, 0 if none
    property int picking: 0
    readonly property var player: Mixxx.PlayerManager.getPlayer(root.group)
    readonly property var track: root.player ? root.player.currentTrack : null
    // The analysis found a drop: the empty DROP pad says so (tap sets the
    // cue there)
    property bool detectedDrop: false
    function refreshDrop() {
        root.detectedDrop = root.dropSamples() >= 0;
    }
    onVisibleChanged: if (visible) root.refreshDrop()
    Component.onCompleted: root.refreshDrop()
    onTrackChanged: Qt.callLater(() => {
        root.refreshDrop();
        for (let i = 0; i < root.count; ++i) {
            const pad = repeater.itemAt(i);
            if (pad) {
                pad.stamp();
            }
        }
    })
    readonly property real sampleRate: Math.max(8000, rate.value)
    readonly property var swatchColors: [Style.warning, Style.danger, Style.huePink, Style.ok, Style.deck2, Style.hueBlue, Style.deck1, Style.hueYellow]

    function timeText(position) {
        // The position is in samples (two channels)
        const seconds = Math.max(0, position / 2 / root.sampleRate);
        const m = Math.floor(seconds / 60);
        const s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    Mixxx.ControlProxy {
        id: rate

        group: root.group
        key: "track_samplerate"
    }

    Mixxx.ControlProxy {
        id: duration

        group: root.group
        key: "duration"
    }

    Mixxx.ControlProxy {
        id: playPos

        group: root.group
        key: "playposition"
    }

    // Where the DROP cue goes: the next drop the analysis found ahead of the
    // deck, or the first one; -1 when the track has none
    function dropSamples() {
        if (duration.value <= 0) {
            return -1;
        }
        const sections = Mixxx.Cutlab.sections(root.group);
        let first = -1;
        for (let i = 0; i < sections.length; ++i) {
            if (sections[i].type !== "drop") {
                continue;
            }
            if (first < 0) {
                first = sections[i].start;
            }
            if (sections[i].start >= playPos.value) {
                first = sections[i].start;
                break;
            }
        }
        return first < 0 ? -1 : Math.round(first * duration.value * root.sampleRate * 2);
    }

    // Cues from the structure of the track (intro, breaks, drops, outro),
    // into the empty pads
    function autoCues() {
        const sections = Mixxx.Cutlab.sections(root.group);
        const first = Mixxx.Cutlab.firstBeat(root.group);
        const marks = [];
        for (let i = 0; i < sections.length; ++i) {
            const type = sections[i].type;
            if (type === "pause") {
                continue;
            }
            let seconds = sections[i].start * duration.value;
            if (type === "intro" && first >= 0) {
                seconds = first;
            }
            marks.push({seconds: seconds, type: type});
        }
        marks.sort((a, b) => a.seconds - b.seconds);
        if (marks.length === 0 || duration.value <= 0) {
            return;
        }
        // The first four pads are the parts: intro, verse, drop, outro;
        // what is left goes to the free pads from the fifth on
        const slotOfType = {intro: 1, drop: 3, outro: 4};
        const taken = {};
        const rest = [];
        for (let i = 0; i < marks.length; ++i) {
            const mark = marks[i];
            let slot = slotOfType[mark.type] || (!taken[2] ? 2 : 0);
            const pad = slot > 0 ? repeater.itemAt(slot - 1) : null;
            if (pad && !pad.isSet && !taken[slot]) {
                taken[slot] = true;
                pad.assign(Math.round(mark.seconds * root.sampleRate * 2));
            } else {
                rest.push(mark);
            }
        }
        let used = 0;
        for (let k = 4; k < root.count && used < rest.length; ++k) {
            const pad = repeater.itemAt(k);
            if (pad && !pad.isSet) {
                pad.assign(Math.round(rest[used].seconds * root.sampleRate * 2));
                used += 1;
            }
        }
    }

    // Two pages side by side; a swipe snaps to the nearest one
    Flickable {
        id: pages

        readonly property real step: width + root.spacing

        anchors.fill: parent
        contentWidth: width
        interactive: false
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 4000
        maximumFlickVelocity: 2500
        clip: true
        onMovementEnded: snapAnim.to = Math.round(contentX / step) * step, snapAnim.restart()

        NumberAnimation {
            id: snapAnim

            target: pages
            property: "contentX"
            duration: 180
            easing.type: Easing.OutCubic
        }

        Item {
            id: grid

            width: pages.contentWidth
            height: pages.height

        Repeater {
            id: repeater

            model: root.count

            Pad {
                id: pad

                required property int index
                readonly property int number: index % root.perPage + 1
                readonly property int page: Math.floor(index / root.perPage)
                // The second page clears (AI-generated, Claude)
                readonly property bool erase: root.editing
                readonly property int slot: index % root.perPage
                readonly property bool isSet: status.value !== 0
                // Cutlab 1.33.12 (Lui): fixed colors, as in the prototype:
                // INTRO yellow, VERSO green, DROP red, OUTRO blue, 5-8 orange
                readonly property color cueColor: Style.hotcueColor(pad.number)

                width: (pages.width - (root.columns - 1) * root.spacing) / root.columns
                height: (pages.height - (root.rows - 1) * root.spacing) / root.rows
                x: page * pages.step + (slot % root.columns) * (width + root.spacing)
                y: Math.floor(slot / root.columns) * (height + root.spacing)
                // The first four are named for the parts of a song; the rest
                // carry no label
                // Cutlab 1.33.12: as in the prototype, an empty pad is dark
                // and blank (the found DROP still says so)
                // 1.33.21: pads 5-8 show their number when set, as in the prototype (AI-generated, Claude)
                text: pad.number <= 4 && (isSet || (pad.number === 3 && root.detectedDrop)) ? Style.cueNames[pad.number - 1] : (isSet ? String(pad.number) : "")
                dimmed: !isSet
                padColor: isSet ? cueColor : (number === 3 && root.detectedDrop ? Qt.alpha(Style.hotcueColor(3), 0.7) : "transparent")
                color: isSet ? (pressed ? Qt.lighter(cueColor, 1.25) : Qt.darker(cueColor, 1.35)) : (pressed ? Style.buttonPressed : Style.button)
                border.color: isSet ? cueColor : Style.buttonBorder
                border.width: isSet ? 2 : 1

                tag: erase ? "" : (isSet ? "" : (number === 3 && root.detectedDrop ? "AUTO" : ""))
                // 1.33.27 (Lui): the orange ones (5-8) always show their time, centered under the number
                sub: isSet && number > 4 ? root.timeText(position.value) : ""
                darkText: isSet && number > 4
                fontPx: isSet && number > 4 ? 13 : 0

                // The X of the clearing page (AI-generated, Claude)
                Image {
                    visible: pad.erase && pad.isSet
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 5
                    width: Math.max(14, Math.round(parent.height * 0.24))
                    height: width
                    source: "icons/close.svg"
                    sourceSize.width: 64
                    sourceSize.height: 64
                }
                // A hold on a set pad opens its colors and the clear
                // button; a hold on an empty one fills the empty pads
                // An empty DROP goes where the track has its drop, not where
                // the deck is; a cue made here always gets its own color
                // and name
                property bool fresh: false
                property bool held: false
                property bool wasEmpty: false
                onPressedDown: {
                    pad.wasEmpty = !isSet;
                    if (pad.erase) {
                        if (isSet) {
                            clearControl.value = 1;
                            clearControl.value = 0;
                        }
                        return;
                    }
                    pad.held = true;
                    if (!isSet) {
                        pad.fresh = true;
                        const drop = number === 3 ? root.dropSamples() : -1;
                        if (drop >= 0) {
                            // Sets the cue on the drop and goes there, like a
                            // tap on a cue that is set
                            pad.assign(drop);
                            Qt.callLater(() => {
                                if (pad.held) {
                                    activate.value = 1;
                                }
                            });
                            return;
                        }
                    }
                    activate.value = 1;
                }
                onReleased: {
                    pad.held = false;
                    activate.value = 0;
                }
                onPressAndHold: {
                    if (pad.erase) {
                        return;
                    }
                    // 1.33.41 (Lui): a set cue keeps playing while held (the
                    // preview of a stopped deck, like a sampler); the hold
                    // used to let go of it after ~0.5 s, about a beat. Only
                    // a pad that was empty fills the others (AI-generated, Claude)
                    if (pad.wasEmpty) {
                        activate.value = 0;
                        root.autoCues();
                    }
                }

                // A cue that is set carries its color, and the first four their
                // name, in the cue itself, so the waveform shows them too
                function stamp() {
                    if (!isSet) {
                        return;
                    }
                    // Fixed colors (1.33.12): the waveform shows the same one
                    if (Style.hexToRgb(Style.hotcueColor(number)) !== Math.round(colorControl.value)) {
                        colorControl.value = Style.hexToRgb(Style.hotcueColor(number));
                    }
                    if (number <= 4 && root.track
                            && (pad.fresh || Mixxx.Library.deckHotcueLabel(root.track, number) === "")) {
                        Mixxx.Library.setDeckHotcueLabel(root.track, number, Style.cueNames[number - 1]);
                    }
                    pad.fresh = false;
                }
                onIsSetChanged: Qt.callLater(pad.stamp)
                Component.onCompleted: Qt.callLater(pad.stamp)

                // Mixxx ignores a position given to an empty cue, so the cue
                // is made first (where the deck is) and then moved there;
                // before 1.33.25 the DROP pad and the auto cues stayed where
                // the deck was (AI-generated, Claude)
                function assign(samples) {
                    pad.fresh = true;
                    if (!isSet) {
                        setControl.value = 1;
                        setControl.value = 0;
                    }
                    position.value = samples;
                }

                Mixxx.ControlProxy {
                    id: status

                    group: root.group
                    key: `hotcue_${pad.number}_status`
                }
                Mixxx.ControlProxy {
                    id: position

                    group: root.group
                    key: `hotcue_${pad.number}_position`
                }
                Mixxx.ControlProxy {
                    id: setControl

                    group: root.group
                    key: `hotcue_${pad.number}_set`
                }
                Mixxx.ControlProxy {
                    id: clearControl

                    group: root.group
                    key: `hotcue_${pad.number}_clear`
                }
                Mixxx.ControlProxy {
                    id: colorControl

                    group: root.group
                    key: `hotcue_${pad.number}_color`
                }
                Mixxx.ControlProxy {
                    id: activate

                    group: root.group
                    key: `hotcue_${pad.number}_activate`
                }
            }
        }
    }

    }

    // The colors of a cue, and clear it
    Rectangle {
        id: picker

        anchors.fill: pages
        visible: root.picking > 0
        z: 5
        radius: Style.radiusControl
        color: "#f00b0a16"

        MouseArea {
            anchors.fill: parent
            onClicked: root.picking = 0
        }
        Mixxx.ControlProxy {
            id: pickColor

            group: root.group
            key: `hotcue_${Math.max(1, root.picking)}_color`
        }
        Mixxx.ControlProxy {
            id: pickClear

            group: root.group
            key: `hotcue_${Math.max(1, root.picking)}_clear`
        }
        // Squares, not circles; clearing is its own big red button on the
        // side, easy to hit with a finger
        Row {
            anchors.centerIn: parent
            spacing: Math.max(6, Math.round(picker.height * 0.08))

            Grid {
                // 1.33.12: the colors are fixed now; only the clear is left
                visible: false
                columns: 4
                spacing: Math.max(4, Math.round(picker.height * 0.06))

                Repeater {
                    model: root.swatchColors

                    Rectangle {
                        required property string modelData

                        width: root.swatch
                        height: width
                        radius: Style.radiusControl
                        color: modelData
                        border.width: 2
                        border.color: Style.white

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                pickColor.value = Style.hexToRgb(parent.modelData);
                                root.picking = 0;
                            }
                        }
                    }
                }
            }
            // Clear
            Rectangle {
                width: Math.round(root.swatch * 1.8)
                height: root.swatch * 2 + Math.max(4, Math.round(picker.height * 0.06))
                radius: Style.radiusControl
                color: Style.danger
                border.width: 2
                border.color: Style.white

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.max(18, root.swatch * 0.6)
                        height: width
                        source: "icons/close.svg"
                        sourceSize.width: 96
                        sourceSize.height: 96
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 8
                        color: Style.white
                        font.family: Style.font
                        font.pixelSize: Math.max(11, root.swatch * 0.3)
                        font.weight: Style.weightBold
                        text: qsTr("Borrar")
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        pickClear.value = 1;
                        pickClear.value = 0;
                        root.picking = 0;
                    }
                }
            }
        }
    }
}
