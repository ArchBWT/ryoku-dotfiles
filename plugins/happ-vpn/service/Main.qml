pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// service/Main.qml polls `bin/happ-ctl` for Happ VPN state (connection, active
// server, USA/Netherlands quick targets, and Singularity VPN servers) and runs
// explicit click actions (connect/disconnect, select server, open Happ window).
Item {
    id: svc

    property var pluginApi
    readonly property var settings: pluginApi ? pluginApi.pluginSettings : null

    // User settings (always behind defaults per R5).
    readonly property bool showLabel: (settings && settings.showLabel !== undefined) ? Boolean(settings.showLabel) : true
    readonly property string iconTone: (settings && settings.iconTone) ? String(settings.iconTone) : "accent"
    readonly property string usaMatch: (settings && settings.usaMatch && String(settings.usaMatch).trim().length > 0)
        ? String(settings.usaMatch).trim()
        : "США"
    readonly property string nlMatch: (settings && settings.nlMatch && String(settings.nlMatch).trim().length > 0)
        ? String(settings.nlMatch).trim()
        : "Нидерланды"
    readonly property int pollSeconds: {
        var s = (settings && settings.pollSeconds !== undefined) ? Number(settings.pollSeconds) : 5;
        return Math.max(2, Math.min(60, isNaN(s) ? 5 : Math.round(s)));
    }

    // Live state
    property bool loaded: false
    property bool running: false
    property bool connected: false
    property bool busy: false
    property string errorText: ""
    property string statusLabel: "Happ"
    property string currentServer: ""
    property string shortTag: "Happ"
    property string activeTransport: ""
    property int fetchedAt: 0

    // Subscription state
    property string subscriptionName: "Singularity VPN"
    property bool isSingularity: false
    property string singularityName: "Singularity VPN"
    property int singularityCount: 0
    property string singularityUpdated: ""

    // Quick targets: USA & Netherlands
    property bool usaAvailable: false
    property bool usaActive: false
    property int usaMenuId: 0
    property string usaServerName: ""

    property bool nlAvailable: false
    property bool nlActive: false
    property int nlMenuId: 0
    property string nlServerName: ""
    property var nlVariants: []

    // All servers in the active subscription (Singularity VPN)
    property var servers: []

    property bool _initialFetched: false

    function _ctlPath() {
        return (svc.pluginApi && svc.pluginApi.pluginDir)
            ? (svc.pluginApi.pluginDir + "/bin/happ-ctl")
            : "";
    }

    function _baseArgs(action, target) {
        var path = svc._ctlPath();
        if (!path)
            return [];
        var args = [path, action];
        if (target !== undefined && target !== null && String(target).length > 0)
            args.push(String(target));
        args.push("--usa", svc.usaMatch, "--nl", svc.nlMatch);
        return args;
    }

    function _runCtl(action, target, markBusy) {
        var args = svc._baseArgs(action, target);
        if (args.length === 0)
            return;
        if (ctlProc.running) {
            if (!markBusy)
                return;
            // Queue the latest explicit user action if a background poll is in flight.
            svc._queuedArgs = args;
            return;
        }
        if (markBusy)
            svc.busy = true;
        ctlProc.command = args;
        ctlProc.running = true;
    }

    property var _queuedArgs: []

    function refresh() {
        svc._runCtl("status", "", false);
    }

    function toggleConnection() {
        svc._runCtl("toggle", "", true);
    }

    function selectUsa() {
        svc._runCtl("select", "usa", true);
    }

    function selectNl() {
        svc._runCtl("select", "nl", true);
    }

    function selectServer(serverName) {
        if (!serverName)
            return;
        svc._runCtl("select", String(serverName), true);
    }

    function openHappWindow() {
        svc._runCtl("show", "", false);
    }

    function launchHapp() {
        svc._runCtl("launch", "", true);
    }

    function _applyPayload(raw) {
        var text = String(raw || "").trim();
        if (!text) {
            svc.errorText = "Пустой ответ от happ-ctl";
            return;
        }
        try {
            var data = JSON.parse(text);
            if (!data || !data.ok) {
                svc.errorText = (data && data.error) ? String(data.error) : "Не удалось получить статус Happ";
                return;
            }
            svc.running = Boolean(data.running);
            svc.connected = Boolean(data.connected);
            svc.statusLabel = data.statusLabel ? String(data.statusLabel) : (svc.connected ? "Connected" : "Disconnected");
            svc.currentServer = data.currentServer ? String(data.currentServer) : "";
            svc.shortTag = data.shortTag ? String(data.shortTag) : (svc.connected ? "VPN" : "Off");
            svc.activeTransport = data.activeTransport ? String(data.activeTransport) : "";
            svc.fetchedAt = Number(data.fetchedAt || Math.floor(Date.now() / 1000));

            var sub = data.subscription || {};
            svc.subscriptionName = sub.activeName ? String(sub.activeName) : "Singularity VPN";
            svc.isSingularity = Boolean(sub.isSingularity);
            svc.singularityName = sub.singularityName ? String(sub.singularityName) : "Singularity VPN";
            svc.singularityCount = Number(sub.singularityCount || 0);
            svc.singularityUpdated = sub.singularityUpdated ? String(sub.singularityUpdated) : "";

            var quick = data.quick || {};
            var usa = quick.usa || {};
            svc.usaAvailable = Boolean(usa.available);
            svc.usaActive = Boolean(usa.active);
            svc.usaMenuId = Number(usa.id || 0);
            svc.usaServerName = usa.name ? String(usa.name) : "";

            var nl = quick.nl || {};
            svc.nlAvailable = Boolean(nl.available);
            svc.nlActive = Boolean(nl.active);
            svc.nlMenuId = Number(nl.id || 0);
            svc.nlServerName = nl.name ? String(nl.name) : "";
            svc.nlVariants = Array.isArray(nl.variants) ? nl.variants : [];

            svc.servers = Array.isArray(data.servers) ? data.servers : [];
            svc.errorText = data.error ? String(data.error) : "";
            svc.loaded = true;
        } catch (e) {
            svc.errorText = "Ошибка разбора ответа: " + String(e);
        }
    }

    onPluginApiChanged: {
        if (svc.pluginApi && !svc._initialFetched) {
            svc._initialFetched = true;
            svc.refresh();
        }
    }

    Process {
        id: ctlProc
        stdout: StdioCollector {
            onStreamFinished: {
                svc.busy = false;
                svc._applyPayload(this.text);
                if (svc._queuedArgs && svc._queuedArgs.length > 0) {
                    var next = svc._queuedArgs;
                    svc._queuedArgs = [];
                    svc.busy = true;
                    ctlProc.command = next;
                    ctlProc.running = true;
                }
            }
        }
        onExited: function(code, status) {
            if (svc.busy)
                svc.busy = false;
        }
    }

    Timer {
        id: pollTimer
        interval: (svc.pluginApi && svc.pluginApi.panelOpen)
            ? Math.min(3000, svc.pollSeconds * 1000)
            : (svc.pollSeconds * 1000)
        running: svc.pluginApi !== null && svc.pluginApi !== undefined
        repeat: true
        onTriggered: svc.refresh()
    }
}
