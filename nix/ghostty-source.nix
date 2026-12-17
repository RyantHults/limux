# The limux branch of the Ghostty fork. Fetched separately because GitHub
# tarballs of limux do not include submodules.
# Must match the `ghostty` submodule commit; CI checks this.
let
  rev = "77ac4dc8a824f292292f91331290cc9f6e38b786";
in
builtins.fetchTarball {
  url = "https://github.com/RyantHults/ghostty/archive/${rev}.tar.gz";
  sha256 = "0f8d1yvilfijz79nbkwkm94r7ynd9603dgkgl090n0pnq6qz55qb";
}
