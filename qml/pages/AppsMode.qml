import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Home section: three sorted rows of apps. The whole section header is one
// click target, so the title, the "All ›" label and the gap between them all
// open the full list for that section.
//
// The list fills the whole page and owns the header, so the pull-down menu is
// attached to a full-screen flickable and drops from the very top of the
// screen instead of from below the page header.
Item {
    id: root

    signal aboutRequested()
    signal exploreRequested()
    signal searchRequested()
    signal sortRequested(string key)
    signal appActivated(string sortKey, int appId)
    signal errorOccurred(string message)

    SilicaListView {
        id: list

        anchors.fill: parent
        model: Store.home
        cacheBuffer: height

        header: Column {
            width: list.width

            PageHeader {
                id: pageHeader
                width: parent.width
                title: Labels.appTitle()
            }

            IconButton {
                parent: pageHeader.extraContent
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                }
                icon.source: "image://theme/icon-m-search"
                onClicked: root.searchRequested()
            }
        }

        delegate: Column {
            id: sectionColumn

            property var section: modelData

            width: list.width

            SectionHeaderRow {
                width: parent.width
                title: Labels.sectionTitle(sectionColumn.section.key)
                onAllClicked: root.sortRequested(sectionColumn.section.key)
            }

            Repeater {
                model: sectionColumn.section.apps

                AppRow {
                    width: sectionColumn.width
                    appData: modelData
                    onActivated: root.appActivated(sectionColumn.section.key,
                                                     modelData.id)
                }
            }

            Item {
                width: parent.width
                height: Theme.paddingMedium
            }
        }

        AppMenu {
            showRefresh: true

            onAboutRequested: root.aboutRequested()
            onExploreRequested: root.exploreRequested()
            onSearchRequested: root.searchRequested()
            onRefreshRequested: Store.loadCatalog(true)
        }
    }

    StatusView {
        anchors.fill: parent

        readonly property bool dataMissing: !Store.loaded || Store.home.length === 0

        visible: dataMissing
        busy: Store.loading && !Store.loaded
        text: !Store.loaded
              ? (Store.error.length > 0 ? Labels.errorText(Store.error) : Labels.loadingCatalog())
              : Labels.emptyCatalog()
        hint: !Store.loaded
              ? ""
              : Labels.emptyCatalogHint()
        showButton: !Store.loading && (!Store.loaded || Store.home.length === 0)
        buttonText: Store.error.length > 0 ? Labels.retry() : Labels.refresh()
        onButtonClicked: Store.loadCatalog(true)
    }
}
