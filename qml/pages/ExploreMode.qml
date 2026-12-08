import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Full-screen random walk through the catalog. One standard AppCard per page;
// horizontal swipes outside the screenshot strip switch apps, swipes on the
// screenshots browse them.
//
// A horizontal ListView is used instead of SlideshowView: PathView consumes
// drags in both axes, which made the pull-down menu of the card unreachable.
// A horizontal ListView only accepts horizontal drags, so vertical drags reach
// the inner SilicaFlickable that owns the menu.
Item {
    id: root

    property var apps: []
    property var items: []
    property bool showHint: false
    property bool hintNotified: false
    property bool hintArmed: false

    signal aboutRequested()
    signal searchRequested()
    signal homeRequested()
    signal developerRequested(string username)
    signal categoryRequested(string slug)
    signal appRequested(int id)
    signal screenshotRequested(var list, int index)
    signal errorOccurred(string message)
    signal hintDismissed()

    function shuffle() {
        hintArmed = false
        hintLeft.stop()
        hintRight.stop()
        hintStartTimer.stop()
        apps = Store.explore(Date.now())
        items = apps.concat([null])
        pager.currentIndex = 0
        pager.positionViewAtBeginning()
        backButton.show()
        defer.defer(function() { root.hintArmed = true })
    }

    function dismissHint() {
        if (!showHint || hintNotified)
            return
        hintNotified = true
        hintLeft.stop()
        hintRight.stop()
        hintStartTimer.stop()
        hintDismissed()
    }

    // ListView.currentIndex does not follow a manual horizontal swipe on this
    // Qt version. Without this, every card after the first stays inactive and
    // never loads its description, packages or "more from developer" list.
    function syncCurrentIndex() {
        if (pager.width <= 0 || items.length === 0)
            return
        var idx = Math.round(pager.contentX / pager.width)
        idx = Math.max(0, Math.min(idx, items.length - 1))
        if (idx !== pager.currentIndex)
            pager.currentIndex = idx
    }

    function isMovingAny() {
        if (pager.moving || pager.dragging)
            return true
        var item = pager.currentItem
        var flick = item ? item.flickableItem : null
        return flick !== null && (flick.moving || flick.dragging)
    }

    function handleBackActivity() {
        if (isMovingAny())
            backButton.hold()
        else
            backButton.release()
    }

    Defer {
        id: defer
    }

    ListView {
        id: pager

        anchors.fill: parent
        orientation: ListView.Horizontal
        model: root.items
        currentIndex: 0
        snapMode: ListView.SnapOneItem
        // Do not let the pager eat vertical drags: they belong to the card's
        // pull-down menu and vertical scrolling.
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: width
        clip: true

        onContentXChanged: root.syncCurrentIndex()
        onMovementEnded: root.syncCurrentIndex()
        onMovingChanged: root.handleBackActivity()
        onDraggingChanged: root.handleBackActivity()

        onCurrentIndexChanged: {
            backButton.show()
            if (root.hintArmed)
                root.dismissHint()
        }

        delegate: Item {
            id: delegateItem

            width: pager.width
            height: pager.height

            property var appData: root.items[index]
            property bool currentItem: ListView.isCurrentItem
            property alias flickableItem: cardFlickable

            SilicaFlickable {
                id: cardFlickable

                anchors.fill: parent
                contentHeight: contentColumn.height + Theme.paddingLarge
                               + Theme.itemSizeSmall + Theme.paddingMedium
                flickableDirection: Flickable.VerticalFlick

                onMovingChanged: {
                    if (delegateItem.currentItem)
                        root.handleBackActivity()
                }
                onDraggingChanged: {
                    if (delegateItem.currentItem)
                        root.handleBackActivity()
                }

                Column {
                    id: contentColumn

                    width: parent.width

                    PageHeader {
                        width: parent.width
                        title: Labels.randomExplore()
                    }

                    Item {
                        width: parent.width
                        height: delegateItem.appData === null ? Theme.itemSizeSmall : 0
                    }

                    AppCard {
                        id: card

                        width: parent.width
                        visible: delegateItem.appData !== null
                        appData: delegateItem.appData || ({})
                        active: delegateItem.currentItem && root.visible
                        showInstallAction: false

                        onDeveloperClicked: root.developerRequested(username)
                        onCategoryClicked: root.categoryRequested(slug)
                        onAppClicked: root.appRequested(id)
                        onScreenshotClicked: root.screenshotRequested(list, index)
                        onErrorOccurred: root.errorOccurred(message)
                    }

                    Column {
                        id: endColumn

                        width: parent.width - 2 * Theme.horizontalPageMargin
                        x: Theme.horizontalPageMargin
                        spacing: Theme.paddingLarge
                        visible: delegateItem.appData === null

                        Label {
                            width: parent.width
                            text: Labels.exploreEnd(root.apps.length)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            font.pixelSize: Theme.fontSizeLarge
                            font.family: Theme.fontFamilyHeading
                            color: Theme.highlightColor
                        }

                        Button {
                            width: parent.width
                            text: Labels.shuffleAgain()
                            onClicked: root.shuffle()
                        }

                        Button {
                            width: parent.width
                            text: Labels.openSearch()
                            onClicked: root.searchRequested()
                        }
                    }
                }

                AppMenu {
                    showExplore: false
                    showInstall: card.canInstall

                    onAboutRequested: root.aboutRequested()
                    onSearchRequested: root.searchRequested()
                    onInstallRequested: card.openExternal(card.installLink,
                                                          Labels.installError())
                }
            }
        }
    }

    FloatingBackButton {
        id: backButton

        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: Theme.paddingMedium
            bottomMargin: Theme.paddingMedium
        }
        onClicked: root.homeRequested()
    }

    // First-launch gesture hint: the standard Silica finger animation swipes
    // left and then right across the card header (above screenshots), paired
    // with a transient hint label. Both disappear on the first app swipe or
    // when the short animation finishes.
    Item {
        id: hintLayer

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            topMargin: Theme.itemSizeLarge
        }
        height: Theme.itemSizeExtraLarge + 2 * Theme.paddingLarge
        visible: root.showHint && root.apps.length > 1
        z: 100

        TouchInteractionHint {
            id: hintLeft

            parent: hintLayer
            direction: TouchInteraction.Left
            interactionMode: TouchInteraction.Swipe
            loops: 1

            onRunningChanged: {
                if (!running && root.showHint && root.visible)
                    hintRight.start()
            }
        }

        TouchInteractionHint {
            id: hintRight

            parent: hintLayer
            direction: TouchInteraction.Right
            interactionMode: TouchInteraction.Swipe
            loops: 1

            onRunningChanged: {
                if (!running && root.showHint)
                    root.dismissHint()
            }
        }
    }

    InteractionHintLabel {
        width: parent.width
        anchors.bottom: parent.bottom
        text: Labels.exploreHint()
        opacity: root.showHint && (hintLeft.running || hintRight.running) ? 1.0 : 0.0
        visible: opacity > 0
        z: 100

        Behavior on opacity { FadeAnimation { duration: 250 } }
    }

    Timer {
        id: hintStartTimer

        interval: 1200
        repeat: false
        running: root.showHint && root.visible && root.hintArmed
                 && root.apps.length > 1

        onTriggered: hintLeft.start()
    }
}
