import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.50 (Lui): the notice of a controller that drops or comes back,
// as in the prototype (Controladora "Se cae" / "Vuelve"). Up to 1.33.49 the
// app said nothing when the REV1 went away in the middle of a session.
//  - red, until dismissed: "Se desconectó la X" (the music goes on; the
//    scratch is let go so a deck is not left held by the hand that is gone)
//  - green, 4 s: "X conectada otra vez"
// The list of controllers is told apart from a refresh of it (a USB change
// empties it for a moment) by waiting 1.5 s before saying one is gone.
Rectangle {
    id: root

    property var manager: Mixxx.ControllerManager
    // The names with a mapping seen so far, and the ones that went away
    property var seen: ({})
    property var lost: []
    property bool back: false

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: 10
    width: Math.min(parent.width - 24, 560)
    height: column.implicitHeight + 16
    radius: 10
    z: 60
    color: Style.panel
    border.width: 1
    border.color: root.back ? Style.ok : Style.danger
    opacity: 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: 180
        }
    }

    function currentNames() {
        const names = [];
        for (const device of Array.from(root.manager.knownDevices)) {
            if (device.name.length > 0) {
                names.push(device.name);
            }
        }
        for (const device of Array.from(root.manager.unknownDevices)) {
            if (device.name.length > 0 && !!device.mapping) {
                names.push(device.name);
            }
        }
        return names;
    }
    function refresh() {
        const names = root.currentNames();
        const seen = Object.assign({}, root.seen);
        for (const name of names) {
            seen[name] = true;
        }
        root.seen = seen;
        // Back: one of the lost ones is in the list again
        const returned = root.lost.filter(name => names.includes(name));
        if (returned.length > 0) {
            root.lost = root.lost.filter(name => !names.includes(name));
            if (root.lost.length === 0) {
                root.back = true;
                title.text = qsTr("%1 conectada otra vez").arg(returned[0]);
                subtitle.text = qsTr("Ya podés tocar");
                root.opacity = 1;
                hideTimer.restart();
            }
        }
        // Gone: confirmed after 1.5 s
        if (Object.keys(root.seen).some(name => !names.includes(name) && !root.lost.includes(name))) {
            confirmTimer.restart();
        }
    }
    function confirmLost() {
        const names = root.currentNames();
        const gone = Object.keys(root.seen).filter(name => !names.includes(name) && !root.lost.includes(name));
        if (gone.length === 0) {
            return;
        }
        root.lost = root.lost.concat(gone);
        const seen = Object.assign({}, root.seen);
        for (const name of gone) {
            delete seen[name];
        }
        root.seen = seen;
        // Let go of what the hand that is gone was holding
        for (const proxy of [scratch1, scratch2, scratch3, scratch4]) {
            proxy.value = 0;
        }
        hideTimer.stop();
        root.back = false;
        title.text = qsTr("Se desconectó la %1").arg(gone[0]);
        subtitle.text = qsTr("La música sigue sonando · se soltó el scratch · revisá el cable");
        root.opacity = 1;
    }

    Connections {
        target: root.manager

        function onDeviceListChanged() {
            root.refresh();
        }
    }
    Component.onCompleted: root.refresh()
    Timer {
        id: confirmTimer

        interval: 1500
        onTriggered: root.confirmLost()
    }
    Timer {
        id: hideTimer

        interval: 4000
        onTriggered: root.opacity = 0
    }

    Rectangle {
        id: dot

        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 9
        height: 9
        radius: 5
        color: root.back ? Style.ok : Style.danger
    }
    Column {
        id: column

        anchors.left: dot.right
        anchors.leftMargin: 10
        anchors.right: close.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            id: title

            width: parent.width
            color: "#f1f1f6"
            font.family: Style.font
            font.pixelSize: 12
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Text {
            id: subtitle

            width: parent.width
            color: "#9a9cb4"
            font.family: Style.font
            font.pixelSize: 10
            wrapMode: Text.WordWrap
        }
    }
    Rectangle {
        id: close

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: 6
        color: "transparent"
        border.width: 1
        border.color: "#2c2f45"

        Text {
            anchors.centerIn: parent
            text: "✕"
            color: "#f1f1f6"
            font.pixelSize: 11
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.opacity = 0
        }
    }

    Mixxx.ControlProxy {
        id: scratch1

        group: "[Channel1]"
        key: "scratch2_enable"
    }
    Mixxx.ControlProxy {
        id: scratch2

        group: "[Channel2]"
        key: "scratch2_enable"
    }
    Mixxx.ControlProxy {
        id: scratch3

        group: "[Channel3]"
        key: "scratch2_enable"
    }
    Mixxx.ControlProxy {
        id: scratch4

        group: "[Channel4]"
        key: "scratch2_enable"
    }
}
// [AI-generated text, Claude (Anthropic) — end]
