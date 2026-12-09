import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Root page. It shows the home sections; lists, search, cards and Random
// explore are pushed on top so the system back gesture and scroll positions
// work for all of them.
Page {
    id: page

    property bool isMainPage: true

    function openSearch(category) {
        pageStack.push(Qt.resolvedUrl("SearchPage.qml"),
                       { initialCategory: category || "" })
    }

    function openExplore() {
        Navigation.toExplore(pageStack, Qt.resolvedUrl("ExplorePage.qml"))
    }

    function openApp(apps, index) {
        Navigation.openApps(pageStack, Qt.resolvedUrl("AppPage.qml"),
                            apps, index)
    }

    function openList(sort) {
        pageStack.push(Qt.resolvedUrl("AppListPage.qml"), { sortKey: sort })
    }

    function openDeveloper(username) {
        if (!username || username.length === 0)
            return
        pageStack.push(Qt.resolvedUrl("DeveloperPage.qml"), { username: username })
    }

    function openScreenshot(list, index) {
        if (!list || list.length === 0)
            return
        pageStack.push(Qt.resolvedUrl("ScreenshotPage.qml"),
                       { screenshots: list, currentIndex: index })
    }

    function openAbout() {
        pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
    }

    AppsMode {
        id: appsMode

        anchors.fill: parent

        onAboutRequested: page.openAbout()
        onExploreRequested: page.openExplore()
        onSearchRequested: page.openSearch("")
        onSortRequested: page.openList(key)
        onAppActivated: page.openApp(apps, index)
    }

    ErrorBanner {
        id: banner
    }

    Connections {
        target: Store

        onErrorChanged: {
            if (Store.loaded && Store.error.length > 0)
                banner.show(Labels.errorText(Store.error))
        }
    }
}
