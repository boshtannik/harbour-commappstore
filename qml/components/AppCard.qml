import QtQuick 2.6
import QtQuick.Window 2.2
import Sailfish.Silica 1.0
import "."

// One full app card. It renders immediately from the catalog summary and asks
// the store for the rest (full description, packages, comments, related apps)
// only when it becomes active. In Explore that means one card at a time.
Column {
    id: root

    property var appData: ({})
    property bool active: true
    property bool showInstallAction: true

    property var detail: null
    property bool detailLoaded: false
    property string detailError: ""
    property bool expanded: false

    readonly property var info: detail !== null ? detail : (appData || ({}))
    // Some catalog screenshot URLs are stale and return 404. Keep them in the
    // list, but remember the failed ones and render an explicit error tile
    // instead of a blank page with a misleading counter.
    property var failedShots: ({})
    readonly property var screenshots: {
        var source = info.screenshots || []
        var valid = []
        for (var i = 0; i < source.length; ++i) {
            if (source[i] && String(source[i]).length > 0)
                valid.push(source[i])
        }
        return valid
    }
    readonly property var packages: info.packages || []
    readonly property var comments: info.comments || []
    readonly property var moreApps: info.more_from_developer || []
    readonly property var contributors: info.contributors || []

    readonly property string installLink: info.harpoon_link || ""
    readonly property string releasesLink: info.releases_url || ""
    readonly property string repoLink: info.repo_url || ""
    readonly property bool canInstall: installLink.length > 0
    readonly property bool needsPackage: detailLoaded
                                             && info.source === "RpmMdRepo"
                                             && installLink.length === 0
    readonly property bool canExpand: detailLoaded
                                      && info.description !== undefined
                                      && info.description !== null
                                      && info.description.length > 0
                                      && info.description !== (info.summary || "")

    signal developerClicked(string username)
    signal categoryClicked(string slug)
    signal appClicked(int id)
    signal screenshotClicked(var list, int index)
    signal errorOccurred(string message)

    width: parent ? parent.width : 0
    spacing: 0

    function maybeLoadDetail() {
        if (!active || detailLoaded || !appData || appData.id === undefined)
            return
        if (detailError.length > 0)
            return
        var cached = Store.detail(appData.id)
        if (cached !== null) {
            detail = cached
            detailLoaded = true
            detailError = ""
            return
        }
        Store.loadDetail(appData.id)
    }

    function reload() {
        if (!appData || appData.id === undefined)
            return
        detail = null
        detailLoaded = false
        detailError = ""
        Store.invalidateDetail(appData.id)
        maybeLoadDetail()
    }

    function retryDetail() {
        detailError = ""
        maybeLoadDetail()
    }

    function openExternal(url, message) {
        if (!url || url.length === 0)
            return
        if (Qt.openUrlExternally(url) === false)
            root.errorOccurred(message && message.length > 0 ? message : Labels.linkError())
    }

    // The card body has no Releases/Repository buttons any more: both links are
    // opened from the bottom pull-up menu (CardLinksMenu).
    function openReleases() {
        openExternal(releasesLink, Labels.linkError())
    }

    function openRepository() {
        openExternal(repoLink, Labels.linkError())
    }

    function hasText(value) {
        return value !== undefined && value !== null && String(value).length > 0
    }

    function markScreenshotFailed(url) {
        if (!url || failedShots[url])
            return
        var next = {}
        for (var key in failedShots)
            next[key] = true
        next[url] = true
        failedShots = next
    }

    // The gallery only lists screenshots that are known to load. The card
    // keeps a failed URL in place as a placeholder, but the full-screen viewer
    // skips it instead of rendering another placeholder.
    function openScreenshot(url) {
        var list = []
        for (var i = 0; i < screenshots.length; ++i) {
            var shot = screenshots[i]
            if (!failedShots[shot])
                list.push(shot)
        }
        var index = list.indexOf(url)
        if (index < 0)
            return
        screenshotClicked(list, index)
    }

    onAppDataChanged: {
        detail = null
        detailLoaded = false
        detailError = ""
        expanded = false
        failedShots = ({})
        maybeLoadDetail()
    }

    onActiveChanged: if (active) maybeLoadDetail()
    Component.onCompleted: maybeLoadDetail()

    Connections {
        target: Store

        onDetailReady: {
            if (root.appData && appId === root.appData.id) {
                root.detail = payload
                root.detailLoaded = true
                root.detailError = ""
            }
        }

        onDetailFailed: {
            if (root.appData && appId === root.appData.id)
                root.detailError = code
        }
    }

    // === Icon and header =================================================
    //
    // Icon on the left, name/developer/rating in one text block on the right.
    // This is the compact card header: it saves a whole icon-height row.

    Item {
        width: root.width
        height: headerRow.height + 2 * Theme.paddingLarge

        Row {
            id: headerRow

            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: Theme.horizontalPageMargin
                rightMargin: Theme.horizontalPageMargin
            }
            spacing: Theme.paddingLarge

            PlaceholderIcon {
                size: Theme.iconSizeExtraLarge
                name: root.info.name || ""
                iconUrl: root.info.icon_url || ""
            }

            Column {
                width: headerRow.width - Theme.iconSizeExtraLarge - headerRow.spacing
                spacing: Theme.paddingSmall

                Label {
                    width: parent.width
                    text: root.info.name || ""
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeLarge
                    font.family: Theme.fontFamilyHeading
                }

                BackgroundItem {
                    width: parent.width
                    height: developerLabel.height + Theme.paddingSmall
                    visible: root.hasText(root.info.owner)

                    Label {
                        id: developerLabel
                        anchors {
                            left: parent.left
                            verticalCenter: parent.verticalCenter
                        }
                        text: Labels.by(root.info.owner || "")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.secondaryHighlightColor
                        truncationMode: TruncationMode.Fade
                    }

                    onClicked: root.developerClicked(root.info.owner || "")
                }

                Item {
                    width: parent.width
                    height: ratingRow.height

                    RatingRow {
                        id: ratingRow
                        anchors.left: parent.left
                        rating: (root.info.rating === null || root.info.rating === undefined)
                                ? -1 : root.info.rating
                        count: root.info.ratings || 0
                    }
                }
            }
        }
    }

    // === Description =====================================================

    Item {
        width: root.width
        height: descriptionColumn.height + 2 * Theme.paddingMedium

        Column {
            id: descriptionColumn
            width: parent.width - 2 * Theme.horizontalPageMargin
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.paddingSmall

            Label {
                width: parent.width
                text: {
                    if (root.expanded && root.detailLoaded)
                        return root.info.description || ""
                    if (root.hasText(root.info.summary))
                        return root.info.summary
                    return root.info.description || Labels.noDescription()
                }
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primaryColor
                maximumLineCount: root.expanded ? 0 : 4
                elide: root.expanded ? Text.ElideNone : Text.ElideRight
            }

            BackgroundItem {
                visible: root.canExpand
                width: parent.width
                height: toggleLabel.height + Theme.paddingSmall

                Label {
                    id: toggleLabel
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.expanded ? Labels.showLess() : Labels.showMore()
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.highlightColor
                }

                onClicked: root.expanded = !root.expanded
            }

            BackgroundItem {
                visible: root.detailError.length > 0
                width: parent.width
                height: detailErrorLabel.height + Theme.paddingSmall

                Label {
                    id: detailErrorLabel
                    width: parent.width
                    text: Labels.errorText(root.detailError) + " · " + Labels.retry()
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }

                onClicked: root.retryDetail()
            }
        }
    }

    // === Screenshots =====================================================

    Item {
        width: root.width
        height: root.screenshots.length > 0
                ? Math.min(Math.round(root.width * 1.25), Math.round(Screen.height * 0.45))
                : 0
        visible: root.screenshots.length > 0
        clip: true

        Rectangle {
            anchors.fill: parent
            color: Theme.rgba(Theme.primaryColor, 0.06)
        }

        Flickable {
            id: carousel

            anchors.fill: parent
            contentWidth: strip.width
            contentHeight: height
            // Only horizontal drags belong to the screenshot strip; vertical
            // drags must reach the card and open its pull-down menu.
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            property int currentIndex: 0

            function updateIndex() {
                if (repeater.count === 0) {
                    currentIndex = 0
                    return
                }
                if (contentX <= 0) {
                    currentIndex = 0
                    return
                }
                if (contentX >= contentWidth - width - 1) {
                    currentIndex = repeater.count - 1
                    return
                }

                // The leftmost screenshot that is still visible under the
                // current scroll position is the one the counter describes.
                for (var i = 0; i < repeater.count; ++i) {
                    var item = repeater.itemAt(i)
                    if (item && item.width > 0 && item.x + item.width > contentX) {
                        currentIndex = i
                        return
                    }
                }
                currentIndex = repeater.count - 1
            }

            function snapToNearest() {
                if (contentWidth <= width + 1)
                    return

                var maxX = contentWidth - width
                var target = maxX
                if (contentX >= maxX - 1) {
                    target = maxX
                } else {
                    var bestDistance = Number.MAX_VALUE
                    for (var i = 0; i < repeater.count; ++i) {
                        var item = repeater.itemAt(i)
                        if (!item || item.width <= 0)
                            continue
                        var distance = Math.abs(item.x - contentX)
                        if (distance < bestDistance) {
                            bestDistance = distance
                            target = item.x
                        }
                    }
                    target = Math.min(Math.max(target, 0), maxX)
                }

                snapAnimation.to = target
                snapAnimation.restart()
            }

            onContentXChanged: updateIndex()
            onContentWidthChanged: updateIndex()
            onWidthChanged: updateIndex()
            onMovementEnded: snapToNearest()

            NumberAnimation {
                id: snapAnimation
                target: carousel
                property: "contentX"
                duration: 220
                easing.type: Easing.OutCubic
            }

            Row {
                id: strip

                // Centre the filmstrip when it is narrower than the carousel
                // (for example a single screenshot); keep it scrollable
                // otherwise.
                x: Math.max(0, (carousel.width - strip.width) / 2)
                height: carousel.height
                spacing: 0

                Repeater {
                    id: repeater
                    model: root.screenshots

                    delegate: Item {
                        id: shot

                        readonly property bool failed: root.failedShots[modelData] === true
                                                        || shotImage.status === Image.Error

                        // Every screenshot starts with the same 9:16 slot, so
                        // the strip is fully laid out before any image loads.
                        // Once the real size is known the slot animates to
                        // the image's aspect ratio, which avoids both empty
                        // bands around 21:9 shots and hard layout jumps.
                        readonly property int estimatedWidth:
                            Math.min(carousel.width,
                                     Math.round(carousel.height * 9 / 16))
                        readonly property int slotWidth: {
                            if (failed || shotImage.status !== Image.Ready
                                    || shotImage.sourceSize.height <= 0)
                                return estimatedWidth
                            var ratio = shotImage.sourceSize.width
                                        / shotImage.sourceSize.height
                            return Math.max(Theme.itemSizeMedium,
                                            Math.min(Math.round(carousel.width * 3),
                                                     Math.round(carousel.height * ratio)))
                        }

                        width: slotWidth
                        height: strip.height

                        Behavior on width {
                            NumberAnimation {
                                duration: 360
                                easing.type: Easing.OutCubic
                            }
                        }

                        Image {
                            id: shotImage
                            anchors.fill: parent
                            // Catalog summaries include screenshot URLs. Only
                            // download them for the card the user is actually
                            // looking at, never for cached neighbours.
                            visible: root.active && !shot.failed
                            source: root.active ? modelData : ""
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            cache: true

                            // The slot is reserved from the start; the image
                            // fades in on its place once it is ready.
                            opacity: 0

                            onSourceChanged: {
                                fadeIn.stop()
                                opacity = 0
                            }
                            onStatusChanged: {
                                if (status === Image.Error) {
                                    fadeIn.stop()
                                    opacity = 0
                                    root.markScreenshotFailed(modelData)
                                } else if (status === Image.Ready) {
                                    fadeIn.restart()
                                }
                            }

                            NumberAnimation {
                                id: fadeIn
                                target: shotImage
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 360
                                easing.type: Easing.OutCubic
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: shot.failed
                            color: Theme.rgba(Theme.primaryColor, 0.08)

                            Column {
                                width: parent.width - 2 * Theme.paddingMedium
                                anchors.centerIn: parent
                                spacing: Theme.paddingSmall

                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    source: "image://theme/icon-m-warning"
                                    color: Theme.secondaryColor
                                }

                                Label {
                                    width: parent.width
                                    text: Labels.screenshotUnavailable()
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    font.pixelSize: Theme.fontSizeExtraSmall
                                    color: Theme.secondaryColor
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !shot.failed
                            onClicked: root.openScreenshot(modelData)
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: root.screenshots.length > 1
            anchors {
                right: parent.right
                bottom: parent.bottom
                margins: Theme.paddingMedium
            }
            width: counterLabel.width + 2 * Theme.paddingSmall
            height: counterLabel.height + Theme.paddingSmall
            radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.55)

            Label {
                id: counterLabel
                anchors.centerIn: parent
                text: Labels.counter(carousel.currentIndex + 1, root.screenshots.length)
                font.pixelSize: Theme.fontSizeExtraSmall
                color: "white"
            }
        }
    }

    Item {
        width: root.width
        height: Theme.paddingLarge
        visible: root.screenshots.length > 0
    }

    // === Primary actions =================================================

    Column {
        width: root.width - 2 * Theme.horizontalPageMargin
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.paddingMedium

        Button {
            width: parent.width
            visible: root.showInstallAction && root.canInstall
            text: Labels.install()
            onClicked: root.openExternal(root.installLink, Labels.installError())
        }

        Label {
            width: parent.width
            visible: root.showInstallAction && root.canInstall
            text: Labels.installHint()
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }

        Label {
            width: parent.width
            visible: root.needsPackage
            text: Labels.packageUnknown()
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }
    }

    // === Version, category, contributors =================================

    Column {
        width: root.width - 2 * Theme.horizontalPageMargin
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.paddingSmall

        Label {
            width: parent.width
            visible: root.hasText(root.info.current_version)
            text: Labels.version() + " " + (root.info.current_version || Labels.versionUnknown())
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.secondaryColor
        }

        Label {
            width: parent.width
            visible: root.hasText(root.info.version_checked_at)
            text: Labels.checkedAt() + " " + (root.info.version_checked_at || "")
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }

        BackgroundItem {
            width: parent.width
            height: categoryLabel.height + Theme.paddingSmall
            visible: root.hasText(root.info.cat_slug)

            Label {
                id: categoryLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Labels.category() + ": "
                      + Labels.categoryName(root.info.cat_slug, root.info.category)
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.highlightColor
            }

            onClicked: root.categoryClicked(root.info.cat_slug || "")
        }

        Label {
            width: parent.width
            visible: root.contributors.length > 0
            text: Labels.contributors() + ": " + root.contributors.join(", ")
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }
    }

    // === Packages ========================================================

    Column {
        width: root.width
        visible: root.packages.length > 0
        spacing: Theme.paddingSmall

        SectionHeaderRow {
            width: parent.width
            title: Labels.packages()
            showAll: false
        }

        Label {
            x: Theme.horizontalPageMargin
            width: parent.width - 2 * Theme.horizontalPageMargin
            text: Labels.packagesHint()
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }

        Repeater {
            model: root.packages

            BackgroundItem {
                width: parent.width
                height: packageColumn.height + 2 * Theme.paddingSmall

                Column {
                    id: packageColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                        rightMargin: Theme.horizontalPageMargin
                    }
                    spacing: Theme.paddingSmall / 2

                    Label {
                        width: parent.width
                        text: modelData.label || modelData.url || ""
                        font.pixelSize: Theme.fontSizeSmall
                        truncationMode: TruncationMode.Fade
                    }

                    Label {
                        width: parent.width
                        text: modelData.url || ""
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: Theme.secondaryColor
                        truncationMode: TruncationMode.Fade
                    }
                }

                onClicked: root.openExternal(modelData.url || "", Labels.linkError())
            }
        }
    }

    // === Comments ========================================================

    Column {
        width: root.width
        visible: root.comments.length > 0
        spacing: Theme.paddingSmall

        SectionHeaderRow {
            width: parent.width
            title: Labels.comments()
            showAll: false
        }

        Repeater {
            model: root.comments

            Item {
                width: parent.width
                height: commentColumn.height + Theme.paddingMedium

                Column {
                    id: commentColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        leftMargin: Theme.horizontalPageMargin
                        rightMargin: Theme.horizontalPageMargin
                    }
                    spacing: Theme.paddingSmall / 2

                    Label {
                        width: parent.width
                        text: modelData.username || ""
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.highlightColor
                        truncationMode: TruncationMode.Fade
                    }

                    Label {
                        width: parent.width
                        visible: root.hasText(modelData.created_at)
                        text: modelData.created_at || ""
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: Theme.secondaryColor
                    }

                    Label {
                        width: parent.width
                        text: modelData.body || ""
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }
        }
    }

    // === More from this developer ========================================

    Column {
        width: root.width
        visible: root.moreApps.length > 0
        spacing: Theme.paddingSmall

        SectionHeaderRow {
            width: parent.width
            title: Labels.moreFromDeveloper()
            // The whole heading is clickable and opens the same developer page
            // as the nickname in the card header.
            showAll: root.hasText(root.info.owner)
            onAllClicked: root.developerClicked(root.info.owner || "")
        }

        Repeater {
            model: root.moreApps

            BackgroundItem {
                width: parent.width
                height: Theme.itemSizeSmall

                Label {
                    anchors {
                        left: parent.left
                        right: chevron.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: modelData.name || ""
                    font.pixelSize: Theme.fontSizeSmall
                    truncationMode: TruncationMode.Fade
                }

                Icon {
                    id: chevron
                    anchors {
                        right: parent.right
                        rightMargin: Theme.horizontalPageMargin
                        verticalCenter: parent.verticalCenter
                    }
                    source: "image://theme/icon-m-next"
                    color: Theme.secondaryColor
                }

                onClicked: root.appClicked(modelData.id)
            }
        }
    }

    Item {
        width: root.width
        height: Theme.paddingLarge
    }
}
