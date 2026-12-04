import QtQuick

// The game-like layer of the FX pad: a trail behind the finger, rings that
// repeat with an echo, a border that pulses on the beat, pixels with the
// bitcrusher, a wobble with the flanger, a dark veil with the filter. All of
// it is a fixed set of rectangles moved by animations, light enough to keep
// the screen at 60 frames per second; `lite` keeps only the essentials.
Item {
    id: root

    property string effect: "echo"
    property bool active: false
    property real fingerX: width / 2
    property real fingerY: height / 2
    property bool beat: false
    property color color: Style.neutral
    property bool lite: false
    readonly property int trailLength: lite ? 6 : 16
    property var trail: []

    clip: true

    onFingerXChanged: pushTrail()
    onFingerYChanged: pushTrail()
    function pushTrail() {
        if (!root.active) {
            return;
        }
        const points = root.trail.slice(0, root.trailLength - 1);
        points.unshift({x: root.fingerX, y: root.fingerY});
        root.trail = points;
    }
    onActiveChanged: {
        fxCanvas.requestPaint();
        if (!active) {
            fadeTrail.start();
        } else {
            fadeTrail.stop();
        }
    }
    // The trail shrinks away after the finger lifts
    Timer {
        id: fadeTrail

        interval: 30
        repeat: true
        onTriggered: {
            if (root.trail.length === 0) {
                stop();
                return;
            }
            root.trail = root.trail.slice(0, root.trail.length - 1);
        }
    }

    // ---- Filter: a veil darker at one side ----
    Rectangle {
        anchors.fill: parent
        visible: root.effect === "filter" && root.active
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: Qt.rgba(0, 0, 0, 0.55 * (1 - root.fingerX / Math.max(1, root.width)))
            }
            GradientStop {
                position: 1
                color: Qt.rgba(1, 1, 1, 0.12 * root.fingerX / Math.max(1, root.width))
            }
        }
    }

    // ---- Echo and reverb: rings born on the beat around the finger ----
    Repeater {
        model: root.lite ? 2 : 4

        Rectangle {
            id: ring

            required property int index
            property real grow: 0

            x: root.fingerX - width / 2
            y: root.fingerY - height / 2
            width: 60 + grow * (root.effect === "reverb" ? 420 : 300)
            height: width
            radius: width / 2
            color: root.effect === "reverb" ? Qt.rgba(root.color.r, root.color.g, root.color.b, 0.10 * (1 - grow)) : "transparent"
            border.width: root.effect === "reverb" ? 0 : 3
            border.color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.6 * (1 - grow))
            visible: root.active && (root.effect === "echo" || root.effect === "reverb" || root.effect === "glitch")

            NumberAnimation on grow {
                id: growAnimation

                running: false
                from: 0
                to: 1
                duration: root.effect === "reverb" ? 1800 : 900
                easing.type: Easing.OutCubic
            }
            Connections {
                target: root

                function onBeatChanged() {
                    if (root.beat && root.active && ring.index === beatCounter.count % (root.lite ? 2 : 4)) {
                        growAnimation.restart();
                    }
                }
            }
        }
    }
    QtObject {
        id: beatCounter

        property int count: 0
    }
    Connections {
        target: root

        function onBeatChanged() {
            if (root.beat) {
                beatCounter.count += 1;
            }
        }
    }

    // ---- Bitcrush: blocks around the finger ----
    Repeater {
        model: root.effect === "bitcrush" && root.active && !root.lite ? 24 : 0

        Rectangle {
            required property int index
            readonly property real step: 18

            x: Math.round((root.fingerX + ((index % 6) - 3) * step) / step) * step
            y: Math.round((root.fingerY + (Math.floor(index / 6) - 2) * step) / step) * step
            width: step - 2
            height: step - 2
            color: root.color
            opacity: ((index * 37 + beatCounter.count * 11) % 10) / 14
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.23: one drawing of its own for each effect that only had
    // the trail, so a glance says which one is pressed. One canvas, drawn
    // about 30 times a second and only while the effect plays:
    //  - phaser: soft bands that sweep across
    //  - flanger: thin comb lines bending around the finger
    //  - tremolo: the whole surface breathes on the beat
    //  - autopan: a bar that swings left and right with the beat
    //  - distortion: a jagged line through the finger
    //  - ladder: the filter veil with a resonant peak at the finger
    //  - noise: static that thickens with the height
    //  - trans / gater: the surface cut in steps that blink on the beat
    // [AI-generated text, Claude (Anthropic) — end]
    readonly property bool drawn: ["phaser", "flanger", "tremolo", "autopan", "distortion", "ladder", "noise", "trans", "gater"].indexOf(root.effect) >= 0
    property real clock: 0
    Timer {
        interval: 33
        repeat: true
        running: root.active && root.drawn && root.visible
        onTriggered: {
            root.clock += 0.033;
            fxCanvas.requestPaint();
        }
    }
    onEffectChanged: fxCanvas.requestPaint()
    Canvas {
        id: fxCanvas

        anchors.fill: parent
        visible: root.drawn
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!root.active) {
                return;
            }
            const w = width, h = height, t = root.clock;
            const fx = root.fingerX, fy = root.fingerY;
            const level = 1 - Math.max(0, Math.min(1, fy / Math.max(1, h)));
            const c = root.color;
            const rgba = a => "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + a + ")";
            const e = root.effect;
            if (e === "phaser") {
                for (let i = 0; i < 4; i++) {
                    const x = ((t * (0.25 + level * 0.6) + i / 4) % 1) * (w + 120) - 60;
                    const g = ctx.createLinearGradient(x - 60, 0, x + 60, 0);
                    g.addColorStop(0, rgba(0));
                    g.addColorStop(0.5, rgba(0.22));
                    g.addColorStop(1, rgba(0));
                    ctx.fillStyle = g;
                    ctx.fillRect(x - 60, 0, 120, h);
                }
            } else if (e === "flanger") {
                ctx.strokeStyle = rgba(0.35);
                ctx.lineWidth = 1.5;
                for (let x = 8; x < w; x += 14) {
                    const bend = 18 * Math.exp(-Math.pow((x - fx) / 70, 2)) * Math.sin(t * 6 + x * 0.05);
                    ctx.beginPath();
                    ctx.moveTo(x, 0);
                    ctx.quadraticCurveTo(x + bend, fy, x, h);
                    ctx.stroke();
                }
            } else if (e === "tremolo") {
                const pulse = root.beat ? 1 : 0.5 + 0.5 * Math.sin(t * 8);
                ctx.fillStyle = rgba(0.06 + 0.16 * pulse * (0.4 + level));
                ctx.fillRect(0, 0, w, h);
            } else if (e === "autopan") {
                const x = w / 2 + Math.sin(t * Math.PI * 1.2) * (w / 2 - 20) * (0.3 + 0.7 * level);
                const g = ctx.createLinearGradient(x - 50, 0, x + 50, 0);
                g.addColorStop(0, rgba(0));
                g.addColorStop(0.5, rgba(0.45));
                g.addColorStop(1, rgba(0));
                ctx.fillStyle = g;
                ctx.fillRect(x - 50, 0, 100, h);
                ctx.fillStyle = rgba(0.9);
                ctx.fillRect(x - 1.5, 0, 3, h);
            } else if (e === "distortion") {
                ctx.strokeStyle = rgba(0.75);
                ctx.lineWidth = 2.5;
                ctx.beginPath();
                const amp = 8 + 34 * level;
                for (let x = 0; x <= w; x += 10) {
                    const y = fy + ((Math.floor(x / 10) + Math.floor(t * 20)) % 2 ? -amp : amp) * (0.5 + 0.5 * Math.abs(Math.sin(x * 0.13 + t * 9)));
                    if (x === 0) {
                        ctx.moveTo(x, y);
                    } else {
                        ctx.lineTo(x, y);
                    }
                }
                ctx.stroke();
            } else if (e === "ladder") {
                const g = ctx.createLinearGradient(0, 0, w, 0);
                const at = Math.max(0.02, Math.min(0.98, fx / Math.max(1, w)));
                g.addColorStop(0, "rgba(0,0,0,0)");
                g.addColorStop(Math.max(0, at - 0.02), rgba(0.10));
                g.addColorStop(at, rgba(0.55 * (0.4 + level)));
                g.addColorStop(Math.min(1, at + 0.02), "rgba(0,0,0,0.35)");
                g.addColorStop(1, "rgba(0,0,0,0.6)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
                ctx.strokeStyle = rgba(0.8);
                ctx.lineWidth = 2;
                ctx.beginPath();
                ctx.moveTo(0, h * 0.75);
                ctx.lineTo(fx - 30, h * 0.75);
                ctx.quadraticCurveTo(fx, h * 0.75 - (30 + 80 * level), fx + 30, h * 0.75);
                ctx.lineTo(fx + 60, h);
                ctx.stroke();
            } else if (e === "noise") {
                const n = Math.round(40 + 260 * level);
                for (let i = 0; i < n; i++) {
                    const a = (Math.sin(i * 12.9898 + t * 78.233) * 43758.5453) % 1;
                    const b = (Math.sin(i * 39.3468 + t * 11.135) * 24634.6345) % 1;
                    ctx.fillStyle = i % 3 ? rgba(0.55) : "rgba(255,255,255,0.45)";
                    ctx.fillRect(Math.abs(a) * w, Math.abs(b) * h, 2, 2);
                }
            } else if (e === "trans" || e === "gater") {
                const steps = 8;
                const sw = w / steps;
                const lit = Math.floor(t * 8) % steps;
                for (let i = 0; i < steps; i++) {
                    const on = e === "trans" ? (i % 2 === (root.beat ? 0 : 1)) : i === lit;
                    ctx.fillStyle = on ? rgba(0.16 + 0.2 * level) : "rgba(0,0,0,0.25)";
                    ctx.fillRect(i * sw + 1, h * 0.12, sw - 2, h * 0.76);
                }
            }
        }
    }

    // ---- The trail of the finger ----
    Repeater {
        model: root.trail

        Rectangle {
            required property var modelData
            required property int index
            readonly property real fade: 1 - index / Math.max(1, root.trailLength)
            // The flanger makes it wobble, trans makes it blink on the beat
            readonly property real wobble: root.effect === "flanger" ? Math.sin(index * 0.9 + beatCounter.count) * 10 : 0

            x: modelData.x - width / 2 + wobble
            y: modelData.y - height / 2
            width: 6 + 18 * fade
            height: width
            radius: root.effect === "bitcrush" || root.effect === "glitch" ? 2 : width / 2
            color: root.color
            opacity: (root.effect === "trans" || root.effect === "gater") && !root.beat ? 0.25 * fade : 0.85 * fade
        }
    }

    // ---- Roll: the finger repeats in place on the beat ----
    Rectangle {
        visible: root.active && root.effect === "roll"
        x: root.fingerX - width / 2
        y: root.fingerY - height / 2
        width: root.beat ? 120 : 70
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 4
        border.color: root.color

        Behavior on width {
            NumberAnimation {
                duration: 70
            }
        }
    }

    // ---- The border pulses on every beat ----
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: Style.radiusPanel
        border.width: root.beat ? 4 : 2
        border.color: Qt.rgba(root.color.r, root.color.g, root.color.b, root.beat ? 0.9 : 0.35)

        Behavior on border.width {
            NumberAnimation {
                duration: 80
            }
        }
    }
    // Four dots: where the bar is
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.spaceMd
        spacing: 6

        Repeater {
            model: 4

            Rectangle {
                required property int index

                width: 10
                height: 10
                radius: 5
                color: (beatCounter.count - 1 + 4) % 4 === index ? root.color : Style.buttonBorder
            }
        }
    }
}
