import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Silica.private 1.0
import "../components"

// Full-screen screenshot viewer. Horizontal swipes switch images, pinch and
// double tap zoom, and a vertical swipe closes the page when not zoomed.
//
// The close button and the counter fade out after a moment so they do not sit
// permanently on top of the screenshot. A single tap brings them back.
FullscreenContentPage {
    id: page

    property var screenshots: []
    property int currentIndex: 0
    property bool chromeVisible: true

    function showChrome() {
        chromeVisible = true
        chromeTimer.restart()
    }

    function toggleChrome() {
        if (chromeVisible)
            chromeVisible = false
        else
            showChrome()
    }

    Component.onCompleted: showChrome()

    Timer {
        id: chromeTimer
        interval: 3000
        onTriggered: page.chromeVisible = false
    }

    ListView {
        id: viewer

        anchors.fill: parent
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        model: page.screenshots
        currentIndex: page.currentIndex
        cacheBuffer: width
        interactive: !(currentItem && currentItem.zoomed)

        delegate: Item {
            id: zoomPage

            width: viewer.width
            height: viewer.height

            property alias zoomed: zoom.zoomed

            ZoomableFlickable {
                id: zoom

                anchors.fill: parent
                maximumZoom: 3.0
                zoomEnabled: fullImage.status !== Image.Error

                Image {
                    id: fullImage
                    anchors.fill: parent
                    visible: status !== Image.Error
                    source: modelData
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                }

                Column {
                    width: parent.width - 2 * Theme.horizontalPageMargin
                    anchors.centerIn: parent
                    spacing: Theme.paddingMedium
                    visible: fullImage.status === Image.Error

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        source: "image://theme/icon-m-warning"
                        color: Theme.secondaryColor
                    }

                    Label {
                        width: parent.width
                        text: Labels.screenshotUnavailable()
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.secondaryColor
                    }
                }

                MouseArea {
                    anchors.fill: parent

                    onClicked: page.toggleChrome()

                    onDoubleClicked: {
                        page.showChrome()
                        if (zoom.zoomed) {
                            zoom.zoomOut()
                        } else {
                            var point = Qt.point(mouse.x, mouse.y)
                            zoom.zoomIn(2.0, point, point)
                        }
                    }
                }
            }
        }
    }

    IconButton {
        anchors {
            top: parent.top
            right: parent.right
            rightMargin: Theme.paddingSmall
            topMargin: Theme.paddingSmall
        }
        icon.source: "image://theme/icon-m-close"
        opacity: page.chromeVisible ? 1.0 : 0.0
        enabled: page.chromeVisible
        z: 10
        onClicked: pageStack.pop()

        Behavior on opacity { FadeAnimation { duration: 150 } }
    }

    Label {
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
            bottomMargin: Theme.paddingLarge
        }
        visible: page.screenshots.length > 1
        text: Labels.counter(Math.max(1, viewer.currentIndex + 1),
                             page.screenshots.length)
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.lightPrimaryColor
        opacity: page.chromeVisible ? 1.0 : 0.0
        z: 10

        Behavior on opacity { FadeAnimation { duration: 150 } }
    }
}
