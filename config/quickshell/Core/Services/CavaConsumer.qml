import QtQuick
import qs.Core.Services

QtObject {
    required property bool active
    property bool registered: false

    function updateRegistration() {
        if (active === registered)
            return ;

        registered = active;
        CavaService.consumerCount += registered ? 1 : -1;
    }

    Component.onCompleted: updateRegistration()
    onActiveChanged: updateRegistration()
    Component.onDestruction: {
        if (registered)
            CavaService.consumerCount--;

    }
}
