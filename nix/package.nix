{
  lib,
  rustPlatform,
  callPackage,
  curl,
  git,
  glib-networking,
  gsettings-desktop-schemas,
  gst_all_1,
  gtk4,
  libglvnd,
  librsvg,
  makeWrapper,
  openssh,
  pkg-config,
  webkitgtk_6_0,
  wrapGAppsHook4,
  xdg-utils,
  ghosttySrc,
}:
let
  libghostty = callPackage ./libghostty.nix { inherit ghosttySrc; };

  # Variables the wrapper changes. limux restores them from LIMUX_HOST_<NAME>
  # in the shells it starts; see app/src/surface.rs.
  hostVariables = [
    "XDG_DATA_DIRS"
    "GIO_EXTRA_MODULES"
    "GI_TYPELIB_PATH"
    "GDK_PIXBUF_MODULE_FILE"
    "GST_PLUGIN_SYSTEM_PATH_1_0"
  ];
in
rustPlatform.buildRustPackage {
  pname = "limux";
  version = (lib.importTOML ../app/Cargo.toml).package.version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../Cargo.toml
      ../Cargo.lock
      ../app
      ../cli
      ../packaging
    ];
  };

  cargoLock.lockFile = ../Cargo.lock;

  # app/build.rs compiles GLAD from ../ghostty/vendor.
  postPatch = ''
    mkdir ghostty
    ln -s ${libghostty.src}/vendor ghostty/vendor
  '';

  env.GHOSTTY_LIB = "${libghostty}/lib";

  nativeBuildInputs = [
    makeWrapper
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    glib-networking
    gsettings-desktop-schemas
    gtk4
    libglvnd
    librsvg
    webkitgtk_6_0
  ]
  # Audio and video in browser panels.
  ++ (with gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-libav
  ]);

  postInstall = ''
    install -Dm644 packaging/AppImage/limux.svg \
      $out/share/icons/hicolor/scalable/apps/limux.svg
    install -Dm644 packaging/AppImage/limux.desktop \
      $out/share/applications/com.limux.terminal.desktop
    sed -i '/^X-AppImage-/d' $out/share/applications/com.limux.terminal.desktop
  '';

  # Wrapped by hand: limux-cli needs no wrapper, and the host values must be
  # saved before gappsWrapperArgs changes them. The binary wrapper that
  # wrapGAppsHook4 uses by default has no --run, hence wrapProgramShell.
  dontWrapGApps = true;

  # GLAD opens libGL.so.1 by name, so nothing links it and rpath shrinking
  # would drop it if it were added earlier.
  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath [ libglvnd ]} $out/bin/limux

    wrapProgramShell $out/bin/limux \
      ${lib.concatMapStringsSep " " (
        name: "--run 'export LIMUX_HOST_${name}=\"\${${name}-}\"'"
      ) hostVariables} \
      "''${gappsWrapperArgs[@]}" \
      --set GHOSTTY_RESOURCES_DIR ${libghostty}/share/ghostty \
      --suffix PATH : ${
        lib.makeBinPath [
          curl
          git
          openssh
          xdg-utils
        ]
      }
  '';

  passthru = { inherit libghostty; };

  meta = {
    description = "Ghostty-powered terminal workspace with WebKit browser panels";
    homepage = "https://github.com/RyantHults/limux";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "limux";
  };
}
