import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Share 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Full app card pushed from a list, search result, developer or another card.
// Horizontal swipes browse through the source list. The current index follows
// the pager's contentX so every card becomes active and loads its details as
// soon as it is swiped in. A compact back affordance hides after a moment;
// installation lives at the bottom of the card's pull-down menu.
Page {
    id: page

    property var apps: []
    property int initialIndex: 0
    property var appData: ({})

    readonly property var modelApps: (apps && apps.length > 0)
                                     ? apps
                                     : (appData && appData.id !== undefined ? [appData] : [])
    readonly property var currentCard: pager.currentItem ? pager.currentItem.cardItem : null
    readonly property var currentApp: {
        if (currentCard)
            return currentCard.info
        if (modelApps.length > 0 && pager.currentIndex >= 0 && pager.currentIndex < modelApps.length)
            return modelApps[pager.currentIndex]
        return ({})
    }
    readonly property string shareUrl: (currentApp.repo_url
                                        || (currentCard ? currentCard.installLink : "")
                                        || "")

    backNavigation: modelApps.length <= 1

    function isMovingAny() {
        var flick = pager.currentItem ? pager.currentItem.flickableItem : null
        return pager.moving || pager.dragging
               || (flick !== null && (flick.moving || flick.dragging))
    }

    function revealPanel() {
        backButton.show()
    }

    function handleScrollActivity() {
        if (isMovingAny())
            backButton.hold()
        else
            backButton.release()
    }

    // ListView.currentIndex is not updated by a manual horizontal swipe on
    // this Qt version, so ListView.isCurrentItem would stay on the first card
    // and the swiped-in cards would never load their details.
    function syncCurrentIndex() {
        if (pager.width <= 0 || modelApps.length === 0)
            return
        var idx = Math.round(pager.contentX / pager.width)
        idx = Math.max(0, Math.min(idx, modelApps.length - 1))
        if (idx !== pager.currentIndex)
            pager.currentIndex = idx
    }

    function openFromMore(id, moreApps) {
        var resolved = []
        var targetIndex = 0
        if (moreApps && moreApps.length > 0) {
            for (var i = 0; i < moreApps.length; ++i) {
                var item = Store.summary(moreApps[i].id)
                if (item) {
                    if (item.id === id)
                        targetIndex = resolved.length
                    resolved.push(item)
                }
            }
        }
        if (resolved.length === 0) {
            var single = Store.summary(id)
            if (!single)
                return
            resolved = [single]
            targetIndex = 0
        }
        pageStack.push(Qt.resolvedUrl("AppPage.qml"),
                       { apps: resolved, initialIndex: targetIndex })
    }

    function shareApp() {
        if (shareUrl.length === 0) {
            banner.show(Labels.linkError())
            return
        }
        shareAction.resources = [ { "type": "text/x-url", "status": shareUrl } ]
        shareAction.trigger()
    }

    onStatusChanged: {
        if (status === PageStatus.Active)
            revealPanel()
        else
            backButton.hide()
    }

    Component.onCompleted: {
        if (pager.width > 0 && modelApps.length > 0) {
            pager.positioned = true
            var idx = Math.max(0, Math.min(initialIndex, modelApps.length - 1))
            pager.currentIndex = idx
            pager.positionViewAtIndex(idx, ListView.Beginning)
        }
        revealPanel()
    }

    ShareAction {
        id: shareAction
        title: page.currentApp.name || ""
        mimeType: "text/x-url"
    }

    ListView {
        id: pager

        property bool positioned: false

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        orientation: ListView.Horizontal
        model: page.modelApps
        snapMode: ListView.SnapOneItem
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: width
        clip: true

        onWidthChanged: {
            if (width <= 0 || page.modelApps.length === 0)
                return
            if (!positioned) {
                positioned = true
                var idx = Math.max(0, Math.min(page.initialIndex, page.modelApps.length - 1))
                currentIndex = idx
                positionViewAtIndex(idx, ListView.Beginning)
            } else {
                positionViewAtIndex(currentIndex, ListView.Beginning)
            }
        }
        onContentXChanged: page.syncCurrentIndex()
        onMovementEnded: page.syncCurrentIndex()
        onMovingChanged: page.handleScrollActivity()
        onDraggingChanged: page.handleScrollActivity()
        onCurrentIndexChanged: page.revealPanel()

        delegate: Item {
            id: delegateItem

            width: pager.width
            height: pager.height

            property bool currentItem: ListView.isCurrentItem
            property alias cardItem: card
            property alias flickableItem: cardFlickable

            SilicaFlickable {
                id: cardFlickable

                anchors.fill: parent
                // Leave room below the card so the floating back button can
                // never cover the last row of content.
                contentHeight: card.height + Theme.paddingLarge
                               + Theme.itemSizeSmall + Theme.paddingMedium
                flickableDirection: Flickable.VerticalFlick

                onMovingChanged: {
                    if (delegateItem.currentItem)
                        page.handleScrollActivity()
                }
                onDraggingChanged: {
                    if (delegateItem.currentItem)
                        page.handleScrollActivity()
                }

                AppCard {
                    id: card

                    width: parent.width
                    appData: modelData
                    showInstallAction: false
                    active: delegateItem.currentItem && page.status === PageStatus.Active

                    onDeveloperClicked: pageStack.push(Qt.resolvedUrl("DeveloperPage.qml"),
                                                       { username: username })
                    onCategoryClicked: Navigation.toCategory(pageStack, slug)
                    onAppClicked: page.openFromMore(id, card.moreApps)
                    onScreenshotClicked: pageStack.push(Qt.resolvedUrl("ScreenshotPage.qml"),
                                                        { screenshots: list, currentIndex: index })
                    onErrorOccurred: banner.show(message)
                }

                AppMenu {
                    showShare: page.shareUrl.length > 0
                    showInstall: page.currentCard !== null && page.currentCard.canInstall

                    onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
                    onExploreRequested: Navigation.toMode(pageStack, "explore")
                    onSearchRequested: Navigation.toMode(pageStack, "search")
                    onShareRequested: page.shareApp()
                    onInstallRequested: {
                        if (page.currentCard)
                            page.currentCard.openExternal(page.currentCard.installLink,
                                                          Labels.installError())
                    }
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
        onClicked: pageStack.pop()
    }

    ErrorBanner {
        id: banner
    }
}
