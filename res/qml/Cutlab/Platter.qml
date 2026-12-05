import "../Deck" as DeckComponent
import Mixxx 1.0 as Mixxx
import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.23: the turntable of the prototype (bandejaHTML), layer by
// layer, all sizes from the diameter D:
//  - a soft shadow and a 1 px #2a2b36 edge around it
//  - the progress ring (r - 2, 3 px): #ffffff14 track, the play position in
//    the deck color from the top, clockwise
//  - the platter edge with the strobe dots (#d9dae2 every 6°, turning with
//    the record) and the brushed metal ring inside it (85 %)
//  - the record (88 % of D): grooves #101014 / #1b1b22 every 2.2 px, two
//    faint rings, and the light on it, which stays still (it is the lamp)
//  - the label (33 % of D) with the cover (or the deck colors), a white
//    mark to see it turn and the deck letter, turning with the record
//  - the straight tonearm: the pivot up and outside, the needle on the
//    outer side of the record going in to the label as the track plays
// The record scratches under the finger (TouchSpinny). The − / + of the
// old one are gone: the prototype has none (the REV1 jog nudges).
// [AI-generated text, Claude (Anthropic) — end]
Item {
    id: root

    required property string group
    signal libraryRequested
    property bool mirrored: false
    // The sections of the track (TrackSections), for the drop radar
    property var trackSections: null
    readonly property var deckPlayer: Mixxx.PlayerManager.getPlayer(group)
    readonly property var currentTrack: deckPlayer ? deckPlayer.currentTrack : null
    readonly property bool loaded: trackLoaded.value > 0
    readonly property real diameter: Math.max(60, Math.min(width, height))
    readonly property real r: diameter / 2
    readonly property real vin: diameter * 0.88
    readonly property real lab: diameter * 0.33
    readonly property color deckColor: Style.deckColor(group)

    // The play position, in half degree steps (read 15 times a second)
    property real progress: 0
    function read() {
        const p = root.loaded ? Math.max(0, Math.min(1, Clock.position(root.group))) : 0;
        root.progress = Math.round(p * 720) / 720;
    }
    Connections {
        target: Clock
        enabled: root.visible && root.loaded

        function onTick() {
            root.read();
        }
    }
    onLoadedChanged: root.read()

    Mixxx.ControlProxy {
        id: trackLoaded

        group: root.group
        key: "track_loaded"
    }

    Item {
        id: deck

        width: root.diameter
        height: root.diameter
        anchors.centerIn: parent

        // Shadow and edge
        Rectangle {
            id: shadowDisk

            anchors.centerIn: parent
            width: parent.width + 4
            height: width
            radius: width / 2
            color: "#06060a"
            border.color: "#2a2b36"
            border.width: 1
            layer.enabled: true
            layer.effect: DropShadow {
                verticalOffset: 10
                radius: 24
                samples: 25
                color: "#cc000000"
                transparentBorder: true
            }
        }

        // Progress ring
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: "#14ffffff"
                strokeWidth: 3

                PathAngleArc {
                    centerX: root.r
                    centerY: root.r
                    radiusX: root.r - 2
                    radiusY: root.r - 2
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                strokeColor: root.deckColor
                strokeWidth: root.loaded && root.progress > 0 ? 3 : 0

                PathAngleArc {
                    centerX: root.r
                    centerY: root.r
                    radiusX: root.r - 2
                    radiusY: root.r - 2
                    startAngle: -90
                    sweepAngle: 360 * root.progress
                }
            }
        }

        // Metal ring, record, its rings and the still light
        Canvas {
            id: still

            anchors.fill: parent
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const r = root.r, c = r;
                // Brushed metal ring (inset 7, 5 px wide, 85 %)
                const metal = ctx.createConicalGradient(c, c, -Math.PI / 2 + 20 * Math.PI / 180);
                const stops = ["#9a9ca8", "#e6e7ee", "#7c7e8a", "#c9cad3", "#8a8c98", "#eef0f5", "#9a9ca8"];
                for (let i = 0; i < stops.length; i++) {
                    metal.addColorStop(i / (stops.length - 1), stops[i]);
                }
                ctx.globalAlpha = 0.85;
                ctx.lineWidth = 5;
                ctx.strokeStyle = metal;
                ctx.beginPath();
                ctx.arc(c, c, r - 7 - 2.5, 0, 2 * Math.PI);
                ctx.stroke();
                ctx.globalAlpha = 1;
                // The record and its grooves
                const vr = root.vin / 2;
                ctx.fillStyle = "#101014";
                ctx.beginPath();
                ctx.arc(c, c, vr, 0, 2 * Math.PI);
                ctx.fill();
                ctx.strokeStyle = "#1b1b22";
                ctx.lineWidth = 1.1;
                for (let g = 1.65; g < vr; g += 2.2) {
                    ctx.beginPath();
                    ctx.arc(c, c, g, 0, 2 * Math.PI);
                    ctx.stroke();
                }
                // Inner shadow and the black edge
                const shade = ctx.createRadialGradient(c, c, vr - 14, c, c, vr);
                shade.addColorStop(0, "rgba(0, 0, 0, 0.000)");
                shade.addColorStop(1, "rgba(0, 0, 0, 0.800)");
                ctx.fillStyle = shade;
                ctx.beginPath();
                ctx.arc(c, c, vr, 0, 2 * Math.PI);
                ctx.fill();
                ctx.strokeStyle = "#000000";
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.arc(c, c, vr - 0.5, 0, 2 * Math.PI);
                ctx.stroke();
                // Two faint rings: by the label and at 31 % of the record
                ctx.strokeStyle = "rgba(255, 255, 255, 0.063)";
                ctx.lineWidth = 2;
                ctx.beginPath();
                ctx.arc(c, c, root.lab / 2 + 5, 0, 2 * Math.PI);
                ctx.stroke();
                ctx.strokeStyle = "rgba(255, 255, 255, 0.051)";
                ctx.beginPath();
                ctx.arc(c, c, root.vin * 0.31, 0, 2 * Math.PI);
                ctx.stroke();
                // The light: two soft wedges at 45° and 222° (from the top,
                // clockwise), still while the record turns
                const glare = ctx.createConicalGradient(c, c, -Math.PI / 2);
                // QML's conical gradient runs counterclockwise: the stops
                // are mirrored (1 - a / 360)
                const wedge = (deg, col) => glare.addColorStop(Math.max(0, Math.min(1, 1 - deg / 360)), col);
                wedge(0, "rgba(255, 255, 255, 0.000)");
                wedge(30, "rgba(255, 255, 255, 0.000)");
                wedge(45, "rgba(255, 255, 255, 0.149)");
                wedge(62, "rgba(255, 255, 255, 0.000)");
                wedge(205, "rgba(255, 255, 255, 0.000)");
                wedge(222, "rgba(255, 255, 255, 0.122)");
                wedge(240, "rgba(255, 255, 255, 0.000)");
                wedge(360, "rgba(255, 255, 255, 0.000)");
                ctx.fillStyle = glare;
                ctx.beginPath();
                ctx.arc(c, c, vr, 0, 2 * Math.PI);
                ctx.fill();
            }
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // 1.33.44 (Lui): a short tap, without dragging, on the centre opens
        // the library to load this deck; the rest stays for the scratch
        TapHandler {
            gesturePolicy: TapHandler.DragThreshold
            onTapped: eventPoint => {
                const p = eventPoint.position;
                const c = spinny.width / 2;
                if (Math.hypot(p.x - c, p.y - c) < c * 0.4) {
                    root.libraryRequested();
                }
            }
        }
        // [AI-generated text, Claude (Anthropic) — end]

        DeckComponent.TouchSpinny {
            id: spinny

            anchors.fill: parent
            group: root.group
            indicatorVisible: true

            indicator: Item {
                width: spinny.width
                height: spinny.height

                // The strobe dots on the edge of the platter (turning)
                Canvas {
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const c = root.r;
                        ctx.lineWidth = 2;
                        for (let a = 0; a < 360; a += 6) {
                            const from = (a - 90) * Math.PI / 180;
                            ctx.strokeStyle = "#d9dae2";
                            ctx.beginPath();
                            ctx.arc(c, c, root.r - 6, from, from + 1.6 * Math.PI / 180);
                            ctx.stroke();
                            ctx.strokeStyle = "#5b5d68";
                            ctx.beginPath();
                            ctx.arc(c, c, root.r - 6, from + 1.6 * Math.PI / 180, from + 6 * Math.PI / 180);
                            ctx.stroke();
                        }
                    }
                }
                // The label (turning): the cover, or the deck colors
                Rectangle {
                    anchors.centerIn: parent
                    width: root.lab + 4
                    height: width
                    radius: width / 2
                    color: "#0a0a0e"
                }
                Rectangle {
                    id: label

                    anchors.centerIn: parent
                    width: root.lab
                    height: width
                    radius: width / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: Style.deckDark(root.group)
                        }
                        GradientStop {
                            position: 1
                            color: root.deckColor
                        }
                    }
                    rotation: 45

                    Image {
                        id: coverImage

                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        source: root.loaded && root.currentTrack ? root.currentTrack.coverArtUrl : ""
                        visible: false
                    }
                    Rectangle {
                        id: coverMask

                        anchors.fill: parent
                        radius: width / 2
                        visible: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        rotation: -45
                        source: coverImage
                        maskSource: coverMask
                        visible: coverImage.status === Image.Ready
                    }
                }
                // The shine on the label, the 1 px edge, the mark and the letter
                Canvas {
                    anchors.centerIn: parent
                    width: root.lab
                    height: width
                    onWidthChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const s = width;
                        const shine = ctx.createRadialGradient(s * 0.35, s * 0.3, 0, s * 0.35, s * 0.3, s * 0.55);
                        shine.addColorStop(0, "rgba(255, 255, 255, 0.188)");
                        shine.addColorStop(1, "rgba(255, 255, 255, 0.000)");
                        ctx.fillStyle = shine;
                        ctx.beginPath();
                        ctx.arc(s / 2, s / 2, s / 2, 0, 2 * Math.PI);
                        ctx.fill();
                        ctx.strokeStyle = "rgba(255, 255, 255, 0.133)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.arc(s / 2, s / 2, s / 2 - 0.5, 0, 2 * Math.PI);
                        ctx.stroke();
                    }
                }
                Rectangle {
                    x: parent.width / 2 - 1
                    y: root.r - root.lab / 2 + root.lab * 0.07
                    width: 2
                    height: root.lab * 0.22
                    radius: 1
                    color: "#ddffffff"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.r + root.lab / 2 - root.lab * 0.18 - height
                    color: "#88000000"
                    font.family: Style.font
                    font.pixelSize: Math.max(6, Math.round(root.diameter * 0.04))
                    font.weight: Font.ExtraBold
                    // 1.33.31: no font inside font (binding loop) (AI-generated, Claude)
                    font.letterSpacing: Math.max(6, Math.round(root.diameter * 0.04)) * 0.12
                    text: Style.deckLetter(root.group)
                }
            }
        }

        // The straight tonearm (moves with the track, does not take touches)
        Canvas {
            id: tonearm

            anchors.fill: parent
            enabled: false
            visible: root.diameter > 100
            // 1.33.48: in 1/400 steps of the track, not on every frame: it
            // painted the whole platter each time and the arm moves a hair
            // (AI-generated, Claude)
            property real at: Math.round(root.progress * 400) / 400
            onAtChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const D = root.diameter, r = root.r;
                const sg = root.mirrored ? -1 : 1;
                const pvx = r + sg * D * 0.44, pvy = D * 0.15;
                const outer = root.vin / 2 - 4, inner = root.lab / 2 + 8;
                const rr = outer - (outer - inner) * at;
                const th = (root.mirrored ? 180 - 12 : 12) * Math.PI / 180;
                const sx = r + rr * Math.cos(th), sy = r + rr * Math.sin(th);
                const ang = Math.atan2(sy - pvy, sx - pvx);
                const L = Math.hypot(sx - pvx, sy - pvy);
                const round = (x, y, w, h, rad) => {
                    ctx.beginPath();
                    ctx.moveTo(x + rad, y);
                    ctx.lineTo(x + w - rad, y);
                    ctx.arcTo(x + w, y, x + w, y + rad, rad);
                    ctx.lineTo(x + w, y + h - rad);
                    ctx.arcTo(x + w, y + h, x + w - rad, y + h, rad);
                    ctx.lineTo(x + rad, y + h);
                    ctx.arcTo(x, y + h, x, y + h - rad, rad);
                    ctx.lineTo(x, y + rad);
                    ctx.arcTo(x, y, x + rad, y, rad);
                    ctx.closePath();
                };
                const vertical = (y0, y1, colors) => {
                    const grad = ctx.createLinearGradient(0, y0, 0, y1);
                    for (let i = 0; i < colors.length; i++) {
                        grad.addColorStop(colors[i][0], colors[i][1]);
                    }
                    return grad;
                };
                ctx.save();
                ctx.shadowColor = "rgba(0, 0, 0, 0.667)";
                ctx.shadowOffsetX = -sg * 3;
                ctx.shadowOffsetY = 5;
                ctx.shadowBlur = 4;
                // Pivot base
                ctx.fillStyle = "#15161c";
                ctx.strokeStyle = "#33343f";
                ctx.lineWidth = 1.2;
                ctx.beginPath();
                ctx.arc(pvx, pvy, D * 0.085, 0, 2 * Math.PI);
                ctx.fill();
                ctx.stroke();
                ctx.translate(pvx, pvy);
                ctx.rotate(ang);
                // Counterweight, stub and the tube
                ctx.fillStyle = vertical(-5, 5, [[0, "#d4d6de"], [0.5, "#7d7f8b"], [1, "#3f414c"]]);
                round(-D * 0.12, -5, D * 0.07, 10, 3);
                ctx.fill();
                ctx.fillStyle = "#55575f";
                ctx.fillRect(-D * 0.06, -1.6, D * 0.06, 3.2);
                ctx.fillStyle = vertical(-1.8, 1.8, [[0, "#f2f3f8"], [0.55, "#a5a7b3"], [1, "#6d6f7b"]]);
                round(0, -1.8, Math.max(4, L - D * 0.06), 3.6, 1.8);
                ctx.fill();
                // Headshell, finger lift and the stylus
                ctx.translate(L - D * 0.07, 0);
                ctx.fillStyle = "#202129";
                ctx.strokeStyle = "#5c5e6a";
                ctx.lineWidth = 0.8;
                ctx.beginPath();
                ctx.moveTo(0, -4);
                ctx.lineTo(D * 0.085, -5.5);
                ctx.lineTo(D * 0.085, 5.5);
                ctx.lineTo(0, 4);
                ctx.closePath();
                ctx.fill();
                ctx.stroke();
                ctx.shadowColor = "transparent";
                ctx.fillStyle = "#9a9ca8";
                round(D * 0.085, sg > 0 ? -9 : 5, 2, 4, 1);
                ctx.fill();
                ctx.fillStyle = "#c9cad4";
                round(D * 0.06, -2, 4, 4, 1);
                ctx.fill();
                ctx.restore();
                // The pivot on top
                const pv = ctx.createRadialGradient(pvx - D * 0.0135, pvy - D * 0.0135, 0, pvx, pvy, D * 0.045);
                pv.addColorStop(0, "#f2f3f8");
                pv.addColorStop(1, "#6c6e7a");
                ctx.fillStyle = pv;
                ctx.beginPath();
                ctx.arc(pvx, pvy, D * 0.045, 0, 2 * Math.PI);
                ctx.fill();
                ctx.fillStyle = "#0d0d12";
                ctx.beginPath();
                ctx.arc(pvx, pvy, D * 0.014, 0, 2 * Math.PI);
                ctx.fill();
            }
        }
    }

    DropRadar {
        x: deck.x
        y: deck.y
        width: deck.width
        height: deck.height
        group: root.group
        trackSections: root.trackSections
    }
}
