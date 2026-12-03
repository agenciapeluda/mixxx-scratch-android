import QtQuick 2.12
import QtQuick.Layouts 1.12
import QtQuick.Controls 2.12
import Mixxx 1.0 as Mixxx
import "." as Setting
import ".." as Skin
import "../Theme"

Category {
    id: root

    label: qsTr("About")
    selectedIndex: 0

    Flickable {

        // As wide as the screen: the content wraps instead of

        // running off the right edge on a narrow phone

        contentWidth: width

        flickableDirection: Flickable.VerticalFlick
        anchors.fill: parent
        contentHeight: aboutColumn.implicitHeight + 30
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: aboutColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            // [AI-generated text, Claude (Anthropic)] 1.33.20: order of the prototype (Cutlab, Créditos), Soporte below
            // App identity
            Rectangle {
                Layout.fillWidth: true
                radius: 0
                color: "transparent"
                border.color: "transparent"
                border.width: 1
                implicitHeight: identityCol.implicitHeight + 32

                ColumnLayout {
                    id: identityCol
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 12

                        Image {
                            source: Qt.resolvedUrl("../images/cutlab_logo.svg")
                            sourceSize.width: 40
                            sourceSize.height: 40
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                        }
                        ColumnLayout {
                            spacing: 2
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: "Cutlab"
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                                color: "#f1f1f6"
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: qsTr("made by xhellvirax")
                                font.pixelSize: 11
                                color: "#c9cce0"
                            }
                            Text {
                                elide: Text.ElideRight
                                Layout.minimumWidth: 0
                                text: `v${Mixxx.MobileApp.packageVersion} · Mixxx ${Mixxx.Application.version}`
                                font.pixelSize: 11
                                color: "#7c7f98"
                            }
                        }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        text: qsTr("Open source DJ software for Android: DVS, DJ controllers and a touch interface.")
                        font.pixelSize: 11
                        color: "#c9cce0"
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Credits and license
            Rectangle {
                Layout.fillWidth: true
                radius: 0
                color: "transparent"
                border.color: "transparent"
                border.width: 1
                implicitHeight: creditsCol.implicitHeight + 32

                ColumnLayout {
                    id: creditsCol
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        text: qsTr("Créditos")
                        font.pixelSize: 9
                        font.weight: Font.ExtraBold
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        text: qsTr("Cutlab is made by xhellvirax. It is a project based on Mixxx (mixxx.org) and its community. Free software under the GNU GPL v2 or later. Stem separation: Spleeter (Deezer) and HTDemucs (Meta), MIT license. Fonts: Inter Tight and JetBrains Mono, SIL Open Font License 1.1.")
                        font.pixelSize: 11
                        color: "#7c7f98"
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        elide: Text.ElideRight
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        text: "<a href=\"https://github.com/agenciapeluda/mixxx-scratch-android\">github.com/agenciapeluda/mixxx-scratch-android</a>"
                        textFormat: Text.RichText
                        font.pixelSize: 11
                        color: "#7c7f98"
                        linkColor: "#8f84f5"
                        onLinkActivated: link => Qt.openUrlExternally(link)
                    }
                }
            }

            // [AI-generated text, Claude (Anthropic) — start]
            // Cutlab 1.33.11: Soporte. Diagnóstico and Compartir log left the
            // logo menu of the grid, so they live here
            Rectangle {
                id: support

                property bool diagnosticsOn: Mixxx.Application.configValue("[Cutlab]", "diagnostics", "0") === "1"
                property bool shareFailed: false

                Layout.fillWidth: true
                color: "transparent"
                border.color: "transparent"
                border.width: 1
                implicitHeight: supportCol.implicitHeight + 28

                ColumnLayout {
                    id: supportCol

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    Text {
                        text: qsTr("Soporte")
                        font.pixelSize: 9
                        font.weight: Font.ExtraBold
                        font.letterSpacing: 0.8
                        font.capitalization: Font.AllUppercase
                        color: "#7c7f98"
                        Layout.fillWidth: true
                        Rectangle { anchors.top: parent.bottom; anchors.topMargin: 4; width: parent.width; height: 1; color: "#1d1f30" }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.WordWrap
                            color: "#c9cbe0"
                            font.pixelSize: 12
                            text: qsTr("Diagnóstico: cuadros por segundo, audio y DVS sobre la pantalla principal.")
                        }
                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            activeColor: "#8f84f5"
                            backgroundColor: support.diagnosticsOn ? "#2a2650" : "#17162a"
                            normalColor: support.diagnosticsOn ? "#ffffff" : "#ada9ff"
                            font.weight: Font.DemiBold
                            text: support.diagnosticsOn ? qsTr("DIAGNÓSTICO: SÍ") : qsTr("DIAGNÓSTICO: NO")
                            onClicked: {
                                support.diagnosticsOn = !support.diagnosticsOn;
                                Mixxx.Application.setConfigValue("[Cutlab]", "diagnostics", support.diagnosticsOn ? "1" : "0");
                            }
                        }
                    }
                    FormRow {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.WordWrap
                            color: support.shareFailed ? "#e0485c" : "#c9cbe0"
                            font.pixelSize: 12
                            text: support.shareFailed ? qsTr("No hay log para compartir.") : qsTr("Compartir log: para reportar fallas.")
                        }
                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            font.weight: Font.DemiBold
                            text: qsTr("COMPARTIR LOG")
                            onClicked: support.shareFailed = !Mixxx.Cutlab.shareLog()
                        }
                    }
                }
            }
            // [AI-generated text, Claude (Anthropic) — end]

            // ================= UPDATES =================
            // Hidden while the app is tested: no update checks yet
            Rectangle {
                visible: false
                Layout.fillWidth: true
                radius: 0
                color: "transparent"
                border.color: "transparent"
                border.width: 1
                implicitHeight: updatesCol.implicitHeight + 24

                ColumnLayout {
                    id: updatesCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    FormRow {
                        spacing: 8
                        Text {
                            elide: Text.ElideRight
                            Layout.minimumWidth: 0
                            text: qsTr("UPDATES")
                            font.weight: Font.DemiBold
                            font.pixelSize: 11
                            color: "#8f84f5"
                            font.letterSpacing: 0.5
                        }
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 10

                        Skin.AppUpdateStatusText {
                            Layout.fillWidth: true
                            font.pixelSize: 11
                        }

                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            visible: [Mixxx.AppUpdate.Idle, Mixxx.AppUpdate.UpToDate].includes(Mixxx.AppUpdate.state) || (Mixxx.AppUpdate.state === Mixxx.AppUpdate.Failed && Mixxx.AppUpdate.latestVersion === "")
                            text: qsTr("CHECK NOW")
                            onClicked: Mixxx.AppUpdate.check()
                        }
                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            visible: Mixxx.AppUpdate.state === Mixxx.AppUpdate.Available || (Mixxx.AppUpdate.state === Mixxx.AppUpdate.Failed && Mixxx.AppUpdate.latestVersion !== "")
                            activeColor: "#8f84f5"
                            backgroundColor: "#17162a"
                            normalColor: "#ada9ff"
                            font.weight: Font.DemiBold
                            text: qsTr("DOWNLOAD")
                            onClicked: Mixxx.AppUpdate.download()
                        }
                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            visible: Mixxx.AppUpdate.state === Mixxx.AppUpdate.Downloading
                            text: qsTr("Cancel")
                            onClicked: Mixxx.AppUpdate.cancelDownload()
                        }
                        Skin.Button {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: 150
                            visible: Mixxx.AppUpdate.state === Mixxx.AppUpdate.Downloaded
                            activeColor: "#8f84f5"
                            backgroundColor: "#17162a"
                            normalColor: "#ada9ff"
                            font.weight: Font.DemiBold
                            text: qsTr("INSTALL")
                            onClicked: updateInstallPopup.open()
                        }
                    }

                    // Download progress
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        visible: Mixxx.AppUpdate.state === Mixxx.AppUpdate.Downloading
                        radius: 3
                        color: "#0b0a16"
                        border.color: "#1d1f30"
                        border.width: 1

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * Mixxx.AppUpdate.progress
                            radius: 3
                            color: "#8f84f5"
                        }
                    }

                    // What's new
                    Text {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: true
                        visible: Mixxx.AppUpdate.releaseNotes !== "" && [Mixxx.AppUpdate.Available, Mixxx.AppUpdate.Downloading, Mixxx.AppUpdate.Verifying, Mixxx.AppUpdate.Downloaded].includes(Mixxx.AppUpdate.state)
                        text: Mixxx.AppUpdate.releaseNotes
                        textFormat: Text.MarkdownText
                        font.pixelSize: 11
                        color: "#c9cce0"
                        linkColor: "#ada9ff"
                        wrapMode: Text.WordWrap
                        onLinkActivated: link => Qt.openUrlExternally(link)
                    }

                    FormRow {
                        Layout.fillWidth: true
                        spacing: 10

                        Switch {
                            id: autoCheckSwitch

                            checked: Mixxx.AppUpdate.autoCheck
                            onToggled: Mixxx.AppUpdate.autoCheck = checked

                            // The Basic style is grey on and off
                            indicator: Rectangle {
                                x: autoCheckSwitch.leftPadding
                                y: (autoCheckSwitch.height - height) / 2
                                implicitWidth: 48
                                implicitHeight: 26
                                radius: 0
                                color: autoCheckSwitch.checked ? "#17162a" : "#0e0d1a"
                                border.color: autoCheckSwitch.checked ? "#8f84f5" : "#5a5f75"
                                border.width: 1

                                Rectangle {
                                    x: autoCheckSwitch.checked ? parent.width - width - 3 : 3
                                    y: 3
                                    width: 20
                                    height: 20
                                    radius: 0
                                    color: autoCheckSwitch.checked ? "#8f84f5" : "#7d8199"
                                }
                            }
                        }
                        Text {
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            text: qsTr("Look for updates when the app starts (once a day at most). Nothing is downloaded without asking.")
                            font.pixelSize: 10
                            color: "#7c7f98"
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                Skin.AppUpdateInstallPopup {
                    id: updateInstallPopup
                }
            }
        }
    }
}
