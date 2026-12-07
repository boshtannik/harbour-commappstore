import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import "../components"

// Root page. Apps, Search and Explore are modes of this page; lists and cards
// are pushed on top so the system back gesture and scroll positions work.
Page {
    id: page

    property string mode: "apps"
    property bool exploreHintSeen: false
    property bool pendingSearchFocus: false

    function scheduleSearchFocus() {
        if (status === PageStatus.Active)
            defer.defer(function() { searchMode.focusField() })
        else
            pendingSearchFocus = true
    }

    function setMode(next) {
        if (next === mode) {
            if (next === "explore")
                exploreMode.shuffle()
            else if (next === "search")
                scheduleSearchFocus()
            return
        }

        if (mode === "search")
            searchMode.unfocus()
        pendingSearchFocus = false
        mode = next

        if (next === "explore")
            exploreMode.shuffle()
        else if (next === "search")
            scheduleSearchFocus()
    }

    onStatusChanged: {
        if (status === PageStatus.Active && pendingSearchFocus) {
            pendingSearchFocus = false
            if (mode === "search")
                defer.defer(function() { searchMode.focusField() })
        }
    }

    Defer {
        id: defer
    }

    function openApp(apps, index) {
        if (!apps || apps.length === 0)
            return
        var safeIndex = (index !== undefined && index >= 0 && index < apps.length) ? index : 0
        pageStack.push(Qt.resolvedUrl("AppPage.qml"),
                       { apps: apps, initialIndex: safeIndex })
    }

    function openAppById(id) {
        var found = Store.summary(id)
        if (found)
            openApp([found], 0)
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

    function openCategory(slug) {
        setMode("search")
        pendingSearchFocus = false
        searchMode.selectCategory(slug)
    }

    ConfigurationGroup {
        id: config
        path: "/apps/harbour-commappstore"

        ConfigurationValue {
            id: hintSeen
            key: "/exploreHintSeen"
            defaultValue: false
        }
    }

    onExploreHintSeenChanged: {
        hintSeen.value = exploreHintSeen
        hintSeen.sync()
    }

    Component.onCompleted: exploreHintSeen = hintSeen.value === true

    AppsMode {
        id: appsMode

        anchors.fill: parent
        visible: page.mode === "apps"

        onAboutRequested: page.openAbout()
        onExploreRequested: page.setMode("explore")
        onSearchRequested: page.setMode("search")
        onSortRequested: page.openList(key)
        onAppActivated: page.openApp(apps, index)
    }

    SearchMode {
        id: searchMode

        anchors.fill: parent
        visible: page.mode === "search"

        onAboutRequested: page.openAbout()
        onExploreRequested: page.setMode("explore")
        onHomeRequested: page.setMode("apps")
        onAppActivated: page.openApp(apps, index)
    }

    ExploreMode {
        id: exploreMode

        anchors.fill: parent
        visible: page.mode === "explore"
        showHint: !page.exploreHintSeen

        onAboutRequested: page.openAbout()
        onSearchRequested: page.setMode("search")
        onHomeRequested: page.setMode("apps")
        onDeveloperRequested: page.openDeveloper(username)
        onCategoryRequested: page.openCategory(slug)
        onAppRequested: page.openAppById(id)
        onScreenshotRequested: page.openScreenshot(list, index)
        onErrorOccurred: banner.show(message)
        onHintDismissed: page.exploreHintSeen = true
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
