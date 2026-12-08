import QtQuick 2.6
import Sailfish.Silica 1.0

// Gesture hint for the back swipe: a finger swiping left to right in the
// bottom-left zone plus a one-line label. Fill the page with it and call
// start(); the animation loops until stop() is called, normally on a touch.
Item {
    id: root

    signal finished()

    property bool running: false

    z: 100

    function start() {
        if (running)
            return
        running = true
        hint.start()
    }

    function stop() {
        if (!running)
            return
        running = false
        hint.stop()
        finished()
    }

    Item {
        id: zone

        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: Theme.paddingMedium
            bottomMargin: Theme.paddingMedium
        }
        width: 2 * Theme.itemSizeSmall
        height: Theme.itemSizeSmall

        TouchInteractionHint {
            id: hint

            width: Theme.iconSizeMedium
            height: Theme.iconSizeMedium
            direction: TouchInteraction.Right
            interactionMode: TouchInteraction.Swipe
            loops: Animation.Infinite
        }
    }

    InteractionHintLabel {
        width: parent.width
        // Keep the text clear of the finger animation and the swipe zone.
        anchors {
            bottom: parent.bottom
            bottomMargin: Theme.itemSizeSmall + Theme.paddingMedium
        }
        text: Labels.backHint()
        opacity: root.running ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity { FadeAnimation { duration: 250 } }
    }
}
