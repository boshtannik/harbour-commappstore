.pragma library

// Page-local pages are separate QML files, so they cannot see the `app` id of
// the ApplicationWindow. These helpers find the root pages through the page
// stack and open or return to them, so the system back gesture returns where
// the user came from.

function findMain(pageStack) {
    return pageStack.find(function(page) {
        return page && page.isMainPage === true
    })
}

function findSearch(pageStack) {
    return pageStack.find(function(page) {
        return page && page.isSearchPage === true
    })
}

function findExplore(pageStack) {
    return pageStack.find(function(page) {
        return page && page.isExplorePage === true
    })
}

// Explore is a normal page now. If it is already somewhere in the stack, go
// back to it; otherwise open it above the current page so back returns here.
function toExplore(pageStack, pageUrl) {
    var explore = findExplore(pageStack)
    if (explore) {
        if (pageStack.currentPage !== explore)
            pageStack.pop(explore)
        return explore
    }
    return pageStack.push(pageUrl)
}

function toSearch(pageStack) {
    var search = findSearch(pageStack)
    if (search) {
        if (pageStack.currentPage !== search)
            pageStack.pop(search)
        return
    }
    var main = findMain(pageStack)
    if (main)
        main.openSearch("")
}

function toCategory(pageStack, slug) {
    var search = findSearch(pageStack)
    if (search) {
        if (pageStack.currentPage !== search)
            pageStack.pop(search)
        search.selectCategory(slug)
        return
    }
    var main = findMain(pageStack)
    if (main)
        main.openSearch(slug)
}

// Single entry point for opening an app card from any list. Every caller passes
// the card page URL resolved at its own call site and the source list plus the
// tapped index. Keeping the clamp and the push here means all lists (home,
// "All", search, developer, related apps) behave identically.
function openApps(pageStack, pageUrl, apps, index) {
    if (!apps || apps.length === 0)
        return
    var safeIndex = (index !== undefined && index >= 0 && index < apps.length)
                    ? index
                    : 0
    return pageStack.push(pageUrl, { apps: apps, initialIndex: safeIndex })
}
