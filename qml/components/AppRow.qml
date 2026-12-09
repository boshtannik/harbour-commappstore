import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// One app in a vertical list: icon, name, one-line summary, developer,
// category and rating.
BackgroundItem {
    id: root

    property var appData: ({})

    signal activated()

    // The catalog already provides `summary` (the first non-empty description
    // line). Fall back to the description when it is missing and keep the row
    // to a single readable sentence.
    function descriptionText(data) {
        if (!data)
            return ""

        var text = String(data.summary || "").replace(/\s+/g, " ").trim()
        if (text.length > 0)
            return text

        text = String(data.description || "").replace(/\s+/g, " ").trim()
        var stop = text.indexOf(". ")
        if (stop > 0)
            text = text.substring(0, stop + 1)
        if (text.length > 160)
            text = text.substring(0, 160).replace(/\s+\S*$/, "") + "…"
        return text
    }

    width: parent ? parent.width : 0
    height: Math.max(Theme.itemSizeLarge,
                     content.height + 2 * Theme.paddingSmall)

    Row {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            leftMargin: Theme.horizontalPageMargin
            rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        spacing: Theme.paddingMedium

        PlaceholderIcon {
            name: root.appData.name || ""
            iconUrl: root.appData.icon_url || ""
            size: Theme.iconSizeMedium
        }

        Column {
            width: content.width - Theme.iconSizeMedium - content.spacing
            spacing: Theme.paddingSmall

            Label {
                width: parent.width
                text: root.appData.name || ""
                font.pixelSize: Theme.fontSizeMedium
                truncationMode: TruncationMode.Fade
            }

            Label {
                width: parent.width
                text: root.descriptionText(root.appData)
                visible: text.length > 0
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                maximumLineCount: 1
                wrapMode: Text.NoWrap
                truncationMode: TruncationMode.Fade
            }

            Label {
                width: parent.width
                text: {
                    var parts = []
                    if (root.appData.owner)
                        parts.push(Labels.by(root.appData.owner))
                    var category = Labels.categoryName(root.appData.cat_slug,
                                                       root.appData.category)
                    if (category)
                        parts.push(category)
                    return parts.join(" · ")
                }
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                truncationMode: TruncationMode.Fade
            }

            RatingRow {
                compact: true
                rating: (root.appData.rating === null
                         || root.appData.rating === undefined)
                        ? -1 : root.appData.rating
                count: root.appData.ratings || 0
            }
        }
    }

    onClicked: root.activated()
}
