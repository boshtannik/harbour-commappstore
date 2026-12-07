//! Rust ↔ QML bridge for the community catalog.
//!
//! QML owns networking (`XMLHttpRequest`) and images. This bridge owns the
//! catalog model, validation, sorting, filtering and release links. Everything
//! crossing the boundary is either a small command or a JSON snapshot.

use std::time::{SystemTime, UNIX_EPOCH};

use commappstore_core::{self as core, Catalog, Sort};
use qmetaobject::*;

#[derive(QObject)]
pub struct AppBridge {
    base: qt_base_class!(trait QObject),

    /// Three home sections as JSON: `[{ "key": "...", "apps": [...] }]`.
    home: qt_property!(QString; NOTIFY home_changed),
    home_changed: qt_signal!(),

    /// Category list as JSON: `[{ "id", "slug", "name", "count" }]`.
    categories: qt_property!(QString; NOTIFY categories_changed),
    categories_changed: qt_signal!(),

    /// Number of apps in the last successfully parsed catalog.
    app_count: qt_property!(i32; NOTIFY app_count_changed),
    app_count_changed: qt_signal!(),

    /// Unix time of the last successful catalog load.
    updated_at: qt_property!(i64; NOTIFY updated_at_changed),
    updated_at_changed: qt_signal!(),

    /// Build version: `1.0.0-1` in the RPM, Cargo version outside it.
    version: qt_property!(QString; CONST),

    catalog: Catalog,

    /// Parse the raw `/api/apps.json` response. Returns an empty string on
    /// success or a stable error code (`parse`) that QML translates.
    set_catalog: qt_method!(fn(&mut self, json: QString) -> QString),

    /// Search by text and categories. `categories` is a comma-separated list of
    /// slugs. Returns a JSON array of app summaries.
    search: qt_method!(
        fn(&mut self, query: QString, categories: QString, sort: QString) -> QString
    ),

    /// All apps in one sort order, as a JSON array.
    app_list: qt_method!(fn(&mut self, sort: QString) -> QString),

    /// A finite shuffled list for the Explore section.
    explore: qt_method!(fn(&mut self, seed: i64) -> QString),

    /// One app summary from the loaded catalog, or `null`.
    app_summary: qt_method!(fn(&mut self, id: i32) -> QString),

    /// Parse `/api/app/:id.json` and return an enriched JSON object. Returns an
    /// empty string when the response cannot be parsed.
    normalize_app_detail: qt_method!(fn(&mut self, json: QString) -> QString),

    /// Parse `/api/developer/:username.json`.
    normalize_developer: qt_method!(fn(&mut self, json: QString) -> QString),

    /// Host-based release page for a repository URL; empty when unknown.
    /// `source` lets self-hosted Forgejo/Gitea instances be recognised.
    releases_url: qt_method!(
        fn(&mut self, repo_url: QString, source: QString) -> QString
    ),

    /// Official Harpoon deep link. An empty `package` means "not needed".
    harpoon_link: qt_method!(
        fn(&mut self, repo_url: QString, source: QString, package: QString) -> QString
    ),
}

impl Default for AppBridge {
    fn default() -> Self {
        Self {
            base: Default::default(),
            home: QString::from("[]"),
            home_changed: Default::default(),
            categories: QString::from("[]"),
            categories_changed: Default::default(),
            app_count: 0,
            app_count_changed: Default::default(),
            updated_at: 0,
            updated_at_changed: Default::default(),
            version: QString::from(build_version()),
            catalog: Catalog::default(),
            set_catalog: Default::default(),
            search: Default::default(),
            app_list: Default::default(),
            explore: Default::default(),
            app_summary: Default::default(),
            normalize_app_detail: Default::default(),
            normalize_developer: Default::default(),
            releases_url: Default::default(),
            harpoon_link: Default::default(),
        }
    }
}

impl AppBridge {
    fn set_catalog(&mut self, json: QString) -> QString {
        let parsed = match core::parse_catalog(&json.to_string()) {
            Ok(parsed) => parsed,
            Err(code) => return QString::from(code),
        };

        self.home = to_qstring(&core::home_json(&parsed));
        self.home_changed();
        self.categories = to_qstring(&core::categories_json(&parsed));
        self.categories_changed();
        self.app_count = parsed.apps.len() as i32;
        self.app_count_changed();
        self.updated_at = now_secs();
        self.updated_at_changed();
        self.catalog = parsed;
        QString::default()
    }

    fn search(&mut self, query: QString, categories: QString, sort: QString) -> QString {
        let categories = categories
            .to_string()
            .split(',')
            .map(|value| value.trim().to_string())
            .filter(|value| !value.is_empty())
            .collect::<Vec<_>>();
        let sort = Sort::from_key(&sort.to_string());
        let apps = core::search(&self.catalog, &query.to_string(), &categories, sort);
        to_qstring(&core::apps_json(&apps))
    }

    fn app_list(&mut self, sort: QString) -> QString {
        let apps = core::sorted_apps(&self.catalog, Sort::from_key(&sort.to_string()));
        to_qstring(&core::apps_json(&apps))
    }

    fn explore(&mut self, seed: i64) -> QString {
        let apps = core::explore(&self.catalog, seed.max(0) as u64);
        to_qstring(&core::apps_json(&apps))
    }

    fn app_summary(&mut self, id: i32) -> QString {
        match self.catalog.apps.iter().find(|app| app.id == id as i64) {
            Some(app) => to_qstring(&app.to_json()),
            None => QString::from("null"),
        }
    }

    fn normalize_app_detail(&mut self, json: QString) -> QString {
        match core::parse_detail(&json.to_string()) {
            Ok(mut detail) => {
                // The detail endpoint omits `source` even though the list has
                // it. Recover it from the loaded catalog so Harpoon links and
                // release pages stay correct, especially for RpmMdRepo.
                if detail.app.source.is_empty() {
                    if let Some(source) = self
                        .catalog
                        .apps
                        .iter()
                        .find(|app| app.id == detail.app.id)
                        .map(|app| app.source.clone())
                    {
                        detail.app.source = source;
                    }
                }
                to_qstring(&detail.to_json())
            }
            Err(_) => QString::default(),
        }
    }

    fn normalize_developer(&mut self, json: QString) -> QString {
        match core::parse_developer(&json.to_string()) {
            Ok(developer) => to_qstring(&developer.to_json()),
            Err(_) => QString::default(),
        }
    }

    fn releases_url(&mut self, repo_url: QString, source: QString) -> QString {
        core::releases_url_for(&repo_url.to_string(), &source.to_string())
            .map(QString::from)
            .unwrap_or_default()
    }

    fn harpoon_link(&mut self, repo_url: QString, source: QString, package: QString) -> QString {
        let package = package.to_string();
        let package = package.trim();
        let package = if package.is_empty() {
            None
        } else {
            Some(package)
        };
        core::harpoon_link(&repo_url.to_string(), &source.to_string(), package)
            .map(QString::from)
            .unwrap_or_default()
    }
}

fn to_qstring(value: &serde_json::Value) -> QString {
    QString::from(serde_json::to_string(value).unwrap_or_else(|_| "null".into()))
}

fn now_secs() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs() as i64)
        .unwrap_or(0)
}

fn build_version() -> &'static str {
    option_env!("COMMAPPSTORE_BUILD_VERSION").unwrap_or(env!("CARGO_PKG_VERSION"))
}
