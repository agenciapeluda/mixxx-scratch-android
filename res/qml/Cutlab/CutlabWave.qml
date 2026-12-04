import ".." as Skin
import Mixxx 1.0 as Mixxx
import QtQuick

// The scrolling waveform, in the colors picked in the settings: RGB Cutlab
// (bass, mids and highs in vivid colors, the default), the color of the
// deck, or Clásico (the colors of the type), from Style.waveColorSet. The type is always the one picked in
// the settings.
Skin.WaveformDisplay {
    id: root

    readonly property string colors: Style.waveColors

    readonly property var colorSet: Style.waveColorSet(root.colors, root.activeWaveformType, root.group)

    lowColor: root.colorSet.low
    midColor: root.colorSet.mid
    highColor: root.colorSet.high
    simpleColor: root.colorSet.simple
    axesColor: Qt.rgba(1, 1, 1, 0.06)
    // 1.26: a clearer grid (the beat lights are gone: the beats line up here)
    beatColor: Qt.rgba(1, 1, 1, 0.42)
    playMarkerColor: Style.playhead
    cueColor: Style.cue
    loopColor: Style.ok
    loopRangeColor: Qt.rgba(0.39, 0.36, 1, 0.35)

    onColorsChanged: Qt.callLater(root.rebuild)

    // [AI-generated text, Claude (Anthropic) — start]
    // 1.33.35: the shape and colors of Ajustes > Formas de onda, and the
    // stems in lanes like djay Neural Mix, with their names on the left
    cutlabStyle: Math.max(0, Style.waveStyleIndex)
    cutlabColor: Math.max(0, Style.waveColorIndex)
    stemLanes: Style.stemLanes
    deckColor: Style.deckColor(root.group)
    stemGain: root.trimScale
    property bool showLaneNames: true
    // 1.33.39 (Lui): where the lane names go, past what covers the start of
    // the wave (the dial on the grid) (AI-generated, Claude)
    property real laneNameX: 4
    readonly property bool stemTrack: stemCount.value > 0
    readonly property var laneNames: root.stemTrack ? (Style.stemLaneNames[Style.stemLanes] || []) : []

    Mixxx.ControlProxy {
        id: stemCount

        group: root.group
        key: "stem_count"
    }
    Repeater {
        model: root.showLaneNames ? root.laneNames : []

        Text {
            required property string modelData
            required property int index

            x: root.laneNameX
            y: (index + 0.5) * root.height / root.laneNames.length - height / 2
            z: 5
            color: Style.waveColors === "rgb" ? (Style.stemLaneColors[modelData] || "#ffffff") : "#e8e8ee"
            font.family: Style.font
            font.pixelSize: 8
            font.weight: Font.ExtraBold
            font.letterSpacing: 0.4
            style: Text.Outline
            styleColor: "#0b0b14"
            text: modelData
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // 1.33.6: the wave grows and shrinks with the trim of the deck, like it
    // does in djay: its height (the amplitude) is scaled around the center
    // line, the lane clips what goes over. 1 is the trim at noon.
    readonly property real trimScale: Math.min(2.2, Math.max(0.25, trim.value > 0 ? trim.value : 1))

    // 1.33.43 (Lui): no more scaling the whole display with the trim (it
    // stretched the beatgrid, the cue marks and the labels too): the trim
    // goes to the gain of the signal renderers only (stemGain), so just
    // the wave grows, like Mixxx with its gain (AI-generated, Claude)

    Mixxx.ControlProxy {
        id: trim

        group: root.group
        key: "pregain"
    }
}
