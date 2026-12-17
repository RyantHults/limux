# Non-flake entry point: `import <limux> { inherit pkgs; }`.
# Pass `ghosttySrc = ./ghostty;` to build from the local submodule checkout.
{
  pkgs ? import <nixpkgs> { },
  ghosttySrc ? import ./nix/ghostty-source.nix,
}:
pkgs.callPackage ./nix/package.nix { inherit ghosttySrc; }
