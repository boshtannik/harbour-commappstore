import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Search and category filters on a normal Sailfish page. The text query and the
// multi-select categories are combined as query AND (category1 OR category2 …).
//
// The page is pushed on top of the caller, so the standard edge-swipe back
// gesture (and the white Silica indicator) returns exactly where the user came
// from. The search field is focused once, after the page becomes active, so the
// keyboard opens without an extra tap.
Page {
    id: page

    property bool isSearchPage: true
    property string initialCategory: ""
    property string query: ""
    property var selected: []
    property var results: []
    // Focus the field automatically only for the first activation of this page.
    // Coming back from an app card must not reopen the keyboard.
    property bool autoFocused: false
    // Run the first query once, as soon as the page is ready and the catalog is
    // available. An empty query with no selected categories means "All", so the
    // page opens with results instead of an empty list.
    property bool initialSearchDone: false

    readonly property bool filtering: query.length > 0 || selected.length > 0

    signal errorOccurred(string message)

    // The search field lives in the ListView header, which is a separate
    // component scope; expose it through the header item instead of an id.
    function field() {
        return list.headerItem ? list.headerItem.searchInput : null
    }

    function runSearchNow() {
        debounce.stop()
        results = Store.search(page.query, page.selected, "new")
    }

    function runInitialSearch() {
        if (initialSearchDone || !Store.loaded)
            return
        initialSearchDone = true
        runSearchNow()
    }

    function reset() {
        query = ""
        selected = []
        results = []
        debounce.stop()
        var input = field()
        if (input)
            input.text = ""
        // "All" is the default filter, so reset shows the full result list
        // rather than an empty page.
        runSearchNow()
    }

    function selectCategory(slug) {
        selected = slug && slug.length > 0 ? [slug] : []
        runSearchNow()
    }

    function focusField() {
        var input = field()
        if (input)
            input.forceActiveFocus()
    }

    onStatusChanged: {
        if (status !== PageStatus.Active)
            return
        // Load results for the current filters the first time the page is
        // shown (or as soon as the catalog arrives).
        page.runInitialSearch()
        if (!autoFocused) {
            autoFocused = true
            defer.defer(function() { page.focusField() })
        }
    }

    Component.onCompleted: {
        if (initialCategory.length > 0)
            selected = [initialCategory]
        page.runInitialSearch()
    }

    onInitialCategoryChanged: {
        if (initialCategory.length > 0) {
            selected = [initialCategory]
            page.runSearchNow()
        }
    }

    Connections {
        target: Store

        // The catalog may still be loading when search is opened. Run the
        // initial query as soon as it arrives, so "All" is not an empty page.
        onCatalogUpdated: page.runInitialSearch()
    }

    Defer {
        id: defer
    }

    Timer {
        id: debounce
        interval: 1000
        onTriggered: page.runSearchNow()
    }

    SilicaListView {
        id: list

        anchors.fill: parent
        model: page.results
        cacheBuffer: height

        header: Column {
            // Expose the field to the page functions above.
            property alias searchInput: searchField

            width: list.width

            PageHeader {
                width: parent.width
                title: Labels.search()
            }

            SearchField {
                id: searchField

                width: parent.width
                placeholderText: Labels.searchPlaceholder()
                text: page.query
                canHide: false

                leftItem: IconButton {
                    icon.source: "image://theme/icon-m-search"
                    onClicked: {
                        page.runSearchNow()
                        searchField.focus = false
                    }
                }

                EnterKey.enabled: true
                EnterKey.iconSource: "image://theme/icon-m-search"
                EnterKey.onClicked: {
                    page.runSearchNow()
                    focus = false
                }

                onTextChanged: {
                    if (text !== page.query) {
                        page.query = text
                        debounce.restart()
                    }
                }
            }

            CategoryChips {
                width: parent.width
                categories: Store.categories
                selected: page.selected
                onSelectionChanged: {
                    page.selected = selection
                    page.runSearchNow()
                }
            }

            Item {
                width: parent.width
                height: Theme.paddingMedium
            }
        }

        delegate: AppRow {
            width: list.width
            appData: modelData
            onActivated: {
                // Drop focus and the keyboard before the push so the card can
                // start its transition immediately.
                var input = page.field()
                if (input)
                    input.focus = false
                Qt.inputMethod.hide()
                Navigation.openApps(pageStack, Qt.resolvedUrl("AppPage.qml"),
                                    page.results, index)
            }
        }

        AppMenu {
            showAbout: false
            showSearch: false

            onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            onExploreRequested: Navigation.toExplore(pageStack,
                                                     Qt.resolvedUrl("ExplorePage.qml"))
        }
    }

    StatusView {
        anchors.fill: parent
        // Keep the empty state below the search field and category chips.
        anchors.topMargin: list.headerItem ? list.headerItem.height : 0

        readonly property bool active: !Store.loaded || page.results.length === 0

        visible: active
        busy: Store.loading && !Store.loaded
        text: !Store.loaded
              ? (Store.error.length > 0 ? Labels.errorText(Store.error) : Labels.loadingCatalog())
              : page.filtering ? Labels.noResults() : Labels.searchHint()
        hint: Store.loaded && page.filtering ? Labels.noResultsHint() : ""
        showButton: Store.loaded && page.filtering
        buttonText: Labels.reset()
        onButtonClicked: page.reset()
    }
}
