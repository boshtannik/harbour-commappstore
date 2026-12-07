import QtQuick 2.6

// Deferred call helper for the Qt version used by Sailfish OS 5.1.
//
// Qt.callLater() does not exist in Qt 5.6, so a zero-interval Timer is the
// portable way to run code after the current event loop iteration. Call
// `defer.defer(function () { ... })` from pages that need to mutate the page
// stack or focus a field after a page or mode becomes active.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    property var _action

    function defer(action) {
        _action = action
        timer.restart()
    }

    Timer {
        id: timer
        interval: 0
        repeat: false

        onTriggered: {
            var action = root._action
            root._action = null
            if (action)
                action()
        }
    }
}
