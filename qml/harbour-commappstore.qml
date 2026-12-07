import QtQuick 2.6
import Sailfish.Silica 1.0
import "pages"
import "components"

ApplicationWindow {
    id: app

    initialPage: Component { MainPage { } }

    Component.onCompleted: Store.loadCatalog(false)

    function navigateToMode(next) {
        var main = pageStack.find(function(p) {
            return typeof p.setMode === "function"
        })
        if (!main)
            return
        main.setMode(next)
        if (pageStack.currentPage !== main)
            pageStack.pop(main)
    }

    function navigateToCategory(slug) {
        var main = pageStack.find(function(p) {
            return typeof p.openCategory === "function"
        })
        if (!main)
            return
        main.openCategory(slug)
        if (pageStack.currentPage !== main)
            pageStack.pop(main)
    }

    cover: Component {
        CoverBackground {
            Column {
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.paddingLarge
                spacing: Theme.paddingSmall

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: Labels.appTitle()
                    font.pixelSize: Theme.fontSizeLarge
                }

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: Store.loaded
                          ? Labels.appCount(Store.appCount)
                          : (Store.loading ? Labels.loadingCatalog()
                                           : Labels.errorText(Store.error))
                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeSmall
                }

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    visible: Store.updatedAt > 0
                    text: Qt.formatDateTime(new Date(Store.updatedAt * 1000),
                                            "dd.MM.yyyy hh:mm")
                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeExtraSmall
                }
            }
        }
    }
}
