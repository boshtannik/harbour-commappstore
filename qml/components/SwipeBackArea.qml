import QtQuick 2.6
import Sailfish.Silica 1.0

// Invisible bottom-left swipe pad. Drag from left to right to go back, so the
// thumb has a reachable gesture in the same place where the floating back
// button used to be, while the card itself stays free of chrome.
Item {
    id: root

    signal triggered()

    property real swipeThreshold: Theme.itemSizeSmall * 0.6
    property real _startX: 0

    width: 2 * Theme.itemSizeSmall
    height: Theme.itemSizeSmall
    z: 10

    MouseArea {
        anchors.fill: parent

        onPressed: root._startX = mouse.x
        onReleased: {
            if (mouse.x - root._startX > root.swipeThreshold)
                root.triggered()
        }
    }
}
