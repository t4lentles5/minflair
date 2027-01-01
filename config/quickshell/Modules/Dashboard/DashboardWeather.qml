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
    property real apparent: NaN
    property real humidity: NaN
    property var forecast: []
    readonly property string temperature: formatTemperature(celsius)

    function formatTemperature(value, unit = true) {
        if (!Number.isFinite(value))
            return "";
        return Math.round(fahrenheit ? value * 1.8 + 32 : value) + "°" + (unit ? (fahrenheit ? "F" : "C") : "");
    }

    property string icon: ""
    property double nextRefresh: 0
    property var request: null

    property int desktopConsumers: 0
    readonly property bool active: configured && (desktopConsumers > 0 || AppState.isWidgetOpen("dashboard"))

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
        apparent = NaN;
        humidity = NaN;
        forecast = [];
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
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + location.latitude + "&longitude=" + location.longitude + "&current=temperature_2m,weather_code,is_day,apparent_temperature,relative_humidity_2m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=3&timezone=auto&temperature_unit=celsius");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr)
                return;

            let value = null;
            if (xhr.status === 200) {
                try {
                    value = JSON.parse(xhr.responseText);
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

    function finish(response) {
        timeout.stop();
        request = null;
        const current = response?.current;
        const value = current?.temperature_2m;
        apparent = Number.isFinite(current?.apparent_temperature) ? current.apparent_temperature : NaN;
        humidity = Number.isFinite(current?.relative_humidity_2m) ? current.relative_humidity_2m : NaN;
        const daily = response?.daily;
        const days = [];
        for (let i = 0; i < 3; i++) {
            const high = daily?.temperature_2m_max?.[i];
            const low = daily?.temperature_2m_min?.[i];
            const code = daily?.weather_code?.[i];
            const date = new Date(daily?.time?.[i] + "T12:00:00");
            if (Number.isFinite(high) && Number.isFinite(low) && Number.isFinite(code) && Number.isFinite(date.getTime()))
                days.push({ day: Qt.formatDate(date, "ddd"), icon: weatherIcon(code, true), high, low });
        }
        forecast = days;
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
