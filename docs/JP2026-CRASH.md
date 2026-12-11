# Launch crash on Jolla Phone 2026 (JP26)

Status: **root cause identified, TLS-anchor workaround applied, pending device
verification.** The app exits with `SIGSEGV` before showing any UI on Jolla Phone
2026. The executable contains a `PT_TLS` segment; on aarch64 its block is placed
at `TP+16`, on top of libhybris' Bionic TLS slots, and crashes during droid
EGL/GPU setup. The applied fix (issue #2) aligns the block to `TP+256`, past the
slots. This is **not** a Sailjail problem. This file keeps the user reports
verbatim and records the investigation and the confirmed cause.

## Environment

- Device: **Jolla Phone 2026** (JP26), aarch64, Wayland.
- OS: **Sailfish OS 5.2.0.22 (Finlayson)**.
- Affected package: `harbour-commappstore`. One report is from `1.0.0-13`;
  users also say they tried "every update" without success.
- A report says the app works on a JP2 with sandboxing disabled, and describes a
  workaround on "Miami" involving an unsandboxed `.desktop` copy (see below).
  This workaround is superseded: the real cause is TLS in the executable, and
  the temporary unsandboxed build must not be shipped.
- `harbour-meecast` was reported to crash the same way on JP26, which is now
  explained by the same TLS bug (see below).

## Confirmed root cause: executable `PT_TLS` on aarch64 / libhybris

The crash is caused by **thread-local storage in the executable**, not by
Sailjail, dconf, QML or network access.

- Forum topic **33354**, “Application crash on Jolla Phone 2026 (caused by
  `.tdata` ELF section)” (`https://forum.sailfishos.org/t/33354`), reports the
  same crash for **OSM Scout**: a build made with Sailfish SDK 5.1 crashes on
  JP26, while the same app rebuilt with SDK 5.0 works. The pre-initialized TLS
  data (`.tdata`) is copied by glibc into every thread structure; the Bionic
  threads used by the Mali OpenGL driver (`libGLESv2`) do not expect that
  layout and crash. Sony devices are unaffected because their bionic thread
  layout differs. The topic recommends fixing glibc or libhybris.
- The upstream libhybris issue is **#559**, “Saving/restoring TLS pointer before
  and after entering bionic functions?”. The executable's TLS segment changes
  where libhybris places the Bionic thread pointer, so entering a bionic
  function corrupts TLS and the process segfaults.
- **Meecast** is the reference fix. Commit `96c33094` (tag `v1.12.23`) changed a
  `thread_local` to a `static` in `tz.cpp`. That removed `.tdata`/`PT_TLS` from
  the executable and fixed JP26/Miami. Disabling sandboxing did **not** fix
  Meecast on JP2/Miami, confirming that Sailjail is not the trigger.
- Our released binary `1.0.0-20` has a `PT_TLS` segment with `.tbss` size
  `0x18` (24 bytes), alignment 8 and no `.tdata`. Disassembly of the stripped
  binary shows only five TLS accesses, all at `TP+16`, `TP+24` and `TP+32`.
- The 24-byte block is **not** `RandomState::KEYS`. In rustc 1.89.0 (the std
  version embedded in the shipped binary) it is `std::thread::current::CURRENT`
  (8 bytes, a `#[thread_local]` pointer) followed by
  `std::panicking::panic_count::LOCAL_PANIC_COUNT` (16 bytes,
  `Cell<(usize, bool)>`).
- `std::thread::current` uses `CURRENT` as a state word: `NONE = 0`,
  `BUSY = 1`, `DESTROYED = 2`, anything else is a real thread handle pointer.
  `init_current()` sets `CURRENT = BUSY (1)` before creating the handle, then
  replaces it with the real pointer. The busy marker prevents recursive
  initialization when allocation calls back into std.
- The crash state reported in issue #2 — `x20 = 1`, loaded from
  `[tpidr_el0 + 16]` — is exactly `CURRENT == BUSY (1)`, read by the libhybris
  linker as if it were a pointer (issue text: `ldr x21, [x20]`).
- Consequence: removing `HashMap`/`HashSet` (the earlier `BTreeMap` plan) would
  leave this std TLS block in place and would not fix the crash. That plan was
  abandoned and the vendored `qmetaobject` edits were reverted.
- The applied fix is from issue **#2** (`defecador`,
  `https://github.com/boshtannik/harbour-commappstore/issues/2`): a
  `.tbss` anchor with `.p2align 8` (256-byte alignment) and `.zero 8`, plus a
  `:tprel_hi12:`/`:tprel_lo12_nc:` address function referenced from `main`
  through `std::hint::black_box` so `--gc-sections` keeps it. This pushes the
  whole executable TLS block to `TP+256`, past the bionic slots, without
  removing TLS. The patch is `memory_alignment_fix.patch`; a JP tester already
  reported that such a build starts.

