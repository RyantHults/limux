{
  lib,
  stdenv,
  callPackage,
  bzip2,
  fontconfig,
  freetype,
  gettext,
  git,
  harfbuzz,
  libpng,
  ncurses,
  oniguruma,
  pkg-config,
  removeReferencesTo,
  zig_0_15,
  zlib,
  ghosttySrc,
}:
let
  # `+` rather than "${ghosttySrc}/...", which would copy a local checkout
  # and its build caches into the store.
  zon = builtins.readFile (ghosttySrc + "/build.zig.zon");
  zonVersion = builtins.head (builtins.match ".*\\.version = \"([^\"]+)\".*" zon);

  sourcePaths = [
    "build.zig"
    "build.zig.zon"
    "dist"
    "images"
    "include"
    "pkg"
    "po"
    "src"
    "vendor"
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "libghostty";
  version = "${zonVersion}+limux";

  src = lib.cleanSourceWith {
    name = "ghostty-source";
    src = ghosttySrc;
    filter =
      path: _type:
      let
        relative = lib.removePrefix "${toString ghosttySrc}/" (toString path);
      in
      builtins.elem (builtins.head (lib.splitString "/" relative)) sourcePaths
      && !(builtins.elem (baseNameOf path) [
        ".zig-cache"
        "zig-out"
      ]);
  };

  deps = callPackage (ghosttySrc + "/build.zig.zon.nix") {
    name = "ghostty-cache-${finalAttrs.version}";
  };

  strictDeps = true;

  nativeBuildInputs = [
    gettext
    git
    ncurses # tic
    pkg-config
    removeReferencesTo
    zig_0_15
  ];

  buildInputs = [
    bzip2
    fontconfig
    freetype
    harfbuzz
    libpng
    oniguruma
    zlib
  ];

  dontSetZigDefaultFlags = true;

  zigBuildFlags = [
    "--system"
    "${finalAttrs.deps}"
    "-Dversion-string=${finalAttrs.version}"
    "-Dapp-runtime=none"
    "-Demit-lib-vt=false"
    "-Demit-docs=false"
    "-Doptimize=ReleaseFast"
    # Same CPU baseline as the release workflow.
    "-Dcpu=x86_64_v3"
  ];

  # app/build.rs creates these links itself, but cannot write to the store.
  # libghostty.so is the SONAME.
  postInstall = ''
    ln -s ghostty-internal.so $out/lib/libghostty-internal.so
    ln -s ghostty-internal.so $out/lib/libghostty.so
    rm -f $out/lib/*.a $out/lib/libghostty-vt.*
    rm -rf $out/include/ghostty/vt $out/include/ghostty/vt.h $out/share/pkgconfig
    # Embedded source paths would keep the whole dependency cache installed.
    remove-references-to -t ${finalAttrs.deps} $out/lib/ghostty-internal.so
  '';

  meta = {
    description = "Embedded Ghostty library used by limux";
    homepage = "https://github.com/RyantHults/ghostty";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
})
