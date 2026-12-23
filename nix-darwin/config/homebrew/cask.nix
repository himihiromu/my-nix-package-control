{ lib, isAppleSilicon }:
{
  installPackages = [
    "clipy"
    "claude"
    "raycast"
    "kiro-cli"
    "jetbrains-toolbox"
    "aquaskk"
    "chrome-remote-desktop-host"
    "stablyai/orca/orca"
    "firefox"
    "visual-studio-code"
    "floorp"
    "vivaldi"
    "geektool"
    "gimp"
    "google-chrome"
    "zed"
    "wezterm"
    "google-japanese-ime"
    "zoom"
    "stablyai/orca/orca"
  ] ++ lib.optional isAppleSilicon {
    name = "tnayuki/dockless/dockless";
    trusted = true;
  };
}
