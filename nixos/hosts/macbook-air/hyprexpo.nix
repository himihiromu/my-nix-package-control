{
  lib,
  fetchFromGitHub,
  hyprlandPlugins,
  meson,
  ninja,
}:

# HyprExpo's upstream compatibility pin for Hyprland 0.57.0/0.57.1/0.57.2.
# Build with the same nixpkgs Hyprland headers and dependencies as the host.
hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprexpo";
  version = "0-unstable-d54a70d";
  src = fetchFromGitHub {
    owner = "sandwichfarm";
    repo = "hyprexpo";
    rev = "d54a70dcb75bd6812dc4609815e57943eafa8f51";
    hash = "sha256-/TcwCR4oiCwCFgKq/VpSdjE1uJ/DZKzl3r8xfj8Zup4=";
  };
  nativeBuildInputs = [
    meson
    ninja
  ];
  doCheck = true;
  meta = {
    description = "Workspace overview for Hyprland";
    homepage = "https://github.com/sandwichfarm/hyprexpo";
    license = lib.licenses.bsd3;
    platforms = lib.platforms.linux;
  };
}
