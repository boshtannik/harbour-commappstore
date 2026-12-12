import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column

            width: parent.width

            PageHeader {
                width: parent.width
                title: Labels.aboutTitle()
            }

            Column {
                width: parent.width - 2 * Theme.horizontalPageMargin
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingLarge

                Label {
                    width: parent.width
                    text: Labels.appTitle()
                    font.pixelSize: Theme.fontSizeLarge
                    font.family: Theme.fontFamilyHeading
                    color: Theme.highlightColor
                }

                Label {
                    width: parent.width
                    text: Labels.aboutVersion(bridge.version)
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                }

                Column {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: Labels.aboutData()
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.highlightColor
                    }

                    Label {
                        width: parent.width
                        text: Labels.aboutDataHint()
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.primaryColor
                    }

                    BackgroundItem {
                        width: parent.width
                        height: sourceLabel.height + Theme.paddingSmall

                        Label {
                            id: sourceLabel
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "harpoon-store.manisak.com"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.highlightColor
                        }

                        onClicked: Qt.openUrlExternally("https://harpoon-store.manisak.com")
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: Labels.search()
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.highlightColor
                    }

                    Label {
                        width: parent.width
                        text: Labels.aboutSearch()
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: Labels.install()
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.highlightColor
                    }

                    Label {
                        width: parent.width
                        text: Labels.aboutHarpoon()
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Label {
                    width: parent.width
                    text: Labels.aboutDescriptions()
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                }

                Label {
                    width: parent.width
                    text: Labels.aboutTelemetry()
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                }

                Column {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: Labels.aboutLicense()
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.highlightColor
                    }

                    Label {
                        width: parent.width
                        text: Labels.aboutLicenseText()
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.secondaryColor
                    }
                }

                Label {
                    width: parent.width
                    text: Labels.aboutThanks()
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                }
            }
        }

        PullDownMenu {
            MenuItem {
                text: Labels.publishNewApp()
                onClicked: Qt.openUrlExternally("https://harpoon-store.manisak.com/add")
            }

            MenuItem {
                text: Labels.openWebsite()
                onClicked: Qt.openUrlExternally("https://harpoon-store.manisak.com/")
            }
        }
    }
}
