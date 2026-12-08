import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Shared pull-down menu. The first three entries are always in the same order:
// About, Random explore, Search. Page-specific actions follow below.
PullDownMenu {
    id: menu

    property bool showRefresh: false
    property bool showShare: false
    property bool showInstall: false
    property bool showExplore: true
    property bool showSearch: true

    signal aboutRequested()
    signal exploreRequested()
    signal searchRequested()
    signal refreshRequested()
    signal shareRequested()
    signal installRequested()

    MenuItem {
        text: Labels.about()
        onClicked: menu.aboutRequested()
    }

    MenuItem {
        visible: menu.showExplore
        text: Labels.randomExplore()
        onClicked: menu.exploreRequested()
    }

    MenuItem {
        visible: menu.showSearch
        text: Labels.search()
        onClicked: menu.searchRequested()
    }

    MenuItem {
        visible: menu.showRefresh
        text: Labels.refresh()
        onClicked: menu.refreshRequested()
    }

    MenuItem {
        visible: menu.showShare
        text: Labels.share()
        onClicked: menu.shareRequested()
    }

    // Install lives at the very bottom of the card menu so there is no
    // separate bottom panel or primary button competing with the back arrow.
    MenuItem {
        visible: menu.showInstall
        text: Labels.install()
        onClicked: menu.installRequested()
    }
}
