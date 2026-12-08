pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import Quickshell

Singleton {
    id: root

    property var activeRequest: null
    property bool batteryAvailable: false
    property int batteryLevel: 0
    property bool busy: false
    property bool charging: false
    property bool connected: false
    readonly property var devices: [
        {
            "batteryAvailable": root.batteryAvailable,
            "batteryLevel": root.batteryLevel,
            "charging": root.charging,
            "connected": root.connected,
            "icon": "sports_esports",
            "id": "scuf-envision-pro",
            "name": "SCUF Envision Pro"
        }
    ]
    property bool monitoring: false
    readonly property string openLinkHubUrl: "http://127.0.0.1:27003/api/batteryStats"
    readonly property string statusText: connected ? (batteryAvailable ? "SCUF Envision Pro · "
                                                                         + batteryLevel + "%" :
                                                                         "SCUF Envision Pro connected")
                                                     + (charging ? " · Charging" : "") :
                                                     "SCUF Envision Pro disconnected"

    function applyPayload(text) {
        try {
            const response = JSON.parse(text);
            const entry = findController(response?.data);
            if (!entry || entry.Connected !== true) {
                setDisconnected();
                return;
            }

            const level = Number(entry.Level);
            const hasBattery = Number.isFinite(level) && level >= 0 && level <= 100;
            batteryAvailable = hasBattery;
            batteryLevel = hasBattery ? Math.round(level) : 0;
            charging = entry.Charging === 1 || entry.ChargingLabel === "Charging";
            connected = true;
        } catch (error) {
            setDisconnected();
        }
    }

    function findController(data) {
        if (!data || typeof data !== "object")
            return null;

        const entries = Object.values(data);
        const namedMatch = entries.find(entry => typeof entry?.Device === "string" &&
                                                 /scuf.*envision/i.test(entry.Device));
        if (namedMatch)
            return namedMatch;

        return entries.find(entry => entry?.DeviceType === 3) ?? null;
    }

    function finishRequest(request) {
        if (activeRequest !== request)
            return;

        requestTimeout.stop();
        activeRequest = null;
        busy = false;
    }

    function refresh() {
        if (busy)
            return;

        const request = new XMLHttpRequest();
        activeRequest = request;
        busy = true;
        requestTimeout.restart();

        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if (activeRequest !== request)
                return;

            finishRequest(request);
            if (request.status === 200)
                applyPayload(request.responseText);
            else
                setDisconnected();
        };

        request.open("GET", openLinkHubUrl);
        request.send();
    }

    function setDisconnected() {
        batteryAvailable = false;
        batteryLevel = 0;
        charging = false;
        connected = false;
    }

    Component.onDestruction: {
        if (activeRequest) {
            activeRequest.abort();
            activeRequest = null;
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.monitoring

        onTriggered: root.refresh()
    }

    Timer {
        id: requestTimeout

        interval: 2000
        repeat: false

        onTriggered: {
            if (!root.activeRequest)
                return;

            const request = root.activeRequest;
            root.finishRequest(request);
            request.abort();
            root.setDisconnected();
        }
    }
}
