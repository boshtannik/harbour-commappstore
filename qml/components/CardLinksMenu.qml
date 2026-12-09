import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Bottom pull-up menu of an app card. It holds the secondary links that used to
// live as buttons in the card body, so the card itself stays compact. The menu
// is disabled and never opens when the card has neither link.
PushUpMenu {
    id: menu

    property string releasesUrl: ""
    property string repositoryUrl: ""

    signal releasesRequested()
    signal repositoryRequested()

    readonly property bool hasLinks: releasesUrl.length > 0
                                      || repositoryUrl.length > 0

    enabled: hasLinks

    MenuItem {
        visible: menu.releasesUrl.length > 0
        text: Labels.releases()
        onClicked: menu.releasesRequested()
    }

    MenuItem {
        visible: menu.repositoryUrl.length > 0
        text: Labels.repository()
        onClicked: menu.repositoryRequested()
    }
}
