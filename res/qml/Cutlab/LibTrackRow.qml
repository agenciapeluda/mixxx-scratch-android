import Mixxx 1.0 as Mixxx
import QtQuick

// A track of the library, as in the design: cover, title and artist, BPM,
// key, length and how it goes with the playing deck. The row under the
// browse knob is big and bright. Upright, BPM and key stack on the right.
Rectangle {
    id: root

    property int row: -1
    property var trackModel: null
    property bool selected: false
    property bool compact: false
    property real u: 1
    // The deck it is compared with
    property string versusGroup: "[Channel1]"
    property real versusBpm: 0
    property string versusKey: ""
    property string loadedUrlA: ""
    property string loadedUrlB: ""
    // 1.30: what the row shows comes from the table in memory (rowInfo);
    // only the folder browser, which has no table, loads the track
    readonly property var info: {
        const revision = trackModel && trackModel.revision !== undefined ? trackModel.revision : 0;
        return trackModel && row >= 0 && trackModel.rowInfo ? trackModel.rowInfo(row) : null;
    }
    readonly property bool hasInfo: !!info && info.url !== undefined
    readonly property var track: !hasInfo && trackModel && row >= 0 ? trackModel.getTrack(row) : null
    readonly property string url: hasInfo ? info.url.toString() : (track ? track.trackLocationUrl.toString() : "")
    readonly property string title: hasInfo ? info.title : (track ? track.title : "")
    readonly property string artist: hasInfo ? info.artist : (track ? track.artist : "")
    readonly property real bpm: hasInfo ? info.bpm : (track ? track.bpm : 0)
    readonly property real duration: hasInfo ? info.duration : (track ? track.duration : 0)
    readonly property url coverArtUrl: hasInfo ? info.coverArtUrl : (track ? track.coverArtUrl : "")
    readonly property string camelot: Mixxx.Cutlab.camelot(hasInfo ? info.keyText : (track ? track.keyText : ""))
    readonly property var match: Style.matchWith(root.bpm, camelot, versusBpm, versusKey)

    // Already split in stems: a mark next to the artist
    property bool stemmed: false
    function refreshStems() {
        root.stemmed = root.url !== "" && Mixxx.Stems.hasStems(root.url);
    }
    onUrlChanged: root.refreshStems()
    Component.onCompleted: root.refreshStems()
    Connections {
        target: Mixxx.Stems
        function onTrackFinished(location, name, error) {
            root.refreshStems();
        }
        function onJobsChanged() {
            root.refreshStems();
        }
    }

    // A tap on the row only picks it; the cover loads it: a tap on the free
    // deck, dragged to the side of A or B on that deck
    signal clicked
    signal loadRequested(string group)
    signal coverTapped
    signal coverDropped(string group)
    signal menuRequested

    function fs(px) {
        return Math.max(9, Math.round(px * root.u));
    }

    height: Math.round((selected ? 68 : 56) * u)
    radius: Math.round(10 * u)
    // The deck this track is loaded on ("" if none): the row takes its color
    readonly property string onDeck: url === "" ? "" : (url === loadedUrlA ? "[Channel1]" : (url === loadedUrlB ? "[Channel2]" : ""))

    color: selected ? Style.track : (mouse.pressed ? Style.raised
        : (onDeck !== "" ? Qt.rgba(Style.deckColor(onDeck).r, Style.deckColor(onDeck).g, Style.deckColor(onDeck).b, 0.16) : "transparent"))
    border.width: 2
    border.color: selected ? Style.neutral : (onDeck !== "" ? Style.deckColor(onDeck) : "transparent")

    // The letter of the deck over the cover, big, while it is loaded
    Rectangle {
        z: 3
        visible: root.onDeck !== ""
        x: cover.x + cover.width - width / 2 - 2
        y: cover.y - 4
        width: deckTag.implicitWidth + Math.round(10 * root.u)
        height: deckTag.implicitHeight + 2
        radius: 5
        color: root.onDeck !== "" ? Style.deckColor(root.onDeck) : "transparent"

        Text {
            id: deckTag

            anchors.centerIn: parent
            color: Style.background
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.fs(12)
            text: root.onDeck !== "" ? Style.deckLetter(root.onDeck) : ""
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: 90
        }
    }

    Rectangle {
        id: cover

        x: Math.round(8 * root.u)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(44 * root.u)
        height: width
        radius: Math.round(8 * root.u)
        color: Style.buttonPressed
        clip: true
        z: 2
        // Follows the finger while it is dragged sideways
        transform: Translate {
            x: coverDrag.active ? coverDrag.translation.x : 0
        }
        // Where a drop would load it
        readonly property string dropGroup: !coverDrag.active ? ""
            : (coverDrag.translation.x <= -root.dropDistance ? "[Channel1]" : (coverDrag.translation.x >= root.dropDistance ? "[Channel2]" : ""))
        border.width: dropGroup !== "" ? 2 : 0
        border.color: dropGroup !== "" ? Style.deckColor(dropGroup) : "transparent"

        Image {
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 96
            sourceSize.height: 96
            source: root.coverArtUrl
            visible: status === Image.Ready
        }
        // The deck letter while it is dragged far enough
        Rectangle {
            anchors.fill: parent
            visible: cover.dropGroup !== ""
            color: Qt.rgba(0, 0, 0, 0.55)

            Text {
                anchors.centerIn: parent
                color: Style.deckColor(cover.dropGroup)
                font.family: Style.font
                font.pixelSize: root.fs(20)
                font.weight: Style.weightBold
                text: cover.dropGroup !== "" ? Style.deckLetter(cover.dropGroup) : ""
            }
        }
        TapHandler {
            margin: Math.round(6 * root.u)
            onTapped: root.coverTapped()
            onLongPressed: root.menuRequested()
        }
        DragHandler {
            id: coverDrag

            target: null
            yAxis.enabled: false
            margin: Math.round(6 * root.u)
            onActiveChanged: {
                if (active) {
                    cover.lastDrop = "";
                } else if (cover.lastDrop !== "") {
                    root.coverDropped(cover.lastDrop);
                    cover.lastDrop = "";
                }
            }
        }
        // Kept until the finger leaves (dropGroup clears with it)
        property string lastDrop: ""
        onDropGroupChanged: if (coverDrag.active) cover.lastDrop = dropGroup
    }
    readonly property real dropDistance: Math.round(48 * root.u)

    // Wide: the columns of the table
    Row {
        id: columns

        anchors.right: parent.right
        anchors.rightMargin: Math.round(8 * root.u)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(12 * root.u)
        visible: !root.compact

        Text {
            width: Math.round(64 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            color: Style.text
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.fs(15)
            text: root.bpm > 0 ? root.bpm.toFixed(1) : "…"
            opacity: root.bpm > 0 ? 1 : 0.4
        }
        Item {
            width: Math.round(46 * root.u)
            height: keyChip.height
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: keyChip

                visible: root.camelot !== ""
                width: keyText.implicitWidth + Math.round(10 * root.u)
                height: keyText.implicitHeight + 4
                radius: 4
                color: root.match.clash ? Style.textSecondary : Style.keyChip

                Text {
                    id: keyText

                    anchors.centerIn: parent
                    color: Style.background
                    font.family: Style.mono
                    font.weight: Style.weightBold
                    font.pixelSize: root.fs(12)
                    text: root.camelot
                }
            }
        }
        Text {
            width: Math.round(56 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            color: Style.textSecondary
            font.family: Style.mono
            font.weight: Style.weightMedium
            font.pixelSize: root.fs(13)
            text: root.duration > 0 ? Style.formatTime(root.duration) : ""
        }
        Text {
            width: Math.round(150 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            color: root.url !== "" && (root.url === root.loadedUrlA || root.url === root.loadedUrlB) ? Style.textSecondary
                : (root.match.clash ? Style.danger : (root.match.text !== "" ? Style.ok : Style.textSecondary))
            font.family: Style.font
            font.weight: Style.weightStrong
            font.pixelSize: root.fs(12)
            text: root.url !== "" && root.url === root.loadedUrlA ? qsTr("en deck A")
                : root.url !== "" && root.url === root.loadedUrlB ? qsTr("en deck B")
                : root.match.text
        }
    }
    // Upright: BPM over the key
    Column {
        id: stacked

        anchors.right: parent.right
        anchors.rightMargin: Math.round(10 * root.u)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        visible: root.compact

        Text {
            anchors.right: parent.right
            color: Style.text
            font.family: Style.mono
            font.weight: Style.weightBold
            font.pixelSize: root.fs(14)
            text: root.bpm > 0 ? root.bpm.toFixed(1) : "…"
        }
        Rectangle {
            anchors.right: parent.right
            visible: root.camelot !== ""
            width: smallKey.implicitWidth + 8
            height: smallKey.implicitHeight + 2
            radius: 3
            color: root.match.clash ? Style.textSecondary : Style.keyChip

            Text {
                id: smallKey

                anchors.centerIn: parent
                color: Style.background
                font.family: Style.mono
                font.weight: Style.weightBold
                font.pixelSize: root.fs(10)
                text: root.camelot
            }
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: Math.round(12 * root.u)
        anchors.right: root.compact ? stacked.left : columns.left
        anchors.rightMargin: Math.round(12 * root.u)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            color: Style.text
            font.family: Style.font
            font.weight: Style.weightStrong
            font.pixelSize: root.fs(root.selected ? 18 : 15)
            text: root.title
        }
        Row {
            width: parent.width
            spacing: Math.round(6 * root.u)

            Rectangle {
                id: stemsTag

                anchors.verticalCenter: parent.verticalCenter
                visible: root.stemmed
                width: visible ? stemsLabel.implicitWidth + Math.round(10 * root.u) : 0
                height: stemsLabel.implicitHeight + 2
                radius: 4
                color: Style.stemVocals

                Text {
                    id: stemsLabel

                    anchors.centerIn: parent
                    color: Style.background
                    font.family: Style.mono
                    font.weight: Style.weightBold
                    font.pixelSize: root.fs(root.compact ? 9 : 10)
                    text: qsTr("STEMS")
                }
            }
            Text {
                width: parent.width - (stemsTag.visible ? stemsTag.width + parent.spacing : 0)
                elide: Text.ElideRight
                color: Style.textSecondary
                font.family: Style.font
                font.pixelSize: root.fs(root.compact ? 12 : 13)
                text: root.artist
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        onClicked: root.clicked()
        onPressAndHold: root.menuRequested()
    }
}
