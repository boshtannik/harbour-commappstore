import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Home section: the header greets the user and shows a snap-paging carousel of
// four random apps. Below it, Featured is a horizontal row of compact square
// cards, Categories is a horizontal row of columns with up to three rounded
// cards each, and Popular/New are vertical rows of full-width cards in that
// order. The whole section header is one click target, so the title, the
// "All ›" label and the gap between them all open the full list for that
// section.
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
    signal categoryRequested(string slug)
    signal errorOccurred(string message)

    // Home display order: the random highlights carousel comes first in the
    // header, then Featured, Categories, Popular and finally New.
    property var sections: []
    property var highlights: []
    property var categoryColumns: []
    readonly property int categoriesPerColumn: 3
    readonly property int categoryCardWidth: Math.round(width * 0.52)
    readonly property int categoryCardHeight: Theme.itemSizeSmall
    readonly property int dotSize: 4 * Math.max(6, Math.round(Theme.paddingSmall * 0.6))

    // Split all categories into columns of at most three cards each. The
    // Categories row scrolls horizontally column by column.
    function buildCategoryColumns() {
        var columns = []
        var items = Store.categories || []
        for (var i = 0; i < items.length; i += categoriesPerColumn)
            columns.push(items.slice(i, i + categoriesPerColumn))
        return columns
    }

    function refreshHome() {
        var featured = []
        var rest = []
        var pool = []
        var seen = ({})

        for (var i = 0; i < Store.home.length; ++i) {
            var section = Store.home[i]
            if (!section || !section.apps)
                continue

            if (section.key === "top_rated")
                featured.push(section)
            else
                rest.push(section)

            for (var j = 0; j < section.apps.length; ++j) {
                var app = section.apps[j]
                if (!app || seen[app.id])
                    continue
                seen[app.id] = true
                pool.push({ "app": app, "sectionKey": section.key })
            }
        }

        // Fisher-Yates shuffle: every load or refresh shows four different apps.
        for (var k = pool.length - 1; k > 0; --k) {
            var r = Math.floor(Math.random() * (k + 1))
            var tmp = pool[k]
            pool[k] = pool[r]
            pool[r] = tmp
        }

        highlights = pool.slice(0, Math.min(4, pool.length))
        categoryColumns = buildCategoryColumns()

        // Below Categories, Popular comes before New. Keep any other catalog
        // sections after those two.
        var orderedRest = []
        for (var p = 0; p < rest.length; ++p) {
            if (rest[p].key === "popular")
                orderedRest.push(rest[p])
        }
        for (var n = 0; n < rest.length; ++n) {
            if (rest[n].key !== "popular")
                orderedRest.push(rest[n])
        }

        // Categories is a pseudo-section between Featured and the rest. It has
        // no apps of its own, so its delegate renders category cards instead.
        if (categoryColumns.length > 0)
            sections = featured.concat([{ "key": "categories", "apps": [] }], orderedRest)
        else
            sections = featured.concat(orderedRest)
    }

    Component.onCompleted: refreshHome()

    Connections {
        target: Store
        onCatalogUpdated: root.refreshHome()
    }

    SilicaListView {
        id: list

        anchors.fill: parent
        model: root.sections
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

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: Labels.homeTagline()
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Item {
                width: parent.width
                height: Theme.paddingMedium
            }

            // Unnamed highlights carousel: four random apps drawn from all
            // home sections. SnapOneItem settles at most one card per swipe,
            // so every gesture advances exactly one page.
            ListView {
                id: highlightsPager

                width: parent.width
                height: highlightMeasure.childrenRect.height
                orientation: ListView.Horizontal
                snapMode: ListView.SnapOneItem
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                cacheBuffer: width
                model: root.highlights

                property int currentPage: 0

                onContentXChanged: {
                    if (root.highlights.length === 0)
                        return
                    var page = Math.round(contentX / Math.max(1, width))
                    page = Math.max(0, Math.min(page, root.highlights.length - 1))
                    if (page !== currentPage)
                        currentPage = page
                }

                delegate: AppRow {
                    width: highlightsPager.width
                    appData: modelData.app
                    onActivated: root.appActivated(modelData.sectionKey,
                                                   modelData.app.id)
                }
            }

            Item {
                width: parent.width
                height: root.highlights.length > 1
                        ? root.dotSize + 2 * Theme.paddingSmall
                        : 0

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.paddingSmall
                    visible: root.highlights.length > 1

                    Repeater {
                        model: root.highlights.length

                        Rectangle {
                            width: root.dotSize
                            height: root.dotSize
                            radius: width / 2
                            color: index === highlightsPager.currentPage
                                   ? Theme.highlightColor
                                   : Theme.rgba(Theme.primaryColor, 0.25)
                        }
                    }
                }
            }
        }

        delegate: Column {
            id: sectionColumn

            property var section: modelData
            property bool featured: section.key === "top_rated"
            property bool isCategories: section.key === "categories"
            property int tileSize: Math.round(width * 0.30)

            readonly property int categoriesHeight:
                root.categoriesPerColumn * root.categoryCardHeight
                + (root.categoriesPerColumn - 1) * Theme.paddingSmall
                + 2 * Theme.paddingSmall

            width: list.width

            SectionHeaderRow {
                width: parent.width
                title: Labels.sectionTitle(sectionColumn.section.key)
                showAll: !sectionColumn.isCategories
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

            // Categories are horizontal columns of up to three rounded cards.
            ListView {
                id: categoriesRow

                visible: sectionColumn.isCategories
                width: parent.width
                height: visible ? sectionColumn.categoriesHeight : 0
                orientation: ListView.Horizontal
                flickableDirection: Flickable.HorizontalFlick
                clip: true
                spacing: Theme.paddingMedium
                model: sectionColumn.isCategories ? root.categoryColumns : []

                header: Item {
                    width: Theme.horizontalPageMargin
                    height: categoriesRow.height
                }

                footer: Item {
                    width: Theme.horizontalPageMargin
                    height: categoriesRow.height
                }

                delegate: Column {
                    id: categoryColumn

                    y: Theme.paddingSmall
                    width: root.categoryCardWidth
                    spacing: Theme.paddingSmall

                    Repeater {
                        model: modelData

                        CategoryCard {
                            categoryData: modelData
                            onActivated: root.categoryRequested(modelData.slug)
                        }
                    }
                }
            }

            // Popular and New stay as vertical lists of full-width cards.
            Repeater {
                model: (sectionColumn.featured || sectionColumn.isCategories)
                       ? [] : sectionColumn.section.apps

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

    // Hidden copies measure the tallest highlight card so the pager height
    // matches its pages exactly. Opacity keeps childrenRect populated.
    Row {
        id: highlightMeasure

        y: -10000
        opacity: 0

        Repeater {
            model: root.highlights

            AppRow {
                width: list.width
                appData: modelData.app
            }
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
