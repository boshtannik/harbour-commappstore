import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Shared card deck used by the normal card page and Random explore. It owns the
// pager, the bottom navigation area, the navigation bar and the gesture hints,
// so every screen that shows cards behaves exactly the same.
//
// The pager itself is not interactive: cards are paged only with the bottom
// panel, which leaves horizontal drags on the card to the standard Sailfish
// back gesture. The pager model is the `apps` array itself and delegates read
// `modelData` directly. Do not look values up in `apps` by index: a JavaScript
// array stored in a `var` property is converted again on every access, which
// makes large result lists expensive.
Item {
    id: root

    property var apps: []
    property int initialIndex: 0
    property bool showEndCard: false
    property bool active: true
    property string headerText: ""
    property bool showShare: false
    property bool showExplore: false
    property bool showInstall: true
    property bool hintsEnabled: true

    // pageCount real cards plus, in Explore, one extra footer page. viewIndex is
    // the page currently on screen: 0..pageCount-1 are cards, pageCount is the
    // footer.
    readonly property int pageCount: pager.count
    readonly property int maxViewIndex: Math.max(0, pageCount - 1
                                                 + (showEndCard ? 1 : 0))
    readonly property int viewIndex: {
        if (pager.width <= 0 || pageCount <= 0)
            return 0
        var idx = Math.round(pager.contentX / pager.width)
        return Math.max(0, Math.min(idx, maxViewIndex))
    }
    readonly property var currentCard: viewIndex < pageCount && pager.currentItem
                                       ? pager.currentItem.cardItem
                                       : null
    readonly property int currentIndex: viewIndex
    readonly property bool canPrevious: pageCount > 0 && viewIndex > 0
    readonly property bool canNext: pageCount > 0 && viewIndex < maxViewIndex
    readonly property bool canSwipe: maxViewIndex > 0

    signal developerRequested(string username)
    signal categoryRequested(string slug)
    signal appRequested(int id)
    signal screenshotRequested(var list, int index)
    signal errorOccurred(string message)
    signal aboutRequested()
    signal exploreRequested()
    signal searchRequested()
    signal shareRequested()
    signal installRequested()
    signal shuffleRequested()

    property int _pendingIndex: -1
    // Property-change handlers and child signals can run while the component
    // is still being built, before the pager and timers exist. Never touch
    // child ids until creation is finished.
    property bool _completed: false

    // `pageStack.push(url, { initialIndex: n })` applies its initial properties
    // after the page and its children have already been created. CardDeck
    // therefore starts with initialIndex 0 and receives the real index later
    // through onInitialIndexChanged. Keep the requested index pending and
    // verify that the pager really moved.
    //
    // currentItem is not a reliable readiness signal: Qt keeps it separately
    // from visibleItems, and positionViewAtIndex() uses visibleItems. If those
    // are still empty, Qt 5.6 resolves the position to 0. We therefore retry
    // for a few frames until contentX actually equals index * width.
    property bool _seeking: false
    property int _seekTries: 0
    property bool _moving: false
    // Set when the bottom panel actually paged the deck; a release without a
    // real swipe is treated as a tap on the panel strip and closes the hint.
    property bool _swipePaged: false

    function positionAt(index) {
        if (index === undefined || index === null)
            index = 0
        moveAnimation.stop()
        _moving = false
        _pendingIndex = Math.max(0, index)
        _seeking = false
        _seekTries = 0
        seekTimer.stop()
        if (_completed)
            applyPendingIndex()
    }

    function applyPendingIndex() {
        if (!_completed || _pendingIndex < 0 || _seeking)
            return
        // A width alone is not enough: wait until the first refill has produced
        // real content, otherwise positionViewAtIndex() silently resolves to 0.
        if (pager.width <= 0 || pager.count <= 0 || pager.contentWidth <= 0)
            return

        _seeking = true
        _seekTries = 0
        seekToPendingIndex()
    }

    function seekToPendingIndex() {
        if (_pendingIndex < 0 || pager.width <= 0 || pager.count <= 0) {
            finishSeek()
            return
        }
        var idx = Math.max(0, Math.min(_pendingIndex, pager.count - 1))
        ++_seekTries
        pager.positionViewAtIndex(idx, ListView.Beginning)
        pager.currentIndex = idx
        seekTimer.restart()
    }

    function finishSeek() {
        _seeking = false
        _pendingIndex = -1
        _seekTries = 0
        seekTimer.stop()
    }

    function cancelSeek() {
        if (_seeking)
            finishSeek()
    }

    // Move the pager to a page (card index, or pageCount for the Explore
    // footer). The card itself is not draggable, so this is the only way the
    // content position changes after the initial seek.
    function moveTo(index) {
        if (!_completed || pager.width <= 0 || pageCount <= 0)
            return

        cancelSeek()
        var target = Math.max(0, Math.min(index, maxViewIndex))
        var targetX = target * pager.width
        moveAnimation.stop()
        if (Math.abs(pager.contentX - targetX) < 1) {
            _moving = false
            if (target < pageCount)
                pager.currentIndex = target
            return
        }

        _moving = true
        moveAnimation.from = pager.contentX
        moveAnimation.to = targetX
        moveAnimation.start()
        flashNavigation()
    }

    function flashNavigation() {
        if (_completed && hints.stage === 0)
            swipeNavBar.flash()
    }

    // While the bottom panel handles a card swipe, the page itself must not
    // react to the system back gesture: the panel owns those swipes now. The
    // block is applied on pressed and restored on released, so a tap that never
    // crosses the swipe threshold also ends clean.
    function lockPanelNavigation(locked) {
        if (!pageStack)
            return
        var current = pageStack.currentPage
        if (!current)
            return
        current.backNavigation = !locked
    }

    function beginHints() {
        if (!_completed || !active || !hintsEnabled || !canSwipe)
            return
        hintStartTimer.restart()
    }

    onActiveChanged: {
        if (!_completed)
            return
        if (active) {
            beginHints()
            if (canSwipe)
                swipeNavBar.settle()
        } else {
            hintStartTimer.stop()
            hints.cancel()
            swipeNavBar.hideNow()
        }
    }

    onAppsChanged: {
        if (!_completed)
            return
        if (_pendingIndex >= 0)
            applyPendingIndex()
        if (active)
            beginHints()
    }

    onInitialIndexChanged: positionAt(initialIndex)

    Component.onCompleted: {
        _completed = true
        // Only seek when a non-zero index was already requested. A fresh
        // ListView is at index 0 by itself, so seeking to 0 here would race
        // with the real initialIndex that PageStack applies right after the
        // page has been created.
        if (initialIndex > 0)
            positionAt(initialIndex)
        if (active)
            beginHints()
    }

    ListView {
        id: pager

        anchors.fill: parent
        orientation: ListView.Horizontal
        // Create delegates only after the view has a real width. Without this
        // the first refill runs with zero-width pages, so the ListView keeps
        // appending delegates until the whole model is exhausted (more than a
        // hundred AppCards, each a large subtree), which made opening a long
        // list take a second or two.
        model: pager.width > 0 ? root.apps : null
        currentIndex: 0
        snapMode: ListView.SnapOneItem
        // Standard Sailfish back gesture owns horizontal drags on the card.
        // Cards are paged from the bottom panel only.
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: width
        clip: true

        onCurrentItemChanged: root.applyPendingIndex()
        onContentWidthChanged: root.applyPendingIndex()
        onWidthChanged: root.applyPendingIndex()
        onCountChanged: root.applyPendingIndex()

        footer: root.showEndCard ? endFooterComponent : null

        Component {
            id: endFooterComponent

            Item {
                width: pager.width
                height: pager.height

                Column {
                    width: parent.width

                    PageHeader {
                        width: parent.width
                        title: root.headerText
                        visible: root.headerText.length > 0
                        height: visible ? implicitHeight : 0
                    }

                    Item {
                        width: parent.width
                        height: Theme.itemSizeSmall
                    }

                    Column {
                        id: endColumn

                        width: parent.width - 2 * Theme.horizontalPageMargin
                        x: Theme.horizontalPageMargin
                        spacing: Theme.paddingLarge

                        Label {
                            width: parent.width
                            text: Labels.exploreEnd(root.pageCount)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            font.pixelSize: Theme.fontSizeLarge
                            font.family: Theme.fontFamilyHeading
                            color: Theme.highlightColor
                        }

                        Button {
                            width: parent.width
                            text: Labels.shuffleAgain()
                            onClicked: root.shuffleRequested()
                        }

                        Button {
                            width: parent.width
                            text: Labels.openSearch()
                            onClicked: root.searchRequested()
                        }
                    }
                }
            }
        }

        delegate: Item {
            id: delegateItem

            width: pager.width
            height: pager.height

            property bool currentItem: ListView.isCurrentItem
            property alias cardItem: card
            property alias flickableItem: cardFlickable

            // The first created delegate is the signal that the pager can be
            // positioned safely; it may appear after CardDeck completed.
            Component.onCompleted: root.applyPendingIndex()

            SilicaFlickable {
                id: cardFlickable

                anchors.fill: parent
                contentHeight: contentColumn.height + swipeNavBar.height
                               + Theme.paddingSmall
                flickableDirection: Flickable.VerticalFlick

                Column {
                    id: contentColumn

                    width: parent.width

                    PageHeader {
                        width: parent.width
                        title: root.headerText
                        visible: root.headerText.length > 0
                        height: visible ? implicitHeight : 0
                    }

                    AppCard {
                        id: card

                        width: parent.width
                        appData: modelData
                        // The last card of Explore stays current while the
                        // footer is shown, so also require a card page.
                        active: delegateItem.currentItem && root.active
                                && root.viewIndex < root.pageCount
                        showInstallAction: false

                        onDeveloperClicked: root.developerRequested(username)
                        onCategoryClicked: root.categoryRequested(slug)
                        onAppClicked: root.appRequested(id)
                        onScreenshotClicked: root.screenshotRequested(list, index)
                        onErrorOccurred: root.errorOccurred(message)
                    }
                }

                AppMenu {
                    showAbout: false
                    showShare: root.showShare
                    showExplore: root.showExplore
                    showInstall: root.showInstall && card.canInstall

                    onAboutRequested: root.aboutRequested()
                    onExploreRequested: root.exploreRequested()
                    onSearchRequested: root.searchRequested()
                    onShareRequested: root.shareRequested()
                    onInstallRequested: root.installRequested()
                }

                // Secondary card links live in the bottom pull-up menu instead
                // of taking two full-width buttons in the card body.
                CardLinksMenu {
                    releasesUrl: card.releasesLink
                    repositoryUrl: card.repoLink
                    onReleasesRequested: card.openReleases()
                    onRepositoryRequested: card.openRepository()
                }
            }
        }
    }

    SwipeNavigationArea {
        id: swipeNavArea

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        enabled: root.canSwipe
        onPreviousRequested: {
            root._swipePaged = true
            root.moveTo(root.viewIndex - 1)
        }
        onNextRequested: {
            root._swipePaged = true
            root.moveTo(root.viewIndex + 1)
        }
        onPressed: {
            // While the panel handles a card swipe, the page itself must not
            // react to the system back gesture: the panel owns those swipes now.
            root.lockPanelNavigation(true)
            root.flashNavigation()
        }
        onReleased: {
            root.lockPanelNavigation(false)
            // While the card hint is up, any release - tap or swipe on the
            // panel - closes the hint; the panel itself stays as the persistent
            // navigation affordance.
            if (hints.stage !== 0)
                hints.close()
            root._swipePaged = false
        }
    }

    // Transient affordance: shows for half a second whenever the cards move.
    SwipeNavigationBar {
        id: swipeNavBar

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        text: Labels.cardNavHint()
        available: root.canSwipe
        z: 20
    }

    CardHints {
        id: hints

        anchors.fill: parent
        active: root.active && root.hintsEnabled && root.canSwipe
        canSwipe: root.canSwipe
        z: 100

        onStageChanged: {
            // The bar belongs to the hint session: hide it while the hint is
            // up, and bring it back when the hint closes - closing the hint
            // must drive the panel's visibility, so it is visible again once
            // the user is done with the gesture.
            if (stage === 1)
                swipeNavBar.hideNow()
            else
                swipeNavBar.settle()
        }
    }

    Timer {
        id: hintStartTimer

        interval: 800
        repeat: false
        onTriggered: hints.start()
    }

    // Paging from the bottom panel. The animation moves contentX directly and
    // stops on an exact page boundary; viewIndex and currentIndex follow it.
    NumberAnimation {
        id: moveAnimation

        target: pager
        property: "contentX"
        duration: 220
        easing.type: Easing.OutCubic

        onStopped: {
            root._moving = false
            if (root.pageCount > 0 && root.viewIndex < root.pageCount)
                pager.currentIndex = root.viewIndex
        }
    }

    // positionViewAtIndex() is only reliable once the ListView has visible
    // delegates. Instead of guessing, verify that contentX actually reached the
    // requested page and retry on the next frame until it does (or give up
    // after a few hundred milliseconds so a broken seek cannot stall the view).
    Timer {
        id: seekTimer

        interval: 16
        repeat: false

        onTriggered: {
            if (!root._seeking || root._pendingIndex < 0)
                return

            var idx = Math.max(0,
                               Math.min(root._pendingIndex, pager.count - 1))
            var targetX = idx * pager.width
            if (Math.abs(pager.contentX - targetX) < 2
                    && pager.currentIndex === idx) {
                root.finishSeek()
            } else if (root._seekTries >= 30) {
                // Last resort: force the content position before giving up.
                pager.contentX = targetX
                pager.currentIndex = idx
                root.finishSeek()
            } else {
                root.seekToPendingIndex()
            }
        }
    }
}
