import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Full list for one home section ("All" from New, Popular or Top rated).
Page {
    id: page

    property string sortKey: "new"
    property var apps: []

    function reload() {
        apps = Store.list(sortKey)
    }

    Component.onCompleted: reload()
    onSortKeyChanged: reload()

    SilicaListView {
        id: list

        anchors.fill: parent
        model: page.apps
        cacheBuffer: height

        header: PageHeader {
            width: list.width
            title: Labels.sortTitle(page.sortKey)
        }

        delegate: AppRow {
            width: list.width
            appData: modelData
            onActivated: pageStack.push(Qt.resolvedUrl("AppPage.qml"),
                                        { apps: page.apps, initialIndex: index })
        }

        AppMenu {
            showRefresh: true

            onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            onExploreRequested: Navigation.toMode(pageStack, "explore")
            onSearchRequested: Navigation.toMode(pageStack, "search")
            onRefreshRequested: Store.loadCatalog(true)
        }
    }

    StatusView {
        anchors.fill: parent

        visible: page.apps.length === 0
        busy: Store.loading && !Store.loaded
        text: !Store.loaded
              ? (Store.error.length > 0 ? Labels.errorText(Store.error) : Labels.loadingCatalog())
              : Labels.emptyCatalog()
        hint: Store.loaded ? Labels.emptyCatalogHint() : ""
        showButton: !Store.loading
        buttonText: Store.error.length > 0 ? Labels.retry() : Labels.refresh()
        onButtonClicked: Store.loadCatalog(true)
    }

    Connections {
        target: Store
        onCatalogUpdated: page.reload()
    }
}