Note: the earlier “sandbox/dconf” explanation is superseded. `Sandboxing=Disabled`
was only a temporary workaround and must be removed before release.

## Symptom

Launching the app from the icon or terminal shows the normal Qt/Wayland startup
lines, then the process dies:

- no application window;
- exit status `139` / `SIGSEGV`;
- `Segmentation fault (core dumped)`;
- no QML error is printed before the crash.

The last normal messages are `Using Wayland-EGL`, a missing `libselinux.so`
message, a Mali `large_page_conf` kernel-parameter message, and the Sailfish
`[MEMPROF]` line. They also appear on devices/commands where startup gets
further, so none of them is proven to be the cause.

Current shipped sandbox configuration (`harbour-commappstore.desktop`):

```ini
[X-Sailjail]
OrganizationName=io.github.boshtannik
ApplicationName=commappstore
Permissions=Internet
```

Sandboxing is therefore enabled by default.

## User reports (verbatim)

### Report 1 — "not launching on my JP26"

> So far, trialed every update - still not launching on my JP26.
>
> Next ones the charm though, fo’sho. :rofl:

### Report 2 — terminal output

> Not starting on JP2026:
>
> ```
>     ,—
>     | Sailfish OS 5.2.0.22 (Finlayson)
>     '—
>
>     $ harbour-commappstore
>     [D] unknown:0 - Using Wayland-EGL
>     library “libselinux.so” not found
>     Could not open module param file ‘/sys/module/mali_kbase/parameters/large_page_conf’
>     [183207.022114] (harbour-commapp) [MEMPROF] Memory instrumentation via debugfs enabled
>     Segmentation fault (core dumped)
> ```

### Report 3 — unsandboxed desktop-file workaround

> Works on JP2 with sandboxing disabled.
>
> Edit: Miami works. I had made a copy of the .desktop file in
> ~/.local/share/applications (no root needed), and when the app is launched
> from the unsandboxed copy, the app reads the original in
> /usr/share/applications, too, so that needs to have Sandboxing=Disabled, too.
> Weird.

### Report 4 — invoker and Meecast comparison

