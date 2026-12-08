import QtQuick 2.6
import Sailfish.Silica 1.0

// Compact floating back button with automatic hiding. Call show() to reveal it
// for two seconds, hold() while the user is dragging, and release() when the
// drag ends. Used by full app cards so their back affordance is identical.
Item {
    id: root

    signal clicked()

    property int hideInterval: 2000

    property bool _visible: true

    width: Theme.itemSizeSmall
    height: Theme.itemSizeSmall
    opacity: _visible ? 1.0 : 0.0
    enabled: _visible
    visible: opacity > 0
    z: 10

    Behavior on opacity {
        FadeAnimation { duration: 150 }
    }

    function show() {
        _visible = true
        hideTimer.restart()
    }

    function hide() {
        hideTimer.stop()
        _visible = false
    }

    function hold() {
        _visible = true
        hideTimer.stop()
    }

    function release() {
        if (_visible)
            hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: root.hideInterval
        repeat: false
        onTriggered: root._visible = false
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.rgba(Theme.highlightBackgroundColor, 0.35)

        IconButton {
            anchors.centerIn: parent
            icon.source: "image://theme/icon-m-back"
            onClicked: root.clicked()
        }
    }
}
