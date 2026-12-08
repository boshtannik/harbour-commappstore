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
    // 0 — no hint, 1 — card swipe hint, 2 — back swipe hint.
    property int hintStage: 0
    property bool hintArmed: false

    signal aboutRequested()
    signal searchRequested()
    signal homeRequested()
    signal developerRequested(string username)
    signal categoryRequested(string slug)
    signal appRequested(int id)
    signal screenshotRequested(var list, int index)
    signal errorOccurred(string message)

    function shuffle() {
        hintArmed = false
        hintStage = 0
        hintCycleTimer.stop()
        hintLeft.stop()
        hintRight.stop()
        hintBack.stop()
        hintStartTimer.stop()
        apps = Store.explore(Date.now())
        items = apps.concat([null])
        pager.currentIndex = 0
        pager.positionViewAtBeginning()
        defer.defer(function() { root.hintArmed = true })
    }

    // Called on every touch while a hint is up. The first touch moves from the
    // card hint to the back hint, the second one closes the hints.
    function advanceHint() {
        if (hintStage === 1) {
            hintStage = 0
            hintCycleTimer.stop()
            hintLeft.stop()
            hintRight.stop()
            startBackHint()
        } else if (hintStage === 2) {
            finishHints()
        }
    }

    function beginHints() {
        hintArmed = false
        if (Hints.swipePending) {
            hintStage = 1
            Hints.markSwipeShown()
            hintLeft.start()
        } else if (Hints.backPending) {
            startBackHint()
        }
    }

    function startBackHint() {
        if (Hints.backPending) {
            hintStage = 2
            Hints.markBackShown()
            hintBack.start()
        } else {
            finishHints()
        }
    }

    function finishHints() {
        hintStage = 0
        hintArmed = false
        hintCycleTimer.stop()
        hintStartTimer.stop()
        hintLeft.stop()
        hintRight.stop()
        hintBack.stop()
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

    SwipeBackArea {
        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: Theme.paddingMedium
            bottomMargin: Theme.paddingMedium
        }
        onTriggered: root.homeRequested()
    }

    // Any touch while a hint is up hides it. The card hint hands over to the
    // back hint on the first touch; the second touch ends the hint session.
    MouseArea {
        anchors.fill: parent
        enabled: root.hintStage !== 0
        z: 99
        onPressed: root.advanceHint()
    }

    // Second hint, after the card-swipe one: back is a swipe in the corner
    // where the floating button used to be.
    BackSwipeHint {
        id: hintBack

        anchors.fill: parent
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
        visible: root.hintStage === 1 && root.apps.length > 1
        z: 100

        TouchInteractionHint {
            id: hintLeft

            parent: hintLayer
            direction: TouchInteraction.Left
            interactionMode: TouchInteraction.Swipe
            loops: 1

            onRunningChanged: {
                if (!running && root.hintStage === 1)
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
                if (!running && root.hintStage === 1)
                    hintCycleTimer.restart()
            }
        }
    }

    InteractionHintLabel {
        width: parent.width
        anchors.bottom: parent.bottom
        text: Labels.exploreHint()
        opacity: root.hintStage === 1
                 && (hintLeft.running || hintRight.running || hintCycleTimer.running)
                 ? 1.0 : 0.0
        visible: opacity > 0
        z: 100

        Behavior on opacity { FadeAnimation { duration: 250 } }
    }

    Timer {
        id: hintStartTimer

        interval: 1200
        repeat: false
        running: root.visible && root.hintArmed && root.hintStage === 0
                 && root.apps.length > 1

        onTriggered: root.beginHints()
    }

    // Small gap between the left and right card-swipe demonstrations while the
    // user has not touched the screen yet.
    Timer {
        id: hintCycleTimer

        interval: 500
        repeat: false
        onTriggered: {
            if (root.hintStage === 1)
                hintLeft.start()
        }
    }
}
