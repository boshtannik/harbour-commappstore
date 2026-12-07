//! `harbour-commappstore` — native client for the Harpoon Store catalog.
//!
//! The catalog model lives in `commappstore-core`; this crate only owns the QML
//! bridge. Networking is done by QML so the system TLS stack and Qt image cache
//! are used automatically.

mod bridge;

use std::cell::RefCell;
use std::ffi::CStr;

use qmetaobject::{qml_register_type, QObjectPinned};
use sailors::sailfishapp::QmlApp;

use bridge::app::AppBridge;

/// The single QML entry point (`/usr/share/harbour-commappstore/qml`).
const MAIN_QML: &str = "qml/harbour-commappstore.qml";
/// Application name: selects the data directory and the argv[0] identity.
const APP_NAME: &str = "harbour-commappstore";

fn main() -> Result<(), Box<dyn std::error::Error>> {
    qml_register_type::<AppBridge>(
        CStr::from_bytes_with_nul(b"HarbourCommappstore\0")?,
        1,
        0,
        CStr::from_bytes_with_nul(b"AppBridge\0")?,
    );
    let bridge = RefCell::new(AppBridge::default());
    let bridge_pinned = unsafe { QObjectPinned::new(&bridge) };

    let mut app = QmlApp::application(APP_NAME.to_string());
    // Native Qt i18n: load harbour-commappstore-<locale>.qm from the
    // `translations` directory next to the QML files.
    if app.install_default_translator().is_err() {
        log::warn!("no translation catalog found for the current locale");
    }
    app.set_object_property("bridge".into(), bridge_pinned);
    app.set_source(QmlApp::path_to(MAIN_QML.into()));
    app.show_full_screen();
    app.exec();

    Ok(())
}
