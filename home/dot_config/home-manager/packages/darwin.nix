{ lib, pkgs, ... }:

let
  # krunkit depends on gfxstream, which fails to build with clang 23 on Darwin.
  # It is only needed for `vmType: krunkit`, so drop it from colima's PATH.
  # Remove this override once https://github.com/NixOS/nixpkgs/pull/607718 lands.
  colima = pkgs.colima.override { krunkit = pkgs.emptyDirectory; };
in
{
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    colima
    pkgs.docker
  ];
}
