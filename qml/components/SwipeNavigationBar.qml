import QtQuick 2.6
import QtGraphicalEffects 1.0
import Sailfish.Silica 1.0

// Bottom affordance for card paging. The gradient is symmetric with accents on
// both edges, and a chevron sits on each side to make both swipe directions
// discoverable. It never takes touches. Call flash() to show it for a moment.
Item {
    id: root

    property string text: ""
    property string previousIconSource: "image://theme/icon-m-previous"
    property string nextIconSource: "image://theme/icon-m-next"
    property int flashDuration: 500
    property int extraBottomSpace: 0
    // When false the bar is not shown at all (for example a single-card page
    // where there is nothing to page to).
    property bool available: true
    // After the flash the bar does not disappear completely: it stays as a
    // barely visible affordance so paging is always discoverable.
    property real settleOpacity: 0.25
    property color baseColor: Theme.rgba(Theme.highlightDimmerColor, 0.92)

    readonly property real contentHeight: Math.max(Theme.iconSizeSmall,
                                                   label.implicitHeight)
                                            + 2 * Theme.paddingMedium
    // The bar must be at least as tall as the card hint rectangle so the
    // navigation panel and the hint rectangle share the same height.
    height: Math.max(contentHeight, Theme.itemSizeMedium) + extraBottomSpace
    opacity: settleOpacity
    visible: available && opacity > 0

    function flash() {
        fadeOut.stop()
        opacity = 1.0
        hideTimer.restart()
    }

    function settle() {
        hideTimer.stop()
        fadeOut.stop()
        opacity = settleOpacity
    }

    function hideNow() {
        hideTimer.stop()
        fadeOut.stop()
        opacity = 0.0
    }

    // Mirror-symmetric gradient: dense at both edges, lighter in the middle so
    // the label stays readable while both chevrons sit on the dense parts.
    LinearGradient {
        anchors.fill: parent
        start: Qt.point(0, 0)
        end: Qt.point(width, 0)

        gradient: Gradient {
            GradientStop { position: 0.0; color: root.baseColor }
            GradientStop { position: 0.2; color: root.baseColor }
            GradientStop {
                position: 0.5
                color: Theme.rgba(Theme.highlightDimmerColor, 0.5)
            }
            GradientStop { position: 0.8; color: root.baseColor }
            GradientStop { position: 1.0; color: root.baseColor }
        }
    }

    Icon {
        id: previousArrow

        anchors {
            left: parent.left
            leftMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: -root.extraBottomSpace / 2
        }
        visible: root.previousIconSource.length > 0
        width: Theme.iconSizeSmall
        height: Theme.iconSizeSmall
        source: root.previousIconSource
        color: Theme.primaryColor
    }

    Icon {
        id: nextArrow

        anchors {
            right: parent.right
            rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: -root.extraBottomSpace / 2
        }
        visible: root.nextIconSource.length > 0
        width: Theme.iconSizeSmall
        height: Theme.iconSizeSmall
        source: root.nextIconSource
        color: Theme.primaryColor
    }

    Label {
        id: label

        anchors {
            left: previousArrow.visible ? previousArrow.right : parent.left
            leftMargin: previousArrow.visible
                       ? Theme.paddingMedium : Theme.horizontalPageMargin
            right: nextArrow.visible ? nextArrow.left : parent.right
            rightMargin: nextArrow.visible
                         ? Theme.paddingMedium : Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: -root.extraBottomSpace / 2
        }
        text: root.text
        horizontalAlignment: Text.AlignHCenter
        color: Theme.primaryColor
        font.pixelSize: Theme.fontSizeMedium
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    NumberAnimation {
        id: fadeOut
        target: root
        property: "opacity"
        to: root.settleOpacity
        duration: 180
    }

    Timer {
        id: hideTimer
        interval: root.flashDuration
        repeat: false
        onTriggered: fadeOut.start()
    }
}
