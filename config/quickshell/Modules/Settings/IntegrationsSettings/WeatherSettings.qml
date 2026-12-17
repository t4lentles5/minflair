import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppGroup {
    id: root

    title: "Dashboard Weather"
    showDividers: false
    contentSpacing: Constants.sizeSm

    property var request: null
    property var results: []
    property string message: ""

    function cancelSearch() {
        timeout.stop();
        const pending = request;
        request = null;
        if (pending)
            pending.abort();
    }

    function search() {
        const query = cityField.text.trim();
        if (query.length < 2 || request)
            return;

        results = [];
        message = "";
        const xhr = new XMLHttpRequest();
        request = xhr;
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=5&name=" + encodeURIComponent(query)
            + "&language=" + encodeURIComponent(Qt.locale().name.split("_")[0]));
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr)
                return;

            timeout.stop();
            root.request = null;
            try {
                if (xhr.status !== 200)
                    throw new Error("Search unavailable");

                root.results = JSON.parse(xhr.responseText).results || [];
                if (root.results.length === 0)
                    root.message = "No matching cities found.";
            } catch (error) {
                root.message = "Could not search for cities. Try again.";
            }
        };
        timeout.start();
        xhr.send();
    }

    function selectLocation(place) {
        cancelSearch();
        SettingsService.weatherLocation = place ? {
            name: place.name,
            label: locationLabel(place),
            latitude: place.latitude,
            longitude: place.longitude
        } : null;
        cityField.text = "";
        results = [];
        message = "";
    }

    function locationLabel(place) {
        return [place.name, place.admin1, place.country].filter((part, index, parts) => part && parts.indexOf(part) === index).join(", ");
    }

    Component.onDestruction: cancelSearch()

    Timer {
        id: timeout
        interval: 10000
        onTriggered: {
            root.cancelSearch();
            root.message = "City search timed out. Try again.";
        }
    }

    ThemedSelect {
        readonly property var units: ["celsius", "fahrenheit", "system"]

        label: "Temperature unit"
        model: ["Celsius (°C)", "Fahrenheit (°F)", "System default"]
        currentIndex: units.indexOf(SettingsService.temperatureUnit)
        onActivated: index => SettingsService.temperatureUnit = units[index]
    }

    RowLayout {
        Layout.fillWidth: true

        ThemedText {
            Layout.fillWidth: true
            text: SettingsService.weatherLocation?.label || "Weather is off. Choose a city to enable it."
            wrapMode: Text.WordWrap
        }

        ThemedButton {
            visible: !!SettingsService.weatherLocation
            text: "Disable"
            onClicked: root.selectLocation(null)
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Constants.sizeXs

        RowLayout {
            Layout.fillWidth: true

            ThemedTextField {
                id: cityField

                placeholderText: "Search for a city with Open-Meteo"
                showSubmitHint: false
                textField.onAccepted: root.search()
                onTextChanged: {
                    root.cancelSearch();
                    root.results = [];
                    root.message = "";
                }
            }

            ThemedButton {
                text: root.request ? "Searching…" : "Search"
                disabled: !!root.request || cityField.text.trim().length < 2
                onClicked: root.search()
            }
        }

        ThemedText {
            visible: root.message !== ""
            text: root.message
        }

        Repeater {
            model: root.results

            ThemedButton {
                required property var modelData
                Layout.fillWidth: true
                text: root.locationLabel(modelData)
                onClicked: root.selectLocation(modelData)
            }
        }
    }
}
