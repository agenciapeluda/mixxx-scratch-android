import "." as Skin
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Mixxx 1.0 as Mixxx
import "Theme"
import "Cutlab" as Cutlab

ComboBox {
    id: root

    property bool clip: false
    property list<var> footerItems: []
    property int popupMaxItem: 6
    property alias popupWidth: popupItem.width

    signal activateFooter(int index)

    // Models made of qsTr() texts are rebuilt when the language changes,
    // which resets the selection: restore it afterwards.
    property int indexBeforeRetranslation: -1

    Connections {
        target: Mixxx.Language

        function onLocaleAboutToChange() {
            root.indexBeforeRetranslation = root.currentIndex;
        }
        function onLocaleChanged() {
            if (root.indexBeforeRetranslation >= 0 && root.indexBeforeRetranslation < root.count) {
                root.currentIndex = root.indexBeforeRetranslation;
            }
            root.indexBeforeRetranslation = -1;
        }
    }

    // Cutlab 1.33.5: our chevron, not the one of the style
    indicator: Image {
        x: root.width - width - 12
        y: (root.height - height) / 2
        width: 16
        height: 16
        opacity: 0.8
        source: "Cutlab/icons/chevron_down.svg"
        sourceSize.width: 32
        sourceSize.height: 32
    }
    rightPadding: 36

    // Cutlab: flat, rounded, with a thin border; indigo while open
    background: Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        border.color: root.popup.visible ? Cutlab.Style.activeBorder : Cutlab.Style.buttonBorder
        border.width: 1
        color: root.down ? Cutlab.Style.buttonPressed : Cutlab.Style.raised
        // 1.33.13: the sel of the prototype Ajustes, radius 8 (AI-generated, Claude)
        radius: 8
    }
    contentItem: Text {
        clip: root.clip
        color: "#f1f1f6"
        elide: root.clip ? Text.ElideNone : Text.ElideRight
        font.family: Cutlab.Style.font
        font.pixelSize: 11.5
        font.weight: Font.DemiBold
        leftPadding: 12
        text: root.displayText
        verticalAlignment: Text.AlignVCenter
    }
    readonly property real itemHeight: Math.max(38, root.contentItem.height + 16)

    delegate: ItemDelegate {
        id: itemDlgt

        required property int index

        highlighted: root.highlightedIndex === this.index
        implicitHeight: root.itemHeight
        width: ListView.view ? ListView.view.width : root.popup.width

        readonly property bool selected: root.currentIndex === itemDlgt.index

        background: Rectangle {
            color: itemDlgt.down ? Cutlab.Style.buttonPressed : (itemDlgt.highlighted ? Cutlab.Style.raised : "transparent")
            radius: Cutlab.Style.radiusControl - 2
        }
        // The chosen entry is ticked and in the accent color
        contentItem: Item {
            implicitHeight: itemText.implicitHeight

            Text {
                id: itemText

                anchors.left: parent.left
                anchors.right: tick.left
                anchors.verticalCenter: parent.verticalCenter
                color: itemDlgt.selected ? "#ffffff" : "#e5e5ea"
                elide: Text.ElideRight
                font.pixelSize: Math.max(12, root.font.pixelSize)
                font.weight: itemDlgt.selected ? Font.Medium : Font.Normal
                text: root.textAt(itemDlgt.index)
                leftPadding: 10
                rightPadding: 8
            }
            Image {
                id: tick

                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: "Cutlab/icons/check_lit.svg"
                sourceSize.width: 32
                sourceSize.height: 32
                visible: itemDlgt.selected
            }
        }

        onClicked: {
            root.currentIndex = itemDlgt.index;
            root.activated(itemDlgt.index);
            root.popup.close();
        }
    }
    popup: Popup {
        id: popupItem

        modal: true
        dim: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        focus: true

        // Qt places the popup through the real transform of the combo box
        // and keeps it inside the window: under the box, above it when it
        // does not fit, and pushed in from the edges, never off screen
        margins: 8
        width: root.Window.window ? Math.min(root.width, root.Window.window.width - 16) : root.width
        height: Math.min(
            root.itemHeight * Math.min(root.popupMaxItem, Math.max(root.count, 1)) + 16 + (root.footerItems.length > 0 ? root.itemHeight * root.footerItems.length : 0),
            root.Window.window ? root.Window.window.height * 0.75 : 450
        )
        padding: 0

        x: (root.width - width) / 2
        y: root.height + 2

        onOpened: Qt.callLater(() => popupListView.positionViewAtIndex(Math.max(0, root.currentIndex), ListView.Contain))

        Overlay.modal: MouseArea {
            anchors.fill: parent
            preventStealing: true
            onPressed: popupItem.close()
        }

        background: Rectangle {
            color: Cutlab.Style.panel
            border.color: Cutlab.Style.buttonBorder
            border.width: 1
            radius: Cutlab.Style.radiusControl

            MouseArea {
                anchors.fill: parent
                preventStealing: true
                onPressed: (mouse) => mouse.accepted = true
            }
        }
        contentItem: Item {
            id: content

            anchors.fill: parent
            anchors.margins: 4

            ListView {
                id: popupListView
                anchors.fill: parent
                clip: true
                // Not bound to highlightedIndex: touching an item while
                // flicking would make the list jump to it.
                highlightFollowsCurrentItem: false
                model: root.popup.visible ? root.delegateModel : null
                interactive: true
                boundsBehavior: Flickable.StopAtBounds
                pixelAligned: true
                pressDelay: 60
                flickDeceleration: 2500
                maximumFlickVelocity: 6000

                ScrollBar.vertical: ScrollBar {
                    id: popupScrollBar
                    policy: popupListView.contentHeight > popupListView.height ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
                    width: 8
                    contentItem: Rectangle {
                        color: popupScrollBar.pressed ? "#e6e7ee" : "#5a5f75"
                        radius: 4
                    }
                }

                footer: Item {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: childrenRect.height

                    Repeater {
                        model: root.footerItems

                        Rectangle {
                            y: index * height
                            anchors.left: parent.left
                            anchors.right: parent.right
                            color: "transparent"
                            height: root.itemHeight

                            Item {
                                anchors.fill: parent
                                anchors.margins: 6

                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.top: parent.top
                                    color: Theme.deckTextColor
                                    elide: Text.ElideRight
                                    font: root.font
                                    text: modelData.text
                                    verticalAlignment: Text.AlignVCenter
                                    leftPadding: 8
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    color: Theme.deckTextColor
                                    font.pixelSize: 16
                                    text: modelData?.suffix || ''
                                    rightPadding: 8
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                preventStealing: true

                                onPressed: {
                                    root.activateFooter(index);
                                    root.popup.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
