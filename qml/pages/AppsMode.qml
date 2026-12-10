import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Home section: New and Popular are vertical rows of full-width cards, while
// Featured is a horizontal row of compact square cards. The whole section
// header is one click target, so the title, the "All ›" label and the gap
// between them all open the full list for that section.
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
                // Keep the title empty and place controls manually so the app name
                // sits on the left and the search action is on the right.
                title: ""

                Label {
                    anchors {
                        left: parent.left
                        leftMargin: Theme.horizontalPageMargin
                        right: searchButton.left
                        rightMargin: Theme.paddingMedium
                        verticalCenter: parent.verticalCenter
                    }
                    text: Labels.appTitle()
                    color: Theme.highlightColor
                    font.pixelSize: Theme.fontSizeLarge
                    font.family: Theme.fontFamilyHeading
                    truncationMode: TruncationMode.Fade
                }

                IconButton {
                    id: searchButton
                    anchors {
                        right: parent.right
                        rightMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    icon.source: "image://theme/icon-m-search"
                    onClicked: root.searchRequested()
                }
            }
        }

        delegate: Column {
            id: sectionColumn

            property var section: modelData
            property bool featured: section.key === "top_rated"
            property int tileSize: Math.round(width * 0.36)

            width: list.width

            SectionHeaderRow {
                width: parent.width
                title: Labels.sectionTitle(sectionColumn.section.key)
                onAllClicked: root.sortRequested(sectionColumn.section.key)
            }

            // Featured is a horizontally scrolling row of compact square cards.
            ListView {
                id: featuredRow

                visible: sectionColumn.featured
                width: parent.width
                height: visible ? sectionColumn.tileSize + 2 * Theme.paddingSmall : 0
                orientation: ListView.Horizontal
                flickableDirection: Flickable.HorizontalFlick
                clip: true
                spacing: Theme.paddingMedium
                model: sectionColumn.section.apps

                header: Item {
                    width: Theme.horizontalPageMargin
                    height: featuredRow.height
                }

                footer: Item {
                    width: Theme.horizontalPageMargin
                    height: featuredRow.height
                }

                delegate: AppTile {
                    y: Theme.paddingSmall
                    cardSize: sectionColumn.tileSize
                    appData: modelData
                    onActivated: root.appActivated(sectionColumn.section.key,
                                                    modelData.id)
                }
            }

            // New and Popular stay as vertical lists of full-width cards.
            Repeater {
                model: sectionColumn.featured ? [] : sectionColumn.section.apps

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
