import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Random walk through the catalog. It is a normal pushed page, so the standard
// Sailfish back gesture returns where the user came from. It uses the same
// CardDeck as a normal card page: same card, same pager, same bottom panel and
// hints. The only extra is the final "you have seen all" page.
Page {
    id: page

    property bool isExplorePage: true
    property var apps: []

    function shuffle() {
        apps = Store.explore(Date.now())
        deck.positionAt(0)
    }

    function openAppById(id) {
        var found = Store.summary(id)
        if (found)
            Navigation.openApps(pageStack, Qt.resolvedUrl("AppPage.qml"),
                                [found], 0)
    }

    Component.onCompleted: {
        if (apps.length === 0)
            shuffle()
    }

    Connections {
        target: Store

        // The catalog may still be loading when Explore is opened. Fill the
        // deck once it arrives, but never reshuffle a deck the user is using.
        onCatalogUpdated: {
            if (page.apps.length === 0)
                page.shuffle()
        }
    }

    CardDeck {
        id: deck

        anchors.fill: parent
        apps: page.apps
        showEndCard: true
        headerText: Labels.randomExplore()
        active: page.status === PageStatus.Active
        showShare: false
        showExplore: false
        showInstall: true

        onDeveloperRequested: pageStack.push(Qt.resolvedUrl("DeveloperPage.qml"),
                                             { username: username })
        onCategoryRequested: Navigation.toCategory(pageStack, slug)
        onAppRequested: page.openAppById(id)
        onScreenshotRequested: pageStack.push(Qt.resolvedUrl("ScreenshotPage.qml"),
                                              { screenshots: list, currentIndex: index })
        onErrorOccurred: banner.show(message)
        onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
        onSearchRequested: Navigation.toSearch(pageStack)
        onInstallRequested: {
            if (deck.currentCard)
                deck.currentCard.openExternal(deck.currentCard.installLink,
                                              Labels.installError())
        }
        onShuffleRequested: page.shuffle()
    }

    ErrorBanner {
        id: banner
    }
}
