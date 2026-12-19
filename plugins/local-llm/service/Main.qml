pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// service/Main.qml polls `bin/llm-ctl` for local llama.cpp status and resource
// usage (VRAM, RAM, CPU, GPU telemetry) and dispatches explicit Force ON / OFF
// actions via the on-demand proxy at 127.0.0.1:8080.
Item {
    id: svc

    property var pluginApi
    readonly property var settings: pluginApi ? pluginApi.pluginSettings : null

    // User settings (always behind defaults per R5).
    readonly property string barDisplay: (settings && settings.barDisplay) ? String(settings.barDisplay) : "vram"
    readonly property string iconTone: (settings && settings.iconTone) ? String(settings.iconTone) : "accent"
    readonly property int pollSeconds: {
        var s = (settings && settings.pollSeconds !== undefined) ? Number(settings.pollSeconds) : 3;
        return Math.max(2, Math.min(30, isNaN(s) ? 3 : Math.round(s)));
    }
    readonly property bool panelOpen: pluginApi ? Boolean(pluginApi.panelOpen) : false

    // Live state
    property bool loaded: false
    property bool running: false
    property bool starting: false
    property bool ready: false
    property bool busy: false
    property string errorText: ""

    property string modelName: "qwen3-coder-30b"
    property int ctxSize: 32768
    property int pid: 0
    property int activeRequests: 0
    property real uptimeSeconds: 0
    property real idleSeconds: 0
    property real idleLimitSeconds: 180

    // Resource metrics
    property real vramMib: 0
    property real vramTotalMib: 0
    property real gpuUsedMib: 0
    property real gpuUtilPct: 0
    property real gpuTempC: 0
    property real gpuPowerW: 0
    property real gpuPowerLimitW: 0
    property real ramMib: 0
    property real swapMib: 0
    property real ramTotalMib: 0
    property real cpuPct: 0
    property int fetchedAt: 0

    property bool _initialFetched: false
    property var _queuedArgs: []
    property bool _queuedBusy: false

    function formatGiB(mib) {
        var v = Number(mib || 0);
        if (!isFinite(v) || v <= 0)
            return "0M";
        if (v < 1024)
            return Math.round(v) + "M";
        var gib = v / 1024.0;
        return (gib >= 10 ? gib.toFixed(1) : gib.toFixed(1)) + "G";
    }

    function formatGiBRu(mib) {
        var v = Number(mib || 0);
        if (!isFinite(v) || v <= 0)
            return "0 МБ";
        if (v < 1024)
            return Math.round(v) + " МБ";
        return (v / 1024.0).toFixed(1) + " ГБ";
    }

    function formatCtx(tokens) {
        var t = Number(tokens || 0);
        if (!isFinite(t) || t <= 0)
            return "";
        if (t >= 1024)
            return Math.round(t / 1024) + "k";
        return String(Math.round(t));
    }

    function formatDuration(sec) {
        var total = Math.max(0, Math.round(Number(sec || 0)));
        if (total < 60)
            return total + "с";
        var mins = Math.floor(total / 60);
        var rem = total % 60;
        if (mins < 60)
            return mins + "м " + (rem < 10 ? "0" : "") + rem + "с";
        var hours = Math.floor(mins / 60);
        var remMins = mins % 60;
        return hours + "ч " + (remMins < 10 ? "0" : "") + remMins + "м";
    }

    function _ctlArgs(action) {
        if (!svc.pluginApi || !svc.pluginApi.pluginDir)
            return [];
        var args = [svc.pluginApi.pluginDir + "/bin/llm-ctl", action];
        if (svc.pluginApi.stateDir && String(svc.pluginApi.stateDir).length > 0) {
            args.push("--state-dir", String(svc.pluginApi.stateDir));
        }
        return args;
    }

    function _runCtl(action, markBusy) {
        var args = svc._ctlArgs(action);
        if (args.length === 0)
            return;
        if (ctlProc.running) {
            if (!markBusy)
                return;
            svc._queuedArgs = args;
            svc._queuedBusy = true;
            return;
        }
        if (markBusy)
            svc.busy = true;
        ctlProc.command = args;
        ctlProc.running = true;
    }

    function refresh() {
        svc._runCtl("status", false);
    }

    function startModel() {
        svc.errorText = "";
        svc._runCtl("start", true);
    }

    function stopModel() {
        svc.errorText = "";
        svc._runCtl("stop", true);
    }

    function _applyPayload(raw) {
        var text = String(raw || "").trim();
        if (!text) {
            svc.errorText = "Пустой ответ от llm-ctl";
            return;
        }
        try {
            var data = JSON.parse(text);
            if (!data)
                return;

            svc.running = Boolean(data.running);
            svc.starting = Boolean(data.starting);
            svc.ready = Boolean(data.ready);
            svc.pid = Number(data.pid || 0);
            if (data.modelName)
                svc.modelName = String(data.modelName);
            if (data.ctxSize !== undefined && Number(data.ctxSize) > 0)
                svc.ctxSize = Number(data.ctxSize);

            svc.activeRequests = Number(data.activeRequests || 0);
            svc.uptimeSeconds = Number(data.uptimeSeconds || 0);
            svc.idleSeconds = Number(data.idleSeconds || 0);
            if (data.idleLimitSeconds !== undefined && Number(data.idleLimitSeconds) > 0)
                svc.idleLimitSeconds = Number(data.idleLimitSeconds);

            svc.vramMib = Number(data.vramMib || 0);
            svc.vramTotalMib = Number(data.vramTotalMib || 0);
            svc.gpuUsedMib = Number(data.gpuUsedMib || 0);
            svc.gpuUtilPct = Number(data.gpuUtilPct || 0);
            svc.gpuTempC = Number(data.gpuTempC || 0);
            svc.gpuPowerW = Number(data.gpuPowerW || 0);
            svc.gpuPowerLimitW = Number(data.gpuPowerLimitW || 0);

            svc.ramMib = Number(data.ramMib || 0);
            svc.swapMib = Number(data.swapMib || 0);
            svc.ramTotalMib = Number(data.ramTotalMib || 0);
            svc.cpuPct = Number(data.cpuPct || 0);

            svc.fetchedAt = Number(data.fetchedAt || Math.floor(Date.now() / 1000));
            svc.loaded = true;
            svc.errorText = data.error ? String(data.error) : "";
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
                svc._applyPayload(this.text);
            }
        }
        onExited: function(code, status) {
            if (svc._queuedArgs && svc._queuedArgs.length > 0) {
                var nextArgs = svc._queuedArgs;
                var nextBusy = svc._queuedBusy;
                svc._queuedArgs = [];
                svc._queuedBusy = false;
                svc.busy = nextBusy;
                ctlProc.command = nextArgs;
                ctlProc.running = true;
                return;
            }
            svc.busy = false;
        }
    }

    Timer {
        id: pollTimer
        interval: (svc.starting || svc.panelOpen) ? 1500 : (svc.pollSeconds * 1000)
        running: svc.pluginApi !== null && svc.pluginApi !== undefined
        repeat: true
        onTriggered: svc.refresh()
    }
}
