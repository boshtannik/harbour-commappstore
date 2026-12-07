import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

// Search and category filters on one screen. The text query and the multi-
// select categories are combined as query AND (category1 OR category2 ...).
//
// The results list fills the page and owns the search controls in its header.
// That makes the pull-down menu start at the top of the screen and keeps it
// from stealing touches from the category chips.
Item {
    id: root

    property string query: ""
    property var selected: []
    property var results: []

    readonly property bool filtering: query.length > 0 || selected.length > 0

    signal aboutRequested()
    signal exploreRequested()
    signal homeRequested()
    signal appActivated(var apps, int index)
    signal errorOccurred(string message)

    function runSearchNow() {
        debounce.stop()
        results = Store.search(root.query, root.selected, "new")
    }

    function field() {
        // The search field lives in the ListView header, which is a separate
        // component scope; ids declared there are not visible here.
        return list.headerItem ? list.headerItem.searchInput : null
    }

    function reset() {
        query = ""
        selected = []
        results = []
        debounce.stop()
        var input = field()
        if (input)
            input.text = ""
    }

    function selectCategory(slug) {
        selected = slug && slug.length > 0 ? [slug] : []
        runSearchNow()
    }

    function focusField() {
        var input = field()
        if (input)
            input.focus = true
    }

    function unfocus() {
        var input = field()
        if (input)
            input.focus = false
    }

    Timer {
        id: debounce
        interval: 1000
        onTriggered: root.runSearchNow()
    }

    SilicaListView {
        id: list

        anchors.fill: parent
        model: root.results
        cacheBuffer: height

        header: Column {
            id: header

            // Expose the header field to the page functions above.
            property alias searchInput: searchField

            width: list.width

            PageHeader {
                id: searchHeader
                width: parent.width
                title: Labels.search()
            }

            IconButton {
                parent: searchHeader.extraContent
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                }
                icon.source: "image://theme/icon-m-back"
                onClicked: root.homeRequested()
            }

            SearchField {
                id: searchField

                width: parent.width
                placeholderText: Labels.searchPlaceholder()
                text: root.query
                canHide: false

                leftItem: IconButton {
                    icon.source: "image://theme/icon-m-search"
                    onClicked: {
                        root.runSearchNow()
                        searchField.focus = false
                    }
                }

                EnterKey.enabled: true
                EnterKey.iconSource: "image://theme/icon-m-search"
                EnterKey.onClicked: {
                    root.runSearchNow()
                    focus = false
                }

                onTextChanged: {
                    if (text !== root.query) {
                        root.query = text
                        debounce.restart()
                    }
                }
            }

            CategoryChips {
                width: parent.width
                categories: Store.categories
                selected: root.selected
                onSelectionChanged: {
                    root.selected = selection
                    root.runSearchNow()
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
            onActivated: root.appActivated(root.results, index)
        }

        AppMenu {
            showSearch: false

            onAboutRequested: root.aboutRequested()
            onExploreRequested: root.exploreRequested()
            onSearchRequested: root.focusField()
        }
    }

    StatusView {
        anchors.fill: parent

        readonly property bool active: !Store.loaded || root.results.length === 0

        visible: active
        busy: Store.loading && !Store.loaded
        text: !Store.loaded
              ? (Store.error.length > 0 ? Labels.errorText(Store.error) : Labels.loadingCatalog())
              : root.filtering ? Labels.noResults() : Labels.searchHint()
        hint: Store.loaded && root.filtering ? Labels.noResultsHint() : ""
        showButton: Store.loaded && root.filtering
        buttonText: Labels.reset()
        onButtonClicked: root.reset()
    }
}
