import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Share 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Full app card pushed from a list, search result, developer or another card.
// The shared CardDeck owns the pager, the bottom navigation panel and the
// hints, so this page only wires the card signals to the page stack. Back is
// the standard Sailfish gesture: the card no longer swipes sideways.
Page {
    id: page

    property var apps: []
    property int initialIndex: 0
    property var appData: ({})

    readonly property var modelApps: (apps && apps.length > 0)
                                     ? apps
                                     : (appData && appData.id !== undefined ? [appData] : [])
    readonly property var currentCard: deck.currentCard
    readonly property var currentApp: currentCard ? currentCard.info : ({})
    readonly property string shareUrl: (currentApp.repo_url
                                        || (currentCard ? currentCard.installLink : "")
                                        || "")

    function openFromMore(id) {
        var moreApps = currentCard ? currentCard.moreApps : []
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
        Navigation.openApps(pageStack, Qt.resolvedUrl("AppPage.qml"),
                            resolved, targetIndex)
    }

    function shareApp() {
        if (shareUrl.length === 0) {
            banner.show(Labels.linkError())
            return
        }
        shareAction.resources = [ { "type": "text/x-url", "status": shareUrl } ]
        shareAction.trigger()
    }

    ShareAction {
        id: shareAction
        title: page.currentApp.name || ""
        mimeType: "text/x-url"
    }

    CardDeck {
        id: deck

        anchors.fill: parent
        apps: page.modelApps
        initialIndex: page.initialIndex
        active: page.status === PageStatus.Active
        showShare: page.shareUrl.length > 0
        showExplore: false
        showInstall: true

        onDeveloperRequested: pageStack.push(Qt.resolvedUrl("DeveloperPage.qml"),
                                             { username: username })
        onCategoryRequested: Navigation.toCategory(pageStack, slug)
        onAppRequested: page.openFromMore(id)
        onScreenshotRequested: pageStack.push(Qt.resolvedUrl("ScreenshotPage.qml"),
                                              { screenshots: list, currentIndex: index })
        onErrorOccurred: banner.show(message)
        onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
        onExploreRequested: Navigation.toExplore(pageStack,
                                                 Qt.resolvedUrl("ExplorePage.qml"))
        onSearchRequested: Navigation.toSearch(pageStack)
        onShareRequested: page.shareApp()
        onInstallRequested: {
            if (page.currentCard)
                page.currentCard.openExternal(page.currentCard.installLink,
                                              Labels.installError())
        }
    }

    ErrorBanner {
        id: banner
    }
}
