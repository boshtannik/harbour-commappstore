import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Navigation.js" as Navigation

// Developer profile with the deliberately small app list from the API.
Page {
    id: page

    property string username: ""
    property var profile: null
    property string errorCode: ""

    function load() {
        if (!username || username.length === 0)
            return
        profile = Store.developer(username)
        if (profile === null)
            Store.loadDeveloper(username)
    }

    function reload() {
        if (!username || username.length === 0)
            return
        Store.invalidateDeveloper(username)
        profile = null
        errorCode = ""
        Store.loadDeveloper(username)
    }

    Component.onCompleted: load()
    onUsernameChanged: load()

    Connections {
        target: Store

        onDeveloperReady: {
            if (who === page.username) {
                page.profile = payload
                page.errorCode = ""
            }
        }

        onDeveloperFailed: {
            if (who === page.username)
                page.errorCode = code
        }
    }

    SilicaListView {
        id: list

        anchors.fill: parent
        model: page.profile ? page.profile.apps : []
        cacheBuffer: height

        header: Column {
            width: list.width

            PageHeader {
                width: parent.width
                title: page.profile ? page.profile.username : page.username
            }

            Column {
                width: parent.width - 2 * Theme.horizontalPageMargin
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingSmall

                Label {
                    width: parent.width
                    visible: page.profile !== null
                    text: page.profile ? Labels.roleName(page.profile.role) : ""
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.highlightColor
                }

                Label {
                    width: parent.width
                    visible: page.profile !== null
                    text: page.profile ? Labels.developerSince(page.profile.member_since) : ""
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }

                Label {
                    width: parent.width
                    visible: page.profile !== null
                    text: page.profile ? Labels.appCount(page.profile.app_count) : ""
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }

                Item {
                    width: parent.width
                    height: Theme.paddingMedium
                }
            }
        }

        delegate: AppRow {
            width: list.width
            appData: modelData
            onActivated: Navigation.openApps(pageStack,
                                            Qt.resolvedUrl("AppPage.qml"),
                                            page.profile ? page.profile.apps
                                                         : [modelData],
                                            index)
        }

        AppMenu {
            showAbout: false
            showRefresh: true

            onAboutRequested: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            onExploreRequested: Navigation.toExplore(pageStack,
                                                     Qt.resolvedUrl("ExplorePage.qml"))
            onSearchRequested: Navigation.toSearch(pageStack)
            onRefreshRequested: page.reload()
        }
    }

    StatusView {
        anchors.fill: parent

        visible: page.profile === null
        busy: page.profile === null && page.errorCode.length === 0
        text: page.errorCode.length > 0
              ? Labels.errorText(page.errorCode)
              : Labels.loadingDeveloper()
        showButton: page.errorCode.length > 0
        buttonText: Labels.retry()
        onButtonClicked: page.reload()
    }
}
