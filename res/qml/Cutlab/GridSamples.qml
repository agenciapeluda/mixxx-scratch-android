// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.10: the ▦ panel on the grid (phone, sideways). The side
// button on top cycles SAMPLES → KEY SHIFT → PITCH PLAY (the mode of the
// KeyPlay of the deck, the same as the controllers).
// - SAMPLES: 8 slots (samplers 1-8) on rows 1-2; CAPTURAR 2x2; the length
//   1T/2T/4T/8T as half buttons; SYNC and STOP; VOL on the side. CAPTURAR
//   picks its source: with THRU (EN VIVO) it records the input of the
//   turntable; otherwise it takes the last beats of the track that plays
//   (nothing recorded: the slot loops that part of the file).
// - KEY SHIFT: +1..+4 / −1..−4, the key before and now, VOLVER 0.
// - PITCH PLAY: +1..+4 / −3..0 and the base hot cue below.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

GridPanel {
    id: root

    signal loadRequested(string group)

    readonly property var keyEngine: Shots.keyPlayFor(root.group)
    readonly property int mode: root.keyEngine ? root.keyEngine.mode : 0
    readonly property var live: Live.forGroup(root.group)
    readonly property bool thru: !!root.live && root.live.live
    readonly property int beats: root.live ? root.live.beats : 4
    readonly property var modeNames: ["SAMPLES", "KEY SHIFT", "PITCH PLAY"]
    readonly property int semitones: root.keyEngine ? root.keyEngine.semitones : 0

    function slotGroup(i) {
        return `[Sampler${i + 1}]`;
    }
    function capKey(group) {
        return `cap_${group.replace(/[\[\]]/g, "")}`;
    }

    // ---- Capture from the track: the last beats of what plays ----
    property string pendingGroup: ""
    property real pendingStart: 0
    property real pendingEnd: 0
    function captureFromTrack(target) {
        const player = Mixxx.PlayerManager.getPlayer(root.group);
        const track = player ? player.currentTrack : null;
        if (!track || deckLoaded.value <= 0 || track.duration <= 0) {
            return;
        }
        const bpm = fileBpm.value > 0 ? fileBpm.value : 120;
        const end = deckPosition.value * track.duration;
        const length = root.beats * 60 / bpm;
        root.pendingStart = Math.max(0, end - length);
        root.pendingEnd = Math.max(root.pendingStart + 0.05, end);
        root.pendingGroup = target;
        Mixxx.Application.setConfigValue("[Cutlab]", root.capKey(target), qsTr("TEMA · %1T").arg(root.beats));
        Mixxx.PlayerManager.getPlayer(target).loadTrackFromLocationUrl(track.trackLocationUrl, false);
        captureWait.tries = 0;
        captureWait.start();
    }
    function capture() {
        let free = -1;
        for (let i = 0; i < 8; i++) {
            if (slots.itemAt(i) && !slots.itemAt(i).loaded) {
                free = i;
                break;
            }
        }
        if (free < 0) {
            return;
        }
        const target = root.slotGroup(free);
        if (root.thru) {
            slots.itemAt(free).setRepeat(true);
            root.live.captureToGroup(target);
        } else {
            slots.itemAt(free).setRepeat(false);
            root.captureFromTrack(target);
        }
    }
    // Once the sampler has the file: the loop over the part, from its start
    Timer {
        id: captureWait

        property int tries: 0

        interval: 100
        repeat: true
        onTriggered: {
            const index = parseInt(root.pendingGroup.replace(/\D/g, "")) - 1;
            const slot = slots.itemAt(index);
            tries++;
            if (!slot || tries > 50) {
                stop();
                return;
            }
            if (!slot.ready) {
                return;
            }
            stop();
            slot.loopPart(root.pendingStart, root.pendingEnd);
        }
    }

    Mixxx.ControlProxy {
        id: deckLoaded

        group: root.group
        key: "track_loaded"
    }
    Mixxx.ControlProxy {
        id: deckPosition

        group: root.group
        key: "playposition"
    }
    Mixxx.ControlProxy {
        id: fileBpm

        group: root.group
        key: "file_bpm"
    }
    Mixxx.ControlProxy {
        id: fileKey

        group: root.group
        key: "file_key"
    }
    Mixxx.ControlProxy {
        id: nowKey

        group: root.group
        key: "key"
    }

    // ---- Side: the mode (cycles) ----
    GridCell {
        panel: root
        col: 0
        row: 0
        text: root.modeNames[root.mode]
        fontSize: 8
        onClicked: if (root.keyEngine) root.keyEngine.setMode((root.mode + 1) % 3)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            spacing: 2

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    width: 3
                    height: 3
                    radius: 1.5
                    color: index === root.mode ? root.deckColor : "#4a4c60"
                }
            }
        }
    }

    // ================= SAMPLES =================
    Item {
        anchors.fill: parent
        visible: root.mode === 0

        // VOL: the 8 samplers together
        Rectangle {
            id: volCell

            readonly property real value: vol1.value

            x: root.colX(0)
            y: root.rowY(1)
            width: root.side
            height: root.rowH(3)
            radius: root.radius
            color: Style.button
            border.width: 1
            border.color: Style.buttonBorder

            Mixxx.ControlProxy {
                id: vol1

                group: "[Sampler1]"
                key: "volume"
            }
            Rectangle {
                id: track

                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                width: 4
                height: parent.height - 32
                radius: 2
                color: "#2a2c44"

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * Math.max(0, Math.min(1, volCell.value))
                    radius: 2
                    color: root.deckColor
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * (1 - Math.max(0, Math.min(1, volCell.value))) - height / 2
                    width: 20
                    height: 20
                    radius: 10
                    color: "#e6e7ee"
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                color: "#8b8fa8"
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Bold
                text: "VOL"
            }
            MouseArea {
                function setAt(y) {
                    const v = Math.max(0, Math.min(1, 1 - (y - track.y) / track.height));
                    for (let i = 0; i < 8; i++) {
                        if (slots.itemAt(i)) {
                            slots.itemAt(i).setVolume(v);
                        }
                    }
                }

                anchors.fill: parent
                preventStealing: true
                onPressed: mouse => setAt(mouse.y)
                onPositionChanged: mouse => setAt(mouse.y)
            }
        }

        // The 8 slots
        Repeater {
            id: slots

            model: 8

            GridCell {
                id: slot

                required property int index
                readonly property string samplerGroup: root.slotGroup(index)
                readonly property var player: Mixxx.PlayerManager.getPlayer(samplerGroup)
                readonly property var sample: player ? player.currentTrack : null
                readonly property bool loaded: trackLoaded.value > 0
                readonly property bool ready: loaded && trackSamples.value > 0
                readonly property string capInfo: loaded ? Mixxx.Application.configValue("[Cutlab]", root.capKey(samplerGroup), "") : ""

                function setRepeat(on) {
                    repeatControl.value = on ? 1 : 0;
                }
                // Loop a part of the file (seconds) and play it
                function loopPart(start, end) {
                    const perSecond = trackSamples.value / Math.max(0.001, slot.sample ? slot.sample.duration : 1);
                    loopStart.value = Math.round(start * perSecond / 2) * 2;
                    loopEnd.value = Math.round(end * perSecond / 2) * 2;
                    position.value = start / Math.max(0.001, slot.sample.duration);
                    cueSet.value = 1;
                    cueSet.value = 0;
                    if (loopEnabled.value <= 0) {
                        reloop.value = 1;
                        reloop.value = 0;
                    }
                    play.value = 1;
                }

                panel: root
                col: 1 + index % 4
                row: Math.floor(index / 4)
                look: loaded ? (play.value > 0 ? "on" : "ready") : "dim"
                accent: capInfo !== "" ? root.deckColor : "#3cc36a"
                color: loaded && play.value <= 0 ? "#1d2a2a" : (look === "on" ? Qt.rgba(accent.r, accent.g, accent.b, 0.67) : Style.button)
                text: loaded ? (capInfo !== "" ? qsTr("CAP %1").arg(index + 1) : (sample && sample.title !== "" ? sample.title : qsTr("SMP %1").arg(index + 1))) : String(index + 1)
                sub: capInfo
                fontSize: 11
                // 1.33.12: the prototype slot: name 11 over the source 7,
                // loaded #1d2a2a with a #2f5a52 border and a 3 px foot line
                subSize: 7
                subBelow: true
                readyInset: true
                border.color: look === "ready" ? "#2f5a52" : (look === "on" ? accent : Style.buttonBorder)
                onClicked: {
                    if (!loaded) {
                        root.loadRequested(samplerGroup);
                        return;
                    }
                    gotoAndPlay.value = 1;
                    gotoAndPlay.value = 0;
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: slot.clicked()
                    onPressAndHold: {
                        if (play.value > 0) {
                            play.value = 0;
                        } else if (slot.loaded) {
                            Mixxx.Application.setConfigValue("[Cutlab]", root.capKey(slot.samplerGroup), "");
                            if (loopEnabled.value > 0) {
                                reloop.value = 1;
                                reloop.value = 0;
                            }
                            eject.value = 1;
                            eject.value = 0;
                        }
                    }
                }
                Mixxx.ControlProxy {
                    id: trackLoaded

                    group: slot.samplerGroup
                    key: "track_loaded"
                }
                Mixxx.ControlProxy {
                    id: trackSamples

                    group: slot.samplerGroup
                    key: "track_samples"
                }
                Mixxx.ControlProxy {
                    id: play

                    group: slot.samplerGroup
                    key: "play"
                }
                Mixxx.ControlProxy {
                    id: eject

                    group: slot.samplerGroup
                    key: "eject"
                }
                Mixxx.ControlProxy {
                    id: gotoAndPlay

                    group: slot.samplerGroup
                    key: "cue_gotoandplay"
                }
                Mixxx.ControlProxy {
                    id: repeatControl

                    group: slot.samplerGroup
                    key: "repeat"
                }
                Mixxx.ControlProxy {
                    id: loopStart

                    group: slot.samplerGroup
                    key: "loop_start_position"
                }
                Mixxx.ControlProxy {
                    id: loopEnd

                    group: slot.samplerGroup
                    key: "loop_end_position"
                }
                Mixxx.ControlProxy {
                    id: loopEnabled

                    group: slot.samplerGroup
                    key: "loop_enabled"
                }
                Mixxx.ControlProxy {
                    id: reloop

                    group: slot.samplerGroup
                    key: "reloop_toggle"
                }
                Mixxx.ControlProxy {
                    id: position

                    group: slot.samplerGroup
                    key: "playposition"
                }
                Mixxx.ControlProxy {
                    id: cueSet

                    group: slot.samplerGroup
                    key: "cue_set"
                }
                Mixxx.ControlProxy {
                    id: beatSync

                    group: slot.samplerGroup
                    key: "beatsync"
                }
                function sync() {
                    if (play.value > 0) {
                        beatSync.value = 1;
                        beatSync.value = 0;
                    }
                }
                function stopIt() {
                    play.value = 0;
                }
                function setVolume(v) {
                    volume.value = v;
                }
                Mixxx.ControlProxy {
                    id: volume

                    group: slot.samplerGroup
                    key: "volume"
                }
            }
        }

        // CAPTURAR
        GridCell {
            panel: root
            col: 1
            row: 2
            colSpan: 2
            rowSpan: 2
            border.color: "#88e0485c"
            enabled: !(root.thru && root.live && root.live.busy)
            onClicked: root.capture()

            Column {
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 20
                    height: 20
                    radius: 10
                    color: "#e0485c"
                    border.width: 5
                    border.color: "#33e0485c"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#ffffff"
                    font.family: Style.font
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    text: root.live && root.live.busy ? qsTr("CAPTURANDO…") : qsTr("CAPTURAR %1 T").arg(root.beats)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: root.thru ? "#e7a23c" : "#8b8fa8"
                    font.family: Style.font
                    font.pixelSize: 8
                    font.weight: Font.Bold
                    font.letterSpacing: 0.4
                    text: root.thru ? qsTr("DEL PLATO · THRU") : qsTr("DEL TEMA")
                }
            }
        }
        // The length: half buttons
        Repeater {
            model: [1, 2, 4, 8]

            GridCell {
                required property int index
                required property int modelData

                panel: root
                x: root.halfX(3 + (index >> 1), index & 1)
                y: root.rowY(2)
                width: root.halfWidth
                height: root.rowH(1)
                look: root.beats === modelData ? "on" : ""
                text: modelData + "T"
                fontSize: 11
                onClicked: if (root.live) root.live.setBeats(modelData)
            }
        }
        GridCell {
            panel: root
            col: 3
            row: 3
            text: "SYNC"
            fontSize: 11
            onClicked: {
                for (let i = 0; i < 8; i++) {
                    if (slots.itemAt(i)) {
                        slots.itemAt(i).sync();
                    }
                }
            }
        }
        GridCell {
            panel: root
            col: 4
            row: 3
            text: "STOP"
            fontSize: 11
            onClicked: {
                for (let i = 0; i < 8; i++) {
                    if (slots.itemAt(i)) {
                        slots.itemAt(i).stopIt();
                    }
                }
            }
        }
    }

    // ================= KEY SHIFT / PITCH PLAY =================
    Item {
        anchors.fill: parent
        visible: root.mode !== 0

        Repeater {
            model: 8

            GridCell {
                required property int index
                readonly property int step: !root.keyEngine ? 0 : (root.mode === 2 ? root.keyEngine.pitchPlaySteps[index] : root.keyEngine.keyShiftSteps[index])

                panel: root
                col: 1 + index % 4
                row: Math.floor(index / 4)
                look: root.mode === 1 && root.semitones === step && step !== 0 ? "on" : ""
                text: (step > 0 ? "+" : step < 0 ? "−" : "") + Math.abs(step)
                fontSize: 14
                onPressedDown: if (root.keyEngine) root.keyEngine.press(index, false)
                onReleased: if (root.keyEngine) root.keyEngine.release(index)

                // PITCH PLAY: the 0 carries the bar of the base
                Rectangle {
                    visible: root.mode === 2 && parent.step === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    width: parent.width - 16
                    height: 3
                    radius: 1.5
                    color: root.deckColor
                }
            }
        }
        // The label of rows 3-4 on the side
        Item {
            x: root.colX(0)
            y: root.rowY(2)
            width: root.side
            height: root.rowH(2)

            Text {
                anchors.centerIn: parent
                width: parent.width - 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#8b8fa8"
                font.family: Style.font
                font.pixelSize: 8
                font.weight: Font.Bold
                font.letterSpacing: 0.4
                text: root.mode === 1 ? qsTr("TONO") : qsTr("CUE BASE")
            }
        }

        // KEY SHIFT: the key before and now, and back to 0
        Rectangle {
            visible: root.mode === 1
            x: root.colX(1)
            y: root.rowY(2)
            width: root.colW(1, 3)
            height: root.rowH(2)
            radius: root.radius
            color: "#14152a"
            border.width: 1
            border.color: "#26284a"

            Row {
                anchors.centerIn: parent
                spacing: 22

                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#8b8fa8"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        text: qsTr("ORIGINAL")
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#ffffff"
                        font.family: Style.font
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        text: Mixxx.KeyUtils.keyIsValid(fileKey.value) ? Mixxx.KeyUtils.keyToString(fileKey.value) : "—"
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#5c5f78"
                    font.pixelSize: 18
                    text: "→"
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#8b8fa8"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        text: qsTr("AHORA")
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: root.semitones !== 0 ? "#e7a23c" : "#ffffff"
                        font.family: Style.font
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        text: (Mixxx.KeyUtils.keyIsValid(nowKey.value) ? Mixxx.KeyUtils.keyToString(nowKey.value) : "—") + (root.semitones !== 0 ? (root.semitones > 0 ? " +" : " ") + root.semitones : "")
                    }
                }
            }
        }
        GridCell {
            visible: root.mode === 1
            panel: root
            col: 4
            row: 2
            rowSpan: 2
            sub: qsTr("VOLVER")
            text: "0"
            fontSize: 16
            onClicked: if (root.keyEngine) root.keyEngine.setShift(0)
        }

        // PITCH PLAY: the base hot cue
        Repeater {
            model: [qsTr("INTRO"), qsTr("VERSO"), qsTr("DROP"), qsTr("OUTRO"), "5", "6", "7", "8"]

            GridCell {
                id: baseCell

                required property int index
                required property string modelData

                visible: root.mode === 2
                panel: root
                col: 1 + index % 4
                row: 2 + Math.floor(index / 4)
                look: root.keyEngine && root.keyEngine.baseCue === index + 1 ? "on" : (cueStatus.value > 0 ? "" : "dim")
                text: modelData
                fontSize: 11
                onClicked: if (root.keyEngine) root.keyEngine.pickBaseCue(index)

                Mixxx.ControlProxy {
                    id: cueStatus

                    group: root.group
                    key: `hotcue_${baseCell.index + 1}_status`
                }
            }
        }
    }
}
