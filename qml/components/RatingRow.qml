import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Rating as five stars in a card, or one star in a compact list row.
// Unrated apps show "No ratings" instead of a misleading zero.
Row {
    id: root

    property real rating: -1
    property int count: 0
    property bool compact: false

    spacing: Theme.paddingSmall

    Row {
        spacing: 0
        visible: root.count > 0

        Repeater {
            model: root.compact ? 1 : 5

            Icon {
                width: Theme.iconSizeSmall
                height: Theme.iconSizeSmall
                source: "image://theme/icon-s-favorite"
                color: Theme.highlightColor
                opacity: root.compact ? 1.0
                                   : (index < Math.round(root.rating) ? 1.0 : 0.18)
            }
        }
    }

    Label {
        visible: root.count > 0
        text: root.rating.toFixed(1)
        color: Theme.highlightColor
        font.pixelSize: Theme.fontSizeSmall
        anchors.verticalCenter: parent.verticalCenter
    }

    Label {
        visible: root.count > 0
        text: "(" + Labels.ratingCount(root.count) + ")"
        color: Theme.secondaryColor
        font.pixelSize: Theme.fontSizeExtraSmall
        anchors.verticalCenter: parent.verticalCenter
    }

    Label {
        visible: root.count === 0
        text: Labels.noRatings()
        color: Theme.secondaryColor
        font.pixelSize: Theme.fontSizeExtraSmall
        anchors.verticalCenter: parent.verticalCenter
    }
}
