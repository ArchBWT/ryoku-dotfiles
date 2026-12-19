pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Bar glyph displaying local llama.cpp state and live resource footprint.
// Left-click toggles the control panel; right/middle-click refreshes state.
Item {
    id: root

    property var pluginApi
    property var screen
    property bool active: false
    property string density: "glyph"
    property real s: 1
    property real widthBudget: 0
    property bool open: false
    property real reveal: 0
    property bool tabActive: false
    signal requestClose()

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool loaded: service ? service.loaded : false
    readonly property bool running: service ? service.running : false
    readonly property bool starting: service ? service.starting : false
    readonly property int activeRequests: service ? service.activeRequests : 0
    readonly property string barDisplay: service ? service.barDisplay : "vram"
    readonly property string iconTone: service ? service.iconTone : "accent"

    readonly property string vramText: service ? service.formatGiB(service.vramMib) : "0M"
    readonly property string ramText: service ? service.formatGiB(service.ramMib) : "0M"

    readonly property color markColor: {
        if (root.starting)
            return Theme.gold;
        if (root.running)
            return root.iconTone === "foreground" ? Theme.bright : Theme.accent;
        return Theme.dim;
    }

    readonly property color textColor: {
        if (root.starting)
            return Theme.gold;
        if (root.running)
            return root.activeRequests > 0 ? Theme.accent : Theme.bright;
        return Theme.dim;
    }

    readonly property string metricLabel: {
        if (root.starting)
            return "\u2026";
        if (!root.running)
            return "";
        if (root.barDisplay === "status")
            return "ON";
        if (root.barDisplay === "both")
            return root.vramText + " \u00B7 " + root.ramText;
        return root.vramText;
    }

    implicitWidth: root.widthBudget > 0 ? Math.min(row.implicitWidth, root.widthBudget) : row.implicitWidth
    implicitHeight: Math.max(row.implicitHeight, 20 * root.s)

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6 * root.s

        LlmIcon {
            anchors.verticalCenter: parent.verticalCenter
            width: 14 * root.s
            height: 14 * root.s
            color: root.markColor
            opacity: root.starting ? 0.72 : 1.0
            Behavior on color { ColorAnimation { duration: 180 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "LLM"
            color: root.textColor
            font.family: Theme.mono
            font.pixelSize: 12 * root.s
            font.weight: Font.Bold
            Behavior on color { ColorAnimation { duration: 180 } }
        }

        Text {
            visible: root.metricLabel.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.metricLabel
            color: root.textColor
            font.family: Theme.mono
            font.pixelSize: 12 * root.s
            Behavior on color { ColorAnimation { duration: 180 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (!root.pluginApi)
                return;
            if (mouse.button === Qt.RightButton || mouse.button === Qt.MiddleButton) {
                if (root.service)
                    root.service.refresh();
                return;
            }
            if (root.open)
                root.requestClose();
            else if (root.pluginApi.togglePanel)
                root.pluginApi.togglePanel();
        }
    }
}
