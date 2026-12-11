import QtQuick 2.6
import Sailfish.Silica 1.0

// App icon with a letter placeholder. The catalog has one app without an
// icon, and a slow or failed image must not leave an empty square.
Item {
    id: root

    property string name: ""
    property string iconUrl: ""
    property int size: Theme.iconSizeLarge

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: Math.round(size * 0.22)
        color: Theme.rgba(Theme.highlightColor, 0.16)

        Label {
            anchors.centerIn: parent
            text: root.name.length > 0 ? root.name.charAt(0).toUpperCase() : "?"
            font.pixelSize: Math.round(root.size * 0.42)
            font.family: Theme.fontFamilyHeading
            color: Theme.highlightColor
        }
    }

    Image {
        id: image
        anchors.fill: parent
        source: root.iconUrl
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        visible: status === Image.Ready && root.iconUrl.length > 0

        // Icons fade in like the screenshots on an app page instead of
        // popping in as soon as they are decoded.
        opacity: 0

        onSourceChanged: {
            fadeIn.stop()
            opacity = 0
        }
        onStatusChanged: {
            if (status === Image.Error) {
                fadeIn.stop()
                opacity = 0
            } else if (status === Image.Ready) {
                fadeIn.restart()
            }
        }

        NumberAnimation {
            id: fadeIn
            target: image
            property: "opacity"
            from: 0
            to: 1
            duration: 360
            easing.type: Easing.OutCubic
        }
    }
}
