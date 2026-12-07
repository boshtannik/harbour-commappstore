import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Centered empty, loading or error state with an optional action button.
Item {
    id: root

    property string text: ""
    property string hint: ""
    property bool busy: false
    property bool showButton: false
    property string buttonText: ""

    signal buttonClicked()

    Column {
        width: root.width - 2 * Theme.horizontalPageMargin
        anchors.centerIn: parent
        spacing: Theme.paddingMedium

        BusyIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.busy
            running: root.busy
            size: BusyIndicatorSize.Medium
        }

        Label {
            width: parent.width
            visible: root.text.length > 0
            text: root.text
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeLarge
            font.family: Theme.fontFamilyHeading
            color: Theme.highlightColor
        }

        Label {
            width: parent.width
            visible: root.hint.length > 0
            text: root.hint
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.secondaryColor
        }

        Button {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.showButton
            text: root.buttonText
            onClicked: root.buttonClicked()
        }
    }
}
