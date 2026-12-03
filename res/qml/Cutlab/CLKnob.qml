import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Shapes

// A round knob with a value arc. Drag up or down to turn it, double tap to
// reset it. "bipolar" knobs (EQ, filter) draw their arc from the top.
Item {
    id: root

    required property string group
    required property string key
    property string label: ""
    property bool bipolar: true
    property color arcColor: Style.groupColor(root.group)
    readonly property real parameter: control.parameter
    // [AI-generated text, Claude (Anthropic) — start]
    // 1.33.12: the knob of the prototype panels: 54 dp, a 4 px arc on a
    // #2a2c44 track (r 22), a #22243a center (r 15) with a white 2.4 px line,
    // the label 9 px bold under it, 4 apart; the whole thing centered
    property bool proto: false
    readonly property real knobSize: root.proto ? Math.min(54, width, height - labelText.height - 4) : Math.min(width, height - (label !== "" ? labelText.height + 2 : 0))
    readonly property real protoScale: root.knobSize / 54
    // [AI-generated text, Claude (Anthropic) — end]

    implicitWidth: 48
    implicitHeight: 48 + (label !== "" ? 16 : 0)

    Mixxx.ControlProxy {
        id: control

        group: root.group
        key: root.key
    }

    Item {
        id: dial

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.proto ? (root.height - root.knobSize - 4 - labelText.height) / 2 : 0
        width: root.knobSize
        height: root.knobSize

        readonly property real startAngle: 135
        readonly property real sweep: 270
        readonly property real valueAngle: startAngle + sweep * control.parameter

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                strokeColor: root.proto ? "#2a2c44" : Style.track
                strokeWidth: root.proto ? 4 : 3

                PathAngleArc {
                    centerX: dial.width / 2
                    centerY: dial.height / 2
                    radiusX: root.proto ? 22 * root.protoScale : dial.width / 2 - 2
                    radiusY: root.proto ? 22 * root.protoScale : dial.height / 2 - 2
                    startAngle: dial.startAngle
                    sweepAngle: dial.sweep
                }
            }
            ShapePath {
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                strokeColor: root.arcColor
                strokeWidth: root.proto ? 4 : 3

                PathAngleArc {
                    centerX: dial.width / 2
                    centerY: dial.height / 2
                    radiusX: root.proto ? 22 * root.protoScale : dial.width / 2 - 2
                    radiusY: root.proto ? 22 * root.protoScale : dial.height / 2 - 2
                    startAngle: root.bipolar ? 270 : dial.startAngle
                    sweepAngle: root.bipolar ? dial.valueAngle - 270 :dial.sweep * control.parameter
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.proto ? 30 * root.protoScale : parent.width * 0.7
            height: width
            radius: width / 2
            color: root.proto ? "#22243a" : "#1f1f21"
            border.color: "#4c4c50"
            border.width: root.proto ? 0 : 1
            rotation: dial.valueAngle + 90

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                // proto: from the center out to 13 (past the 15 face edge: 2 short)
                y: root.proto ? parent.height / 2 - 13 * root.protoScale : 3
                width: root.proto ? 2.4 : 3
                height: root.proto ? 13 * root.protoScale : parent.height * 0.32
                radius: width / 2
                color: root.proto ? "#ffffff" : Style.text
            }
        }
    }

    Text {
        id: labelText

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: dial.bottom
        anchors.topMargin: root.proto ? 4 : 2
        color: root.proto ? Style.text : Style.textSecondary
        font.family: Style.font
        font.pixelSize: root.proto ? 9 : Style.textLabel
        font.weight: root.proto ? Font.Bold : Style.weightMedium
        font.letterSpacing: root.proto ? 0.36 : 0
        width: Math.min(implicitWidth, root.width)
        elide: Text.ElideRight
        text: root.label
        visible: root.label !== ""
    }

    MouseArea {
        property real startParameter: 0
        property real startY: 0

        anchors.fill: parent
        preventStealing: true
        onPressed: m => {
            startParameter = control.parameter;
            startY = m.y;
        }
        onPositionChanged: m => {
            if (pressed) {
                const delta = (startY - m.y) / 160;
                control.parameter = Math.max(0, Math.min(1, startParameter + delta));
            }
        }
        onDoubleClicked: control.reset()
    }
}
