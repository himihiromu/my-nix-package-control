{
  lib,
  orca-ide,
  writeShellScriptBin,
  makeDesktopItem,
  symlinkJoin,
}:
let
  launcher = writeShellScriptBin "orca-bots-lab" ''
    export ORCA_USER_DATA_PATH="''${XDG_CONFIG_HOME:-$HOME/.config}/orca"
    if [ "$#" -eq 0 ]; then
      exec ${lib.getExe orca-ide} --user-data-dir="$ORCA_USER_DATA_PATH"
    fi
    exec ${lib.getExe orca-ide} "$@"
  '';
  desktop = makeDesktopItem {
    name = "orca-bots-lab";
    desktopName = "Orca Bots Lab";
    comment = "Orca Bots with existing Orca settings and session history";
    exec = "${launcher}/bin/orca-bots-lab";
    icon = "orca-ide";
    categories = [ "Development" ];
    startupWMClass = "orca";
  };
in
symlinkJoin {
  name = "orca-bots-lab-${orca-ide.version}";
  paths = [
    launcher
    desktop
  ];
  meta = {
    description = "Orca Bots experimental launcher with a separate profile";
    mainProgram = "orca-bots-lab";
    platforms = [ "x86_64-linux" ];
  };
}
