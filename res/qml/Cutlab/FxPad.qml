import Mixxx 1.0 as Mixxx
import QtQml
import QtQuick

// The FX pad of a deck: pick an effect (rhythm or ambience), play it with
// the finger on the surface, fire the one shots on the side, choose the
// beat fraction below. The surface draws a game-like layer of its own.
// What plays is the FxEngine of the deck (Shots.engineFor), which lives the
// whole session: a controller plays it with the pad closed, and opening or
// closing the pad changes nothing of the audio.
Item {
    id: root

    required property string group
    // Scale: from its own size, so it fits the half of a deck or the whole
    // width without anything over anything
    property real u: Math.max(0.6, Math.min(1.15, width / 620, height / 430))
    readonly property int unitNumber: group === "[Channel2]" ? 2 : 1
    readonly property var shots: Shots.forGroup(group)
    readonly property var engine: Shots.engineFor(group)
    readonly property bool dvs: vinylEnabled.value > 0
    readonly property color deckColor: Style.deckColor(group)

    readonly property string effect: engine ? engine.effect : Shots.effectFor(group)
    readonly property bool engaged: engine ? engine.engaged : false
    readonly property bool engagedPlaying: engine ? engine.engagedPlaying : false
    readonly property real liveFraction: engine ? engine.liveFraction : 0.5
    readonly property real fraction: engine ? engine.fraction : 0.5
    readonly property bool hold: engine ? engine.hold : false
    readonly property bool playing: engine ? engine.playing : false
    // 0: Pad (effects, surface, one shots), 1: Instantaneo (big pads)
    property int page: 0
    onPageChanged: {
        root.stop();
        root.stopPreset();
    }
    property bool liteVisuals: Mixxx.Application.configValue("[Cutlab]", "fx_visuals_lite", "0") === "1"

    readonly property var rhythmEffects: [
        {id: "roll", name: qsTr("Roll")},
        {id: "trans", name: qsTr("Trans")},
        {id: "gater", name: qsTr("Gater")},
        {id: "glitch", name: qsTr("Glitch")}
    ]
    readonly property var ambientEffects: [
        {id: "echo", name: qsTr("Echo")},
        {id: "filter", name: qsTr("Filtro")},
        {id: "flanger", name: qsTr("Flanger")},
        {id: "reverb", name: qsTr("Reverb")},
        {id: "bitcrush", name: qsTr("Crush")},
        {id: "phaser", name: qsTr("Phaser")},
        {id: "tremolo", name: qsTr("Tremolo")},
        {id: "autopan", name: qsTr("Auto-pan")},
        {id: "distortion", name: qsTr("Distorsión")},
        {id: "ladder", name: qsTr("Ladder")},
        {id: "noise", name: qsTr("Ruido")}
    ]
    readonly property var fractions: [0.125, 0.25, 0.5, 0.75, 1, 2, 4]
    readonly property var liveFractions: [0.0625, 0.125, 0.25, 0.5, 1]

    function fractionText(beats) {
        if (beats === 0.75) {
            return "3/4";
        }
        return beats >= 1 ? String(beats) : "1/" + Math.round(1 / beats);
    }
    function start(x, y) {
        if (root.engine) {
            root.engine.start(x, y, false);
        }
    }
    function stop() {
        if (root.engine) {
            root.engine.stop();
        }
    }
    function pick(effect) {
        if (root.engine) {
            root.engine.pick(effect);
        }
    }
    function setFraction(beats) {
        if (root.engine) {
            root.engine.fraction = beats;
        }
    }
    function toggleHold() {
        if (root.engine) {
            root.engine.hold = !root.engine.hold;
            if (!root.engine.hold) {
                root.engine.stop();
                root.stopPreset();
            }
        }
    }
    function fingerUp() {
        if (root.engine) {
            root.engine.fingerUp();
        }
    }


    // ---- Instant: the chain presets of the unit, on while held ----
    // Cutlab 1.33.1: back, in the same list as the effects (they were left
    // out in 1.33.0). A press loads the chain in the unit of the deck and
    // plays it at full amount; letting go (or HOLD) stops it.
    readonly property var unit: Mixxx.EffectsManager.getEffectUnit(unitNumber)
    readonly property var presetModel: Mixxx.EffectsManager.standardChainPresetModel
    readonly property string unitGroup: `[EffectRack1_EffectUnit${unitNumber}]`
    property var presets: []
    property int activePreset: -1

    function readPresets() {
        const model = root.presetModel;
        if (!model) {
            root.presets = [];
            return;
        }
        const count = model.rowCount !== undefined ? model.rowCount() : model.count;
        const list = [];
        for (let i = 0; i < count; ++i) {
            const item = model.get(i);
            const name = (item.presetDisplay || item.name || "").toString().trim();
            if (name !== "" && name !== "---") {
                list.push({preset: true, index: i, name: name});
            }
        }
        root.presets = list;
        console.log("Cutlab FX instant: " + list.length + " presets read of " + count);
    }
    function applyPreset() {
        presetEnabled.value = 1;
        presetRouting.value = 1;
        presetMix.value = 1;
        for (let i = 0; i < presetSlots.count; ++i) {
            presetSlots.objectAt(i).value = 1;
        }
        presetSuper.parameter = 1;
    }
    function startPreset(index) {
        console.log("Cutlab FX instant: press on preset", index, "unit", root.unitNumber, "hold", root.hold);
        if (!root.unit) {
            console.warn("Cutlab FX instant: no effect unit for", root.group);
            return;
        }
        // The deck effect that is playing gives way
        root.stop();
        if (root.activePreset !== index) {
            console.log("Cutlab FX instant: loading preset", index);
            root.unit.loadPreset(index);
        }
        root.activePreset = index;
        root.applyPreset();
        // The chain loads on the audio side a moment later and takes the
        // states of the preset: turn it on again once it is there
        presetSettle.begin();
    }
    function stopPreset() {
        presetSettle.stop();
        for (let i = 0; i < presetSlots.count; ++i) {
            presetSlots.objectAt(i).value = 0;
        }
        presetSuper.parameter = 0;
        root.activePreset = -1;
    }
    Component.onCompleted: root.readPresets()
    Connections {
        target: root.presetModel
        ignoreUnknownSignals: true

        function onModelReset() {
            root.readPresets();
        }
        function onRowsInserted() {
            root.readPresets();
        }
        function onRowsRemoved() {
            root.readPresets();
        }
    }
    // Cutlab 1.33.5: the chain loads on the audio side a moment after
    // loadPreset, and takes the states of the preset when it does. Instead
    // of guessing the time, turn it on again every 80 ms until the unit says
    // (enabled, routed to the deck, first slot on) twice in a row, for 1.5 s
    // at the most; the log says what the unit really had in the end
    Timer {
        id: presetSettle

        interval: 80
        repeat: true
        property int tries: 0
        property int confirmed: 0
        function begin() {
            tries = 0;
            confirmed = 0;
            restart();
        }
        onTriggered: {
            if (root.activePreset < 0) {
                stop();
                return;
            }
            tries += 1;
            root.applyPreset();
            const slot = presetSlots.count > 0 ? presetSlots.objectAt(0) : null;
            const ready = presetEnabled.value > 0 && presetRouting.value > 0 && presetMix.value > 0 && (!slot || slot.value > 0);
            confirmed = ready ? confirmed + 1 : 0;
            if (confirmed >= 2 || tries >= 19) {
                stop();
                console.log("Cutlab FX instant: " + (confirmed >= 2 ? "ready" : "gave up") + " after " + tries
                    + " preset=" + root.activePreset
                    + " name=" + (root.unit ? root.unit.presetName : "-")
                    + " unit=" + presetEnabled.value
                    + " routing=" + presetRouting.value
                    + " mix=" + presetMix.value
                    + " slot1=" + (slot ? slot.value : "-"));
            }
        }
    }
    Mixxx.ControlProxy {
        id: presetEnabled

        group: root.unitGroup
        key: "enabled"
    }
    Mixxx.ControlProxy {
        id: presetRouting

        group: root.unitGroup
        key: `group_${root.group}_enable`
    }
    Mixxx.ControlProxy {
        id: presetMix

        group: root.unitGroup
        key: "mix"
    }
    Mixxx.ControlProxy {
        id: presetSuper

        group: root.unitGroup
        key: "super1"
    }
    Instantiator {
        id: presetSlots

        model: 3

        delegate: Mixxx.ControlProxy {
            required property int index

            group: `[EffectRack1_EffectUnit${root.unitNumber}_Effect${index + 1}]`
            key: "enabled"
        }
    }

    Mixxx.ControlProxy {
        id: beatActive

        group: root.group
        key: "beat_active"
    }
    Mixxx.ControlProxy {
        id: vinylEnabled

        group: root.group
        key: "vinylcontrol_enabled"
    }

    // The pad closed while the finger held an effect (HOLD) that no
    // controller plays: it stops, as before
    Component.onDestruction: {
        if (root.engine && !root.engine.engaged) {
            root.engine.stop();
        }
    }

    // ---- Page bar: Pad | Instantaneo (HOLD for the big pads) ----
    Row {
        id: pageBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(40 * root.u)
        spacing: Math.round(8 * root.u)

        CLButton {
            width: Math.round(110 * root.u)
            height: pageBar.height
            radius: Math.round(10 * root.u)
            text: qsTr("Pad")
            fontSize: Math.max(11, Math.round(14 * root.u))
            highlighted: root.page === 0
            onClicked: root.page = 0
        }
        CLButton {
            width: Math.round(150 * root.u)
            height: pageBar.height
            radius: Math.round(10 * root.u)
            text: qsTr("Instantáneo")
            fontSize: Math.max(11, Math.round(14 * root.u))
            highlighted: root.page === 1
            onClicked: root.page = 1
        }
        CLButton {
            visible: root.page === 1
            width: Math.round(90 * root.u)
            height: pageBar.height
            radius: Math.round(10 * root.u)
            text: qsTr("HOLD")
            fontSize: Math.max(11, Math.round(14 * root.u))
            highlighted: root.hold
            onClicked: root.toggleHold()
        }
    }

    // ---- Instantaneo: the chain presets of Mixxx as big pads, on while held ----
    GridView {
        id: presetGrid

        visible: root.page === 1
        anchors.top: pageBar.bottom
        anchors.topMargin: Math.round(10 * root.u)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        interactive: false
        clip: true
        cellWidth: width / 4
        cellHeight: height / 2
        model: root.presets.slice(0, 8)

        delegate: Item {
            id: cell

            required property var modelData

            width: presetGrid.cellWidth
            height: presetGrid.cellHeight

            Pad {
                anchors.fill: parent
                anchors.margins: Math.round(3 * root.u)
                large: true
                text: cell.modelData.name
                active: root.activePreset === cell.modelData.index
                padColor: root.deckColor
                onPressedDown: {
                    if (root.hold && root.activePreset === cell.modelData.index) {
                        root.stopPreset();
                    } else {
                        root.startPreset(cell.modelData.index);
                    }
                }
                onReleased: {
                    if (!root.hold) {
                        root.stopPreset();
                    }
                }
            }
        }
    }

    // ---- Effects: RITMO and AMBIENTE, as in the design ----
    // One row that scrolls sideways: it never wraps over the pad
    Flickable {
        id: chips

        visible: root.page === 0
        anchors.top: pageBar.bottom
        anchors.topMargin: Math.round(10 * root.u)
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(36 * root.u)
        contentWidth: chipRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Row {
            id: chipRow

            height: chips.height
            spacing: Math.round(6 * root.u)

        Repeater {
            model: [{header: qsTr("RITMO")}].concat(root.rhythmEffects).concat([{header: qsTr("AMBIENTE")}]).concat(root.ambientEffects)

            Item {
                id: chip

                required property var modelData
                required property int index
                readonly property bool isHeader: modelData.header !== undefined
                readonly property bool isPreset: !isHeader && modelData.preset === true
                readonly property bool picked: !isHeader && (isPreset ? root.activePreset === modelData.index : root.effect === modelData.id)

                width: isHeader ? headerText.implicitWidth + (index > 0 ? Math.round(10 * root.u) : 0) + Math.round(6 * root.u) : chipText.implicitWidth + Math.round(18 * root.u)
                height: Math.round(36 * root.u)

                Text {
                    id: headerText

                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(4 * root.u)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: chip.isHeader
                    color: Style.textSecondary
                    font.family: Style.font
                    font.pixelSize: Math.max(8, Math.round(10 * root.u))
                    font.capitalization: Font.AllUppercase
                    font.weight: Style.weightStrong
                    font.letterSpacing: 0.6
                    text: chip.isHeader ? chip.modelData.header : ""
                }
                Rectangle {
                    anchors.fill: parent
                    visible: !chip.isHeader
                    radius: height / 2
                    color: chip.picked ? Style.deckColor(root.group) : (chipMouse.pressed ? Style.buttonPressed : "transparent")
                    border.width: 1
                    border.color: chip.picked ? Style.deckColor(root.group) : Qt.rgba(1, 1, 1, 0.14)

                    Text {
                        id: chipText

                        anchors.centerIn: parent
                        color: chip.picked ? Style.white : Style.text
                        font.family: Style.font
                        font.weight: Style.weightStrong
                        font.pixelSize: Math.max(10, Math.round(13 * root.u))
                        font.capitalization: Font.AllUppercase
                        text: chip.isHeader ? "" : chip.modelData.name
                    }
                    MouseArea {
                        id: chipMouse

                        anchors.fill: parent
                        onClicked: if (!chip.isPreset) root.pick(chip.modelData.id)
                        onPressed: {
                            if (chip.isPreset) {
                                if (root.hold && root.activePreset === chip.modelData.index) {
                                    root.stopPreset();
                                } else {
                                    root.startPreset(chip.modelData.index);
                                }
                            }
                        }
                        onReleased: if (chip.isPreset && !root.hold) root.stopPreset()
                        onCanceled: if (chip.isPreset && !root.hold) root.stopPreset()
                    }
                }
            }
        }
    }
    }

    readonly property bool narrow: width < 460

    // ---- One shots: a column on the side, a row when narrow ----
    Grid {
        id: shotColumn

        visible: root.page === 0
        x: root.narrow ? 0 : root.width - width
        y: root.narrow ? root.height - height - gap : chips.y + chips.height + gap + shotLabel.height + Math.round(8 * root.u)
        width: root.narrow ? root.width : Math.round(118 * root.u)
        height: root.narrow ? Math.round(44 * root.u) : root.height - y
        columns: root.narrow ? 4 : 1
        spacing: Math.round(8 * root.u)

        readonly property real gap: Math.round(12 * root.u)

        Repeater {
            model: [
                {code: 1, name: qsTr("Backspin"), detail: qsTr("2 tiempos"), hand: true},
                {code: 2, name: qsTr("Brake"), detail: qsTr("1 tiempo"), hand: true},
                {code: 3, name: qsTr("Censor"), detail: qsTr("mantener"), hand: false},
                {code: 4, name: qsTr("Echo out"), detail: qsTr("4 tiempos"), hand: false}
            ]

            Rectangle {
                id: shot

                required property var modelData
                readonly property bool blocked: modelData.hand && root.dvs

                width: root.narrow ? (shotColumn.width - 3 * shotColumn.spacing) / 4 : shotColumn.width
                height: root.narrow ? shotColumn.height : (shotColumn.height - 3 * shotColumn.spacing) / 4
                radius: Math.round(12 * root.u)
                color: shotMouse.pressed ? Style.buttonPressed : Style.raised
                border.width: 1
                border.color: shotMouse.pressed ? root.deckColor : Qt.rgba(1, 1, 1, 0.14)
                opacity: blocked ? 0.35 : 1
                scale: shotMouse.pressed ? 0.95 : 1

                Behavior on scale {
                    NumberAnimation {
                        duration: 80
                    }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: shot.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 7
                        color: Style.text
                        font.family: Style.font
                        font.pixelSize: Math.max(10, Math.round(14 * root.u))
                        font.capitalization: Font.AllUppercase
                        font.weight: Style.weightBold
                        text: shot.modelData.name
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: shot.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 6
                        visible: !root.narrow
                        color: Style.textSecondary
                        font.family: Style.mono
                        font.pixelSize: Math.max(8, Math.round(11 * root.u))
                        font.capitalization: Font.AllUppercase
                        text: shot.blocked ? qsTr("con DVS, tu mano") : shot.modelData.detail
                    }
                }
                MouseArea {
                    id: shotMouse

                    anchors.fill: parent
                    enabled: !shot.blocked
                    onPressed: {
                        if (root.shots) {
                            root.shots.trigger(shot.modelData.code, true);
                        }
                        visuals.burst();
                    }
                    onReleased: {
                        if (root.shots && shot.modelData.code === 3) {
                            root.shots.trigger(3, false);
                        }
                    }
                    onCanceled: {
                        if (root.shots && shot.modelData.code === 3) {
                            root.shots.trigger(3, false);
                        }
                    }
                }
            }
        }
    }

    Text {
        id: shotLabel

        visible: root.page === 0 && !root.narrow
        x: shotColumn.x
        y: chips.y + chips.height + shotColumn.gap
        width: shotColumn.width
        horizontalAlignment: Text.AlignHCenter
        color: Style.textSecondary
        font.family: Style.font
        font.weight: Style.weightStrong
        font.pixelSize: Math.max(8, Math.round(10 * root.u))
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.6
        text: qsTr("UN TOQUE")
    }

    // ---- The surface ----
    Rectangle {
        id: surface

        visible: root.page === 0
        anchors.top: chips.bottom
        anchors.bottom: root.narrow ? shotColumn.top : parent.bottom
        anchors.left: parent.left
        anchors.right: root.narrow ? parent.right : shotColumn.left
        anchors.topMargin: Math.round(12 * root.u)
        anchors.bottomMargin: Math.round(12 * root.u)
        anchors.rightMargin: root.narrow ? 0 : Math.round(12 * root.u)
        radius: Math.round(16 * root.u)
        color: Style.raised
        border.width: 1
        border.color: Qt.rgba(root.deckColor.r, root.deckColor.g, root.deckColor.b, 0.35)
        clip: true

        // The center lines
        Rectangle {
            y: parent.height / 2
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.08)
        }
        Rectangle {
            x: parent.width / 2
            width: 1
            height: parent.height
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        // The zones of the rhythm: where the finger is, that fraction plays
        Row {
            anchors.fill: parent
            visible: root.effect === "roll" || root.effect === "trans" || root.effect === "gater" || root.effect === "glitch"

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
                        opacity: parent.live ? 0.16 : 0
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
                        color: Style.divider
                        visible: parent.index < root.liveFractions.length - 1
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 30
                        color: parent.live ? Style.text : Style.textSecondary
                        font.family: Style.mono
                        font.pixelSize: Style.textBody
                        font.capitalization: Font.AllUppercase
                        font.weight: Style.weightBold
                        text: root.fractionText(parent.modelData)
                    }
                }
            }
        }

        FxVisuals {
            id: visuals

            function burst() {
                // A one shot flashes the border
                flash.restart();
            }

            anchors.fill: parent
            effect: root.effect
            active: root.playing
            fingerX: touch.mouseX
            fingerY: touch.mouseY
            beat: beatActive.value > 0
            color: root.deckColor
            lite: root.liteVisuals
        }
        Rectangle {
            id: flashRect

            anchors.fill: parent
            radius: Style.radiusPanel
            color: root.deckColor
            opacity: 0

            SequentialAnimation {
                id: flash

                NumberAnimation {
                    target: flashRect
                    property: "opacity"
                    to: 0.35
                    duration: 60
                }
                NumberAnimation {
                    target: flashRect
                    property: "opacity"
                    to: 0
                    duration: 380
                    easing.type: Easing.OutQuad
                }
            }
        }

        // The finger
        Rectangle {
            visible: root.playing
            x: touch.mouseX - width / 2
            y: touch.mouseY - height / 2
            width: Math.round(44 * root.u)
            height: width
            radius: width / 2
            color: Style.deckColor(root.group)
            border.width: 3
            border.color: Style.white
        }
        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: Math.round(14 * root.u)
            width: parent.width - 2 * Math.round(14 * root.u)
            elide: Text.ElideRight
            color: Style.deckLight(root.group)
            font.family: Style.mono
            font.pixelSize: Math.max(9, Math.round(12 * root.u))
            font.capitalization: Font.AllUppercase
            font.weight: Style.weightBold
            text: root.engagedPlaying && !touch.pressed ? qsTr("PALANCA ON · %1").arg(root.fractionText(root.liveFraction))
                : (root.effect === "roll" || root.effect === "trans" || root.effect === "gater" || root.effect === "glitch") && root.playing
                ? qsTr("%1 %2 · arrastrá ← →").arg(root.effect.toUpperCase()).arg(root.fractionText(root.liveFraction))
                : root.playing && root.effect === "echo" ? qsTr("MIX %1% · FB %2%").arg(Math.round(touch.mouseX / Math.max(1, surface.width) * 100)).arg(Math.round((1 - touch.mouseY / Math.max(1, surface.height)) * 100))
                : root.playing ? qsTr("X %1% · Y %2%").arg(Math.round(touch.mouseX / Math.max(1, surface.width) * 100)).arg(Math.round((1 - touch.mouseY / Math.max(1, surface.height)) * 100))
                : qsTr("Tocá y arrastrá")
        }
        Text {
            visible: false
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(14 * root.u)
            color: Style.textSecondary
            font.family: Style.font
            font.pixelSize: Math.max(9, Math.round(12 * root.u))
            font.capitalization: Font.AllUppercase
            text: root.effect === "filter" ? qsTr("← graves · agudos →")
                : root.effect === "roll" ? qsTr("← 1/16 · 1 tiempo →  mantené y arrastrá")
                : root.effect === "trans" || root.effect === "gater" ? qsTr("← más rápido · más lento →   ↑ más corte")
                : root.effect === "glitch" ? qsTr("← más corto · más largo →")
                : qsTr("← menos efecto · X · más efecto →")
        }
        Text {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(14 * root.u)
            visible: root.effect !== "roll" && root.effect !== "glitch" && root.effect !== "filter"
            color: Style.textSecondary
            font.family: Style.font
            font.pixelSize: Math.max(9, Math.round(12 * root.u))
            font.capitalization: Font.AllUppercase
            text: root.effect === "echo" ? qsTr("↑ Feedback · Y") : (root.effect === "trans" || root.effect === "gater" ? qsTr("↑ Corte · Y") : qsTr("↑ Mezcla · Y"))
        }

        MouseArea {
            id: touch

            function report() {
                const x = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
                const y = Math.max(0, Math.min(1, 1 - mouseY / Math.max(1, height)));
                root.start(x, y);
            }

            anchors.fill: parent
            preventStealing: true
            onPressed: {
                if (root.hold && root.playing) {
                    root.stop();
                    return;
                }
                report();
            }
            onPositionChanged: {
                if (pressed && (root.playing || !root.hold)) {
                    report();
                }
            }
            onReleased: root.fingerUp()
            onCanceled: root.fingerUp()
        }
    }
}
