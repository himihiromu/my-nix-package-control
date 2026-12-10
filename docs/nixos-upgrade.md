# NixOSの依存更新

確認日: 2026-12-09。

最新安定版は2026-12-03公開のNixOS 26.11「Zokor」。このリポジトリは
`nixos-unstable` を追従する。
更新後のunstableは27.05を名乗る開発版であり、安定版27.05のリリースを意味しない。

Nixpkgs・Home Manager・Nixvim・nix-darwinなどのinputを最新化し、
実際に使うリビジョンは `flake.lock` で固定する。
Minecraft単独flakeのlockは変更せず、親から利用するときは親のNixpkgsとHome Managerを共有する。

## 互換性に関わる変更

- `floorp-bin` はNixpkgsから削除されたため、LinuxのGUIパッケージ一覧から外した。
  Firefox・Chromium・Google Chromeは引き続き導入する。既存のFloorpプロファイルは削除しない。
- Hyprlandは0.57.2になる。MacBook用HyprExpoを、上流が0.57系向けに指定する
  `d54a70dcb75bd6812dc4609815e57943eafa8f51` に更新し、ホストと同じHyprlandでビルドする。
- `system.stateVersion` と `home.stateVersion` は初回導入時の互換性の設定なので変更しない。
  `nixos` は25.05、`macbook-air` は26.05、`nixos-wsl` は24.05を維持する。
- Hyprland 0.57系はrtkitを使う。NixOS側の `programs.hyprland` が既定で有効にする。
- PipeWireの `jack.enable` には非推奨警告が出る。既存のJACK連携を維持しているため、
  `pw-jack` への移行は別途行う。
- Intel macOS（x86_64-darwin）は引き続きNixpkgsのサポート対象外。

## 既存ホストへの適用

リポジトリのルートで実行する。dotfilesが生成した本人のlocal-optionsを指定し、
検証用の `nix-test` fixtureは実機への適用に使わない。

`gaming` profileを使う場合、旧MinecraftのMOD資産を先にstoreへ登録する。
元ディスクまたは既存キャッシュがあれば、次を実行する。
詳細は [資産の復元手順](../flakes/minecraft/docs/minecraft.md) を参照。

```sh
python3 flakes/minecraft/modules/assets.py cache \
  --manifest flakes/minecraft/modules/legacy-manifest.json
```

```sh
# 適用前にビルドする（実行中のOSは変えない）
nixos-rebuild build --flake "path:$PWD#nixos" \
  --override-input local-options "path:$HOME/.config/nix/local-input/default.nix"

# 差分を確認する
nix store diff-closures /run/current-system ./result

# 次回起動する世代として登録する
sudo nixos-rebuild boot --flake "path:$PWD#nixos" \
  --override-input local-options "path:$HOME/.config/nix/local-input/default.nix"
```

MacBookでは `#nixos` を `#macbook-air` に置き換える。
再起動後に `nixos-version` がビルドした世代のバージョンであること、日本語入力・音声・ネットワーク・
NTFSマウント・Hyprlandの動作を確認する。MacBookではHyprExpoの表示も確認する。
問題があればブートメニューから以前の世代を選ぶ。
WSLでは `#nixos-wsl` に対して `nixos-rebuild switch` を使う。

新規インストールの場合は [公式インストール手順](https://nixos.org/manual/nixos/stable/#sec-installation)
に従い、その実機で生成したhardware-configurationを使ってホストを追加する。
既存ホストのディスクUUIDを流用しない。

## 次回の依存更新

```sh
nix flake update
python3 scripts/verify.py checks --desktop
python3 scripts/verify.py systems --desktop --host nixos
```

`nix flake update` はNeovim nightlyやTaktも更新する。
OSと関連モジュールだけを更新する場合は
`nix flake update nixpkgs home-manager nixvim nix-darwin` のように対象inputを指定する。

## 検証結果

- `python3 scripts/verify.py checks --desktop`: x86_64-linuxで成功。
- `nixos`・`macbook-air`・`nixos-wsl`: デスクトップ構成のtoplevelを評価し、
  releaseが27.05、stateVersionが従来値であることを確認。
- `nixos`: 匿名fixtureと実機のlocal-optionsの両方で、システム全体のビルドに成功。
  バージョンは `27.05.20261201.c555305`、カーネルは6.18.66。
- HyprExpo: 更新後のunstableでビルド成功。付属テスト5件も成功。
- Apple Silicon向けnix-darwin: 評価成功。Darwin上でのビルドは未実施。

MacBook・WSLのシステム全体のビルド、実機へのboot / switchと再起動後の動作確認は未実施。

## 出典

- [NixOS 26.11公式発表](https://nixos.org/blog/announcements/2026/nixos-2611/)
- [26.11のリリースノート](https://github.com/NixOS/nixpkgs/blob/nixos-26.11/nixos/doc/manual/release-notes/rl-2611.section.md)
- [Nixpkgs unstable](https://github.com/NixOS/nixpkgs/tree/nixos-unstable)
- [Home Manager](https://github.com/nix-community/home-manager)
- [Nixvim](https://github.com/nix-community/nixvim)
- [nix-darwin](https://github.com/nix-darwin/nix-darwin)
- [Floorpの削除定義](https://github.com/NixOS/nixpkgs/blob/c555305170f8bdcc9d420912c04cdf3d6d61d08c/pkgs/top-level/aliases.nix)
- [HyprExpoのHyprland別互換性指定](https://github.com/sandwichfarm/hyprexpo/blob/d54a70dcb75bd6812dc4609815e57943eafa8f51/hyprpm.toml)
