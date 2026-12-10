import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Rounded category card for the horizontal Categories section on Home.
// The surface deliberately matches AppTile/AppRow so the section belongs to
// the same card deck. Pressing it opens search filtered by this category.
Item {
    id: root

    property var categoryData: ({})

    signal activated()

    readonly property string slug: (categoryData && categoryData.slug)
                                   ? String(categoryData.slug) : ""
    readonly property string categoryLabel: Labels.categoryName(
                                                slug, categoryData ? categoryData.name : "")
    readonly property int appTotal: (categoryData && categoryData.count)
                                    ? Number(categoryData.count) : 0

    width: parent ? parent.width : 0
    height: Theme.itemSizeSmall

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
            spacing: Theme.paddingSmall / 2

            Label {
                width: parent.width
                text: root.categoryLabel
                font.pixelSize: Theme.fontSizeSmall
                maximumLineCount: 2
                wrapMode: Text.WordWrap
                truncationMode: TruncationMode.Elide
                color: cardMouse.pressed ? Theme.highlightColor : Theme.primaryColor
            }

            Label {
                width: parent.width
                visible: root.appTotal > 0
                text: Labels.appCount(root.appTotal)
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
            }
        }
    }
}
