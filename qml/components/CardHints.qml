import QtQuick 2.6
import QtGraphicalEffects 1.0
import Sailfish.Silica 1.0
import "."

// One gesture-hint session on a card: the bottom panel pages cards left and
// right. The virtual finger slides along the panel, so the hint points at the
// exact place to touch. A single tap closes the session; it never hides by
// itself, so a one-show chain stays one show.
Item {
    id: root

    anchors.fill: parent

    property bool active: false
    property bool canSwipe: false
    property int stage: 0

    function start() {
        if (!active || stage !== 0 || !canSwipe || !Hints.pending)
            return

        Hints.markShown()
        stage = 1
        swipeStage.start()
    }

    function close() {
        swipeStage.stop()
        stage = 0
    }

    function cancel() {
        if (stage !== 0)
            close()
    }

    // Full-width hint background: a vertical gradient that starts at the very
    // bottom of the screen and fades upwards, so it lies under the virtual
    // finger and under the hint text without any separate background rectangle
    // or hard edge. Fills the whole width. Nothing else is drawn behind the
    // finger or the text, so there is no second rectangle to fight with.
    Item {
        id: hintBackdrop

        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
        }
        height: 2 * Theme.itemSizeMedium
        visible: root.stage === 1
        z: 50

        LinearGradient {
            id: hintGradient

            anchors.fill: parent
            start: Qt.point(0, height)
            end: Qt.point(0, 0)

            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.rgba(Theme.highlightDimmerColor, 0.92) }
                GradientStop { position: 1.0; color: Theme.rgba(Theme.highlightDimmerColor, 0.35) }
            }
        }
    }

    // Touches only control the hint while it is on screen. The layer stops
    // above the bottom panel band, so horizontal swipes there are handled by
    // the bottom navigation area instead of being turned into a page back.
    MouseArea {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            bottomMargin: Theme.itemSizeMedium
        }
        enabled: root.stage !== 0
        z: 500
        onPressed: root.close()
    }

    Item {
        id: swipeStage

        anchors.fill: parent
        visible: root.stage === 1
        z: 300

        property bool running: false

        function start() {
            running = true
            leftHint.start()
        }

        function stop() {
            running = false
            leftHint.stop()
            rightHint.stop()
            cycle.stop()
        }

        // Virtual finger layer: sits over the hint gradient, inside the swipe
        // zone directly above the bottom panel.
        Item {
            id: fingerLayer

            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: Theme.itemSizeMedium
            z: 60

            TouchInteractionHint {
                id: leftHint

                parent: fingerLayer
                width: Theme.itemSizeMedium
                height: Theme.itemSizeMedium
                direction: TouchInteraction.Left
                interactionMode: TouchInteraction.Swipe
                loops: 1

                onRunningChanged: {
                    if (!running && swipeStage.running && root.stage === 1)
                        rightHint.start()
                }
            }

            TouchInteractionHint {
                id: rightHint

                parent: fingerLayer
                width: Theme.itemSizeMedium
                height: Theme.itemSizeMedium
                direction: TouchInteraction.Right
                interactionMode: TouchInteraction.Swipe
                loops: 1

                onRunningChanged: {
                    if (!running && swipeStage.running && root.stage === 1)
                        cycle.restart()
                }
            }

            Timer {
                id: cycle

                interval: 500
                repeat: false
                onTriggered: {
                    if (swipeStage.running && root.stage === 1)
                        leftHint.start()
                }
            }
        }

        // Hint label, placed directly above the hint gradient.
        InteractionHintLabel {
            id: hintLabel

            width: parent.width
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.itemSizeMedium
            text: Labels.cardNavHint()
            // The hint background is the gradient we paint ourselves (from the
            // bottom of the screen, under the finger and the text). The Silica
            // InteractionHintLabel carries its own background rectangle and its
            // own gradient on top of it, which showed up as a rectangle sitting
            // on our gradient and a second gradient above the text - disable it.
            backgroundColor: "transparent"
            opacity: root.stage === 1 ? 1.0 : 0.0
            visible: opacity > 0
            z: 100

            Behavior on opacity { FadeAnimation { duration: 250 } }
        }
    }
}
