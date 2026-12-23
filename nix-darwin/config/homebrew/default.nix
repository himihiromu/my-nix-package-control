{ pkgs, isDesktop, ... }:
let
  inherit (pkgs) lib;
  isAppleSilicon = pkgs.stdenv.hostPlatform.isAarch64;
  installPackages = (import ./cask.nix { inherit lib isAppleSilicon; }).installPackages;
in
{
  homebrew = {
    enable = isDesktop;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "uninstall";
    };
    caskArgs = {
      appdir = "~/Applications";
    };
    taps = [
      "stablyai/orca"
    ] ++ lib.optional (isDesktop && isAppleSilicon) "tnayuki/dockless";
    casks = (if isDesktop then installPackages else []);
    masApps = {
      RunCat = 6757801838;
    };
  };
}

