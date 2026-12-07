import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Share 1.0
import "../components"

// Full app card pushed from a list, search result, developer or another card.
// Horizontal swipes browse through the source list; an auto-hiding bottom
// panel keeps back navigation and installation within thumb reach without
// conflicting with PageStack back gestures.
Page {
    id: page

    property var apps: []
    property int initialIndex: 0
    property var appData: ({})

    readonly property var modelApps: (apps && apps.length > 0)
                                     ? apps
                                     : (appData && appData.id !== undefined ? [appData] : [])
    readonly property var currentCard: pager.currentItem ? pager.currentItem.cardItem : null
    readonly property var currentApp: {
        if (currentCard)
            return currentCard.info
        if (modelApps.length > 0 && pager.currentIndex >= 0 && pager.currentIndex < modelApps.length)
            return modelApps[pager.currentIndex]
        return ({})
    }
    readonly property string shareUrl: (currentApp.repo_url
                                        || (currentCard ? currentCard.installLink : "")
                                        || "")
    property bool panelVisible: true

    backNavigation: modelApps.length <= 1

    function isMovingAny() {
        var flick = pager.currentItem ? pager.currentItem.flickableItem : null
        return pager.moving || pager.dragging
               || (flick !== null && (flick.moving || flick.dragging))
    }

    function revealPanel() {
        panelVisible = true
        if (isMovingAny())
            hideTimer.stop()
        else
            hideTimer.restart()
    }

    function handleScrollActivity() {
        if (isMovingAny()) {
            panelVisible = true
            hideTimer.stop()
        } else if (panelVisible) {
            hideTimer.restart()
        }
    }

    function openFromMore(id, moreApps) {
        var resolved = []
        var targetIndex = 0
        if (moreApps && moreApps.length > 0) {
            for (var i = 0; i < moreApps.length; ++i) {
                var item = Store.summary(moreApps[i].id)
                if (item) {
                    if (item.id === id)
                        targetIndex = resolved.length
                    resolved.push(item)
                }
            }
        }
        if (resolved.length === 0) {
            var single = Store.summary(id)
            if (!single)
                return
            resolved = [single]
            targetIndex = 0
        }
        pageStack.push(Qt.resolvedUrl("AppPage.qml"),
                       { apps: resolved, initialIndex: targetIndex })
    }

    function shareApp() {
        if (shareUrl.length === 0) {
            banner.show(Labels.linkError())
            return
        }
        shareAction.resources = [ { "type": "text/x-url", "status": shareUrl } ]
        shareAction.trigger()
    }

    onStatusChanged: {
        if (status === PageStatus.Active)
            revealPanel()
        else
            hideTimer.stop()
    }

    Component.onCompleted: {
        if (pager.width > 0 && modelApps.length > 0) {
            pager.positioned = true
            var idx = Math.max(0, Math.min(initialIndex, modelApps.length - 1))
            pager.currentIndex = idx
            pager.positionViewAtIndex(idx, ListView.Beginning)
        }
        revealPanel()
    }

    Timer {
        id: hideTimer
        interval: 3000
        repeat: false
        onTriggered: {
            if (!page.isMovingAny())
                page.panelVisible = false
        }
    }

    ShareAction {
        id: shareAction
        title: page.currentApp.name || ""
        mimeType: "text/x-url"
    }

    ListView {
        id: pager

        property bool positioned: false

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: bottomPanel.top
        }
        orientation: ListView.Horizontal
        model: page.modelApps
        snapMode: ListView.SnapOneItem
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: width
        clip: true

        onWidthChanged: {
            if (width <= 0 || page.modelApps.length === 0)
                return
            if (!positioned) {
                positioned = true
                var idx = Math.max(0, Math.min(page.initialIndex, page.modelApps.length - 1))
                currentIndex = idx
                positionViewAtIndex(idx, ListView.Beginning)
            } else {
                positionViewAtIndex(currentIndex, ListView.Beginning)
            }
        }
        onMovingChanged: page.handleScrollActivity()
        onDraggingChanged: page.handleScrollActivity()
        onCurrentIndexChanged: page.revealPanel()

        delegate: Item {
            id: delegateItem

            width: pager.width
            height: pager.height

            property bool currentItem: ListView.isCurrentItem
            property alias cardItem: card
            property alias flickableItem: cardFlickable

            SilicaFlickable {
                id: cardFlickable

                anchors.fill: parent
                contentHeight: card.height + Theme.paddingLarge
                flickableDirection: Flickable.VerticalFlick

                onMovingChanged: {
                    if (delegateItem.currentItem)
                        page.handleScrollActivity()
                }
                onDraggingChanged: {
                    if (delegateItem.currentItem)
                        page.handleScrollActivity()
                }

                AppCard {
                    id: card

                    width: parent.width
                    appData: modelData
                    showInstallAction: false
                    active: delegateItem.currentItem && page.status === PageStatus.Active

                    onDeveloperClicked: pageStack.push(Qt.resolvedUrl("DeveloperPage.qml"),
                                                       { username: username })
                    onCategoryClicked: app.navigateToCategory(slug)
                    onAppClicked: page.openFromMore(id, card.moreApps)
                    onScreenshotClicked: pageStack.push(Qt.resolvedUrl("ScreenshotPage.qml"),
                                                        { screenshots: list, currentIndex: index })
                    onErrorOccurred: banner.show(message)
                }

                AppMenu {
                    showShare: page.shareUrl.length > 0

                    onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
                    onExploreRequested: app.navigateToMode("explore")
                    onSearchRequested: app.navigateToMode("search")
                    onShareRequested: page.shareApp()
                }
            }
        }
    }

    Rectangle {
        id: bottomPanel

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: page.panelVisible ? Theme.itemSizeMedium : 0
        opacity: page.panelVisible ? 1.0 : 0.0
        enabled: page.panelVisible
        clip: true
        color: Theme.rgba(Theme.highlightBackgroundColor, 0.15)

        Behavior on height {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InOutQuad
            }
        }

        Behavior on opacity {
            FadeAnimation { duration: 150 }
        }

        IconButton {
            id: backButton

            anchors {
                left: parent.left
                leftMargin: Theme.paddingSmall
                verticalCenter: parent.verticalCenter
            }
            icon.source: "image://theme/icon-m-back"
            onClicked: pageStack.pop()
        }

        Button {
            anchors {
                right: parent.right
                rightMargin: Theme.horizontalPageMargin
                verticalCenter: parent.verticalCenter
            }
            preferredWidth: Theme.buttonWidthSmall
            visible: page.currentCard !== null && page.currentCard.canInstall
            text: Labels.installShort()
            onClicked: {
                if (page.currentCard)
                    page.currentCard.openExternal(page.currentCard.installLink,
                                                  Labels.installError())
            }
        }
    }

    ErrorBanner {
        id: banner
    }
}
