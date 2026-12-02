import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../Theme"
import "../Cutlab" as Cutlab

SpinBox {
    id: root

    readonly property int decimalFactor: Math.pow(10, decimals)
    property int decimals: root.precision ?? 0
    property double max: 1
    property double min: 0
    property int precision: 2
    property real realValue: 0
    property double step: 1 / decimalFactor
    property string suffix: ""

    function decimalToInt(decimal) {
        return decimal * decimalFactor;
    }

    editable: true
    implicitHeight: Cutlab.Style.touchMin - 6
    from: decimalToInt(root.min)
    padding: 0
    spacing: 2
    stepSize: root.step * decimalFactor
    textFromValue: function (value, locale) {
        return Number(value / decimalFactor).toLocaleString(locale, 'f', root.precision);
    }
    to: decimalToInt(root.max)
    value: decimalToInt(realValue)
    valueFromText: function (text, locale) {
        return Math.round(Number.fromLocaleString(locale, text) * decimalFactor);
    }

    background: Item {
        implicitHeight: Cutlab.Style.touchMin - 6
        implicitWidth: 140
    }
    contentItem: Item {
        height: Cutlab.Style.touchMin - 6
        implicitHeight: Cutlab.Style.touchMin - 6
        width: 64

        Rectangle {
            id: content

            anchors.fill: parent
            border.color: Cutlab.Style.buttonBorder
            border.width: 1
            color: Cutlab.Style.raised
            radius: Cutlab.Style.radiusControl

            Text {
                id: textLabel

                anchors.fill: parent
                color: Theme.white
                font: root.font
                horizontalAlignment: Text.AlignHCenter
                text: `${root.textFromValue(root.value, root.locale)}${root.suffix}` ?? ""
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
    down.indicator: Indicator {
        text: "-"
        x: root.mirrored ? parent.width - width : 0
    }
    up.indicator: Indicator {
        text: "+"
        x: root.mirrored ? 0 : parent.width - width
    }
    validator: DoubleValidator {
        bottom: Math.min(root.from, root.to)
        decimals: root.precision
        notation: DoubleValidator.StandardNotation
        top: Math.max(root.from, root.to)
    }

    onValueChanged: {
        root.value = value;
    }

    component Indicator: Item {
        id: indicator

        required property string text

        height: implicitHeight
        implicitHeight: Cutlab.Style.touchMin - 6
        implicitWidth: Cutlab.Style.touchMin - 6

        Rectangle {
            id: content

            anchors.fill: parent
            border.color: Cutlab.Style.buttonBorder
            border.width: 1
            color: Cutlab.Style.raised
            radius: Cutlab.Style.radiusControl

            Text {
                anchors.fill: parent
                color: Theme.white
                font.pixelSize: Cutlab.Style.textTitle
                fontSizeMode: Text.Fit
                horizontalAlignment: Text.AlignHCenter
                text: indicator.text
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
