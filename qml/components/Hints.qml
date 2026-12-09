pragma Singleton
import QtQuick 2.6
import Nemo.Configuration 1.0

// How many times the card-navigation hint has been shown. The single hint
// explains that the bottom panel pages cards left and right; it counts as one
// show and a tap closes it.
Item {
    id: root

    // The hint is shown repeatedly while testing the new hint.
    readonly property int maxShows: 3

    property int showCount: 0
    readonly property bool pending: showCount < maxShows

    visible: false
    width: 0
    height: 0

    ConfigurationGroup {
        path: "/apps/harbour-commappstore"

        ConfigurationValue {
            id: showValue
            key: "/cardHintShows"
            defaultValue: 0
        }
    }

    Component.onCompleted: {
        var stored = Number(showValue.value)
        if (isNaN(stored))
            stored = 0
        showCount = Math.max(0, Math.min(maxShows, stored))
    }

    function markShown() {
        if (showCount >= maxShows)
            return
        showCount = showCount + 1
        showValue.value = showCount
        showValue.sync()
    }

    function reset() {
        showCount = 0
        showValue.value = 0
        showValue.sync()
    }
}
