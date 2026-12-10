import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Experimental list item: a rounded card with a larger icon, a short summary
// and install action. One component keeps Home, All, search and developer
// lists identical.
Item {
    id: root

    property var appData: ({})

    signal activated()

    readonly property string installLink: (appData && appData.harpoon_link)
                                         ? String(appData.harpoon_link)
                                         : ""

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

    function openInstall() {
        if (root.installLink.length === 0)
            return
        Qt.openUrlExternally(root.installLink)
    }

    width: parent ? parent.width : 0
    height: card.height + 2 * Theme.paddingSmall

    Rectangle {
        id: card

        x: Theme.horizontalPageMargin
        y: Theme.paddingSmall
        width: Math.max(0, root.width - 2 * Theme.horizontalPageMargin)
        height: content.height + 2 * Theme.paddingMedium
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
                id: body

                width: Math.max(0, content.width - icon.width - content.spacing)
                spacing: Theme.paddingSmall

                Row {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        id: nameLabel

                        width: Math.max(0, parent.width
                                        - (authorLabel.visible ? authorLabel.width + parent.spacing : 0))
                        text: root.appData.name || ""
                        font.pixelSize: Theme.fontSizeMedium
                        maximumLineCount: 1
                        wrapMode: Text.NoWrap
                        truncationMode: TruncationMode.Fade
                    }

                    Label {
                        id: authorLabel

                        visible: root.appData.owner && root.appData.owner.length > 0
                        text: root.appData.owner ? Labels.by(root.appData.owner) : ""
                        width: Math.min(implicitWidth, Math.round(parent.width * 0.45))
                        color: Theme.secondaryColor
                        font.pixelSize: Theme.fontSizeExtraSmall
                        anchors.verticalCenter: nameLabel.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        maximumLineCount: 1
                        wrapMode: Text.NoWrap
                        truncationMode: TruncationMode.Fade
                    }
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
                    id: metaRow

                    width: parent.width
                    spacing: Theme.paddingMedium

                    Column {
                        id: metaColumn

                        width: Math.max(0, parent.width
                                        - (installButton.visible ? installButton.width + parent.spacing : 0))
                        spacing: Theme.paddingSmall / 2

                        Label {
                            width: parent.width
                            text: Labels.categoryName(root.appData.cat_slug,
                                                      root.appData.category)
                            visible: text.length > 0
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

                    Rectangle {
                        id: installButton

                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.installLink.length > 0
                        radius: height / 2
                        color: installMouse.pressed
                               ? Theme.rgba(Theme.highlightBackgroundColor, Theme.highlightBackgroundOpacity)
                               : Theme.rgba(Theme.highlightColor, 0.18)
                        border.width: 1
                        border.color: Theme.rgba(Theme.highlightColor, 0.25)
                        width: installLabel.implicitWidth + 2 * Theme.paddingLarge
                        height: Theme.itemSizeExtraSmall

                        Label {
                            id: installLabel

                            anchors.centerIn: parent
                            text: Labels.installShort()
                            font.pixelSize: Theme.fontSizeSmall
                            color: installMouse.pressed ? Theme.highlightColor : Theme.primaryColor
                        }

                        MouseArea {
                            id: installMouse

                            anchors.fill: parent
                            onClicked: root.openInstall()
                        }
                    }
                }
            }
        }
    }
}
