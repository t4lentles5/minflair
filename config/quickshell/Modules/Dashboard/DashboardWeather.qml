pragma Singleton
import QtQuick
import qs.Core.Services

Item {
    id: root

    readonly property var location: SettingsService.weatherLocation
    readonly property string city: location?.name || ""
    readonly property bool configured: city !== "" && Number.isFinite(location.latitude)
        && Number.isFinite(location.longitude) && Math.abs(location.latitude) <= 90 && Math.abs(location.longitude) <= 180
    readonly property bool fahrenheit: SettingsService.temperatureUnit === "fahrenheit"
        || (SettingsService.temperatureUnit === "system" && Qt.locale().measurementSystem === Locale.ImperialUSSystem)
    property real celsius: NaN
    readonly property string temperature: {
        if (!Number.isFinite(celsius))
            return "";

        return fahrenheit ? Math.round(celsius * 1.8 + 32) + "°F" : Math.round(celsius) + "°C";
    }
    property string icon: ""
    property double nextRefresh: 0
    property var request: null

    readonly property bool active: configured && AppState.isWidgetOpen("dashboard")

    onActiveChanged: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)

    onLocationChanged: {
        const pending = request;
        if (pending) {
            timeout.stop();
            request = null;
            pending.abort();
        }
        celsius = NaN;
        icon = "";
        nextRefresh = 0;
        Qt.callLater(refresh);
    }

    function refresh() {
        refreshTimer.stop();
        if (!active || request)
            return;

        const remaining = nextRefresh - Date.now();
        if (remaining > 0) {
            refreshTimer.interval = Math.min(remaining, 30 * 60000);
            refreshTimer.start();
            return;
        }

        const xhr = new XMLHttpRequest();
        request = xhr;
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + location.latitude + "&longitude=" + location.longitude + "&current=temperature_2m,weather_code,is_day&temperature_unit=celsius");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr)
                return;

            let value = null;
            if (xhr.status === 200) {
                try {
                    value = JSON.parse(xhr.responseText).current;
                } catch (error) {
                    console.warn("Dashboard weather: invalid response");
                }
            }
            root.finish(value);
        };
        timeout.restart();
        xhr.send();
    }

    function weatherIcon(code, daytime) {
        if (code <= 1)
            return daytime ? "sun" : "moon-stars";
        if (code <= 3)
            return "cloud";
        if (code === 45 || code === 48)
            return "cloud-fog";
        if (code >= 95)
            return "cloud-storm";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "cloud-snow";
        return "cloud-rain";
    }

    function finish(current) {
        timeout.stop();
        request = null;
        const value = current?.temperature_2m;
        icon = Number.isFinite(current?.weather_code) ? weatherIcon(current.weather_code, current.is_day) : "";
        celsius = Number.isFinite(value) ? value : NaN;
        nextRefresh = Date.now() + (temperature ? 30 : 5) * 60000;
        Qt.callLater(refresh);
    }

    Timer {
        id: timeout

        interval: 10000
        onTriggered: {
            const pending = root.request;
            root.finish(null);
            pending.abort();
        }
    }

    Timer {
        id: refreshTimer

        onTriggered: root.refresh()
    }
}
