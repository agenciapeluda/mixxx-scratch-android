import QtQuick
QtObject {
    property string group: ""
    property string key: ""
    property real value: {
        if (key === "track_samplerate") return 44100;
        if (key === "rateRange") return 0.08;
        if (key === "beatloop_size") return 4;
        if (key === "volume") return 0.8;
        if (key === "rate") return 0.0;
        if (key === "playposition") return 0.3;
        if (key === "duration") return 240;
        return 0;
    }
    property real parameter: 0.5
    property bool valid: true
    signal valueChanged2()
}
