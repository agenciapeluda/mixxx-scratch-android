pragma Singleton
import Mixxx 1.0 as Mixxx
import QtQuick

// Colors of the Cutlab layout: neutral grays, the Cutlab indigo as accent,
// green for what is playing and a red playhead.
QtObject {
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.12: the tokens of the prototype, to the letter (Lui):
    // Roboto, button #171828 / border #262842, panel #0e0f1a, ground
    // #06060a, text #e8e9f2, dim #6e7088, deck colors #7f71f6 / #3fc3d8
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property string font: "Roboto"
    // Cutlab 1.33.6: one family for everything, numbers included (the
    // monospaced one is gone)
    readonly property string mono: font

    readonly property color black: "#000000"
    // 1.33.19: tokens aligned with the prototype (AI-generated, Claude)
    readonly property color topBar: "#0e0f1a"
    readonly property color background: "#06060a"
    readonly property color panel: "#0e0f1a"
    readonly property color panelDark: "#0a0b13"
    readonly property color raised: "#171828"
    readonly property color divider: "#1d1f30"
    readonly property color button: "#171828"
    readonly property color buttonPressed: "#1f2036"  // 1.33.20: the prototype press, brightness(1.35) of the button (AI-generated, Claude)
    readonly property color buttonBorder: "#262842"
    readonly property color track: "#1d1f33"
    readonly property color tick: "#3b3e5a"

    readonly property color text: "#e8e9f2"
    readonly property color textSecondary: "#8b8fa8"
    readonly property color textDim: "#6e7088"

    // The Cutlab indigo marks the brand and everything that is on
    readonly property color accent: "#8f84f5"
    // The accent for text and icons on dark grounds, easier to read
    readonly property color accentText: "#8f84f5"
    readonly property color accentDark: "#338f84f5"
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.31: what belongs to no deck (menus, settings, the pick of
    // the library, buttons that are on) is a neutral white / light grey,
    // like Serato and djay. The indigo stays for the logo and the main
    // buttons of the app; what belongs to a deck uses deckColor(group).
    // Cutlab 1.33.1: what is on in the menus (as in the Figma designs)
    readonly property color activeFill: "#338f84f5"
    readonly property color activeBorder: "#8f84f5"
    readonly property color neutral: "#e8e9f2"
    // Text on a neutral ground
    readonly property color textOnNeutral: "#14152a"
    // A neutral ground that is on, behind white text
    readonly property color neutralDark: "#3a3c4e"
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property color play: "#2bd67b"
    readonly property color ok: "#3cc36a"
    readonly property color cue: "#f0a030"
    readonly property color playhead: "#f4f4f8"
    readonly property color loop: "#3cc36a"
    readonly property color danger: "#e0485c"
    // Cutlab 1.33.5: the rest of the colors that were typed by hand
    readonly property color white: "#ffffff"
    readonly property color warning: "#ffb547"
    // Dark grounds of a state: ok, warning, danger
    readonly property color okFill: "#171828"  // 1.33.6: neutral, not dark green; the state is told by the green text
    readonly property color warningFill: "#2e2616"
    readonly property color dangerFill: "#2e1c1c"

    // Cutlab 1.33.3: one grid for every block of pads (from the Figma
    // design): a bar on top and two rows of four pads under it, the same
    // gap everywhere
    readonly property real padGap: 6

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.5: one scale for everything that is not a pad. A radius
    // is one of three, a space one of four, a text one of five: components
    // take them from here, never a number of their own.
    // Radii: a control (button, chip, field), a panel (card, bar, popup)
    // and a sheet (full screen menus, big surfaces)
    readonly property real radiusControl: 9
    readonly property real radiusPanel: 14
    readonly property real radiusSheet: 18
    // Spaces (dp)
    readonly property real spaceXs: 4
    readonly property real spaceSm: 8
    readonly property real spaceMd: 12
    readonly property real spaceLg: 16
    // Texts (px): label (caps, hints), small, body, title, display
    readonly property real textLabel: 11
    readonly property real textSmall: 12
    readonly property real textBody: 14
    readonly property real textTitle: 18
    readonly property real textDisplay: 28
    // Weights: four steps, nothing else
    readonly property int weightRegular: Font.Normal
    readonly property int weightMedium: Font.Medium
    readonly property int weightStrong: Font.DemiBold
    readonly property int weightBold: Font.Bold
    // Borders: hairline for cards, strong for what is on
    readonly property real borderHair: 1
    readonly property real borderStrong: 2
    // Least size of what a finger plays
    readonly property real touchMin: 44
    // [AI-generated text, Claude (Anthropic) — end]
    function padBar(blockHeight) {
        return Math.max(30, Math.min(38, blockHeight * 0.16));
    }

    // Each deck keeps its color everywhere: waveform, dial, pads, load
    readonly property color deck1: "#7f71f6"
    readonly property color deck2: "#3fc3d8"
    function deckColor(group) {
        return group === "[Channel2]" || group === "[Channel4]" ? deck2 : deck1;
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // The color of any group of a deck (its EQ, its Quick Effect...), or
    // the neutral one for groups of no deck ([Master], samplers)
    function groupColor(group) {
        const text = group || "";
        if (text.indexOf("[Channel2]") >= 0 || text.indexOf("[Channel4]") >= 0) {
            return deck2;
        }
        if (text.indexOf("[Channel1]") >= 0 || text.indexOf("[Channel3]") >= 0) {
            return deck1;
        }
        return neutral;
    }
    // [AI-generated text, Claude (Anthropic) — end]
    // The waveform of each deck: dark body, light peaks
    readonly property color deck1Dark: "#5a52d6"
    readonly property color deck1Light: "#b3aeff"
    readonly property color deck2Dark: "#00879a"
    readonly property color deck2Light: "#7fe6f2"
    function deckDark(group) {
        return group === "[Channel2]" || group === "[Channel4]" ? deck2Dark : deck1Dark;
    }
    function deckLight(group) {
        return group === "[Channel2]" || group === "[Channel4]" ? deck2Light : deck1Light;
    }
    // The cover placeholder of each deck
    function deckShade(group) {
        return group === "[Channel2]" || group === "[Channel4]" ? "#0b3640" : "#2a2650";
    }
    // Keys are amber chips; a key that clashes with the other deck goes gray
    readonly property color keyChip: "#e7a23c"
    function deckLetter(group) {
        return group === "[Channel2]" ? "B" : group === "[Channel3]" ? "C" : group === "[Channel4]" ? "D" : "A";
    }

    // Stems: voice, beat and music (bass and instruments)
    // Cutlab 1.33.5: one family of muted hues for everything that is a color
    // by itself (cue swatches, stems, waveform): same weight, none shouts
    readonly property color huePink: "#ec7fb3"
    readonly property color hueYellow: "#f2d36b"
    readonly property color hueBlue: "#6f9bff"
    readonly property color stemBassDrums: "#5a7fd6"
    readonly property color stemVocals: "#ec7fb3"
    readonly property color stemDrums: "#f2d36b"
    readonly property color stemMusic: "#6f9bff"

    // Sections of a track on the overview
    readonly property color sectionBreak: "#ffb547"
    readonly property color sectionPause: "#9ca1b8"
    readonly property color sectionDrop: "#ff4d5e"
    readonly property color sectionIntro: "#2bd67b"

    // Hot cues: one color per number, the same on both decks, in the Cutlab
    // palette. A cue keeps its own color when it has one (picked by hand or
    // imported from Serato or Rekordbox); the automatic colors of the old
    // palette are replaced by these.
    readonly property var hotcueColors: ["#ff4d5e", "#ffb547", "#2bd67b", "#00c2d8", "#8b85ff", "#ff6fb5", "#ffe066", "#4d8bff"]
    // The automatic hot cue colors of the original palette
    readonly property var autoCueColors: [0xc50a08, 0x32be44, 0x42d4f4, 0xf8d200, 0x0044ff, 0xaf00cc, 0xfca6d7, 0xf2f2ff]
    // Cutlab 1.33.6: the first four cues are the parts of a song, each with
    // its own soft color (INTRO yellow, VERSO green, DROP red, OUTRO blue);
    // from the fifth on they are all orange. A color
    // picked by hand still wins.
    readonly property color cueIntro: "#e6d36a"
    readonly property color cueVerse: "#7fd08f"
    readonly property color cueDrop: "#e86a6a"
    readonly property color cueOutro: "#7fa2f0"
    readonly property color cueOrange: "#ff8a1f"
    readonly property var cueNames: ["INTRO", "VERSO", "DROP", "OUTRO"]
    function hotcueColor(number) {
        return [cueIntro, cueVerse, cueDrop, cueOutro][number - 1] || cueOrange;
    }
    // Whether the color stored in a cue is only the automatic one
    function isAutoCueColor(value) {
        const rgb = Math.round(value);
        return !(rgb >= 0) || autoCueColors.indexOf(rgb) >= 0;
    }
    // The color to show for hot cue `number` holding `value` (its
    // hotcue_N_color control)
    function cueColor(number, value) {
        if (isAutoCueColor(value)) {
            return hotcueColor(number);
        }
        return "#" + Math.round(value).toString(16).padStart(6, "0");
    }
    function hexToRgb(color) {
        return parseInt(String(color).replace("#", "").slice(-6), 16);
    }

    // The colors of the scrolling waveforms:
    //  - "rgb": bass, mids and highs in their own soft colors (coral, sage
    //    green, cream yellow: lightness grows with the frequency), so kicks,
    //    voices and hats read apart (the default)
    //  - "diablo": the 1.33.5 orange: red, amber and white, stronger
    //  - "violeta": like RGB Cutlab with the highs in a soft violet-blue,
    //    the family of the logo
    //  - "deck": in the color of each deck
    //  - "config" (Clásico): the colors of the type picked in the settings,
    //    well apart from RGB Cutlab
    // The type of waveform always comes from the settings. The scrolling
    // waveforms, the bar of the track on top and the preview in the
    // settings all take their colors from waveColorSet().
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.35: three colors for every shape: "rgb" (Cutlab RGB: red
    // lows, green mids, blue highs, mixed by how much each band weighs, like
    // Serato and djay), "deck" (the scale of the color of each deck) and
    // "gray". The colors of before (Diablo, Violeta, Clásico) are now RGB.
    property string waveColors: {
        const stored = Mixxx.Application.configValue("[Cutlab]", "wave_colors", "rgb");
        return stored === "cutlab" || stored === "deck" ? "deck" : (stored === "gray" ? "gray" : "rgb");
    }
    readonly property int waveColorIndex: ["rgb", "deck", "gray"].indexOf(waveColors)
    function setWaveColors(colors) {
        waveColors = colors;
        Mixxx.Application.setConfigValue("[Cutlab]", "wave_colors", colors);
    }
    // The shape of the waves: "default" (a thin line per instant), "suave"
    // (the bands filled one over the other), "contorno" (a filled shape with
    // a light edge) or "barras" (thin bars)
    property string waveStyle: {
        const stored = Mixxx.Application.configValue("[Cutlab]", "wave_style", "default");
        return ["default", "suave", "contorno", "barras"].indexOf(stored) >= 0 ? stored : "default";
    }
    readonly property int waveStyleIndex: ["default", "suave", "contorno", "barras"].indexOf(waveStyle)
    function setWaveStyle(style) {
        waveStyle = style;
        Mixxx.Application.setConfigValue("[Cutlab]", "wave_style", style);
    }
    // The lanes of a track with stems, like djay Neural Mix: 1 all together,
    // 2 voice / the rest, 3 voice / instruments / drums, 4 one per stem
    property int stemLanes: Math.max(1, Math.min(4, parseInt(Mixxx.Application.configValue("[Cutlab]", "stem_lanes", "3")) || 3))
    function setStemLanes(lanes) {
        stemLanes = lanes;
        Mixxx.Application.setConfigValue("[Cutlab]", "stem_lanes", String(lanes));
    }
    readonly property var stemLaneNames: ({1: [], 2: ["VOZ", "RESTO"], 3: ["VOZ", "INST", "BAT"], 4: ["VOZ", "INST", "BAJO", "BAT"]})
    readonly property var stemLaneColors: ({"VOZ": "#45b5e8", "INST": "#3aa6c8", "RESTO": "#3aa6c8", "BAJO": "#e0701c", "BAT": "#c58ae0"})
    // [AI-generated text, Claude (Anthropic) — end]
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.23: the whole-track waveform on top of each deck, full
    // (mirrored, the default) or half (from the foot up), as in djay.
    // [AI-generated text, Claude (Anthropic) — end]
    property bool overviewFull: Mixxx.Application.configValue("[Cutlab]", "overview_shape", "full") !== "half"
    function setOverviewFull(full) {
        overviewFull = full;
        Mixxx.Application.setConfigValue("[Cutlab]", "overview_shape", full ? "full" : "half");
    }
    readonly property color waveLow: "#d9645f"
    readonly property color waveMid: "#78c48a"
    readonly property color waveHigh: "#f0dc92"
    // Cutlab Violeta: coral and sage green with the highs in violet-blue
    readonly property color violetaHigh: "#b3bbff"
    // Cutlab Diablo: the previous orange set
    readonly property color diabloLow: "#e5533d"
    readonly property color diabloMid: "#f0a24a"
    readonly property color diabloHigh: "#f4f1ea"

    // The colors of the waveform of `group` for the colors `mode` and the
    // waveform `type` (Mixxx.WaveformDisplay.Type): {low, mid, high, simple}
    function waveColorSet(mode, type, group) {
        if (mode === "gray") {
            return {low: "#4a4a52", mid: "#8a8a94", high: "#e8e8ee", simple: "#c8c8d0"};
        }
        if (mode === "rgb") {
            return {low: "#ff3c28", mid: "#46e15a", high: "#3c96ff", simple: "#46e15a"};
        }
        if (mode === "violeta") {
            return {low: waveLow, mid: waveMid, high: violetaHigh, simple: violetaHigh};
        }
        if (mode === "diablo") {
            return {low: diabloLow, mid: diabloMid, high: diabloHigh, simple: diabloHigh};
        }
        if (mode === "deck") {
            return {low: deckDark(group), mid: deckColor(group), high: deckLight(group), simple: deckColor(group)};
        }
        if (mode === "config") {
            if (type === Mixxx.WaveformDisplay.Type.RGB || type === Mixxx.WaveformDisplay.Type.HSV) {
                // Classic deep blue lows, amber mids, white highs
                return {low: "#4a6cf0", mid: "#f0a24a", high: "#f4f1ea", simple: "#f4f1ea"};
            }
            if (type === Mixxx.WaveformDisplay.Type.Simple) {
                return {low: "#d5c2a2", mid: "#d5c2a2", high: "#d5c2a2", simple: "#d5c2a2"};
            }
            // Filtered and Stacked: the classic indigo, brown and sand
            return {low: "#2a21d7", mid: "#97632d", high: "#d5c2a2", simple: "#d5c2a2"};
        }
        return {low: waveLow, mid: waveMid, high: waveHigh, simple: waveHigh};
    }

    // Panels and the library slide in with this curve
    readonly property int motion: 180

    // Key colors of the Camelot wheel, as shown next to the key of a track
    function keyColor(key) {
        const colors = {
            "1": "#55e0c8", "2": "#78e08f", "3": "#a4e05a", "4": "#d4d94e",
            "5": "#f5b74a", "6": "#ff8f52", "7": "#ff6f6f", "8": "#ff6fb0",
            "9": "#e07ae6", "10": "#b48cff", "11": "#7aa4ff", "12": "#54c8f0"
        };
        const match = (key || "").toString().match(/^(\d{1,2})[ABdm]/);
        if (match && colors[match[1]]) {
            return colors[match[1]];
        }
        // Musical notation: spread the 12 notes over the wheel
        const notes = ["C", "G", "D", "A", "E", "B", "F#", "Db", "Ab", "Eb", "Bb", "F"];
        const name = (key || "").toString().replace(/m$/, "");
        const i = notes.indexOf(name);
        return i >= 0 ? colors[String(i + 1)] : textSecondary;
    }

    // How a track goes with a deck: the tempo gap and the key relation,
    // like "−1% · misma tonalidad" or "+12% · choca"
    function keyRelation(a, b) {
        const pa = /^(\d{1,2})([AB])$/.exec(a || "");
        const pb = /^(\d{1,2})([AB])$/.exec(b || "");
        if (!pa || !pb) {
            return "";
        }
        const na = parseInt(pa[1]);
        const nb = parseInt(pb[1]);
        const step = Math.min((na - nb + 12) % 12, (nb - na + 12) % 12);
        if (pa[2] === pb[2]) {
            return step === 0 ? "same" : (step === 1 ? "near" : "clash");
        }
        return step === 0 ? "relative" : "clash";
    }
    function matchWith(bpm, key, deckBpm, deckKey) {
        const parts = [];
        let clash = false;
        if (bpm > 0 && deckBpm > 0) {
            // Half and double time count as the same tempo
            let ratio = bpm / deckBpm;
            if (ratio > 1.6) {
                ratio /= 2;
            } else if (ratio < 0.625) {
                ratio *= 2;
            }
            const percent = Math.round((ratio - 1) * 100);
            parts.push(Math.abs(percent) <= 0 ? qsTr("BPM ok") : (percent > 0 ? "+" : "−") + Math.abs(percent) + "%");
            clash = Math.abs(percent) > 8;
        }
        const relation = keyRelation(key, deckKey);
        if (relation === "same") {
            parts.push(qsTr("misma tonalidad"));
        } else if (relation === "near") {
            parts.push(qsTr("tonalidad vecina"));
        } else if (relation === "relative") {
            parts.push(qsTr("relativa"));
        } else if (relation === "clash") {
            parts.push(qsTr("choca"));
            clash = true;
        }
        return {text: parts.join(" · "), clash: clash};
    }

    // Beats as a DJ says them: 1/4, 1/2, 1, 4…
    function beatsText(beats) {
        if (beats <= 0) {
            return "—";
        }
        return beats >= 1 ? String(Math.round(beats * 100) / 100) : "1/" + Math.round(1 / beats);
    }
    function formatTime(seconds) {
        if (!isFinite(seconds) || seconds < 0) {
            seconds = 0;
        }
        const total = Math.floor(seconds);
        const m = Math.floor(total / 60);
        const s = total % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }
}