> Sailfish 5.2.0.22
> harbour-commappstore-1.0.0-13.aarch64
>
> ```
> [defaultuser@JollaPhone2026 ~]$ /usr/bin/harbour-commappstore
> [D] unknown:0 - Using Wayland-EGL
> library "libselinux.so" not found
> Could not open module param file '/sys/module/mali_kbase/parameters/large_page_conf'
> [ 6336.033364] (harbour-commapp) [MEMPROF] Memory instrumentation via debugfs enabled
> Segmentation fault (core dumped)
>
>
> [defaultuser@JollaPhone2026 ~]$ invoker --type=generic /usr/bin/harbour-commappstore
> invoker: warning: enforcing sandboxing for '/usr/bin/harbour-commappstore'
> constructing /run/firejail/mnt/privileged:  ...
> mounting /run/firejail/mnt/privileged @ /home/defaultuser/.local/share/system/privileged
> hiding /run/firejail/mnt/privileged
> Warning: /usr/bin/bwrap was not disabled
> library "libselinux.so" not found
> Could not open module param file '/sys/module/mali_kbase/parameters/large_page_conf'
> [ 6281.120967] (harbour-commapp) [MEMPROF] Memory instrumentation via debugfs enabled
> invoker: warning: application (pid=-1) exit(139) signal(0)
>
>
> [defaultuser@JollaPhone2026 ~]$ invoker --type=silica-qt5 /usr/bin/harbour-commappstore
> invoker: warning: enforcing sandboxing for '/usr/bin/harbour-commappstore'
> constructing /run/firejail/mnt/privileged:  ...
> mounting /run/firejail/mnt/privileged @ /home/defaultuser/.local/share/system/privileged
> hiding /run/firejail/mnt/privileged
> Warning: /usr/bin/bwrap was not disabled
> library "libselinux.so" not found
> Could not open module param file '/sys/module/mali_kbase/parameters/large_page_conf'
> [ 6291.407781] (harbour-commapp) [MEMPROF] Memory instrumentation via debugfs enabled
> invoker: warning: application (pid=-1) exit(139) signal(0)
> ```
>
> Interestingly Meecast crashes in the very same manner:
>
> ```
> [defaultuser@JollaPhone2026 ~]$ harbour-meecast 
> application binary path /usr/bin 
> application config path /home/defaultuser/.config 
> \[D\] unknown:0 - New config is not present 
> Controller::Controller() 
> \[D\] unknown:0 - Using Wayland-EGL 
> library "libselinux.so" not found 
> Could not open module param file '/sys/module/mali_kbase/parameters/large_page_conf' 
> \[ 6477.815151\] (harbour-meecast) \[MEMPROF\] Memory instrumentation via debugfs enabled 
> Segmentation fault (core dumped) 
> ```

### Report 5 — dconf writes and filesystem/sandbox suspicion

Same JP26 reporter, after trying to make the sandboxed build start:

> It seems the app is writing outside its own folder to ~/.config/dconf/user

> JP2: I moved ~/.config/dconf to ~/.config/io.github.boshtannik/ and symlinked
> it to ~/.config/dconf - no change. Still needs sandboxing disabled.

(The unsandboxed `.desktop` workaround from Report 3 is from the same user.)

### Volunteer tester — device matrix

A volunteer with several devices offered to test builds. A full test takes about
two minutes (download, install, launch); the app either starts or dies within
about five seconds.

- **Sandboxed build works:** Jolla 10 II, 10 III, C2, Volla 22 / Gigaset GS5.
  These have older kernels and less RAM.
- **Sandboxed build crashes:** JP2 (kernel 6.12) and Miami (kernel 5.4). Both are
  faster and have much more RAM.
- The same volunteer confirms `Sandboxing=Disabled` makes the app work on JP2
  and Miami.
- **Meecast** used to fail on JP2/Miami and now works, but the fix was removing
  TLS, not disabling sandboxing. Commit `96c33094` (tag `v1.12.23`) changed a
  `thread_local` to a `static` in `tz.cpp`, which removes `.tdata`/`PT_TLS` from
  the executable. The volunteer also reports that disabling sandboxing had no
  effect on JP2/Miami. Meecast is therefore the reference fix for this bug, not
  evidence for a Sailjail cause.
- The volunteer suggests two desktop files, one sandboxed and one not. That is
  not safe for this package: both entries come from the same RPM, and removing
  either icon through the launcher would remove the package. Sailjail also
  resolves the profile from the application/desktop identity, so a second entry
  pointing at the same binary is ambiguous.
- The volunteer also suggests moving dconf "inside the sandbox".
  `ConfigurationGroup.path` is a dconf key namespace, not a filesystem path;
  changing it does not move `~/.config/dconf`. The dconf file is already
  whitelisted by `Base.permission`, and moving/symlinking it did not change the
  crash (Report 5).

## Observations (not conclusions)

