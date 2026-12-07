import QtQuick 2.6
import Sailfish.Silica 1.0
import "."

// Multi-select category chips. An empty selection means "All".
//
// The component never writes to `selected` itself: it emits the new list and
// the owning page stores it. That keeps the `selected: app.searchCategories`
// binding alive when the page resets the filter.
Item {
    id: root

    property var categories: []
    property var selected: []

    signal selectionChanged(var selection)

    width: parent ? parent.width : 0
    height: chips.height

    function isSelected(slug) {
        if (slug === "")
            return root.selected.length === 0
        return root.selected.indexOf(slug) !== -1
    }

    function toggle(slug) {
        var next
        if (slug === "") {
            next = []
        } else {
            next = root.selected.slice()
            var at = next.indexOf(slug)
            if (at === -1)
                next.push(slug)
            else
                next.splice(at, 1)
        }
        root.selectionChanged(next)
    }

    Flow {
        id: chips
        width: parent.width
        spacing: Theme.paddingSmall

        Repeater {
            model: {
                var list = [{ "slug": "", "name": Labels.all() }]
                for (var i = 0; i < root.categories.length; ++i)
                    list.push(root.categories[i])
                return list
            }

            delegate: BackgroundItem {
                width: chipLabel.width + 2 * Theme.paddingMedium
                height: Math.max(Theme.itemSizeExtraSmall,
                                 chipLabel.height + 2 * Theme.paddingSmall)

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: root.isSelected(modelData.slug)
                           ? Theme.rgba(Theme.highlightColor, 0.35)
                           : Theme.rgba(Theme.primaryColor, 0.10)
                }

                Label {
                    id: chipLabel
                    anchors.centerIn: parent
                    text: modelData.name
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.isSelected(modelData.slug)
                           ? Theme.highlightColor
                           : Theme.primaryColor
                }

                onClicked: root.toggle(modelData.slug)
            }
        }
    }
}
