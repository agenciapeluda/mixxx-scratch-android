import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// The preview of the waves in the settings (1.33.35): a made-up stretch of
// track (kicks, a voice, hats) drawn with the shape and colors picked, the
// same way the C++ renderers draw them, so a change shows on the tap.
//  - without stemLanes: deck A and deck B, side by side or one over the other
//  - with stemLanes (1 to 4): deck A with its stems in lanes, like djay
// [AI-generated text, Claude (Anthropic) — end]
Item {
    id: root

    // "rgb", "deck" or "gray"
    property string colors: Style.waveColors
    // "default", "suave", "contorno" or "barras"
    property string waveStyle: Style.waveStyle
    // 0 = the plain waves of A and B; 1 to 4 = the stems of A in lanes
    property int stemLanes: 0
    // Kept for older callers: the shapes always draw on RGB
    property int waveformType: Mixxx.WaveformDisplay.Type.RGB
    // 1.33.13 (prototype): A and B side by side, with their letter
    property bool sideBySide: false

    readonly property var groups: root.stemLanes > 0 ? ["[Channel1]"] : ["[Channel1]", "[Channel2]"]

    Grid {
        anchors.fill: parent
        columns: root.sideBySide && root.stemLanes === 0 ? 2 : 1
        spacing: root.sideBySide ? 12 : 4

        Repeater {
            model: root.groups

            Rectangle {
                id: lane

                required property string modelData
                required property int index

                width: root.sideBySide && root.stemLanes === 0 ? (root.width - 12) / 2 : root.width
                height: root.groups.length > 1 && !root.sideBySide ? (root.height - 4) / 2 : root.height
                radius: 6
                color: "#0b0c16"
                clip: true

                Text {
                    visible: root.stemLanes === 0
                    x: 6
                    y: 3
                    z: 2
                    color: "#ffffff"
                    font.family: Style.font
                    font.pixelSize: 9
                    font.weight: Font.ExtraBold
                    text: Style.deckLetter(lane.modelData)
                }
                Repeater {
                    model: root.stemLanes > 1 ? (Style.stemLaneNames[root.stemLanes] || []) : []

                    Text {
                        required property string modelData
                        required property int index

                        x: 5
                        z: 2
                        y: (index + 0.5) * lane.height / root.stemLanes - height / 2
                        color: root.colors === "rgb" ? (Style.stemLaneColors[modelData] || "#ffffff") : "#e8e8ee"
                        font.family: Style.font
                        font.pixelSize: 8
                        font.weight: Font.ExtraBold
                        text: modelData
                    }
                }

                Canvas {
                    id: canvas

                    readonly property var set: Style.waveColorSet(root.colors, Mixxx.WaveformDisplay.Type.RGB, lane.modelData)
                    readonly property string key: root.colors + root.waveStyle + root.stemLanes

                    anchors.fill: parent
                    anchors.leftMargin: root.stemLanes > 1 ? 34 : 2
                    anchors.margins: 2
                    renderStrategy: Canvas.Immediate

                    onSetChanged: requestPaint()
                    onKeyChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    // The bands of a made-up track at t (0..1)
                    function bands(t, seed) {
                        const beat = (t * 16 + seed * 0.25) % 1;
                        const low = Math.max(0.15, Math.exp(-beat * 6)) * 0.95;
                        const voice = 0.5 + 0.5 * Math.sin(t * 9 + seed * 2);
                        const mid = 0.25 + 0.45 * voice * (0.7 + 0.3 * Math.sin(t * 140 + seed));
                        const hat = (t * 32 + 0.5 + seed * 0.1) % 1;
                        const high = 0.12 + 0.4 * Math.exp(-hat * 9);
                        return [low, mid, high];
                    }
                    // The stems of the same track: voice, instruments, bass, drums
                    function stems(t) {
                        const beat = (t * 16) % 1;
                        const bar = Math.floor(t * 16);
                        const kick = (bar % 2 === 0 ? 1 : 0.25) * Math.exp(-beat * 7);
                        const snare = (bar % 2 === 1 ? 0.85 : 0) * Math.exp(-beat * 10);
                        const hat = 0.25 * Math.exp(-((beat * 2) % 1) * 14);
                        const voiceOn = Math.sin(t * 5) > -0.3;
                        return {
                            voice: voiceOn ? Math.max(0, 0.45 + 0.35 * Math.sin(t * 60)) : 0.02,
                            inst: 0.3 + 0.12 * Math.sin(t * 9),
                            bass: Math.min(1, (0.55 + 0.25 * Math.sin(bar * 1.7)) * Math.min(1, beat * 6) * (1 - 0.35 * beat)),
                            drums: Math.min(1, kick + snare + hat),
                            tone: {
                                voice: 0.5 + 0.4 * Math.sin(t * 40),
                                inst: 0.5 + 0.35 * Math.sin(t * 23),
                                bass: 0.25,
                                drums: Math.min(1, (hat * 1.6 + snare * 0.55) / (kick + snare + hat + 0.05))
                            }
                        };
                    }
                    // The color of an instant, like the RGB renderer of Cutlab
                    function sliceColor(b) {
                        const l = b[0] * b[0] * 1.8, m = b[1] * b[1], h = b[2] * b[2] * 1.6, t = l + m + h || 1;
                        // 1.33.41: the set has strings ("#ff3c28"), not colors; without Qt.color .r was
                        // undefined and the preview came out black in Default, Contorno and Barras
                        const lc = Qt.color(String(canvas.set.low)), mc = Qt.color(String(canvas.set.mid)), hc = Qt.color(String(canvas.set.high));
                        let r = (l * lc.r + m * mc.r + h * hc.r) / t;
                        let g = (l * lc.g + m * mc.g + h * hc.g) / t;
                        let bl = (l * lc.b + m * mc.b + h * hc.b) / t;
                        const amp = Math.min(1, (b[0] + b[1] + b[2]) / 1.6);
                        let k;
                        if (root.colors === "rgb") {
                            k = (0.55 + 0.45 * amp) / Math.max(r, g, bl, 0.0001);
                        } else {
                            k = 0.7 + 0.45 * amp;
                        }
                        return Qt.rgba(Math.min(1, r * k), Math.min(1, g * k), Math.min(1, bl * k), 1);
                    }
                    // The scales of the stems, like the stem renderer of Cutlab
                    readonly property var stemScale: ({
                            voice: [[168, .70, .52], [200, .80, .58], [232, .75, .62]],
                            inst: [[205, .70, .48], [188, .65, .52], [150, .55, .55]],
                            bass: [[8, .72, .46], [22, .80, .52], [38, .85, .58]],
                            drums: [[250, .55, .60], [330, .70, .66], [210, .25, .92]]
                        })
                    function stemColor(stem, tone, level) {
                        tone = Math.max(0, Math.min(1, tone));
                        level = Math.max(0, Math.min(1, level));
                        if (root.colors === "gray") {
                            return Qt.hsla(0, 0, Math.min(0.94, (0.30 + 0.50 * tone) * (0.6 + 0.5 * level)), 1);
                        }
                        if (root.colors === "deck") {
                            const d = Style.deckColor(lane.modelData);
                            const h = ((d.hslHue < 0 ? 0 : d.hslHue) + (18 * (tone - 0.5)) / 360 + 1) % 1;
                            return Qt.hsla(h, Math.min(1, d.hslSaturation * (0.6 + 0.3 * level)), Math.min(0.9, (0.30 + 0.45 * tone) * (0.65 + 0.5 * level)), 1);
                        }
                        const u = tone * 2, i = Math.min(1, Math.floor(u)), f = u - i;
                        const a = canvas.stemScale[stem][i], b = canvas.stemScale[stem][i + 1];
                        const hue = ((a[0] + (b[0] - a[0]) * f) + 360) % 360 / 360;
                        return Qt.hsla(hue, Math.min(1, (a[1] + (b[1] - a[1]) * f) * (0.7 + 0.35 * level)), Math.min(0.92, (a[2] + (b[2] - a[2]) * f) * (0.6 + 0.55 * level)), 1);
                    }
                    readonly property var laneStems: ({
                            1: [["voice", "inst", "bass", "drums"]],
                            2: [["voice"], ["inst", "bass", "drums"]],
                            3: [["voice"], ["inst", "bass"], ["drums"]],
                            4: [["voice"], ["inst"], ["bass"], ["drums"]]
                        })

                    // One lane: heights (0..1) and colors per x, in the shape picked
                    function drawLane(ctx, top, h, w, heightAt, colorAt) {
                        const middle = top + h / 2;
                        const half = h / 2 - 1;
                        const style = root.waveStyle;
                        const smoothed = function(x, r) {
                            let s = 0, n = 0;
                            for (let k = -r; k <= r; ++k) {
                                const v = heightAt(x + k);
                                if (v !== undefined) {
                                    s += v;
                                    ++n;
                                }
                            }
                            return n ? s / n : 0;
                        };
                        if (style === "barras") {
                            for (let x = 0; x < w; x += 2.2) {
                                const a = Math.max(0.5 / half, heightAt(Math.round(x)));
                                ctx.fillStyle = String(colorAt(Math.round(x)));
                                ctx.fillRect(x, middle - a * half, 1.6, a * half * 2);
                            }
                            return;
                        }
                        for (let x = 0; x < w; ++x) {
                            const a = style === "default" ? heightAt(x) : smoothed(x, style === "suave" ? 2 : 1);
                            ctx.fillStyle = String(colorAt(x));
                            ctx.fillRect(x, middle - a * half, 1, a * half * 2);
                            if (style === "contorno" && a * half > 1.2) {
                                ctx.fillStyle = "rgba(240,240,245,0.6)";
                                ctx.fillRect(x, middle - a * half, 1, 1);
                                ctx.fillRect(x, middle + a * half - 1, 1, 1);
                            }
                        }
                    }

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const w = Math.floor(width);
                        const h = height;
                        if (root.stemLanes > 0) {
                            const lanes = canvas.laneStems[root.stemLanes];
                            const lh = (h - (lanes.length - 1)) / lanes.length;
                            const data = [];
                            for (let x = 0; x < w; ++x) {
                                data.push(canvas.stems(x / Math.max(1, w)));
                            }
                            for (let i = 0; i < lanes.length; ++i) {
                                const members = lanes[i];
                                const level = function(x) {
                                    if (x < 0 || x >= w) {
                                        return undefined;
                                    }
                                    // 1.33.39: the loudest leads, the rest add a little (AI-generated, Claude)
                                    let sum = 0, top = 0;
                                    for (let m = 0; m < members.length; ++m) {
                                        const v = data[x][members[m]];
                                        sum += v;
                                        top = Math.max(top, v);
                                    }
                                    return Math.sqrt(Math.min(1, members.length > 1 ? top + 0.25 * (sum - top) : top));
                                };
                                const color = function(x) {
                                    let best = members[0], bv = -1;
                                    for (let m = 0; m < members.length; ++m) {
                                        const v = Math.sqrt(data[x][members[m]]);
                                        if (v > bv) {
                                            bv = v;
                                            best = members[m];
                                        }
                                    }
                                    return canvas.stemColor(best, data[x].tone[best], bv);
                                };
                                canvas.drawLane(ctx, i * (lh + 1), lh, w, level, color);
                            }
                        } else if (root.waveStyle === "suave") {
                            const set = canvas.set;
                            const layers = [[set.low, 0, 1], [set.mid, 1, 0.85], [set.high, 2, 0.6]];
                            for (let i = 0; i < layers.length; ++i) {
                                const band = layers[i][1], scale = layers[i][2];
                                canvas.drawLane(ctx, 0, h, w, function(x) {
                                    return x < 0 || x >= w ? undefined : Math.min(1, canvas.bands(x / Math.max(1, w), lane.index)[band] * scale);
                                }, function() {
                                    return layers[i][0];
                                });
                            }
                        } else {
                            canvas.drawLane(ctx, 0, h, w, function(x) {
                                if (x < 0 || x >= w) {
                                    return undefined;
                                }
                                const b = canvas.bands(x / Math.max(1, w), lane.index);
                                return Math.min(1, (b[0] + b[1] + b[2]) / 1.6);
                            }, function(x) {
                                return canvas.sliceColor(canvas.bands(x / Math.max(1, w), lane.index));
                            });
                        }
                        // The playhead
                        ctx.fillStyle = String(Style.playhead);
                        ctx.fillRect(Math.round(w / 2), 0, 1, h);
                    }
                }
            }
        }
    }
}