- The app's only persistent filesystem write is dconf, through
  `Nemo.Configuration` in `qml/components/Hints.qml`
  (`/apps/harbour-commappstore/cardHintShows`). There are no other file writes
  in `src/`, `core/` or `qml/`.
- Writing `~/.config/dconf/user` is **normal, not a sandbox violation**:
  Sailjail's `Base.permission` explicitly creates and whitelists
  `${HOME}/.config/dconf`, `${HOME}/.cache/dconf` and `${RUNUSER}/dconf` for
  every sandboxed app. The reporter's observation does not indicate a broken
  sandbox.
- The dconf write is **lazy**: `Hints` is a QML singleton and only writes when
  `CardHints.start()` runs on an app card. It is not touched during launch, so
  it cannot explain a crash that happens before the UI appears.
- Moving dconf to another directory and symlinking it back does not change the
  crash, which also argues against dconf being the trigger.
- There is no way to grant an arbitrary path in `[X-Sailjail]`: the Harbour
  validator allows only `Permissions`, `OrganizationName`, `ApplicationName`
  and `ExecDBus` keys, and permissions are fixed names
  (`Internet`, `UserDirs`, `Pictures`, ...), not file paths.
- The crash happens after `Using Wayland-EGL` and the `[MEMPROF]` line, i.e.
  during native startup/rendering, before any obvious QML error output.
- `library "libselinux.so" not found` is probably emitted by a sandbox helper or
  library probe. It is not yet proven to be fatal.
- `Could not open module param file '/sys/module/mali_kbase/parameters/large_page_conf'`
  is a Mali GPU driver parameter read; likely device/driver-specific and
  probably unrelated, but keep it in the record.
- Both `invoker --type=generic` and `--type=silica-qt5` fail with exit 139.
  Invoker enforces sandboxing and prints `Warning: /usr/bin/bwrap was not
  disabled`.
- Running an unsandboxed copy of the `.desktop` file did not help unless the
  original desktop file in `/usr/share/applications` was also changed to
  `Sandboxing=Disabled`; the reporter found this behaviour weird.
- Meecast crashing identically on JP26 is an important comparison point: the
  problem is in the runtime/TLS setup rather than in this app's QML or Rust
  logic. Both binaries contained executable TLS; Meecast's was removed upstream.

## Earlier TLS notes (corrected)

These notes were made before the issue #2 analysis and are now corrected:

- The app's TLS block placement was suspected. Released `1.0.0-13`,
  `1.0.0-18` and `1.0.0-20` have a 24-byte `.tbss` and a `PT_TLS` segment.
- The 24-byte object is `std::thread::current::CURRENT` plus
  `std::panicking::panic_count::LOCAL_PANIC_COUNT`, not `RandomState::KEYS`;
  alignment is 8, so glibc places the block at `TP+16`.
- Removing all TLS variables (the Meecast approach) is one valid fix. Our chosen
  fix keeps TLS but moves the block to `TP+256` via the issue #2 anchor, which is
  local to `src/main.rs` and does not fork std or `qmetaobject`.

## Runtime I/O and dependency audit

Checked while looking for an app-side trigger:

- **Rust backend does no runtime file I/O.** `src/main.rs`, `src/bridge/` and
  `core/src/lib.rs` contain no `std::fs`, `File`, `QFile`, `QSettings`, SQLite
  or cache access. The `std::fs` hits under `vendor/` are build scripts and
  proc-macro code that run at compile time, not in the shipped binary.
- The only runtime reads are Qt loading `qml/harbour-commappstore.qml`, the QML
  files it imports, and the optional translation `.qm` files. Both directories
  are under `/usr/share/harbour-commappstore`, which Sailjail whitelists from
  the desktop-file name (`--whitelist=/usr/share/%s` with
  `harbour-commappstore`, from `sailjailclient.c`). If the main QML file were
  hidden, Qt would print a "failed to load component" / "No such file" error,
  not segfault.
