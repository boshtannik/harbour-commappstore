import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Compact square app card for the horizontal Featured row on Home.
// It shows only the icon, the name and the rating, arranged as one column
// that is centered vertically inside the card.
Item {
    id: root

    property var appData: ({})
    property int cardSize: Math.round(Theme.itemSizeExtraLarge * 1.2)

    signal activated()

    readonly property real ratingValue: (!appData
                                          || appData.rating === null
                                          || appData.rating === undefined)
                                         ? -1 : Number(appData.rating)
    readonly property bool hasRating: (appData && appData.ratings) > 0
                                      && ratingValue >= 0

    width: cardSize
    height: cardSize

    Rectangle {
        id: card

        anchors.fill: parent
        radius: Theme.paddingLarge
        color: cardMouse.pressed
               ? Theme.rgba(Theme.highlightBackgroundColor,
                            Theme.highlightBackgroundOpacity)
               : Theme.rgba(Theme.primaryColor, 0.055)
        border.width: 1
        border.color: Theme.rgba(Theme.primaryColor, cardMouse.pressed ? 0.0 : 0.10)

        MouseArea {
            id: cardMouse

            anchors.fill: parent
            onClicked: root.activated()
        }

        Column {
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: Theme.paddingMedium
                rightMargin: Theme.paddingMedium
            }
            spacing: Theme.paddingSmall

            PlaceholderIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: root.appData.name || ""
                iconUrl: root.appData.icon_url || ""
                size: Math.round(root.cardSize * 0.36)
            }

            Label {
                width: parent.width
                // Reserve two lines so the icon and rating line up across cards
                // whether the name is short or wraps.
                height: Math.round(root.cardSize * 0.28)
                text: root.appData.name || ""
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theme.fontSizeSmall
                maximumLineCount: 2
                wrapMode: Text.WordWrap
                truncationMode: TruncationMode.Elide
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.paddingSmall / 2

                Icon {
                    width: Theme.iconSizeSmall
                    height: Theme.iconSizeSmall
                    source: "image://theme/icon-s-favorite"
                    color: Theme.highlightColor
                    opacity: root.hasRating ? 1.0 : 0.35
                    anchors.verticalCenter: parent.verticalCenter
                }

                Label {
                    text: root.hasRating ? root.ratingValue.toFixed(1) : "—"
                    color: root.hasRating ? Theme.highlightColor
                                          : Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeSmall
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
