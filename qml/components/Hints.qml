pragma Singleton
import QtQuick 2.6
import Nemo.Configuration 1.0

// How many times each gesture hint has been shown. Hints are shown a couple of
// times and then never again, but the counter remembers partial progress.
Item {
    id: root

    readonly property int maxShows: 2

    property int swipeShown: 0
    property int backShown: 0

    readonly property bool swipePending: swipeShown < maxShows
    readonly property bool backPending: backShown < maxShows

    visible: false
    width: 0
    height: 0

    ConfigurationGroup {
        path: "/apps/harbour-commappstore"

        ConfigurationValue {
            id: swipeValue
            key: "/swipeHintCount"
            defaultValue: 0
        }
        ConfigurationValue {
            id: backValue
            key: "/backHintCount"
            defaultValue: 0
        }
    }

    Component.onCompleted: {
        swipeShown = Math.max(0, Math.min(maxShows, Number(swipeValue.value) || 0))
        backShown = Math.max(0, Math.min(maxShows, Number(backValue.value) || 0))
    }

    function markSwipeShown() {
        if (swipeShown >= maxShows)
            return
        swipeShown = swipeShown + 1
        swipeValue.value = swipeShown
        swipeValue.sync()
    }

    function markBackShown() {
        if (backShown >= maxShows)
            return
        backShown = backShown + 1
        backValue.value = backShown
        backValue.sync()
    }
}