- The only persistent write is the lazy dconf value described above.
- The one external action at launch is `Component.onCompleted:
  Store.loadCatalog(false)` in `qml/harbour-commappstore.qml`. It starts an
  HTTPS request through Qt's `XMLHttpRequest`; `Permissions=Internet` is
  granted.
- The binary bundles no native libraries. `DT_NEEDED` is only `libstdc++`,
  `libsailfishapp`, Qt 5 Widgets/Gui/Core/Quick/Qml, `libgcc_s`, `libpthread`,
  `libc` and the loader.
- QML modules used while the first page is being built: `QtQuick`,
  `Sailfish.Silica`, `QtQuick.Window` (AppCard). Modules used only on later
  pages: `Nemo.Configuration` (Hints on an app card), `QtGraphicalEffects`
  (CardHints / SwipeNavigationBar), `Sailfish.Share` (AppPage) and
  `Sailfish.Silica.private` (ScreenshotPage).
- A missing QML module normally produces an explicit "module ... is not
  installed" error. No such error appears in any report, so a missing component
  is not the leading explanation. Still, `Sailfish.Silica.private` is private
  API and should eventually be replaced with public types; the spec also does
  not declare `QtGraphicalEffects` or the Share provider, which matters for
  minimal images but not for this launch crash.

## What the segmentation fault means

- `SIGSEGV` / exit `139` means the kernel killed the process for touching
  invalid memory. It is not a Qt/QML error and it does not identify a line of
  app code by itself.
- The lines before it are **progress messages, not a stack trace**. `Using
  Wayland-EGL` means the platform window/EGL path was being set up; the
  `libselinux`, Mali `large_page_conf` and `[MEMPROF]` lines are unrelated
  probes/kernel messages that also occur on working starts. The actual faulting
  address and module are in the core dump, not in this log.
- The order "Wayland-EGL -> segfault" places the fault in native startup,
  during window/EGL/GPU initialization. This is exactly where libhybris enters
  the Bionic graphics driver, which is consistent with the TLS-padding bug and
  inconsistent with a Rust parser bug or a file-permission error.

## Cause and remaining unknowns

1. **Executable `PT_TLS` at `TP+16` (confirmed).** Moving the block past the
   bionic slots fixes it: Meecast removed TLS entirely; the issue #2 anchor used
   here shifts the whole block to `TP+256`. The app still has a `PT_TLS`
   segment, but it no longer overlaps `TP+16..TP+32`.
2. **Why some devices are unaffected.** JP26/Miami use different bionic thread
   layouts; older Sony/C2 devices do not hit the corrupted slots. Device matrix
   confirms this but does not change the fix.
3. **Platform-side fix.** Jolla has not published a 5.2 update that addresses
   this. A future libhybris/glibc change may make the anchor unnecessary, but
   the app should not depend on that.

## Verification steps

- Build aarch64 and confirm with `readelf -lW` that the executable has no
  `TLS` program header and with `readelf -SW` that there is no `.tdata`/`.tbss`.
- Keep the build unstripped or keep a linker map to check for residual
  `RandomState::new::KEYS` references.
- Install on JP2 and Miami (volunteer, ~2 minutes) and confirm it launches.
- Re-enable Sailjail (`Permissions=Internet`, no `Sandboxing=Disabled`) in the
  same build; the fix must work with the sandbox on.
- A backtrace/core dump is no longer required for diagnosis, but is still
  useful if the TLS-free build fails.
- Whether a minimal Qt/Silica app built with the same toolchain starts on JP26,
  and whether other third-party apps (e.g. Meecast) fail identically.

## Low-touch diagnostic idea (no commands for the user)

Only needed if the TLS-free build still fails. Instead of asking users to run
`gdb`/`coredumpctl`, a diagnostic build can install a `SIGSEGV`/`SIGABRT`
handler at the very start of `main()` and, on a crash, print the fault address,
PC/LR/SP and `/proc/self/maps` to stderr before `_exit(139)`.

With the matching unstripped build kept locally, the printed PC plus the maps
file identifies the crashing module and offset from a single pasted log. This is
one diagnostic release, used only as a fallback.
