pragma Singleton
import QtQuick
QtObject {
    property var overrides: ({"wave_mode": "horizontal"})
    function configValue(g, k, d) { return overrides[k] !== undefined ? overrides[k] : d }
    function setConfigValue(g, k, v) {}
}
