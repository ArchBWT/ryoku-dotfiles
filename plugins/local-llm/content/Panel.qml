pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Dropdown panel opened under the Local LLM bar button.
// Displays live VRAM/RAM/CPU usage and GPU telemetry, plus explicit
// Force ON / Force OFF controls.
Item {
    id: root

    property var pluginApi
    property string density: "full"
    property real s: 1
    property real widthBudget: 340
    property bool active: false

    readonly property var service: pluginApi ? pluginApi.mainInstance : null
    readonly property bool loaded: service ? service.loaded : false
    readonly property bool running: service ? service.running : false
    readonly property bool starting: service ? service.starting : false
    readonly property bool ready: service ? service.ready : false
    readonly property bool busy: service ? service.busy : false
    readonly property string errorText: service ? service.errorText : ""

    readonly property string modelName: service ? service.modelName : "qwen3-coder-30b"
    readonly property int ctxSize: service ? service.ctxSize : 32768
    readonly property int pid: service ? service.pid : 0
    readonly property int activeRequests: service ? service.activeRequests : 0
    readonly property real uptimeSeconds: service ? service.uptimeSeconds : 0
    readonly property real idleSeconds: service ? service.idleSeconds : 0
    readonly property real idleLimitSeconds: service ? service.idleLimitSeconds : 180

    readonly property real vramMib: service ? service.vramMib : 0
    readonly property real vramTotalMib: service ? service.vramTotalMib : 0
    readonly property real gpuUsedMib: service ? service.gpuUsedMib : 0
    readonly property real gpuUtilPct: service ? service.gpuUtilPct : 0
    readonly property real gpuTempC: service ? service.gpuTempC : 0
    readonly property real gpuPowerW: service ? service.gpuPowerW : 0
    readonly property real gpuPowerLimitW: service ? service.gpuPowerLimitW : 0

    readonly property real ramMib: service ? service.ramMib : 0
    readonly property real swapMib: service ? service.swapMib : 0
    readonly property real ramTotalMib: service ? service.ramTotalMib : 0
    readonly property real cpuPct: service ? service.cpuPct : 0

    readonly property string statusText: {
        if (root.starting) return "Загрузка\u2026";
        if (root.running) return "Работает";
        return "Выключена";
    }

    readonly property color statusColor: {
        if (root.starting) return Theme.gold;
        if (root.running) return Theme.accent;
        return Theme.dim;
    }

    readonly property real idleRemaining: Math.max(0, root.idleLimitSeconds - root.idleSeconds)

    function fmtGiBRu(mib) {
        return root.service ? root.service.formatGiBRu(mib) : "0 МБ";
    }

    function fmtDur(sec) {
        return root.service ? root.service.formatDuration(sec) : "0с";
    }

    function pctRatio(used, total) {
        if (total <= 0)
            return 0;
        return Math.max(0, Math.min(1, used / total));
    }

    onActiveChanged: {
        if (root.active && root.service)
            root.service.refresh();
    }

    implicitWidth: root.widthBudget
    implicitHeight: col.implicitHeight + 8 * root.s

    component MetricCard: Rectangle {
        id: card
        property string title: ""
        property string valueText: ""
        property string subLeft: ""
        property string subRight: ""
        property bool showBar: true
        property real ratio: 0
        property color barColor: Theme.accent
        property string footerText: ""

        width: parent ? parent.width : 0
        implicitHeight: inner.implicitHeight + 20 * root.s
        radius: 8 * root.s
        color: Theme.tileBg
        border.width: 1
        border.color: Theme.hair

        Column {
            id: inner
            x: 12 * root.s
            y: 10 * root.s
            width: card.width - 24 * root.s
            spacing: 7 * root.s

            Item {
                width: parent.width
                height: Math.max(titleLbl.implicitHeight, valLbl.implicitHeight)

                Text {
                    id: titleLbl
                    anchors.left: parent.left
                    anchors.right: valLbl.left
                    anchors.rightMargin: 8 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.title
                    color: Theme.bright
                    font.family: Theme.mono
                    font.pixelSize: 12 * root.s
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    id: valLbl
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.valueText
                    color: card.ratio > 0 ? card.barColor : Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 13 * root.s
                    font.weight: Font.Bold
                }
            }

            Rectangle {
                visible: card.showBar
                width: parent.width
                height: 6 * root.s
                radius: 3 * root.s
                color: Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.12)

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, card.ratio))
                    height: parent.height
                    radius: parent.radius
                    color: card.barColor
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
            }

            Item {
                visible: card.subLeft.length > 0 || card.subRight.length > 0
                width: parent.width
                height: Math.max(subLeftLbl.implicitHeight, subRightLbl.implicitHeight)

                Text {
                    id: subLeftLbl
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.subLeft
                    color: Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                }

                Text {
                    id: subRightLbl
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.subRight
                    color: Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                }
            }

            Text {
                visible: card.footerText.length > 0
                width: parent.width
                text: card.footerText
                color: Theme.dim
                font.family: Theme.mono
                font.pixelSize: 10 * root.s
                wrapMode: Text.Wrap
            }
        }
    }

    Column {
        id: col
        x: 4 * root.s
        y: 4 * root.s
        width: root.width - 8 * root.s
        spacing: 10 * root.s

        // Header
        Item {
            width: parent.width
            height: Math.max(headerLeft.implicitHeight, refreshBtn.implicitHeight)

            Column {
                id: headerLeft
                anchors.left: parent.left
                anchors.right: refreshBtn.left
                anchors.rightMargin: 8 * root.s
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3 * root.s

                Row {
                    spacing: 7 * root.s

                    LlmIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * root.s
                        height: 16 * root.s
                        color: root.statusColor
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Local LLM"
                        color: Theme.bright
                        font.family: Theme.mono
                        font.pixelSize: 14 * root.s
                        font.weight: Font.Bold
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: statusBadgeText.implicitWidth + 10 * root.s
                        height: statusBadgeText.implicitHeight + 4 * root.s
                        radius: 4 * root.s
                        color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.45)

                        Text {
                            id: statusBadgeText
                            anchors.centerIn: parent
                            text: root.statusText
                            color: root.statusColor
                            font.family: Theme.mono
                            font.pixelSize: 9 * root.s
                            font.weight: Font.Bold
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: root.modelName + (root.ctxSize > 0 && root.service ? (" \u00B7 ctx " + root.service.formatCtx(root.ctxSize)) : "")
                    color: Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: refreshBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: refreshLabel.implicitWidth + 14 * root.s
                implicitHeight: refreshLabel.implicitHeight + 10 * root.s
                radius: 6 * root.s
                color: refreshArea.pressed
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.28)
                    : (refreshArea.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16) : Theme.tileBg)
                border.width: 1
                border.color: Theme.hair

                Text {
                    id: refreshLabel
                    anchors.centerIn: parent
                    text: "Обновить"
                    color: Theme.bright
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                }

                MouseArea {
                    id: refreshArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.service) root.service.refresh()
                }
            }
        }

        // Primary Force ON / Force OFF button
        Rectangle {
            id: powerBtn
            readonly property bool isOnOrStarting: root.running || root.starting
            readonly property color btnTone: isOnOrStarting ? Theme.sun : Theme.accent

            width: parent.width
            height: 36 * root.s
            radius: 8 * root.s
            color: {
                if (root.busy)
                    return Qt.rgba(btnTone.r, btnTone.g, btnTone.b, 0.10);
                if (powerArea.pressed)
                    return Qt.rgba(btnTone.r, btnTone.g, btnTone.b, 0.34);
                if (powerArea.containsMouse)
                    return Qt.rgba(btnTone.r, btnTone.g, btnTone.b, 0.24);
                return Qt.rgba(btnTone.r, btnTone.g, btnTone.b, 0.16);
            }
            border.width: 1
            border.color: Qt.rgba(btnTone.r, btnTone.g, btnTone.b, root.busy ? 0.30 : 0.65)

            Text {
                anchors.centerIn: parent
                text: {
                    if (root.busy) return "\u2026";
                    return powerBtn.isOnOrStarting ? "Выключить модель" : "Включить модель";
                }
                color: powerBtn.btnTone
                font.family: Theme.mono
                font.pixelSize: 12 * root.s
                font.weight: Font.Bold
            }

            MouseArea {
                id: powerArea
                anchors.fill: parent
                enabled: !root.busy
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (!root.service)
                        return;
                    if (powerBtn.isOnOrStarting)
                        root.service.stopModel();
                    else
                        root.service.startModel();
                }
            }
        }

        // Error banner
        Rectangle {
            visible: root.errorText.length > 0
            width: parent.width
            implicitHeight: errText.implicitHeight + 12 * root.s
            radius: 6 * root.s
            color: Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.14)
            border.width: 1
            border.color: Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.40)

            Text {
                id: errText
                x: 8 * root.s
                y: 6 * root.s
                width: parent.width - 16 * root.s
                text: root.errorText
                color: Theme.sun
                font.family: Theme.mono
                font.pixelSize: 10 * root.s
                wrapMode: Text.Wrap
            }
        }

        // Card 1: VRAM
        MetricCard {
            title: "VRAM (Видеопамять)"
            valueText: root.fmtGiBRu(root.vramMib)
            ratio: root.pctRatio(root.vramMib, root.vramTotalMib)
            barColor: root.running
                ? (root.pctRatio(root.gpuUsedMib, root.vramTotalMib) > 0.92 ? Theme.sun : Theme.accent)
                : Theme.dim
            subLeft: "Модель: " + root.fmtGiBRu(root.vramMib) + " / " + root.fmtGiBRu(root.vramTotalMib)
            subRight: root.vramTotalMib > 0
                ? (Math.round(root.pctRatio(root.vramMib, root.vramTotalMib) * 100) + "%")
                : ""
            footerText: {
                var parts = [];
                if (root.vramTotalMib > 0)
                    parts.push("GPU всего: " + root.fmtGiBRu(root.gpuUsedMib));
                parts.push(Math.round(root.gpuUtilPct) + "%");
                if (root.gpuTempC > 0)
                    parts.push(Math.round(root.gpuTempC) + "\u00B0C");
                if (root.gpuPowerW > 0)
                    parts.push(Math.round(root.gpuPowerW) + " Вт");
                return parts.join(" \u00B7 ");
            }
        }

        // Card 2: RAM
        MetricCard {
            title: "RAM (Оперативная память)"
            valueText: root.fmtGiBRu(root.ramMib)
            ratio: root.pctRatio(root.ramMib, root.ramTotalMib)
            barColor: root.running
                ? (root.pctRatio(root.ramMib, root.ramTotalMib) > 0.80 ? Theme.gold : Theme.accent)
                : Theme.dim
            subLeft: "Модель: " + root.fmtGiBRu(root.ramMib) + " / " + root.fmtGiBRu(root.ramTotalMib)
            subRight: root.ramTotalMib > 0
                ? (Math.round(root.pctRatio(root.ramMib, root.ramTotalMib) * 100) + "%")
                : ""
            footerText: root.swapMib > 0 ? ("Swap: " + root.fmtGiBRu(root.swapMib)) : ""
        }

        // Card 3: CPU & State
        MetricCard {
            title: "Процессор и состояние"
            valueText: root.running ? (root.cpuPct.toFixed(1) + "%") : "0%"
            showBar: false
            subLeft: {
                if (root.running && root.pid > 0)
                    return "PID " + root.pid + " \u00B7 Аптайм " + root.fmtDur(root.uptimeSeconds);
                if (root.starting)
                    return "Инициализация llama-server\u2026";
                return "Процесс не запущен";
            }
            subRight: root.running ? ("Запросы: " + root.activeRequests) : ""
            footerText: {
                if (root.starting)
                    return "Загрузка весов модели в память\u2026";
                if (root.running && root.activeRequests > 0)
                    return "Генерация ответа\u2026";
                if (root.running)
                    return "Автовыкл. через " + root.fmtDur(root.idleRemaining);
                return "Автозапуск по запросу OpenCode";
            }
        }
    }
}
