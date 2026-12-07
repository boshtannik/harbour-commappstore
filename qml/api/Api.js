.pragma library

// Network layer for the public Harpoon Store API.
//
// QML owns networking so Qt uses the system TLS stack and the shared image
// cache. Every function returns the raw response text: parsing and validation
// belong to the Rust core, which is stricter and easier to test.
//
// Endpoints (verified 06.12.2026):
//   GET /api/apps.json
//   GET /api/app/<id>.json
//   GET /api/developer/<username>.json
//
// There is no search endpoint and no pagination. The catalog is fetched once;
// details and developer profiles are fetched lazily.

var BASE_URL = "https://harpoon-store.manisak.com"
var TIMEOUT_MS = 20000

function _url(path, cacheBust) {
    var url = BASE_URL + path
    if (cacheBust) {
        url += (url.indexOf("?") >= 0 ? "&" : "?") + "t=" + Date.now()
    }
    return url
}

function _get(path, cacheBust, onSuccess, onError) {
    var xhr = new XMLHttpRequest()
    var finished = false

    function finish(callback, value) {
        if (finished)
            return
        finished = true
        callback(value)
    }

    xhr.onreadystatechange = function() {
        if (xhr.readyState !== XMLHttpRequest.DONE)
            return
        if (xhr.status === 200)
            finish(onSuccess, xhr.responseText)
        else
            finish(onError, xhr.status === 0 ? "network" : "http")
    }
    xhr.ontimeout = function() { finish(onError, "timeout") }
    xhr.onerror = function() { finish(onError, "network") }

    xhr.open("GET", _url(path, cacheBust), true)
    xhr.timeout = TIMEOUT_MS
    xhr.setRequestHeader("Accept", "application/json")
    xhr.send()
}

// The whole approved catalog plus the category list.
function catalog(onSuccess, onError) {
    _get("/api/apps.json", true, onSuccess, onError)
}

// Full description, packages, comments and "more from developer".
// The response does not contain `source`; the bridge recovers it by id.
function appDetail(id, onSuccess, onError) {
    _get("/api/app/" + encodeURIComponent("" + id) + ".json", true, onSuccess, onError)
}

// Developer profile and a deliberately small app list.
function developer(username, onSuccess, onError) {
    _get("/api/developer/" + encodeURIComponent(username) + ".json", true, onSuccess, onError)
}
