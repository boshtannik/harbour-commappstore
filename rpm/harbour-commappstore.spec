Name:       harbour-commappstore
Summary:    Community app catalog for Sailfish OS
Version:    1.0.0
Release:    19
Group:      Qt/Qt
License:    MIT
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   libsailfishapp
Requires:   nemo-qml-plugin-configuration-qt5
BuildRequires:  rust
BuildRequires:  cargo
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  pkgconfig(sailfishapp)

# RPM must not strip the bundle: brp-strip corrupts the Rust binary's dynamic
# symbol table and the QML bridge stops loading.
%global debug_package %{nil}
%global __strip /bin/true

%description
Native Sailfish OS client for the public Harpoon Store community catalog.
Browse new, popular and top-rated apps, search by text and several categories
at once, or swipe through a shuffled stack of all apps. Full descriptions,
screenshots, packages and comments are loaded only when a card is opened.
Installation is delegated to Harpoon through an official deep link; the app
does not install anything silently and has no accounts, telemetry or offline
cache.

%prep
%setup -q -n %{name}-%{version}

%build
MODE="${MBUILD_MODE:-debug}"
echo "harbour-commappstore: MBUILD_MODE=$MODE"
export COMMAPPSTORE_BUILD_VERSION="%{version}-%{release}"
export QMAKE=/usr/lib64/qt5/bin/qmake
export SB2_RUST_TARGET_TRIPLE=aarch64-unknown-linux-gnu
export CC_aarch64_unknown_linux_gnu=aarch64-meego-linux-gnu-gcc
export CXX_aarch64_unknown_linux_gnu=aarch64-meego-linux-gnu-g++
export AR_aarch64_unknown_linux_gnu=aarch64-meego-linux-gnu-ar
case "$MODE" in
  release)
    export RUSTFLAGS="-Clink-arg=-Wl,-z,relro,-z,now -Ccodegen-units=1 -Clink-arg=-rdynamic"
    export CARGO_INCREMENTAL=0
    export CARGO_TARGET_DIR=/home/mersdk/cargo-cache/cargo/release
    cargo build --release -j 1
    ;;
  *)
    export RUSTFLAGS="-Clink-arg=-Wl,-z,relro,-z,now -Clink-arg=-rdynamic -Copt-level=1"
    export CARGO_INCREMENTAL=1
    export CARGO_TARGET_DIR=/home/mersdk/cargo-cache/cargo/debug
    cargo build -j 1
    ;;
esac

%install
MODE="${MBUILD_MODE:-debug}"
rm -rf %{buildroot}
install -Dm 755 /home/mersdk/cargo-cache/cargo/$MODE/aarch64-unknown-linux-gnu/$MODE/harbour-commappstore -t %{buildroot}%{_bindir}
for size in 86x86 108x108 128x128 172x172; do
  install -Dm 644 icons/$size/harbour-commappstore.png \
    %{buildroot}%{_datadir}/icons/hicolor/$size/apps/harbour-commappstore.png
done
install -Dm 644 harbour-commappstore.desktop -t %{buildroot}%{_datadir}/applications
install -d %{buildroot}%{_datadir}/%{name}
cp -r qml %{buildroot}%{_datadir}/%{name}/qml
install -d %{buildroot}%{_datadir}/%{name}/translations
install -m 644 translations/*.qm %{buildroot}%{_datadir}/%{name}/translations/

desktop-file-install --delete-original    \
  --dir %{buildroot}%{_datadir}/applications    \
   %{buildroot}%{_datadir}/applications/*.desktop

%check
MODE="${MBUILD_MODE:-debug}"
if nm -D /home/mersdk/cargo-cache/cargo/$MODE/aarch64-unknown-linux-gnu/$MODE/harbour-commappstore | grep " T main$" > /dev/null ; then
  echo "main symbol exists"
else
  echo "main symbol is missing"
  exit 1
fi

%files
%defattr(-,root,root,-)
%{_bindir}/harbour-commappstore
%{_datadir}/%{name}/qml
%{_datadir}/%{name}/translations
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
%{_datadir}/icons/hicolor/108x108/apps/%{name}.png
%{_datadir}/icons/hicolor/128x128/apps/%{name}.png
%{_datadir}/icons/hicolor/172x172/apps/%{name}.png
