import QtQuick 2.6
import Sailfish.Silica 1.0

// Transient error strip. It sits above page content and hides itself so a
// failed install or a missing Harpoon does not occupy the screen forever.
Rectangle {
    id: banner

    property string message: ""

    anchors {
        left: parent.left
        right: parent.right
        top: parent.top
    }
    height: label.height + 2 * Theme.paddingMedium
    color: Theme.rgba(Theme.errorColor, 0.92)
    opacity: 0
    visible: opacity > 0
    z: 100

    function show(text) {
        if (!text || text.length === 0)
            return
        banner.message = text
        banner.opacity = 1
        hideTimer.restart()
    }

    Behavior on opacity { FadeAnimation { duration: 150 } }

    Timer {
        id: hideTimer
        interval: 5000
        onTriggered: banner.opacity = 0
    }

    Label {
        id: label
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Theme.horizontalPageMargin
            rightMargin: Theme.horizontalPageMargin
        }
        text: banner.message
        color: "white"
        wrapMode: Text.Wrap
        font.pixelSize: Theme.fontSizeSmall
    }
}
