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

// libhybris keeps Android (bionic) TLS slots right after the thread pointer.
// On aarch64 glibc puts the executable's own TLS block (Rust std's
// thread-locals) at TP+16, on top of those slots, so the Android linker reads
// a Rust value as a pointer while EGL loads and segfaults. A 256-byte-aligned
// TLS anchor moves the whole block to TP+256, past the slots.
#[cfg(target_arch = "aarch64")]
std::arch::global_asm!(
    ".section .tbss.hybris_tls_anchor,\"awT\",@nobits",
    ".p2align 8",
    "hybris_tls_anchor:",
    ".zero 8",
    ".text",
    ".p2align 2",
    ".globl hybris_tls_anchor_addr",
    ".type hybris_tls_anchor_addr, %function",
    "hybris_tls_anchor_addr:",
    "mrs x0, tpidr_el0",
    "add x0, x0, #:tprel_hi12:hybris_tls_anchor, lsl #12",
    "add x0, x0, #:tprel_lo12_nc:hybris_tls_anchor",
    "ret",
);

#[cfg(target_arch = "aarch64")]
extern "C" {
    fn hybris_tls_anchor_addr() -> *mut u8;
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    // Referencing the anchor keeps --gc-sections from dropping it.
    #[cfg(target_arch = "aarch64")]
    std::hint::black_box(unsafe { hybris_tls_anchor_addr() });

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
