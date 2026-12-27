final: prev: {
  # 同梱ライブラリを前提とする Codex のビルドで、
  # cargoSetupHook によるシステムライブラリ使用の強制を無効にする。
  codex = prev.codex.overrideAttrs (old: {
    dontCargoUseSystemLibs = true;
  });

  # nixpkgs が Waypaper 2.8 に 2.7 系のソースを指定している間だけ公式タグを使う。
  waypaper = prev.waypaper.overrideAttrs (
    old:
    prev.lib.optionalAttrs
      (old.version == "2.8" && (old.src.rev or null) == "17f60be4c6abc5ab9c5d4837d930015661ccdd3d")
      {
        src = final.fetchFromGitHub {
          inherit (old.src) owner repo;
          tag = old.version;
          hash = "sha256-BTbpl7h/VG+yD7Uo+088j3CLwhhYacABlSyKajI+o3U=";
        };
      }
  );

  # cargoSetupHook が要求するシステムの libgit2 を fff.nvim に渡す。
  vimPlugins = prev.vimPlugins.extend (
    vimFinal: vimPrev: {
      fff-nvim = vimPrev.fff-nvim.override {
        rustPlatform = prev.rustPlatform // {
          buildRustPackage =
            args:
            prev.rustPlatform.buildRustPackage (
              args
              // {
                buildInputs = (args.buildInputs or [ ]) ++ [ prev.libgit2 ];
              }
            );
        };
      };
    }
  );

}
