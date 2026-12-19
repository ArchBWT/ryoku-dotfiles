pragma ComponentBehavior: Bound
import QtQuick
import Ryoku.PluginKit.Singletons

// Quick-access panel opened beneath the Happ bar button:
//   1. Header with live connection state and Connect / Disconnect toggle
//   2. Quick Access cards for USA and Netherlands (Нидерланды)
//   3. Singularity VPN subscription section with category filters & server list
//   4. Footer actions (Open Happ window, Refresh)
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
    readonly property bool connected: service ? service.connected : false
    readonly property bool busy: service ? service.busy : false
    readonly property string errorText: service ? service.errorText : ""
    readonly property string currentServer: service ? service.currentServer : ""
    readonly property string subscriptionName: service ? service.subscriptionName : "Singularity VPN"
    readonly property bool isSingularity: service ? service.isSingularity : false
    readonly property string singularityName: service ? service.singularityName : "Singularity VPN"
    readonly property int singularityCount: service ? service.singularityCount : 0
    readonly property var allServers: service ? service.servers : []

    property string serverFilter: "home" // "home" | "nl" | "auto" | "lte" | "all"
    property bool singularityExpanded: true

    readonly property var filteredServers: {
        var src = root.allServers || [];
        var f = root.serverFilter;
        if (f === "all")
            return src;
        var out = [];
        for (var i = 0; i < src.length; i++) {
            var item = src[i];
            if (!item)
                continue;
            if (f === "nl") {
                var low = String(item.name || "").toLowerCase();
                if (low.indexOf("нидерланд") !== -1 || low.indexOf("netherlands") !== -1)
                    out.push(item);
            } else if (item.group === f) {
                out.push(item);
            }
        }
        return out;
    }

    onActiveChanged: {
        if (root.active && root.service)
            root.service.refresh();
    }

    implicitWidth: root.widthBudget
    implicitHeight: col.implicitHeight + 8 * root.s

    component QuickTile: Rectangle {
        id: tile
        property string badge: ""
        property string title: ""
        property string subtitle: ""
        property bool isActive: false
        property bool isAvailable: false
        signal triggered()

        height: tileInner.implicitHeight + 16 * root.s
        radius: 8 * root.s
        color: {
            if (!tile.isAvailable)
                return Qt.rgba(Theme.tileBg.r, Theme.tileBg.g, Theme.tileBg.b, 0.55);
            if (tile.isActive)
                return Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, tileArea.containsMouse ? 0.26 : 0.18);
            if (tileArea.pressed)
                return Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24);
            if (tileArea.containsMouse)
                return Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.08);
            return Theme.tileBg;
        }
        border.width: 1
        border.color: tile.isActive
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.70)
            : Theme.hair

        Column {
            id: tileInner
            x: 10 * root.s
            y: 8 * root.s
            width: tile.width - 20 * root.s
            spacing: 4 * root.s

            Item {
                width: parent.width
                height: 16 * root.s

                Rectangle {
                    id: codePill
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: codeText.implicitWidth + 8 * root.s
                    height: 15 * root.s
                    radius: 4 * root.s
                    color: tile.isActive
                        ? Theme.accent
                        : Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.12)

                    Text {
                        id: codeText
                        anchors.centerIn: parent
                        text: tile.badge
                        color: tile.isActive ? Theme.cardTop : Theme.bright
                        font.family: Theme.mono
                        font.pixelSize: 9 * root.s
                        font.weight: Font.Bold
                    }
                }

                Rectangle {
                    visible: tile.isActive
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6 * root.s
                    height: 6 * root.s
                    radius: width / 2
                    color: Theme.accent
                }
            }

            Text {
                width: parent.width
                text: tile.title
                color: tile.isAvailable ? Theme.bright : Theme.dim
                font.family: Theme.font
                font.pixelSize: 13 * root.s
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: tile.isAvailable ? tile.subtitle : "Недоступно"
                color: tile.isActive ? Theme.accent : Theme.dim
                font.family: Theme.mono
                font.pixelSize: 10 * root.s
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            enabled: tile.isAvailable && !root.busy
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: tile.triggered()
        }
    }

    component FilterPill: Rectangle {
        id: pill
        property string key: ""
        property string label: ""
        readonly property bool selected: root.serverFilter === pill.key

        implicitWidth: pillText.implicitWidth + 12 * root.s
        implicitHeight: 21 * root.s
        radius: 5 * root.s
        color: pill.selected
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
            : (pillArea.containsMouse ? Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.08) : "transparent")
        border.width: 1
        border.color: pill.selected
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
            : Theme.hair

        Text {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            color: pill.selected ? Theme.bright : Theme.dim
            font.family: Theme.mono
            font.pixelSize: 10 * root.s
            font.weight: pill.selected ? Font.Bold : Font.Normal
        }

        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.serverFilter = pill.key
        }
    }

    Column {
        id: col
        x: 4 * root.s
        y: 4 * root.s
        width: root.width - 8 * root.s
        spacing: 10 * root.s

        // Header bar: Happ icon, status, and primary Connect / Disconnect button
        Item {
            width: parent.width
            height: Math.max(headerLeft.implicitHeight, primaryBtn.implicitHeight)

            Column {
                id: headerLeft
                anchors.left: parent.left
                anchors.right: primaryBtn.left
                anchors.rightMargin: 8 * root.s
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * root.s

                Row {
                    spacing: 7 * root.s

                    HappIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16 * root.s
                        height: 16 * root.s
                        color: root.connected ? Theme.accent : Theme.dim
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Happ VPN"
                        color: Theme.bright
                        font.family: Theme.mono
                        font.pixelSize: 14 * root.s
                        font.weight: Font.Bold
                    }
                }

                Text {
                    width: parent.width
                    text: {
                        if (root.busy)
                            return "Переключение\u2026";
                        if (!root.loaded)
                            return "Проверка статуса\u2026";
                        if (!root.running)
                            return "Happ не запущен";
                        if (root.connected)
                            return "Подключено \u00B7 " + (root.currentServer || "активен");
                        return root.currentServer ? ("Отключено \u00B7 " + root.currentServer) : "Отключено";
                    }
                    color: root.connected ? Theme.accent : Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: primaryBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: primaryLabel.implicitWidth + 18 * root.s
                implicitHeight: primaryLabel.implicitHeight + 10 * root.s
                radius: 6 * root.s
                color: {
                    if (root.connected) {
                        return primaryArea.pressed
                            ? Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.34)
                            : (primaryArea.containsMouse ? Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.22) : Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.14));
                    }
                    return primaryArea.pressed
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.34)
                        : (primaryArea.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24) : Theme.tileBg);
                }
                border.width: 1
                border.color: root.connected
                    ? Qt.rgba(Theme.sun.r, Theme.sun.g, Theme.sun.b, 0.45)
                    : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)

                Text {
                    id: primaryLabel
                    anchors.centerIn: parent
                    text: {
                        if (root.busy)
                            return "\u2026";
                        if (!root.running)
                            return "Запустить";
                        return root.connected ? "Откл." : "Подкл.";
                    }
                    color: root.connected ? Theme.sun : Theme.bright
                    font.family: Theme.mono
                    font.pixelSize: 11 * root.s
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: primaryArea
                    anchors.fill: parent
                    enabled: !root.busy
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!root.service)
                            return;
                        if (!root.running)
                            root.service.launchHapp();
                        else
                            root.service.toggleConnection();
                    }
                }
            }
        }

        // Error banner if anything failed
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

        // Quick Access section: USA & Netherlands
        Column {
            width: parent.width
            spacing: 6 * root.s

            Text {
                text: "БЫСТРЫЙ ДОСТУП"
                color: Theme.dim
                font.family: Theme.mono
                font.pixelSize: 9 * root.s
                font.weight: Font.Bold
                font.letterSpacing: 1.0
            }

            Row {
                width: parent.width
                spacing: 8 * root.s

                QuickTile {
                    width: (parent.width - 8 * root.s) / 2
                    badge: "USA"
                    title: "USA"
                    subtitle: (root.service && root.service.usaServerName) ? root.service.usaServerName : "США"
                    isActive: root.service ? root.service.usaActive : false
                    isAvailable: root.running && (root.service ? root.service.usaAvailable : false)
                    onTriggered: if (root.service) root.service.selectUsa()
                }

                QuickTile {
                    width: (parent.width - 8 * root.s) / 2
                    badge: "NL"
                    title: "Нидерланды"
                    subtitle: (root.service && root.service.nlServerName) ? root.service.nlServerName : "Нидерланды"
                    isActive: root.service ? root.service.nlActive : false
                    isAvailable: root.running && (root.service ? root.service.nlAvailable : false)
                    onTriggered: if (root.service) root.service.selectNl()
                }
            }
        }

        // Singularity VPN subscription card
        Rectangle {
            width: parent.width
            implicitHeight: singCol.implicitHeight + 18 * root.s
            radius: 8 * root.s
            color: Theme.tileBg
            border.width: 1
            border.color: root.isSingularity
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35)
                : Theme.hair

            Column {
                id: singCol
                x: 10 * root.s
                y: 9 * root.s
                width: parent.width - 20 * root.s
                spacing: 8 * root.s

                // Subscription header
                Item {
                    width: parent.width
                    height: Math.max(subTitleCol.implicitHeight, subToggleBtn.implicitHeight)

                    Column {
                        id: subTitleCol
                        anchors.left: parent.left
                        anchors.right: subToggleBtn.left
                        anchors.rightMargin: 8 * root.s
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2 * root.s

                        Row {
                            spacing: 6 * root.s

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.singularityName
                                color: Theme.bright
                                font.family: Theme.mono
                                font.pixelSize: 12 * root.s
                                font.weight: Font.Bold
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: badgeLbl.implicitWidth + 8 * root.s
                                height: 15 * root.s
                                radius: 4 * root.s
                                color: root.isSingularity
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20)
                                    : Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.18)

                                Text {
                                    id: badgeLbl
                                    anchors.centerIn: parent
                                    text: root.isSingularity ? "активна" : "другая"
                                    color: root.isSingularity ? Theme.accent : Theme.gold
                                    font.family: Theme.mono
                                    font.pixelSize: 9 * root.s
                                    font.weight: Font.Bold
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            text: root.isSingularity
                                ? ("Подписка \u00B7 " + (root.allServers.length || root.singularityCount) + " серверов")
                                : ("Активна в Happ: " + root.subscriptionName)
                            color: Theme.dim
                            font.family: Theme.mono
                            font.pixelSize: 10 * root.s
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: subToggleBtn
                        visible: root.running && root.isSingularity && root.allServers.length > 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: subToggleTxt.implicitWidth + 12 * root.s
                        implicitHeight: 22 * root.s
                        radius: 5 * root.s
                        color: subToggleArea.containsMouse
                            ? Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.10)
                            : "transparent"
                        border.width: 1
                        border.color: Theme.hair

                        Text {
                            id: subToggleTxt
                            anchors.centerIn: parent
                            text: root.singularityExpanded ? "Скрыть" : "Серверы"
                            color: Theme.dim
                            font.family: Theme.mono
                            font.pixelSize: 10 * root.s
                        }

                        MouseArea {
                            id: subToggleArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.singularityExpanded = !root.singularityExpanded
                        }
                    }
                }

                // Category filter row for Singularity servers
                Row {
                    visible: root.running && root.isSingularity && root.singularityExpanded && root.allServers.length > 0
                    width: parent.width
                    spacing: 5 * root.s

                    FilterPill { key: "home"; label: "Wi-Fi" }
                    FilterPill { key: "nl"; label: "NL" }
                    FilterPill { key: "auto"; label: "Авто" }
                    FilterPill { key: "lte"; label: "LTE" }
                    FilterPill { key: "all"; label: "Все" }
                }

                // Scrollable Singularity server list
                ListView {
                    id: serverList
                    visible: root.running && root.isSingularity && root.singularityExpanded && root.filteredServers.length > 0
                    width: parent.width
                    height: Math.min(contentHeight, 210 * root.s)
                    clip: true
                    spacing: 3 * root.s
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredServers

                    delegate: Rectangle {
                        id: srvRow
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: Boolean(modelData && modelData.active)
                        readonly property bool isLive: isSelected && root.connected

                        width: serverList.width
                        height: 28 * root.s
                        radius: 5 * root.s
                        color: {
                            if (srvRow.isLive)
                                return Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18);
                            if (srvArea.pressed)
                                return Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24);
                            if (srvArea.containsMouse)
                                return Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.08);
                            return "transparent";
                        }
                        border.width: srvRow.isLive ? 1 : 0
                        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)

                        Row {
                            anchors.left: parent.left
                            anchors.right: shortBadge.left
                            anchors.leftMargin: 8 * root.s
                            anchors.rightMargin: 6 * root.s
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6 * root.s

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6 * root.s
                                height: 6 * root.s
                                radius: width / 2
                                color: srvRow.isLive
                                    ? Theme.accent
                                    : (srvRow.isSelected ? Theme.gold : Qt.rgba(Theme.dim.r, Theme.dim.g, Theme.dim.b, 0.35))
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 14 * root.s
                                text: srvRow.modelData ? String(srvRow.modelData.name || "") : ""
                                color: srvRow.isLive ? Theme.bright : (srvArea.containsMouse ? Theme.bright : Theme.creamMenu)
                                font.family: Theme.font
                                font.pixelSize: 11 * root.s
                                font.weight: srvRow.isLive ? Font.Bold : Font.Normal
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            id: shortBadge
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * root.s
                            anchors.verticalCenter: parent.verticalCenter
                            text: srvRow.modelData ? String(srvRow.modelData.short || "") : ""
                            color: srvRow.isLive ? Theme.accent : Theme.dim
                            font.family: Theme.mono
                            font.pixelSize: 9 * root.s
                            font.weight: srvRow.isLive ? Font.Bold : Font.Normal
                        }

                        MouseArea {
                            id: srvArea
                            anchors.fill: parent
                            enabled: !root.busy
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.service && srvRow.modelData && srvRow.modelData.name)
                                    root.service.selectServer(srvRow.modelData.name);
                            }
                        }
                    }
                }

                // Hint when Happ is currently on another subscription or not running
                Text {
                    visible: !root.running || !root.isSingularity
                    width: parent.width
                    text: !root.running
                        ? "Запустите Happ для быстрого переключения серверов Singularity VPN."
                        : "В Happ выбрана другая подписка. Откройте окно Happ, чтобы переключить на Singularity VPN."
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: 11 * root.s
                    wrapMode: Text.Wrap
                }
            }
        }

        // Footer actions: Open Happ window + Refresh
        Item {
            width: parent.width
            height: 26 * root.s

            Rectangle {
                id: openBtn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: openLbl.implicitWidth + 16 * root.s
                implicitHeight: 24 * root.s
                radius: 6 * root.s
                color: openArea.pressed
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                    : (openArea.containsMouse ? Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.10) : Theme.tileBg)
                border.width: 1
                border.color: Theme.hair

                Text {
                    id: openLbl
                    anchors.centerIn: parent
                    text: root.running ? "Открыть Happ" : "Запустить Happ"
                    color: Theme.bright
                    font.family: Theme.mono
                    font.pixelSize: 10 * root.s
                }

                MouseArea {
                    id: openArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!root.service)
                            return;
                        if (root.running)
                            root.service.openHappWindow();
                        else
                            root.service.launchHapp();
                    }
                }
            }

            Rectangle {
                id: refreshBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: refreshLbl.implicitWidth + 16 * root.s
                implicitHeight: 24 * root.s
                radius: 6 * root.s
                color: refreshArea.pressed
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                    : (refreshArea.containsMouse ? Qt.rgba(Theme.bright.r, Theme.bright.g, Theme.bright.b, 0.10) : Theme.tileBg)
                border.width: 1
                border.color: Theme.hair

                Text {
                    id: refreshLbl
                    anchors.centerIn: parent
                    text: root.busy ? "\u2026" : "Обновить"
                    color: Theme.dim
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
    }
}
