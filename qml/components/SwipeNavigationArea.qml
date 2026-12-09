import QtQuick 2.6
import Sailfish.Silica 1.0

// Full-width bottom strip that pages cards left and right with a horizontal
// swipe: left-to-right opens the previous card, right-to-left the next one.
// Short taps do nothing. The strip is placed below the scrollable card, so it
// does not steal vertical scrolling.
Item {
    id: root

    signal previousRequested()
    signal nextRequested()
    signal pressed()
    signal released()

    property real swipeThreshold: Theme.itemSizeSmall * 0.6
    property real _startX: 0
    property real _startY: 0
    property bool _pressed: false

    height: Theme.itemSizeMedium
    z: 10

    MouseArea {
        id: area

        anchors.fill: parent

        // The panel owns horizontal gestures here: keep the page content and
        // with it the system back gesture from stealing a swipe that starts on
        // the bottom panel. The page back navigation itself is blocked while
        // the panel is pressed (see CardDeck.lockPanelNavigation).
        preventStealing: true

        onPressed: {
            root._startX = mouse.x
            root._startY = mouse.y
            root._pressed = true
            root.pressed()
        }

        onReleased: {
            var wasPressed = root._pressed
            root._pressed = false
            if (wasPressed) {
                var dx = mouse.x - root._startX
                var dy = mouse.y - root._startY
                if (Math.abs(dx) > root.swipeThreshold && Math.abs(dx) > Math.abs(dy)) {
                    if (dx > 0)
                        root.previousRequested()
                    else
                        root.nextRequested()
                }
            }
            root.released()
        }

        onCanceled: {
            root._pressed = false
            root.released()
        }
    }
}
