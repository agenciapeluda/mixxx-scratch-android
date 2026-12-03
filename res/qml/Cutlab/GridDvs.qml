// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.10: the DVS panel on the grid (phone, sideways). Row 1: ON,
// the signal pill (speed read or SIN SEÑAL) and CALIBRAR. Row 2: ABS ·
// REL · INT · THRU. Rows 3-4: the ring of the timecode (how clean the read
// is), 33 / 45 RPM, INVERTIR (left and right of the cables swapped) and
// RESET (the calibration back to 1). Side: DVS · MODO · SEÑAL.
// [AI-generated text, Claude (Anthropic) — end]
import Mixxx 1.0 as Mixxx
import QtQuick

GridPanel {
    id: root

    readonly property bool dvsOn: enabledControl.value > 0
    readonly property int mode: Math.round(modeControl.value)
    readonly property var live: Live.forGroup(root.group)
    readonly property bool thru: !!root.live && root.live.live
    readonly property real raw: rpmRaw.value
    readonly property real cal: rpmCal.value > 0 ? rpmCal.value : 1.0
    readonly property string speedType: Mixxx.Application.configValue(root.group, "vinylcontrol_speed_type", "33.3 RPM")
    property bool is45: root.speedType === "45 RPM"
    readonly property real nominal: root.is45 ? 45.0 : 100.0 / 3.0
    readonly property color okColor: "#3cc36a"

    // 33 / 45: saved for the deck; the timecode reader takes it when the
    // DVS starts, so a running DVS restarts
    function setSpeed(is45) {
        root.is45 = is45;
        Mixxx.Application.setConfigValue(root.group, "vinylcontrol_speed_type", is45 ? "45 RPM" : "33.3 RPM");
        if (root.dvsOn) {
            enabledControl.value = 0;
            restart.start();
        }
    }
    Timer {
        id: restart

        interval: 250
        onTriggered: enabledControl.value = 1
    }

    Mixxx.ControlProxy {
        id: enabledControl

        group: root.group
        key: "vinylcontrol_enabled"
    }
    Mixxx.ControlProxy {
        id: modeControl

        group: root.group
        key: "vinylcontrol_mode"
    }
    Mixxx.ControlProxy {
        id: quality

        group: root.group
        key: "vinylcontrol_quality"
    }
    Mixxx.ControlProxy {
        id: rpmRaw

        group: root.group
        key: "vinylcontrol_rpm_raw"
    }
    Mixxx.ControlProxy {
        id: rpmCal

        group: root.group
        key: "vinylcontrol_rpm_cal"
    }
    Mixxx.ControlProxy {
        id: invert

        group: root.group
        key: "vinylcontrol_invert"
    }

    component SideLabel: Item {
        property int row: 0
        property int rows: 1
        property string text: ""

        x: root.colX(0)
        y: root.rowY(row)
        width: root.side
        height: root.rowH(rows)

        Text {
            anchors.centerIn: parent
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            color: "#8b8fa8"
            font.family: Style.font
            font.pixelSize: 8
            font.weight: Font.Bold
            font.letterSpacing: 0.4
            text: parent.text
        }
    }
    SideLabel {
        row: 0
        text: "DVS"
    }
    SideLabel {
        row: 1
        text: qsTr("MODO")
    }
    SideLabel {
        row: 2
        rows: 2
        text: qsTr("SEÑAL")
    }

    // Row 1
    GridCell {
        panel: root
        col: 1
        row: 0
        look: root.dvsOn ? "on" : ""
        text: root.dvsOn ? "ON" : "OFF"
        fontSize: 13
        onClicked: enabledControl.value = root.dvsOn ? 0 : 1
    }
    Item {
        x: root.colX(2)
        y: root.rowY(0)
        width: root.colW(2, 2)
        height: root.rowH(1)

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 7
            anchors.bottomMargin: 7
            radius: height / 2
            color: "transparent"
            border.width: 1.5
            border.color: root.dvsOn && root.raw > 0 ? root.okColor : "#5c5f78"

            Row {
                anchors.centerIn: parent
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 3.5
                    color: root.dvsOn && root.raw > 0 ? root.okColor : "#5c5f78"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.dvsOn && root.raw > 0 ? root.okColor : "#8b8fa8"
                    font.family: Style.font
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.4
                    text: root.dvsOn && root.raw > 0 ? qsTr("%1 RPM · %2%").arg(root.raw.toFixed(1)).arg(Math.round(quality.value * 100)) : qsTr("SIN SEÑAL")
                }
            }
        }
    }
    GridCell {
        panel: root
        col: 4
        row: 0
        look: root.raw > 0 ? "" : "dim"
        text: qsTr("CALIBRAR")
        fontSize: 11
        onClicked: if (root.raw > 0) rpmCal.value = Math.max(0.8, Math.min(1.2, root.nominal / root.raw))
    }

    // Row 2: the modes
    Repeater {
        model: [["abs", "ABS"], ["rel", "REL"], ["int", "INT"], ["thru", "THRU"]]

        GridCell {
            required property int index
            required property var modelData
            readonly property bool on: modelData[0] === "thru" ? root.thru : (root.dvsOn && root.mode === index)

            panel: root
            col: 1 + index
            row: 1
            look: on ? "on" : (modelData[0] === "thru" || root.dvsOn ? "" : "dim")
            text: modelData[1]
            fontSize: 13
            onClicked: {
                if (modelData[0] === "thru") {
                    if (root.live) {
                        root.live.toggle();
                    }
                } else if (root.dvsOn) {
                    modeControl.value = index;
                }
            }
        }
    }

    // Rows 3-4: the ring of the timecode
    Rectangle {
        x: root.colX(1)
        y: root.rowY(2)
        width: root.colW(1, 2)
        height: root.rowH(2)
        radius: root.radius
        color: "#0f1020"
        border.width: 1
        border.color: "#26284a"

        Canvas {
            id: scope

            readonly property real q: root.dvsOn ? Math.max(0, Math.min(1, quality.value)) : 0
            property real phase: 0

            anchors.fill: parent
            onQChanged: requestPaint()
            onPhaseChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cx = width / 2;
                const cy = height / 2;
                const r = Math.min(width, height) * 0.33;
                ctx.strokeStyle = "rgba(255,255,255,0.06)";
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.moveTo(cx - r * 1.35, cy);
                ctx.lineTo(cx + r * 1.35, cy);
                ctx.moveTo(cx, cy - r * 1.35);
                ctx.lineTo(cx, cy + r * 1.35);
                ctx.stroke();
                // A clean read is a round ring; a poor one wobbles
                const wobble = root.dvsOn ? (1 - scope.q) * 0.22 + 0.03 : 0;
                ctx.strokeStyle = root.dvsOn && root.raw > 0 ? String(root.okColor) : "#3a3c55";
                ctx.lineWidth = 2;
                ctx.beginPath();
                for (let i = 0; i <= 72; i++) {
                    const a = i / 72 * 2 * Math.PI;
                    const k = 1 + wobble * Math.sin(i * 1.7 + scope.phase) * Math.cos(i * 0.6 - scope.phase);
                    const x = cx + r * k * Math.cos(a);
                    const y = cy + r * k * Math.sin(a) * 0.94;
                    if (i === 0) {
                        ctx.moveTo(x, y);
                    } else {
                        ctx.lineTo(x, y);
                    }
                }
                ctx.closePath();
                ctx.stroke();
            }

            Timer {
                interval: 80
                repeat: true
                running: root.dvsOn && root.visible
                onTriggered: scope.phase += 0.35
            }
        }
    }
    Repeater {
        model: ["33", "45"]

        GridCell {
            required property int index
            required property string modelData

            panel: root
            col: 3
            row: 2 + index
            look: (index === 1) === root.is45 ? "on" : ""
            // 1.33.12: the prototype: the speed 13, "RPM" 8 grey, 3 apart
            text: ""
            onClicked: root.setSpeed(index === 1)

            Row {
                anchors.centerIn: parent
                spacing: 3

                Text {
                    anchors.baseline: rpmLabel.baseline
                    color: parent.parent.look === "on" ? "#ffffff" : Style.text
                    font.family: Style.font
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    text: parent.parent.modelData
                }
                Text {
                    id: rpmLabel

                    color: "#8b8fa8"
                    font.family: Style.font
                    font.pixelSize: 8
                    text: "RPM"
                }
            }
        }
    }
    GridCell {
        panel: root
        col: 4
        row: 2
        look: invert.value > 0 ? "on" : ""
        text: qsTr("INVERTIR")
        fontSize: 11
        onClicked: invert.value = invert.value > 0 ? 0 : 1
    }
    GridCell {
        panel: root
        col: 4
        row: 3
        look: Math.abs(root.cal - 1.0) > 0.0005 ? "" : "dim"
        text: "RESET"
        fontSize: 11
        onClicked: rpmCal.value = 1.0
    }
}
