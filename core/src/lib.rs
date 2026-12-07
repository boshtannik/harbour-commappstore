//! Catalog model for the Harpoon Store community app catalog.
//!
//! This crate deliberately has no Qt and no filesystem. QML fetches JSON with
//! `XMLHttpRequest`; the bridge hands the raw text to the functions below and
//! receives a compact JSON snapshot for `SilicaListView`.
//!
//! All user-facing wording stays in QML. This crate returns keys such as
//! `"new"`, `"popular"`, `"top_rated"` and stable error codes.

use std::cmp::Ordering;

use serde::Deserialize;
use serde_json::{json, Value};

/// Public catalog API. Icon and screenshot paths are relative to this base.
pub const BASE_URL: &str = "https://harpoon-store.manisak.com";

/// How many apps each home section shows before "All".
pub const HOME_SECTION_SIZE: usize = 6;

/// Card summaries are capped so a long first line does not dominate the card.
pub const MAX_SUMMARY: usize = 180;

// === Public model ==========================================================

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Category {
    pub id: i64,
    pub slug: String,
    pub name: String,
    pub count: u32,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct App {
    pub id: i64,
    pub name: String,
    pub icon_url: String,
    pub description: String,
    pub repo_url: String,
    pub current_version: Option<String>,
    pub version_checked_at: Option<String>,
    pub category: String,
    pub cat_slug: String,
    pub rating: Option<f64>,
    pub ratings: u32,
    pub owner: String,
    pub owner_id: i64,
    pub contributors: Vec<String>,
    pub screenshots: Vec<String>,
    pub source: String,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Package {
    pub id: i64,
    pub label: String,
    pub url: String,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Comment {
    pub id: i64,
    pub body: String,
    pub username: String,
    pub created_at: String,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct AppRef {
    pub id: i64,
    pub name: String,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct AppDetail {
    pub app: App,
    pub packages: Vec<Package>,
    pub comments: Vec<Comment>,
    pub more_from_developer: Vec<AppRef>,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Developer {
    pub username: String,
    pub role: String,
    pub member_since: String,
    pub app_count: u32,
    pub apps: Vec<App>,
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Catalog {
    pub categories: Vec<Category>,
    pub apps: Vec<App>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Sort {
    New,
    Popular,
    TopRated,
    Name,
}

impl Sort {
    pub fn from_key(key: &str) -> Self {
        match key {
            "popular" => Self::Popular,
            "top_rated" => Self::TopRated,
            "name" => Self::Name,
            _ => Self::New,
        }
    }
}

// === Tolerant input DTOs ==================================================
//
// The server is the only source of truth, but a missing or null field should
// never crash the catalog screen. Every field is optional here; the conversion
// below fills sensible defaults and drops entries without a usable id.

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct CatalogDto {
    categories: Vec<CategoryDto>,
    apps: Vec<AppDto>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct CategoryDto {
    id: Option<i64>,
    slug: Option<String>,
    name: Option<String>,
    count: Option<u32>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct AppDto {
    id: Option<i64>,
    name: Option<String>,
    #[serde(rename = "iconUrl")]
    icon_url: Option<String>,
    description: Option<String>,
    repo_url: Option<String>,
    current_version: Option<String>,
    version_checked_at: Option<String>,
    category: Option<String>,
    cat_slug: Option<String>,
    rating: Option<f64>,
    ratings: Option<u32>,
    owner: Option<String>,
    owner_id: Option<i64>,
    contributors: Option<Vec<String>>,
    screenshots: Option<Vec<String>>,
    source: Option<String>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct DetailDto {
    #[serde(flatten)]
    app: AppDto,
    packages: Vec<PackageDto>,
    comments: Vec<CommentDto>,
    more_from_developer: Vec<AppRefDto>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct PackageDto {
    id: Option<i64>,
    label: Option<String>,
    url: Option<String>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct CommentDto {
    id: Option<i64>,
    body: Option<String>,
    username: Option<String>,
    created_at: Option<String>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct AppRefDto {
    id: Option<i64>,
    name: Option<String>,
}

#[derive(Debug, Deserialize, Default)]
#[serde(default)]
struct DeveloperDto {
    username: Option<String>,
    role: Option<String>,
    member_since: Option<String>,
    app_count: Option<u32>,
    apps: Vec<AppDto>,
}

// === Parsing ==============================================================

pub fn parse_catalog(text: &str) -> Result<Catalog, &'static str> {
    let dto: CatalogDto = serde_json::from_str(text).map_err(|_| "parse")?;
    let categories = dto
        .categories
        .iter()
        .filter_map(Category::from_dto)
        .collect::<Vec<_>>();
    let apps = dto
        .apps
        .iter()
        .filter_map(App::from_dto)
        .collect::<Vec<_>>();
    Ok(Catalog { categories, apps })
}

pub fn parse_detail(text: &str) -> Result<AppDetail, &'static str> {
    let dto: DetailDto = serde_json::from_str(text).map_err(|_| "parse")?;
    let app = App::from_dto(&dto.app).ok_or("parse")?;
    Ok(AppDetail {
        app,
        packages: dto
            .packages
            .iter()
            .filter_map(Package::from_dto)
            .collect(),
        comments: dto
            .comments
            .iter()
            .filter_map(Comment::from_dto)
            .collect(),
        more_from_developer: dto
            .more_from_developer
            .iter()
            .filter_map(AppRef::from_dto)
            .collect(),
    })
}

pub fn parse_developer(text: &str) -> Result<Developer, &'static str> {
    let dto: DeveloperDto = serde_json::from_str(text).map_err(|_| "parse")?;
    let username = clean(dto.username);
    let apps = dto
        .apps
        .iter()
        .filter_map(|app| {
            let mut converted = App::from_dto(app)?;
            if converted.owner.is_empty() {
                converted.owner = username.clone();
            }
            Some(converted)
        })
        .collect::<Vec<_>>();
    Ok(Developer {
        username,
        role: clean(dto.role),
        member_since: clean(dto.member_since),
        app_count: dto.app_count.unwrap_or(apps.len() as u32),
        apps,
    })
}

impl Category {
    fn from_dto(dto: &CategoryDto) -> Option<Self> {
        let slug = clean(dto.slug.clone());
        let name = clean(dto.name.clone());
        if slug.is_empty() && name.is_empty() {
            return None;
        }
        Some(Self {
            id: dto.id.unwrap_or(0),
            slug,
            name,
            count: dto.count.unwrap_or(0),
        })
    }
}

impl App {
    /// One-line card summary: the first non-empty line of the description with
    /// runs of whitespace collapsed. List descriptions are already truncated by
    /// the server, but the first line is still the most useful part.
    pub fn summary(&self) -> String {
        summary_of(&self.description)
    }

    fn from_dto(dto: &AppDto) -> Option<Self> {
        let id = dto.id?;
        if id <= 0 {
            return None;
        }
        Some(Self {
            id,
            name: clean(dto.name.clone()),
            icon_url: clean(dto.icon_url.clone()),
            description: normalize_text(dto.description.clone()),
            repo_url: clean(dto.repo_url.clone()),
            current_version: optional_clean(dto.current_version.clone()),
            version_checked_at: optional_clean(dto.version_checked_at.clone()),
            category: clean(dto.category.clone()),
            cat_slug: clean(dto.cat_slug.clone()),
            rating: dto.rating.filter(|value| value.is_finite()),
            ratings: dto.ratings.unwrap_or(0),
            owner: clean(dto.owner.clone()),
            owner_id: dto.owner_id.unwrap_or(0),
            contributors: clean_list(dto.contributors.as_deref()),
            screenshots: clean_list(dto.screenshots.as_deref()),
            source: clean(dto.source.clone()),
        })
    }
}

impl Package {
    fn from_dto(dto: &PackageDto) -> Option<Self> {
        let url = clean(dto.url.clone());
        if url.is_empty() {
            return None;
        }
        Some(Self {
            id: dto.id.unwrap_or(0),
            label: clean(dto.label.clone()),
            url,
        })
    }
}

impl Comment {
    fn from_dto(dto: &CommentDto) -> Option<Self> {
        let body = clean(dto.body.clone());
        if body.is_empty() {
            return None;
        }
        Some(Self {
            id: dto.id.unwrap_or(0),
            body: normalize_text(Some(body)),
            username: clean(dto.username.clone()),
            created_at: clean(dto.created_at.clone()),
        })
    }
}

impl AppRef {
    fn from_dto(dto: &AppRefDto) -> Option<Self> {
        let id = dto.id?;
        if id <= 0 {
            return None;
        }
        Some(Self {
            id,
            name: clean(dto.name.clone()),
        })
    }
}

fn clean(value: Option<String>) -> String {
    value.unwrap_or_default().trim().to_string()
}

/// Normalise the server text: CRLF and lone CR become LF, trailing spaces are
/// removed from every line, and the whole value is trimmed. The API stores raw
/// text, so this is what both list summaries and full detail descriptions use.
fn normalize_text(value: Option<String>) -> String {
    let text = value.unwrap_or_default();
    let text = text.replace("\r\n", "\n").replace('\r', "\n");
    text.split('\n')
        .map(str::trim_end)
        .collect::<Vec<_>>()
        .join("\n")
        .trim()
        .to_string()
}

fn collapse_whitespace(value: &str) -> String {
    value.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn summary_of(description: &str) -> String {
    let line = description
        .lines()
        .map(str::trim)
        .find(|line| !line.is_empty())
        .map(collapse_whitespace)
        .unwrap_or_default();
    truncate_chars(&line, MAX_SUMMARY)
}

fn truncate_chars(text: &str, max: usize) -> String {
    if text.chars().count() <= max {
        return text.to_string();
    }
    let mut result = text.chars().take(max.saturating_sub(1)).collect::<String>();
    result.push('…');
    result
}

fn optional_clean(value: Option<String>) -> Option<String> {
    let value = clean(value);
    if value.is_empty() {
        None
    } else {
        Some(value)
    }
}

fn clean_list(values: Option<&[String]>) -> Vec<String> {
    values
        .unwrap_or_default()
        .iter()
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty())
        .collect()
}

// === Queries ==============================================================

#[derive(Debug, Clone, PartialEq)]
pub struct HomeSection {
    pub key: &'static str,
    pub apps: Vec<App>,
}

pub fn home_sections(catalog: &Catalog) -> Vec<HomeSection> {
    [
        ("new", Sort::New),
        ("popular", Sort::Popular),
        ("top_rated", Sort::TopRated),
    ]
    .into_iter()
    .map(|(key, sort)| {
        let mut apps = catalog.apps.clone();
        sort_apps(&mut apps, sort);
        apps.truncate(HOME_SECTION_SIZE);
        HomeSection { key, apps }
    })
    .collect()
}

pub fn sorted_apps(catalog: &Catalog, sort: Sort) -> Vec<App> {
    let mut apps = catalog.apps.clone();
    sort_apps(&mut apps, sort);
    apps
}

/// Text and category filters are combined as
/// `query AND (category1 OR category2 ...)`.
///
/// The query is split on whitespace; every token must occur somewhere in the
/// name, description, owner, category name or category slug. This makes
/// "signal messenger" find Whisperfish even if the words are far apart.
pub fn search(catalog: &Catalog, query: &str, categories: &[String], sort: Sort) -> Vec<App> {
    let tokens = query
        .split_whitespace()
        .map(|token| token.to_lowercase())
        .collect::<Vec<_>>();
    let categories = categories
        .iter()
        .map(|value| value.trim())
        .filter(|value| !value.is_empty())
        .collect::<Vec<_>>();

    let mut apps = catalog
        .apps
        .iter()
        .filter(|app| {
            if !categories.is_empty()
                && !categories
                    .iter()
                    .any(|category| app.cat_slug.eq_ignore_ascii_case(category))
            {
                return false;
            }
            if tokens.is_empty() {
                return true;
            }
            let haystack = format!(
                "{} {} {} {} {}",
                app.name, app.description, app.owner, app.category, app.cat_slug
            )
            .to_lowercase();
            tokens.iter().all(|token| haystack.contains(token))
        })
        .cloned()
        .collect::<Vec<_>>();

    sort_apps(&mut apps, sort);
    apps
}

pub fn sort_apps(apps: &mut [App], sort: Sort) {
    match sort {
        Sort::New => apps.sort_by(|a, b| b.id.cmp(&a.id)),
        Sort::Popular => apps.sort_by(|a, b| {
            b.ratings
                .cmp(&a.ratings)
                .then_with(|| rating_desc(a, b))
                .then_with(|| b.id.cmp(&a.id))
        }),
        Sort::TopRated => apps.sort_by(|a, b| {
            // Apps without ratings go after rated ones.
            (b.ratings > 0)
                .cmp(&(a.ratings > 0))
                .then_with(|| rating_desc(a, b))
                .then_with(|| b.ratings.cmp(&a.ratings))
                .then_with(|| b.id.cmp(&a.id))
        }),
        Sort::Name => apps.sort_by(|a, b| {
            a.name
                .to_lowercase()
                .cmp(&b.name.to_lowercase())
                .then_with(|| a.id.cmp(&b.id))
        }),
    }
}

fn rating_desc(a: &App, b: &App) -> Ordering {
    b.rating
        .unwrap_or(-1.0)
        .partial_cmp(&a.rating.unwrap_or(-1.0))
        .unwrap_or(Ordering::Equal)
}

/// Return all apps in a deterministic pseudo-random order.
///
/// The seed comes from QML (the current time), so "shuffle again" produces a
/// new order while unit tests can pass a fixed seed and get a stable result.
pub fn explore(catalog: &Catalog, seed: u64) -> Vec<App> {
    let mut apps = catalog.apps.clone();
    let mut state = seed.max(1);
    for index in (1..apps.len()).rev() {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        let other = (state % (index as u64 + 1)) as usize;
        apps.swap(index, other);
    }
    apps
}

// === JSON snapshots for QML ==============================================

pub fn categories_json(catalog: &Catalog) -> Value {
    Value::Array(catalog.categories.iter().map(Category::to_json).collect())
}

pub fn apps_json(apps: &[App]) -> Value {
    Value::Array(apps.iter().map(App::to_json).collect())
}

pub fn home_json(catalog: &Catalog) -> Value {
    Value::Array(
        home_sections(catalog)
            .iter()
            .map(|section| {
                json!({
                    "key": section.key,
                    "apps": section.apps.iter().map(App::to_json).collect::<Vec<_>>(),
                })
            })
            .collect(),
    )
}

impl Category {
    pub fn to_json(&self) -> Value {
        json!({
            "id": self.id,
            "slug": self.slug,
            "name": self.name,
            "count": self.count,
        })
    }
}

impl App {
    pub fn to_json(&self) -> Value {
        json!({
            "id": self.id,
            "name": self.name,
            "icon_url": absolute_url(&self.icon_url),
            "description": self.description,
            "summary": self.summary(),
            "repo_url": self.repo_url,
            "has_repo": !self.repo_url.is_empty(),
            "current_version": self.current_version,
            "version_checked_at": self.version_checked_at,
            "category": self.category,
            "cat_slug": self.cat_slug,
            "rating": self.rating,
            "ratings": self.ratings,
            "owner": self.owner,
            "owner_id": self.owner_id,
            "contributors": self.contributors,
            "screenshots": self
                .screenshots
                .iter()
                .map(|path| absolute_url(path))
                .collect::<Vec<_>>(),
            "source": self.source,
            "releases_url": releases_url_for(&self.repo_url, &self.source).unwrap_or_default(),
            "harpoon_link": harpoon_link(&self.repo_url, &self.source, None).unwrap_or_default(),
        })
    }
}

impl AppDetail {
    pub fn to_json(&self) -> Value {
        let mut value = self.app.to_json();
        let object = value.as_object_mut().expect("app JSON is an object");
        object.insert(
            "packages".into(),
            Value::Array(
                self.packages
                    .iter()
                    .map(|package| {
                        json!({
                            "id": package.id,
                            "label": package.label,
                            "url": absolute_url(&package.url),
                        })
                    })
                    .collect(),
            ),
        );
        object.insert(
            "comments".into(),
            Value::Array(
                self.comments
                    .iter()
                    .map(|comment| {
                        json!({
                            "id": comment.id,
                            "body": comment.body,
                            "username": comment.username,
                            "created_at": comment.created_at,
                        })
                    })
                    .collect(),
            ),
        );
        object.insert(
            "more_from_developer".into(),
            Value::Array(
                self.more_from_developer
                    .iter()
                    .map(|app| json!({ "id": app.id, "name": app.name }))
                    .collect(),
            ),
        );

        // RpmMdRepo needs the RPM name; the public API has no explicit field,
        // so it is derived from the package URL only when the source says so.
        let harpoon_package = if self.app.source.eq_ignore_ascii_case("RpmMdRepo") {
            self.packages
                .iter()
                .find_map(|package| package_from_url(&package.url))
        } else {
            None
        };
        object.insert(
            "harpoon_package".into(),
            harpoon_package
                .clone()
                .map(Value::String)
                .unwrap_or(Value::Null),
        );
        object.insert(
            "harpoon_link".into(),
            Value::String(
                harpoon_link(
                    &self.app.repo_url,
                    &self.app.source,
                    harpoon_package.as_deref(),
                )
                .unwrap_or_default(),
            ),
        );
        value
    }
}

impl Developer {
    pub fn to_json(&self) -> Value {
        json!({
            "username": self.username,
            "role": self.role,
            "member_since": self.member_since,
            "app_count": self.app_count,
            "apps": self.apps.iter().map(App::to_json).collect::<Vec<_>>(),
        })
    }
}

pub fn absolute_url(path: &str) -> String {
    let path = path.trim();
    if path.is_empty() {
        return String::new();
    }
    if path.starts_with("https://") || path.starts_with("http://") {
        return path.to_string();
    }
    format!("{}/{}", BASE_URL, path.trim_start_matches('/'))
}

// === Release links ========================================================

/// Host-based matcher. Enough for GitHub, GitLab and Codeberg; unknown hosts
/// return `None` so the UI hides the button instead of opening a broken link.
pub fn releases_url(repo_url: &str) -> Option<String> {
    releases_url_for(repo_url, "")
}

/// Like [`releases_url`], with one extra hint from the catalog's `source`
/// field. Forgejo/Gitea instances live on arbitrary hosts, so they can only be
/// recognised by the source that the Store already recorded.
pub fn releases_url_for(repo_url: &str, source: &str) -> Option<String> {
    let repo = parse_repo(repo_url)?;
    let path = repo.path;
    match repo.host.as_str() {
        "github.com" => Some(format!("https://github.com/{path}/releases")),
        "gitlab.com" => Some(format!("https://gitlab.com/{path}/-/releases")),
        "codeberg.org" => Some(format!("https://codeberg.org/{path}/releases")),
        _ if source.eq_ignore_ascii_case("forgejo")
            || source.eq_ignore_ascii_case("gitea")
            || source.eq_ignore_ascii_case("codeberg") =>
        {
            Some(format!("https://{}/{path}/releases", repo.host))
        }
        _ => None,
    }
}

struct Repo {
    host: String,
    path: String,
}

fn parse_repo(repo_url: &str) -> Option<Repo> {
    let text = repo_url.trim();
    let lower = text.to_ascii_lowercase();
    let rest = if lower.starts_with("https://") {
        &text[8..]
    } else if lower.starts_with("http://") {
        &text[7..]
    } else {
        return None;
    };

    let end = rest.find(['?', '#']).unwrap_or(rest.len());
    let rest = &rest[..end];
    let mut pieces = rest.splitn(2, '/');
    let host = pieces.next()?.trim().to_ascii_lowercase();
    if host.is_empty() {
        return None;
    }
    let host = host.strip_prefix("www.").unwrap_or(&host).to_string();
    let path = pieces.next().unwrap_or_default();

    let mut segments = path
        .split('/')
        .filter(|segment| !segment.is_empty())
        .map(|segment| segment.to_string())
        .collect::<Vec<_>>();

    // Drop a GitLab separator and anything after it.
    if host == "gitlab.com" {
        if let Some(index) = segments.iter().position(|segment| segment == "-") {
            segments.truncate(index);
        }
    }
    // Drop GitHub's /tree/<branch> and /blob/<branch> tails.
    if host == "github.com" {
        if let Some(index) = segments
            .iter()
            .position(|segment| segment == "tree" || segment == "blob")
        {
            segments.truncate(index);
        }
    }

    if segments.len() < 2 {
        return None;
    }

    if let Some(last) = segments.last_mut() {
        if last.len() > 4 && last.to_ascii_lowercase().ends_with(".git") {
            last.truncate(last.len() - 4);
        }
    }

    Some(Repo {
        host,
        path: segments.join("/"),
    })
}

// === Harpoon deep links ====================================================

/// Build an official Harpoon link:
/// `harpoon://add?url=<encoded>[&source=<type>][&package=<rpm>]`.
///
/// `source` is forwarded only when it matches Harpoon's parser
/// (`^[A-Za-z][A-Za-z0-9]{0,31}$`), and `package` only when it matches
/// `^[A-Za-z0-9][A-Za-z0-9._+-]{0,127}$`. `RpmMdRepo` cannot be installed
/// without a package name, so such a link is refused rather than emitted
/// half-broken.
pub fn harpoon_link(repo_url: &str, source: &str, package: Option<&str>) -> Option<String> {
    let repo = repo_url.trim();
    if repo.is_empty() {
        return None;
    }

    let source = source.trim();
    let source = is_valid_source(source).then_some(source);
    let package = package
        .map(str::trim)
        .filter(|value| is_valid_package(value));

    if source.is_some_and(|value| value.eq_ignore_ascii_case("RpmMdRepo")) && package.is_none() {
        return None;
    }

    let mut link = format!("harpoon://add?url={}", encode_component(repo));
    if let Some(source) = source {
        link.push_str("&source=");
        link.push_str(&encode_component(source));
    }
    if let Some(package) = package {
        link.push_str("&package=");
        link.push_str(&encode_component(package));
    }
    Some(link)
}

/// Extract an RPM name from an rpm-md package URL, e.g.
/// `…/packages/rpm/harbour-the-browser/1.1.0-3/files/17` →
/// `harbour-the-browser`.
pub fn package_from_url(url: &str) -> Option<String> {
    let rest = url.split("/packages/rpm/").nth(1)?;
    let name = rest.split('/').next()?.trim();
    is_valid_package(name).then(|| name.to_string())
}

fn is_valid_source(value: &str) -> bool {
    let mut chars = value.chars();
    match chars.next() {
        Some(first) if first.is_ascii_alphabetic() => {}
        _ => return false,
    }
    value.len() <= 32 && chars.all(|character| character.is_ascii_alphanumeric())
}

fn is_valid_package(value: &str) -> bool {
    let mut chars = value.chars();
    match chars.next() {
        Some(first) if first.is_ascii_alphanumeric() => {}
        _ => return false,
    }
    value.len() <= 128
        && chars.all(|character| {
            character.is_ascii_alphanumeric() || matches!(character, '.' | '_' | '+' | '-')
        })
}

/// Percent-encode like JavaScript's `encodeURIComponent`, which is what the
/// Store itself uses for its QR payload.
fn encode_component(value: &str) -> String {
    let mut result = String::with_capacity(value.len());
    for byte in value.bytes() {
        let unreserved = byte.is_ascii_alphanumeric()
            || matches!(byte, b'-' | b'_' | b'.' | b'!' | b'~' | b'*' | b'\'' | b'(' | b')');
        if unreserved {
            result.push(byte as char);
        } else {
            result.push('%');
            result.push(hex_digit(byte >> 4));
            result.push(hex_digit(byte & 0x0F));
        }
    }
    result
}

fn hex_digit(nibble: u8) -> char {
    match nibble {
        0..=9 => (b'0' + nibble) as char,
        _ => (b'A' + (nibble - 10)) as char,
    }
}

// === Tests ===============================================================

#[cfg(test)]
mod tests {
    use super::*;

    fn app(id: i64, name: &str, ratings: u32, rating: Option<f64>) -> App {
        App {
            id,
            name: name.into(),
            ratings,
            rating,
            cat_slug: if id % 2 == 0 { "games".into() } else { "utilities".into() },
            category: if id % 2 == 0 { "Games".into() } else { "Utilities".into() },
            owner: if id % 3 == 0 { "alice".into() } else { "bob".into() },
            description: format!("{name} application for Sailfish"),
            ..Default::default()
        }
    }

    fn catalog() -> Catalog {
        Catalog {
            categories: vec![
                Category { id: 4, slug: "games".into(), name: "Games".into(), count: 2 },
                Category { id: 12, slug: "utilities".into(), name: "Utilities".into(), count: 2 },
            ],
            apps: vec![
                app(1, "Alpha", 0, None),
                app(2, "Beta", 5, Some(4.5)),
                app(3, "Gamma", 2, Some(5.0)),
                app(4, "Delta", 10, Some(3.0)),
            ],
        }
    }

    #[test]
    fn parses_a_tolerant_catalog() {
        let text = r#"{
            "categories": [{"id": 4, "slug": "games", "name": "Games", "count": 1}],
            "apps": [
                {"id": 7, "name": "Sample", "iconUrl": "/app/7/icon",
                 "description": null, "rating": null, "ratings": null,
                 "screenshots": null, "contributors": null, "source": null},
                {"name": "No id"},
                {"id": 0, "name": "Bad id"}
            ]
        }"#;
        let parsed = parse_catalog(text).unwrap();
        assert_eq!(parsed.categories.len(), 1);
        assert_eq!(parsed.apps.len(), 1);
        let app = &parsed.apps[0];
        assert_eq!(app.id, 7);
        assert_eq!(app.description, "");
        assert_eq!(app.ratings, 0);
        assert!(app.screenshots.is_empty());
    }

    #[test]
    fn parses_details_and_developer() {
        let detail = r#"{
            "id": 7, "name": "Sample", "repo_url": "https://github.com/o/r",
            "packages": [{"id": 1, "label": "aarch64", "url": "/pkg/a.rpm"}],
            "comments": [{"id": 2, "body": "Nice", "username": "u", "created_at": "now"}],
            "more_from_developer": [{"id": 8, "name": "Other"}]
        }"#;
        let parsed = parse_detail(detail).unwrap();
        assert_eq!(parsed.packages.len(), 1);
        assert_eq!(parsed.packages[0].url, "/pkg/a.rpm");
        assert_eq!(parsed.comments.len(), 1);
        assert_eq!(parsed.more_from_developer[0].id, 8);

        let developer = r#"{
            "username": "alice", "role": "developer", "member_since": "2026-01-01",
            "app_count": 2, "apps": [{"id": 1, "name": "Alpha"}, {"id": 2, "name": "Beta"}]
        }"#;
        let parsed = parse_developer(developer).unwrap();
        assert_eq!(parsed.username, "alice");
        assert_eq!(parsed.apps.len(), 2);
        assert_eq!(parsed.apps[0].owner, "alice");
    }

    #[test]
    fn home_sections_have_three_sorts() {
        let sections = home_sections(&catalog());
        assert_eq!(sections.len(), 3);
        assert_eq!(sections[0].key, "new");
        assert_eq!(sections[0].apps[0].id, 4);
        assert_eq!(sections[1].key, "popular");
        assert_eq!(sections[1].apps[0].id, 4);
        assert_eq!(sections[2].key, "top_rated");
        assert_eq!(sections[2].apps[0].id, 3);
    }

    #[test]
    fn top_rated_puts_unrated_last() {
        let apps = sorted_apps(&catalog(), Sort::TopRated);
        assert_eq!(apps[0].name, "Gamma");
        assert_eq!(apps[1].name, "Beta");
        assert_eq!(apps[2].name, "Delta");
        assert_eq!(apps[3].name, "Alpha");
    }

    #[test]
    fn search_uses_and_between_words_and_or_between_categories() {
        let catalog = catalog();
        let games = vec!["games".to_string()];
        let utilities = vec!["utilities".to_string()];
        let both = vec!["games".to_string(), "utilities".to_string()];

        assert_eq!(search(&catalog, "beta", &games, Sort::New).len(), 1);
        assert_eq!(search(&catalog, "application", &games, Sort::New).len(), 2);
        assert_eq!(search(&catalog, "beta gamma", &both, Sort::New).len(), 0);
        assert_eq!(search(&catalog, "sailfish", &utilities, Sort::New).len(), 2);
        // OR between categories.
        assert_eq!(search(&catalog, "", &both, Sort::New).len(), 4);
    }

    #[test]
    fn search_is_case_insensitive() {
        let catalog = catalog();
        assert_eq!(search(&catalog, "ALPHA", &[], Sort::New).len(), 1);
        assert_eq!(search(&catalog, "games", &[], Sort::New).len(), 2);
    }

    #[test]
    fn new_sort_uses_id_desc() {
        let apps = sorted_apps(&catalog(), Sort::New);
        assert_eq!(apps.iter().map(|app| app.id).collect::<Vec<_>>(), vec![4, 3, 2, 1]);
    }

    #[test]
    fn explore_is_a_permutation_and_is_seeded() {
        let catalog = catalog();
        let first = explore(&catalog, 42);
        let first_again = explore(&catalog, 42);
        assert_eq!(first, first_again);
        let mut ids = first.iter().map(|app| app.id).collect::<Vec<_>>();
        ids.sort_unstable();
        assert_eq!(ids, vec![1, 2, 3, 4]);
    }

    #[test]
    fn absolute_urls_are_built_from_the_base() {
        assert_eq!(absolute_url("/app/7/icon"), format!("{BASE_URL}/app/7/icon"));
        assert_eq!(absolute_url("app/7/icon"), format!("{BASE_URL}/app/7/icon"));
        assert_eq!(absolute_url("https://x/y"), "https://x/y");
        assert_eq!(absolute_url("  "), "");
    }

    #[test]
    fn github_releases() {
        assert_eq!(
            releases_url("https://github.com/owner/repo").as_deref(),
            Some("https://github.com/owner/repo/releases")
        );
        assert_eq!(
            releases_url("https://github.com/owner/repo/").as_deref(),
            Some("https://github.com/owner/repo/releases")
        );
        assert_eq!(
            releases_url("https://github.com/owner/repo.git").as_deref(),
            Some("https://github.com/owner/repo/releases")
        );
        assert_eq!(
            releases_url("https://github.com/owner/repo?tab=readme#top").as_deref(),
            Some("https://github.com/owner/repo/releases")
        );
        assert_eq!(
            releases_url("https://github.com/owner/repo/tree/main").as_deref(),
            Some("https://github.com/owner/repo/releases")
        );
    }

    #[test]
    fn gitlab_releases() {
        assert_eq!(
            releases_url("https://gitlab.com/owner/repo").as_deref(),
            Some("https://gitlab.com/owner/repo/-/releases")
        );
        assert_eq!(
            releases_url("https://gitlab.com/group/sub/repo.git").as_deref(),
            Some("https://gitlab.com/group/sub/repo/-/releases")
        );
        assert_eq!(
            releases_url("https://gitlab.com/group/repo/-/tree/main").as_deref(),
            Some("https://gitlab.com/group/repo/-/releases")
        );
    }

    #[test]
    fn codeberg_and_forgejo_releases() {
        assert_eq!(
            releases_url("https://codeberg.org/owner/repo").as_deref(),
            Some("https://codeberg.org/owner/repo/releases")
        );
        assert_eq!(
            releases_url_for("https://git.agnos.is/projectmoon/keepass-rx", "Forgejo").as_deref(),
            Some("https://git.agnos.is/projectmoon/keepass-rx/releases")
        );
    }

    #[test]
    fn unknown_hosts_and_non_repos_are_hidden() {
        assert_eq!(releases_url("https://tangled.org/rikles.eu/harbour-lingua"), None);
        assert_eq!(
            releases_url("https://git.chrome.pl/api/packages/RedHerring/rpm/sailfishos"),
            None
        );
        assert_eq!(releases_url("https://github.com/owner"), None);
        assert_eq!(releases_url("not a url"), None);
        assert_eq!(releases_url(""), None);
    }

    #[test]
    fn app_json_has_absolute_urls_and_release_link() {
        let mut value = app(1, "Alpha", 1, Some(4.0));
        value.icon_url = "/app/1/icon".into();
        value.screenshots = vec!["/api/app/1/shot/a.png".into()];
        value.repo_url = "https://github.com/o/r".into();
        let json = value.to_json();
        assert_eq!(json["icon_url"], format!("{BASE_URL}/app/1/icon"));
        assert_eq!(json["screenshots"][0], format!("{BASE_URL}/api/app/1/shot/a.png"));
        assert_eq!(json["releases_url"], "https://github.com/o/r/releases");
        assert_eq!(json["has_repo"], true);
    }

    #[test]
    fn summary_is_first_non_empty_line_with_collapsed_spaces() {
        let mut value = app(1, "Alpha", 0, None);
        value.description = "\r\n  First   line\twith  spaces \r\nSecond line".into();
        assert_eq!(value.summary(), "First line with spaces");
    }

    #[test]
    fn descriptions_are_normalized_to_lf() {
        let text = r#"{"apps":[{"id":1,"name":"A","description":"Line one\r\n  Line two  \r\n\r\n"}]}"#;
        let parsed = parse_catalog(text).unwrap();
        assert_eq!(parsed.apps[0].description, "Line one\n  Line two");
        assert_eq!(parsed.apps[0].summary(), "Line one");
    }

    #[test]
    fn harpoon_links_include_source_and_package() {
        assert_eq!(
            harpoon_link("https://github.com/o/r", "GitHub", None).as_deref(),
            Some("harpoon://add?url=https%3A%2F%2Fgithub.com%2Fo%2Fr&source=GitHub")
        );
        assert_eq!(
            harpoon_link("https://git.chrome.pl/x", "RpmMdRepo", Some("harbour-the-browser"))
                .as_deref(),
            Some(
                "harpoon://add?url=https%3A%2F%2Fgit.chrome.pl%2Fx&source=RpmMdRepo&package=harbour-the-browser"
            )
        );
        assert_eq!(harpoon_link("https://x/y", "RpmMdRepo", None), None);
        assert_eq!(harpoon_link("", "GitHub", None), None);
    }

    #[test]
    fn invalid_source_and_package_are_dropped() {
        assert_eq!(
            harpoon_link("https://github.com/o/r", "bad source", None).as_deref(),
            Some("harpoon://add?url=https%3A%2F%2Fgithub.com%2Fo%2Fr")
        );
        assert_eq!(
            harpoon_link("https://github.com/o/r", "GitHub", Some("bad package")).as_deref(),
            Some("harpoon://add?url=https%3A%2F%2Fgithub.com%2Fo%2Fr&source=GitHub")
        );
    }

    #[test]
    fn rpm_md_package_is_extracted_from_url() {
        assert_eq!(
            package_from_url(
                "https://git.chrome.pl/RedHerring/-/packages/rpm/harbour-the-browser/1.1.0-3/files/17"
            )
            .as_deref(),
            Some("harbour-the-browser")
        );
        assert_eq!(package_from_url("https://example.com/a.rpm"), None);
    }

    #[test]
    fn app_json_contains_summary_and_harpoon_link() {
        let mut value = app(1, "Alpha", 0, None);
        value.description = "First line\r\nSecond".into();
        value.repo_url = "https://github.com/o/r".into();
        value.source = "GitHub".into();
        let json = value.to_json();
        assert_eq!(json["summary"], "First line");
        assert_eq!(
            json["harpoon_link"],
            "harpoon://add?url=https%3A%2F%2Fgithub.com%2Fo%2Fr&source=GitHub"
        );
    }

    #[test]
    fn detail_exposes_harpoon_package_for_rpm_md() {
        // The real detail endpoint omits `source`; the bridge recovers it from
        // the catalog before calling `to_json`. Simulate that merge here.
        let detail = r#"{
            "id": 7, "name": "Sample", "repo_url": "https://git.chrome.pl/x",
            "packages": [{"id": 1, "label": "x",
                "url": "https://git.chrome.pl/x/-/packages/rpm/harbour-sample/1.0/files/1"}]
        }"#;
        let mut parsed = parse_detail(detail).unwrap();
        assert_eq!(parsed.to_json()["harpoon_package"], Value::Null);
        // Before the source is recovered the link is still valid, just
        // source-less. RpmMdRepo would be refused, but this is not RpmMdRepo
        // yet.
        assert_eq!(
            parsed.to_json()["harpoon_link"],
            "harpoon://add?url=https%3A%2F%2Fgit.chrome.pl%2Fx"
        );
        parsed.app.source = "RpmMdRepo".into();
        let json = parsed.to_json();
        assert_eq!(json["harpoon_package"], "harbour-sample");
        assert!(json["harpoon_link"]
            .as_str()
            .unwrap()
            .ends_with("&package=harbour-sample"));
    }
}
