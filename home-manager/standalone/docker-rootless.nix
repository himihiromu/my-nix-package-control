# 非NixOSのLinux（Ubuntu on WSLなど）でHome Manager単体を使う場合のDocker。
# Home Managerはシステムサービスを作れないため、NixOSの
# virtualisation.docker.rootless と同等のユーザーサービスとして起動する。
# 前提: newuidmap/newgidmap はsetuidが必要なためOS側で入れる（Ubuntu: `sudo apt install uidmap`）。
#       /etc/subuid・/etc/subgid にユーザーのエントリがあること。
{ pkgs, ... }:
{
  systemd.user.services.docker = {
    Unit = {
      Description = "Docker Application Container Engine (Rootless)";
      # docker-rootless doesn't support running as root.
      ConditionUser = "!root";
      StartLimitIntervalSec = 60;
      StartLimitBurst = 3;
    };
    Service = {
      Type = "notify";
      # setuidのnewuidmapをOS側から使う
      Environment = [ "PATH=/usr/bin:/bin:/usr/sbin:/sbin" ];
      ExecStart = "${pkgs.docker}/bin/dockerd-rootless";
      ExecReload = "${pkgs.procps}/bin/kill -s HUP $MAINPID";
      TimeoutSec = 0;
      RestartSec = 2;
      Restart = "always";
      LimitNOFILE = "infinity";
      LimitNPROC = "infinity";
      LimitCORE = "infinity";
      Delegate = true;
      NotifyAccess = "all";
      KillMode = "mixed";
    };
    Install.WantedBy = [ "default.target" ];
  };

  # docker CLIの接続先をrootlessデーモンに向ける。
  # ~/.docker/config.json の currentContext より優先される。
  home.sessionVariables.DOCKER_HOST = "unix://\${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/docker.sock";
}
