.pragma library

// Page-local pages are separate QML files, so they cannot see the `app` id of
// the ApplicationWindow. These helpers reach the root MainPage through the
// page stack instead and switch it to a mode or category, popping everything
// that was pushed on top of it.

function findMain(pageStack) {
    return pageStack.find(function(page) {
        return typeof page.setMode === "function"
    })
}

function toMode(pageStack, mode) {
    var main = findMain(pageStack)
    if (!main)
        return
    main.setMode(mode)
    if (pageStack.currentPage !== main)
        pageStack.pop(main)
}

function toCategory(pageStack, slug) {
    var main = findMain(pageStack)
    if (!main)
        return
    main.openCategory(slug)
    if (pageStack.currentPage !== main)
        pageStack.pop(main)
}
