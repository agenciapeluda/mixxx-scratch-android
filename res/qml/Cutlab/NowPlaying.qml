import Mixxx 1.0 as Mixxx
import QtQuick

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.45: the player notification (lock screen and shade, like
// Spotify) with the track that sounds the most: the deck playing with its
// fader up and the crossfader on its side. During a transition it changes
// when the new one comes to the front. Paused, it stays on the last deck;
// with nothing loaded it goes away. "Next" (mix now) only with Auto DJ on.
// [AI-generated text, Claude (Anthropic) — end]
Item {
    id: root

    function audible(play, volume, loaded, side) {
        if (!loaded || play <= 0) {
            return -1;
        }
        const x = crossfader.value;
        const gain = side < 0 ? (x <= 0 ? 1 : 1 - x) : (x >= 0 ? 1 : 1 + x);
        return volume * gain;
    }
    readonly property real score1: audible(play1.value, volume1.value, loaded1.value > 0, -1)
    readonly property real score2: audible(play2.value, volume2.value, loaded2.value > 0, 1)
    property string group: ""
    readonly property string best: score1 < 0 && score2 < 0 ? "" : (score1 >= score2 ? "[Channel1]" : "[Channel2]")
    readonly property bool groupLoaded: root.group === "[Channel1]" ? loaded1.value > 0 : (root.group === "[Channel2]" ? loaded2.value > 0 : false)

    onBestChanged: {
        if (root.best !== "") {
            root.group = root.best;
        }
        push.start();
    }
    onGroupLoadedChanged: push.start()

    // Coalesces the changes; the position is sent again now and then so the
    // bar of the notification does not drift (Android moves it on its own)
    Timer {
        id: push

        interval: 300
        onTriggered: {
            if (root.group === "" || !root.groupLoaded) {
                Mixxx.Cutlab.hideNowPlaying();
            } else {
                Mixxx.Cutlab.showNowPlaying(root.group, autoDj.value > 0);
            }
        }
    }
    Timer {
        interval: 10000
        repeat: true
        running: root.best !== ""
        onTriggered: push.start()
    }

    Mixxx.ControlProxy {
        id: crossfader

        group: "[Master]"
        key: "crossfader"
    }
    Mixxx.ControlProxy {
        id: autoDj

        group: "[AutoDJ]"
        key: "enabled"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        id: play1

        group: "[Channel1]"
        key: "play"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        id: play2

        group: "[Channel2]"
        key: "play"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        id: volume1

        group: "[Channel1]"
        key: "volume"
    }
    Mixxx.ControlProxy {
        id: volume2

        group: "[Channel2]"
        key: "volume"
    }
    Mixxx.ControlProxy {
        id: loaded1

        group: "[Channel1]"
        key: "track_loaded"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        id: loaded2

        group: "[Channel2]"
        key: "track_loaded"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        group: root.group !== "" ? root.group : "[Channel1]"
        key: "bpm"
        onValueChanged: push.start()
    }
    Mixxx.ControlProxy {
        group: root.group !== "" ? root.group : "[Channel1]"
        key: "track_samples"
        onValueChanged: push.start()
    }
}
