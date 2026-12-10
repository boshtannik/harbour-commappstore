import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Experimental list item: a rounded card with a larger icon, a short summary
// and the same rating/metadata as before. One component keeps Home, All,
// search and developer lists identical.
BackgroundItem {
    id: root

    property var appData: ({})

    signal activated()

    // The catalog already provides `summary` (the first non-empty description
    // line). Fall back to the description when it is missing and keep the card
    // to a short readable excerpt.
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
    height: card.height + 2 * Theme.paddingSmall

    Rectangle {
        id: card

        x: Theme.horizontalPageMargin
        y: Theme.paddingSmall
        width: Math.max(0, root.width - 2 * Theme.horizontalPageMargin)
        height: content.height + 2 * Theme.paddingMedium
        radius: Theme.paddingMedium
        color: Theme.rgba(Theme.primaryColor, 0.055)
        border.width: 1
        border.color: Theme.rgba(Theme.primaryColor, 0.10)

        Row {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: Theme.paddingMedium
                rightMargin: Theme.paddingMedium
                topMargin: Theme.paddingMedium
            }
            spacing: Theme.paddingMedium

            PlaceholderIcon {
                id: icon

                name: root.appData.name || ""
                iconUrl: root.appData.icon_url || ""
                size: Theme.iconSizeLarge
            }

            Column {
                width: Math.max(0, content.width - icon.width - content.spacing)
                spacing: Theme.paddingSmall

                Label {
                    width: parent.width
                    text: root.appData.name || ""
                    font.pixelSize: Theme.fontSizeMedium
                    maximumLineCount: 1
                    wrapMode: Text.NoWrap
                    truncationMode: TruncationMode.Fade
                }

                Label {
                    width: parent.width
                    text: root.descriptionText(root.appData)
                    visible: text.length > 0
                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeSmall
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    truncationMode: TruncationMode.Fade
                }

                Row {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    RatingRow {
                        id: ratingRow

                        compact: true
                        rating: (root.appData.rating === null
                                 || root.appData.rating === undefined)
                                ? -1 : root.appData.rating
                        count: root.appData.ratings || 0
                    }

                    Label {
                        width: Math.max(0, parent.width - ratingRow.width
                                           - parent.spacing)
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
                        horizontalAlignment: Text.AlignRight
                        truncationMode: TruncationMode.Fade
                    }
                }
            }
        }
    }

    onClicked: root.activated()
}
