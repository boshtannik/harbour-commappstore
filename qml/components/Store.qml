pragma Singleton
import QtQuick 2.6
import "../api/Api.js" as Api

// Shared catalog state. QML owns networking, the Rust bridge owns parsing and
// queries. Detail and developer responses are cached here so a card can be
// re-opened or re-shuffled without hitting the network again.
QtObject {
    id: store

    property bool loading: false
    property bool loaded: false
    property string error: ""

    property var home: []
    property var categories: []
    property int appCount: 0
    property var updatedAt: 0

    property var _details: ({})
    property var _detailPending: ({})
    property var _developers: ({})
    property var _developerPending: ({})
    property var _lists: ({})

    signal catalogUpdated()
    signal detailReady(int appId, var payload)
    signal detailFailed(int appId, string code)
    signal developerReady(string who, var payload)
    signal developerFailed(string who, string code)

    // === Catalog =========================================================

    function loadCatalog(refresh) {
        if (loading)
            return
        loading = true
        error = ""

        Api.catalog(function(text) {
            var code = bridge.set_catalog(text)
            if (code !== "") {
                loading = false
                error = code
                return
            }

            home = JSON.parse(bridge.home)
            categories = JSON.parse(bridge.categories)
            appCount = bridge.app_count
            updatedAt = bridge.updated_at
            _lists = ({})
            loaded = true
            loading = false
            catalogUpdated()
        }, function(code) {
            loading = false
            error = code
        })
    }

    function search(query, selectedCategories, sort) {
        if (!loaded)
            return []
        var categories = selectedCategories || []
        return JSON.parse(bridge.search(query || "", categories.join(","), sort || "new"))
    }

    // Sorted catalog queries are cached until the catalog is refreshed. Home,
    // the "All" pages and the card pager all ask for the same lists, so this
    // avoids sorting and serializing the whole catalog again for each use.
    function list(sort) {
        if (!loaded)
            return []
        var key = sort || "new"
        if (_lists[key] !== undefined)
            return _lists[key]
        var apps = JSON.parse(bridge.app_list(key))
        _lists[key] = apps
        return apps
    }

    function explore(seed) {
        if (!loaded)
            return []
        return JSON.parse(bridge.explore(seed))
    }

    function summary(id) {
        if (!loaded)
            return null
        var text = bridge.app_summary(id)
        return text === "null" || text.length === 0 ? null : JSON.parse(text)
    }

    // === Details =========================================================

    function detail(id) {
        return _details[id] !== undefined ? _details[id] : null
    }

    function loadDetail(id) {
        id = Number(id)
        if (isNaN(id))
            return
        if (_details[id] !== undefined) {
            detailReady(id, _details[id])
            return
        }
        if (_detailPending[id])
            return

        _detailPending[id] = true
        Api.appDetail(id, function(text) {
            delete _detailPending[id]
            var normalized = bridge.normalize_app_detail(text)
            if (!normalized || normalized.length === 0) {
                detailFailed(id, "parse")
                return
            }
            var data = JSON.parse(normalized)
            _details[id] = data
            detailReady(id, data)
        }, function(code) {
            delete _detailPending[id]
            detailFailed(id, code)
        })
    }

    function invalidateDetail(id) {
        delete _details[id]
    }

    // === Developer =======================================================

    function developer(username) {
        return _developers[username] !== undefined ? _developers[username] : null
    }

    function loadDeveloper(username) {
        if (!username || username.length === 0)
            return
        if (_developers[username] !== undefined) {
            developerReady(username, _developers[username])
            return
        }
        if (_developerPending[username])
            return

        _developerPending[username] = true
        Api.developer(username, function(text) {
            delete _developerPending[username]
            var normalized = bridge.normalize_developer(text)
            if (!normalized || normalized.length === 0) {
                developerFailed(username, "parse")
                return
            }
            var data = JSON.parse(normalized)
            _developers[username] = data
            developerReady(username, data)
        }, function(code) {
            delete _developerPending[username]
            developerFailed(username, code)
        })
    }

    function invalidateDeveloper(username) {
        delete _developers[username]
    }
}
