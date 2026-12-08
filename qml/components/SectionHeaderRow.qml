import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Section title. When showAll is true the whole row is one click target:
// the title, the "All ›" label and the space between them all open the full
// section. When showAll is false the row is a plain, non-interactive heading
// (for example "Packages" or "Comments" inside an app card).
Item {
    id: root

    property string title: ""
    property bool showAll: true

    signal allClicked()

    width: parent ? parent.width : 0
    height: Theme.itemSizeSmall

    BackgroundItem {
        anchors.fill: parent
        enabled: root.showAll

        onClicked: root.allClicked()

        Label {
            id: titleLabel

            anchors {
                left: parent.left
                right: root.showAll ? allLabel.left : parent.right
                leftMargin: Theme.horizontalPageMargin
                rightMargin: root.showAll ? Theme.paddingMedium
                                            : Theme.horizontalPageMargin
                verticalCenter: parent.verticalCenter
            }
            text: root.title
            font.pixelSize: Theme.fontSizeLarge
            font.family: Theme.fontFamilyHeading
            color: Theme.highlightColor
            truncationMode: TruncationMode.Fade
        }

        Label {
            id: allLabel

            anchors {
                right: parent.right
                rightMargin: Theme.horizontalPageMargin
                verticalCenter: parent.verticalCenter
            }
            visible: root.showAll
            text: Labels.all() + " ›"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.secondaryHighlightColor
        }
    }
}
