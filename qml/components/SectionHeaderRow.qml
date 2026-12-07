import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Section title with an optional "All ›" action.
Item {
    id: root

    property string title: ""
    property bool showAll: true

    signal allClicked()

    width: parent ? parent.width : 0
    height: Theme.itemSizeSmall

    Label {
        anchors {
            left: parent.left
            leftMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        text: root.title
        font.pixelSize: Theme.fontSizeLarge
        font.family: Theme.fontFamilyHeading
        color: Theme.highlightColor
    }

    BackgroundItem {
        visible: root.showAll
        anchors {
            right: parent.right
            rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        width: allLabel.width + 2 * Theme.paddingSmall
        height: parent.height

        Label {
            id: allLabel
            anchors.centerIn: parent
            text: Labels.all() + " ›"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.secondaryHighlightColor
        }

        onClicked: root.allClicked()
    }
}
