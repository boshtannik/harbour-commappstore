import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Home section: the header greets the user and shows a snap-paging carousel of
// twelve random apps drawn from the whole catalog. Below it, Featured is a
// horizontal row of compact square cards, Categories is a horizontal row of
// columns with up to three rounded cards each, and Popular/New are vertical
// rows of full-width cards in that order. The whole section header is one click
// target, so the title, the "All ›" label and the gap between them all open the
// full list for that section.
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
    // The carousel auto-advances only while Home is the visible page.
    property bool active: true
    property var highlights: []
    property var categoryColumns: []
    readonly property int highlightCount: 12
    readonly property int featuredCount: 24
    // Popular/New are vertical rows: these set how long Home is. Silica only
    // mounts its standard quick scroll for lists taller than 3.5 screens, so
    // Home has to be a genuinely long page rather than a short preview.
    readonly property int homeSectionCount: 12
    readonly property int categoriesPerColumn: 3
    readonly property int categoryCardWidth: Math.round(width * 0.52)
    readonly property int categoryCardHeight: Theme.itemSizeSmall
    readonly property int dotSize: 4 * Math.max(6, Math.round(Theme.paddingSmall * 0.6))

    // The carousel height is measured after the catalog arrives, so the list
    // header grows after the first layout. Qt keeps the old contentY at that
    // point, which leaves the page scrolled down by the growth. Re-anchor to
    // the top on every content-height change until the user starts scrolling.
    property bool _stickToTop: true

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

        // Featured is the full top-rated query, so the row can show many more
        // cards than the small preview built by the bridge.
        var topRated = Store.list("top_rated")
        if (topRated.length > 0) {
            featured.push({
                "key": "top_rated",
                "apps": topRated.slice(0, featuredCount)
            })
        }

        // Popular/New are the vertical rows that give Home its length. Use the
        // cached catalog queries instead of the bridge's short previews.
        var popular = Store.list("popular")
        if (popular.length > 0) {
            rest.push({
                "key": "popular",
                "apps": popular.slice(0, homeSectionCount)
            })
        }

        var newest = Store.list("new")
        if (newest.length > 0) {
            rest.push({
                "key": "new",
                "apps": newest.slice(0, homeSectionCount)
            })
        }

        // The random carousel walks the whole catalog in a shuffled order. It
        // is not tied to any home section, so it shows apps from every
        // category. Store.explore() shuffles the full catalog for this purpose.
        var shuffled = Store.explore(Date.now())
        var pool = []
        for (var j = 0; j < shuffled.length; ++j)
            pool.push({ "app": shuffled[j], "sectionKey": "new" })

        highlights = pool.slice(0, Math.min(highlightCount, pool.length))
        categoryColumns = buildCategoryColumns()

        // Popular comes before New; both are already in `rest` in that order.
        // Categories is a pseudo-section between Featured and the rest. It has
        // no apps of its own, so its delegate renders category cards instead.
        if (categoryColumns.length > 0)
            sections = featured.concat([{ "key": "categories", "apps": [] }], rest)
        else
            sections = featured.concat(rest)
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
        // Keep every Home section alive. With a one-screen cache Qt forgets
        // the heights of off-screen sections, so contentHeight keeps changing
        // while scrolling; Silica's quick scroll then hides as soon as the
        // estimated height drops below its threshold. Home is now several
        // screens long, so buffer generously.
        cacheBuffer: height * 6
        // Keep no current item so changing the model does not force the first
        // delegate into view and push the header off screen on load.
        currentIndex: -1

        // See _stickToTop above. This only reacts to real layout changes and
        // stops as soon as the user takes over; there is no timer involved.
        onContentHeightChanged: {
            if (root._stickToTop)
                contentY = originY
        }

        onMovementStarted: root._stickToTop = false
        onDraggingChanged: {
            if (dragging)
                root._stickToTop = false
        }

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

            // Unnamed highlights carousel: twelve random apps drawn from the
            // whole catalog. SnapOneItem settles at most one card per swipe,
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

                // A refresh builds a new random set, so start from page one.
                onModelChanged: {
                    if (pageScroll)
                        pageScroll.stop()
                    contentX = 0
                    currentPage = 0
                }

                // A user gesture always wins over the auto-advance animation.
                // After it ends, leave the carousel alone for a while before
                // auto-advance resumes.
                onMovementStarted: pageScroll.stop()
                onMovementEnded: interactionCooldown.restart()

                onContentXChanged: {
                    if (root.highlights.length === 0)
                        return
                    var page = Math.round(contentX / Math.max(1, width))
                    page = Math.max(0, Math.min(page, root.highlights.length - 1))
                    if (page !== currentPage)
                        currentPage = page
                }

                function scrollToPage(page, visibleDuration) {
                    if (count === 0)
                        return
                    var targetPage = Math.max(0, Math.min(page, count - 1))
                    // Do not set currentPage here: onContentXChanged already
                    // tracks the scroll position, and setting it to the target
                    // first makes the dots jump back and forth for half of the
                    // animation. The dots then follow the same rule as a
                    // manual swipe.
                    if (visibleDuration > 0) {
                        pageScroll.duration = visibleDuration
                        pageScroll.to = targetPage * width
                        pageScroll.restart()
                    } else {
                        contentX = targetPage * width
                    }
                }

                // Auto-advance one card at a time. After the last card the
                // carousel jumps back to the first one instead of stopping;
                // animating across all twelve pages would make the dots race
                // backwards.
                function advancePage() {
                    if (count <= 1)
                        return
                    if (currentPage >= count - 1)
                        scrollToPage(0, 0)
                    else
                        scrollToPage(currentPage + 1, 400)
                }

                NumberAnimation {
                    id: pageScroll
                    target: highlightsPager
                    property: "contentX"
                    duration: 400
                    easing.type: Easing.OutCubic
                }

                Timer {
                    id: autoScrollTimer
                    interval: 7200
                    repeat: true
                    // Do not fight the user: stop while the carousel is being
                    // dragged or is still settling, and stay quiet off Home.
                    running: root.active && root.highlights.length > 1
                             && !highlightsPager.moving
                             && !highlightsPager.dragging
                             && !interactionCooldown.running
                    onTriggered: highlightsPager.advancePage()
                }

                // After a manual swipe the first automatic step is delayed by
                // 15 seconds; the normal 7.2-second cadence resumes after it.
                Timer {
                    id: interactionCooldown
                    interval: 15000
                    repeat: false
                    onTriggered: {
                        if (root.active && root.highlights.length > 1
                                && !highlightsPager.moving)
                            highlightsPager.advancePage()
                    }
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
