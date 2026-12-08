{
  lib,
  fetchurl,
  appimageTools,
  openssh,
}:
let
  pname = "orca-ide";
  version = "1.4.224";
  src = fetchurl {
    url = "https://github.com/stablyai/orca/releases/download/v${version}/orca-linux.AppImage";
    hash = "sha256-sf6RAtmH012X622cJ0qT2elRqtvoZPwiUaMVAj9gx0Y=";
  };
  appimageContents = appimageTools.extract {
    inherit pname version src;
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # GUI・CLIどちらの起動でも、Nixで管理するOpenSSHを使う。
  profile = ''
    export ORCA_SSH_FORCE_SYSTEM_TRANSPORT=1
    export ORCA_SYSTEM_SSH_PATH=${lib.getExe openssh}
  '';

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/orca-ide.desktop \
      $out/share/applications/orca-ide.desktop
    substituteInPlace $out/share/applications/orca-ide.desktop \
      --replace-fail 'Exec=AppRun %U' 'Exec=orca-ide %U'
    mkdir -p $out/share/icons
    cp -r ${appimageContents}/usr/share/icons/hicolor $out/share/icons/
  '';

  meta = {
    description = "Agent development environment";
    homepage = "https://www.onorca.dev/";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "orca-ide";
  };
}
