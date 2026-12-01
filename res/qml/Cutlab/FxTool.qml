import Mixxx 1.0 as Mixxx
import QtQml
import QtQuick

// Effects of a deck, on the effect unit of the same number.
//  - Pad: rhythm and ambience effects played with the finger, one shots
//    (backspin, brake, censor, echo out) and the beat fraction, see FxPad
//  - Instant: a pad per effect chain preset, on while held (or latched
//    with HOLD)
//  - Manual: the three effects of the unit: pick each one at the left (ON,
//    previous and next effect) and play the selected one on the XY surface
//    at the right (1.32.10: no more small knobs)
Item {
    id: root

    required property string group
    readonly property int unitNumber: group === "[Channel2]" ? 2 : 1
    readonly property string unitGroup: `[EffectRack1_EffectUnit${unitNumber}]`
    readonly property var unit: Mixxx.EffectsManager.getEffectUnit(unitNumber)
    property int mode: 0
    property bool hold: false
    property int activePreset: -1
    // The chain presets that can be loaded, without the empty one
    property var presets: []
    readonly property var presetModel: Mixxx.EffectsManager.standardChainPresetModel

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
                list.push({index: i, name: name});
            }
        }
        root.presets = list;
    }
    function presetPosition() {
        if (!root.unit) {
            return -1;
        }
        for (let i = 0; i < root.presets.length; ++i) {
            if (root.presets[i].index === root.unit.presetIndex) {
                return i;
            }
        }
        return -1;
    }
    function stepPreset(step) {
        if (root.presets.length === 0 || !root.unit) {
            return;
        }
        const position = root.presetPosition();
        const next = ((position < 0 ? 0 : position + step) + root.presets.length) % root.presets.length;
        root.unit.loadPreset(root.presets[next].index);
        root.activePreset = root.presets[next].index;
    }

    Component.onCompleted: readPresets()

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

    Mixxx.ControlProxy {
        id: routing

        group: root.unitGroup
        key: `group_${root.group}_enable`
    }
    Mixxx.ControlProxy {
        id: unitSuper

        group: root.unitGroup
        key: "super1"
    }
    Mixxx.ControlProxy {
        id: quickFilter

        group: `[QuickEffectRack1_${root.group}]`
        key: "super1"
    }
    Mixxx.ControlProxy {
        id: unitEnabled

        group: root.unitGroup
        key: "enabled"
    }

    // The effects of a unit are off until enabled: the pads and the touch
    // surface turn all three on, and off again when they end
    function setSlotsEnabled(on) {
        for (let i = 0; i < slotEnable.count; ++i) {
            slotEnable.objectAt(i).value = on ? 1 : 0;
        }
    }
    function applyPreset() {
        unitEnabled.value = 1;
        routing.value = 1;
        unitMix.value = 1;
        root.setSlotsEnabled(true);
        // Full amount, like the instant effects of djay
        unitSuper.parameter = 1;
    }
    function startPreset(index) {
        if (root.activePreset !== index && root.unit) {
            console.log("Cutlab FX instant: loading preset", index);
            root.unit.loadPreset(index);
        } else if (!root.unit) {
            console.warn("Cutlab FX instant: no effect unit for", root.group);
        }
        root.activePreset = index;
        root.applyPreset();
        // The chain loads on the audio side a moment later and takes the
        // states of the preset: turn it on again once it is there
        presetSettle.restart();
    }
    function stopPreset() {
        presetSettle.stop();
        root.setSlotsEnabled(false);
        unitSuper.parameter = 0;
        root.activePreset = -1;
    }

    Timer {
        id: presetSettle

        interval: 90
        onTriggered: {
            if (root.activePreset >= 0) {
                root.applyPreset();
            }
        }
    }
    // Manual: the slot the XY surface plays and what it turned on itself
    property int selectedSlot: 0
    property bool manualForced: false
    property bool manualWasOn: false
    readonly property string selectedSlotGroup: `[EffectRack1_EffectUnit${unitNumber}_Effect${selectedSlot + 1}]`
    Mixxx.ControlProxy {
        id: manualEnabled

        group: root.selectedSlotGroup
        key: "enabled"
    }
    Mixxx.ControlProxy {
        id: manualMeta

        group: root.selectedSlotGroup
        key: "meta"
    }
    function manualTouch(x, y) {
        if (!root.manualForced) {
            root.manualForced = true;
            root.manualWasOn = manualEnabled.value > 0;
            if (!root.manualWasOn) {
                unitEnabled.value = 1;
                routing.value = 1;
                manualEnabled.value = 1;
            }
        }
        manualMeta.parameter = x;
        unitMix.value = 0.15 + 0.85 * y;
    }
    function manualRelease() {
        if (!root.manualForced) {
            return;
        }
        root.manualForced = false;
        if (!root.manualWasOn) {
            manualEnabled.value = 0;
        }
        unitMix.value = 1;
    }
    onSelectedSlotChanged: root.manualRelease()

    Instantiator {
        id: slotEnable

        model: 3

        delegate: Mixxx.ControlProxy {
            required property int index

            group: `[EffectRack1_EffectUnit${root.unitNumber}_Effect${index + 1}]`
            key: "enabled"
        }
    }
    Mixxx.ControlProxy {
        id: unitMix

        group: root.unitGroup
        key: "mix"
    }

    // Mode tabs
    Row {
        id: tabs

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        height: 40
        spacing: 18

        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: root.hold ? Style.deckColor(root.group) : Style.textSecondary
            font.family: Style.font
            font.pixelSize: 13
            font.weight: Font.Medium
            text: qsTr("HOLD")
            visible: root.mode === 1

            MouseArea {
                anchors.fill: parent
                anchors.margins: -10
                onClicked: {
                    root.hold = !root.hold;
                    if (!root.hold) {
                        root.stopPreset();
                    }
                }
            }
        }
        Repeater {
            model: [qsTr("Pad"), qsTr("Instant"), qsTr("Manual")]

            Text {
                required property int index
                required property string modelData

                anchors.verticalCenter: parent.verticalCenter
                color: root.mode === index ? Style.deckColor(root.group) : Style.textSecondary
                font.family: Style.font
                font.pixelSize: 15
                text: modelData

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -10
                    onClicked: root.mode = parent.index
                }
            }
        }
    }

    // Instant: chain presets as pads
    GridView {
        id: presetGrid

        anchors.top: tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.mode === 1
        clip: true
        cellWidth: width / 4
        cellHeight: Math.max(56, height / 2)
        model: root.presets
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: cell

            required property var modelData
            readonly property int index: modelData.index
            readonly property string presetDisplay: modelData.name

            width: presetGrid.cellWidth
            height: presetGrid.cellHeight

            Pad {
                anchors.fill: parent
                anchors.margins: 0.5
                tag: "FX"
                text: cell.presetDisplay
                active: root.activePreset === cell.index
                padColor: Style.deckColor(root.group)

                onPressedDown: {
                    if (root.hold && root.activePreset === cell.index) {
                        root.stopPreset();
                    } else {
                        root.startPreset(cell.index);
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

    // Pad: effects, the touch surface with its visuals, one shots
    FxPad {
        anchors.top: tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.mode === 0
        group: root.group
    }

    // Manual: the three effects of the unit at the left, the XY surface of
    // the selected one at the right
    Row {
        id: manual

        anchors.top: tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.mode === 2
        layoutDirection: Qt.RightToLeft

        XYSurface {
            id: manualSurface

            width: manual.width - slotColumn.width
            height: manual.height
            topLabel: qsTr("↑ Mezcla")
            bottomLabel: qsTr("← Intensidad →")
            onTouched: (x, y) => root.manualTouch(x, y)
            onReleased: root.manualRelease()
        }
        Column {
            id: slotColumn

            width: Math.round(manual.width * 0.46)
            height: manual.height

        Repeater {
            model: 3

            Rectangle {
                id: slotRow

                required property int index
                readonly property string slotGroup: `[EffectRack1_EffectUnit${root.unitNumber}_Effect${index + 1}]`
                readonly property var effectSlot: Mixxx.EffectsManager.getEffectSlot(root.unitNumber, index + 1)

                width: parent.width
                height: parent.height / 3
                color: root.selectedSlot === index ? "#2b2766" : (index % 2 ? Style.panel : "#3c3c3f")
                border.color: root.selectedSlot === index ? Style.deckColor(root.group) : Style.divider
                border.width: root.selectedSlot === index ? 2 : 1

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.selectedSlot = slotRow.index
                }

                Mixxx.ControlProxy {
                    id: slotEnabled

                    group: slotRow.slotGroup
                    key: "enabled"
                }
                Mixxx.ControlProxy {
                    id: nextEffect

                    group: slotRow.slotGroup
                    key: "next_effect"
                }
                Mixxx.ControlProxy {
                    id: prevEffect

                    group: slotRow.slotGroup
                    key: "prev_effect"
                }

                CLButton {
                    id: onButton

                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(48, parent.height - 10)
                    height: width
                    round: true
                    text: qsTr("ON")
                    fontSize: 13
                    lit: slotEnabled.value > 0
                    onClicked: {
                        slotEnabled.value = slotEnabled.value > 0 ? 0 : 1;
                        if (slotEnabled.value > 0) {
                            unitEnabled.value = 1;
                            routing.value = 1;
                        }
                    }
                }
                CLButton {
                    id: prevButton

                    anchors.left: onButton.right
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    icon: "prev"
                    iconSize: 16
                    bordered: false
                    fillColor: "transparent"
                    onClicked: {
                        prevEffect.value = 1;
                        prevEffect.value = 0;
                    }
                }
                Text {
                    anchors.left: prevButton.right
                    anchors.right: nextButton.left
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.text
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Style.font
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    text: slotRow.effectSlot && slotRow.effectSlot.effectName !== "" ? slotRow.effectSlot.effectName : qsTr("No effect")
                }
                CLButton {
                    id: nextButton

                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    icon: "next"
                    iconSize: 16
                    bordered: false
                    fillColor: "transparent"
                    onClicked: {
                        nextEffect.value = 1;
                        nextEffect.value = 0;
                    }
                }
            }
        }
    }
    }
}
