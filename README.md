個人用Nixパッケージ管理リポジトリ

NixOS + Home Manager + nix-darwin + chezmoi で Linux/macOS 環境を管理する。

NixOSは **nixos-unstable** を追従し、`flake.lock` でリビジョンを固定する。
安定版のリリース番号と `system.stateVersion` は更新先の指定には使わない。
更新・適用の手順と互換性の変更点は [NixOSの依存更新](docs/nixos-upgrade.md) を参照。

## 対象構成

| 構成名 | 対象 | flakeの指定 |
|--------|------|----------------|
| nixos | AMDデスクトップ（実機） | `.#nixos` |
| macbook-air | Intel MacBookAir7,2（実機） | `.#macbook-air` |
| nixos-wsl | WSL2 on Windows | `.#nixos-wsl` |
| mac-config | macOS（nix-darwin） | `.#mac-config` |
| myHomeConfig | Home Manager 単体 | `.#myHomeConfig` |

## NixOS（実機）

```shell
# ホスト構成の適用（初回 / 設定変更時）
$ sudo nixos-rebuild switch --flake .#nixos

# テスト（再起動せずに試す）
$ sudo nixos-rebuild test --flake .#nixos

# ビルドのみ（適用しない）
$ nixos-rebuild build --flake .#nixos
```

新しいホストを追加するときは、その実機で生成した `hardware-configuration.nix` を
`nixos/hosts/<ホスト名>/` に配置する。既存ホストのファイルは上書きしない。
`isDesktop` は `user-options/options.nix` でホストごとに bool 値を切り替える。

物理Linuxデスクトップでは `nixos/system/desktop.nix` でGVfsを有効にし、
NemoからSMB/SFTP共有へ接続できるようにする。設定を適用してログインし直した後、
NemoのCtrl+Lで `smb://nas.local/share/` のように入力する（サーバー名・共有名は環境に合わせる）。
SMBのURLは `smb://` とスラッシュ2本で始め、認証にはNAS側のユーザー情報を使う。

AMDデスクトップの共有・ゲーム用NTFSディスクは、マウントまたはautomountユニットが
失敗すると、GUIログイン中のユーザーへSwayNotificationCenter経由で通知する。
通知にはマウント先と `journalctl` の確認コマンドを表示し、同じディスクの通知は
60秒に1回までに抑える。GUI未ログイン時は通知せずjournalへ記録する。
自動マウント待機中は失敗ではなく、通常はアクセス時のマウント失敗が通知の対象になる。
設定は `nixos/system/mount-failure-notifications.nix` で管理する。

## NixOS (WSL2)

```shell
# WSL内で適用
$ sudo nixos-rebuild switch --flake .#nixos-wsl
```

WSLでも共通のユーザー設定、Nix管理（flakes・信頼ユーザー・GC・最適化）、
Docker（rootful / rootless）、SSH、Home ManagerのCLIパッケージとシェル連携を適用する。
`wsl.defaultUser` は `local-options.username` に合わせる。

ユーザー名は明示したローカル設定を指定する（`username` と `isDesktop` を含むNix属性セット）。
既存のWSLユーザー名と合わせること。

```shell
sudo nixos-rebuild switch --flake "path:$PWD#nixos-wsl" \
  --override-input local-options "path:$HOME/.config/nix/local-input/default.nix"
```

WSLではAvahi、OS側のHyprlandセッション、音声、PolicyKit、日本語環境の追加設定を読み込まない。
GUIアプリやHome ManagerのGUI設定は、dotfilesで入力する `isDesktop` で選択する。
`false` ならCLI環境とZedリモートサーバー、`true` ならGUIアプリ（Zed・Bruno等）も追加する。
WSLでGUIアプリを選択した場合の表示には、WSLgなどホスト側のGUI機能が必要。
GUI常駐サービスとHyprlandセッションの設定は、`isWsl` によりWSLでは読み込まない。
NetworkManager、時刻同期、ファームウェア更新、Bluetooth・マウス管理、
ブート・ディスク・GPUなどの実機設定も読み込まず、WSL側の仕組みを使う。
ファイアウォールの共通設定は読み込むが、NixOS-WSLがゲスト内のファイアウォールを無効にする。
Windows側のネットワーク制御は別途管理する。

共通設定は `nixos/configuration.nix` と `nixos/system/{nix,services}.nix`、
実機用のサービスは `nixos/system/physical-services.nix`、
GUI・音声・権限・日本語環境は `nixos/system/desktop.nix` に分ける。
`isWsl` は `#nixos-wsl` のホスト定義でtrueにするWSL専用フラグ（他ホストはfalse）。
WSL固有のOS設定とGUIセッション除外に使い、NixOSとHome Managerへ渡す。
`isDesktop` はdotfilesから渡す、WSL・実機・Home Manager単体で共通のGUIアプリ選択フラグ。
`isDesktop` によって適用先ホストやNixコマンドは切り替えない。
実機では `true` のときにOS側のデスクトップ・音声・日本語環境も有効にする。
`false` はノートPCという意味ではなく、GUI環境を管理しないという意味で使う。

既存のdotfilesは対話入力を `~/.config/nix/local-input/default.nix` に出力し、
`mise nixos` 等で `--override-input local-options` として渡す。
WSLでは `mise nixos switch nixos-wsl` で構成を明示する。
dotfilesの初回導入スクリプトはNixOSの場合 `#nixos` を選ぶため、WSLの自動選択には別途修正が必要。

## Hyprland の Lua 設定（0.55 以降）

Home Manager の `configType = "lua"` で `~/.config/hypr/hyprland.lua` を生成する。
共通設定は `home-manager/desktop/hyprland/default.nix`、MacBook 固有設定は
`nixos/hosts/macbook-air/default.nix` で管理する。
`settings.config` は `hl.config()`、`settings.bind` は `hl.bind()` の引数に対応し、
旧形式の `bind` 文字列をそのまま渡すことはできない。
Hypridle 自体は `.conf` のまま、画面消灯・復帰コマンドに Lua dispatcher を使う。

アップデート後に初期設定の画面や US 配列になった場合は、Nix が旧 `.conf` だけを
生成していないか確認する。自動生成された `hyprland.lua` が既にある場合は、
適用前にバックアップへ移して Home Manager のファイルとの衝突を避ける。
適用後は `hyprctl configerrors` と `hyprctl getoption input:kb_layout` で確認する。
MacBook の右カラムへのフォーカス移動は、画面ロックの Super+L との重複を避けて
Super+Alt+L に割り当てる。

確認日: 2026-11-13。両ホストの Home Manager 評価と Lua 設定生成を確認。
デスクトップ設定は Hyprland 0.57.2 の `--verify-config` で `config ok` を確認。
MacBook の実機動作（ジェスチャー・HyprExpo を含む）は未確認。
出典: [Hyprland 0.55 の変更](https://hypr.land/news/update55/)、
[Lua dispatcher](https://wiki.hypr.land/configuring/core/dispatchers/)。

## Minecraft（Linux Desktop）

Prism Launcher と Prismix で Vanilla（Minecraft **26.3 / Java 25**、メモリ **1–4 GiB**）と、
「工業MOD」「工業と魔術」（**1.7.10 / Forge 10.13.4.1614 / Java 8**、メモリ **1–6 GiB**）を管理する。
`isDesktop = true` の Linux Home Manager 構成で有効。MOD資産はローカルアーカイブのハッシュで固定し、
ワールドと編集済みMOD設定は再適用で上書きしない。初回ビルド前に資産登録が必要。
新しい[工業・魔術の1.20.1環境](flakes/minecraft/docs/minecraft-modern.md)も追加している（Forge 47.4.28 / Java 17 / メモリ1–8 GiB）。
導入・Microsoft ログイン・サバイバル/ノーマルのワールド作成・保存先・更新手順・検証方法は
[Minecraft の運用手順](flakes/minecraft/docs/minecraft.md)を参照。

## nix-darwin (macOS)

```shell
$ sudo nix run nix-darwin -- switch --flake .#mac-config
```

`isDesktop = true` の macOS では、nix-darwin が Homebrew cask 経由で WezTerm を導入します。

### dockless を Lima と併用する

`isDesktop = true` の Apple Silicon 構成では、nix-darwin が
[公式 cask](https://github.com/tnayuki/homebrew-dockless/blob/main/Casks/dockless.rb)から
dockless を導入します。macOS 26 以降と、`~/.dockless` を置く APFS ボリュームが必要です。

上の手順で nix-darwin を適用したあと、Mac のログインユーザーで LaunchAgent と Docker context を登録します。
`dockless` context がすでにある場合は、`docker context inspect dockless` でソケットを確認し、作成コマンドを省略してください。

```shell
dockless service install
docker context create dockless --docker "host=unix://$HOME/.dockless/docker.sock"
docker --context dockless run --rm alpine:3.22 uname -m
```

`aarch64` が表示されれば起動できています。Compose プロジェクトのディレクトリで実行します。

```shell
docker --context dockless compose up -d
docker --context dockless compose ps
docker --context dockless compose down
```

接続先はコマンドごとに `--context dockless` で指定します。通常の `docker` コマンドは既存の Lima 設定を使えます。
両方で同じホストポートを公開する場合は、先に一方を停止するか、ポート番号を変えてください。
`docker compose version` が失敗する場合は、`$(brew --prefix)/lib/docker/cli-plugins` の展開先を
`~/.docker/config.json` の既存の `cliPluginsExtraDirs` に追加してください。

## Home Manager（単体）

```shell
$ nix run nixpkgs#home-manager -- switch --flake .#myHomeConfig --show-trace
```

## direnv と Orca のエージェント起動

`home-manager/shell/attributes.nix` で direnv / nix-direnv を有効化し、
共通コマンド `orca-direnv` をインストールする。
`orca-direnv codex ...` / `orca-direnv claude ...` の形で利用できる。
現在の作業ディレクトリで `direnv exec . "$@"` を実行し、指定した CLI に引数を渡す。
元の CLI が PATH から見つかることが前提。

Orca の Settings → Agents → Installed で各エージェントを展開し、Command に
`~/.nix-profile/bin/orca-direnv codex` 等のホーム部分を展開した絶対パスと CLI 名を指定する。
Arguments と環境変数は既存の設定を維持する。
Command が複数語を受け付けない版のため、従来の `orca-codex-direnv`・
`orca-claude-direnv`・`orca-opencode-direnv`・`orca-antigravity-direnv` も
共通コマンドを呼ぶ互換用コマンドとして残す。
リポジトリには `.envrc` の `use flake` を用意し、内容確認後に `direnv allow .` を行う。
未承認の `.envrc` があればエージェントも起動しない。
`.envrc` のない場所では通常の環境で起動する。

通常のターミナルには dotfiles 側の Bash / Zsh hook も適用する。
Home Manager の switch だけでは chezmoi 管理の rc は変更されない。
Orca の Setup で別プロセスの `nix develop` を実行する設定は不要。
設定変更後はターミナルやエージェントを開き直す。

## Claude Code（Z.ai）

リポジトリ内で以下を実行し、表示されるプロンプトに Z.ai の API キーを入力する（入力は非表示）。

```shell
nix develop
# 明示的に指定する場合: nix develop .#zai
claude
```

[Z.ai の公式手順](https://docs.z.ai/devpack/tool/claude)に従い、
`https://api.z.ai/api/anthropic` を利用する。Z.ai の API キーと利用可能な Coding Plan が必要。
Claude Code 本体も Nix で用意するため、別途 npm でインストールする必要はない。

事前に環境変数でキーを渡す場合（Bash）:

```bash
read -r -s -p 'Z.ai API key: ' ZAI_API_KEY; printf '\n'
export ZAI_API_KEY
nix develop .#zai
claude
```

キーはシェル起動時に `ANTHROPIC_AUTH_TOKEN` に設定する。
API キーを Nix ファイルに記載する必要はなく、Nix store にも埋め込まない。
`nix develop .#zai --command claude` のような非対話実行では、事前に `ZAI_API_KEY` を設定する。

モデルは既定で `glm-5.3-flash`。契約で利用可能な別モデルを使う場合は、
`ZAI_MODEL=モデル名 nix develop .#zai` で変更できる。
Opus / Sonnet / Haiku とサブエージェントにも同じモデルを設定する。

設定・認証・履歴は `${XDG_CONFIG_HOME:-$HOME/.config}/claude-zai` に保存する。
初回は Claude Code の初期設定が表示される場合がある。
起動後の `/status` で接続先とモデルを確認できる。
シェルを `exit` すると、親シェルの環境に戻る。

別のプロジェクトから使う場合:

```shell
nix develop /path/to/my-nix-package-control#zai
claude
```

## nixの容量削減

```shell
$ nix-store --gc
```

## ホストの選択

実機向けのNixOS構成は、flakeの `#` 以降に指定する名前で選択する。

| 構成名 | ハードウェア | 起動パーティション構成 |
| --- | --- | --- |
| `nixos` | 既存のAMDデスクトップ | ESPは `/efi`、XBOOTLDRは `/boot` |
| `macbook-air` | Intel MacBookAir7,2 | ESPは `/boot`、XBOOTLDRなし |

共通のシステム設定とHome Managerの連携設定は `nixos/configuration.nix` に置く。
ホスト固有のモジュール、ディスクUUID、起動設定、`system.stateVersion` は
`nixos/hosts/<ホスト名>/default.nix` とそこから読み込むモジュールで管理する。
MacBookの構成では、実機のBtrfsサブボリューム（`@root`、`@home`、`@nix`）、
JISキーボード、ハードウェア設定、ビルド並列数の制限を維持する。

このMacBookでは、かな・英数キーがXKBキーコード130・131として届く
（Fcitxでは `Hangul`・`Hangul_Hanja`）。ホスト設定でそれぞれをIMEの有効化・無効化に
割り当て、かなキーを繰り返し押しても日本語入力が有効なままになるようにする。
Fcitx側の既定の切替動作も、このキーの用途に合わせて上書きする。
GhosttyはWayland標準の入力機能を使うため、ラッパーで `GTK_IM_MODULE` を解除する。
端末、デスクトップ、D-Busからの起動で同じラッパーを使う。
キー割り当てを永続化するにはホスト設定を適用する。
一時的な `hyprctl keyword bind` による設定は、セッション再起動後には残らない。

適用前に、このリポジトリ内で構成を評価する。

```sh
nix eval "path:$PWD#nixosConfigurations.macbook-air.config.system.build.toplevel.drvPath" \
  --override-input local-options "path:$HOME/.config/nix/local-input/default.nix" --raw
```

次の適用コマンドは、対象のMacBook上でのみ実行する。

```sh
sudo nixos-rebuild switch --flake "path:$PWD#macbook-air" \
  --override-input local-options "path:$HOME/.config/nix/local-input/default.nix"
```

別のPCを追加する場合は、`nixos/hosts/` にそのPCのハードウェア・起動設定を追加し、
`flake.nix` の `mkNixos` で登録する。別の実機のディスクUUIDを流用したり、
既存ホストの `system.stateVersion` を変更したりしない。

### ノートPCのバッテリー表示とMacBookのトラックパッド

Waybarは内蔵バッテリーを自動検出し、右端に残量を％で表示する。
MacBookを含むノートPCで利用でき、バッテリーのないデスクトップPCでは表示しない。
充電中は充電アイコンに切り替わる。
設定は `home-manager/desktop/hyprland/waybar.nix` の `battery` にある。

MacBookのトラックパッドのカーソル速度は、`nixos/hosts/macbook-air/default.nix` の `settings.device` 内にある
`bcm5974` の `sensitivity` で調整する。現在は標準速度の `0.0`。
`0.2` などの正の値で速く、`-0.2` などの負の値で遅くなる（範囲は `-1.0`〜`1.0`）。
この設定は内蔵トラックパッドにだけ適用する。
スクロールは `scroll_factor = 0.7` で移動量を標準の70%に抑える。
値を小さくすると遅くなり、`1.0` に戻すと標準の移動量になる。

一時的に速度を試す場合は、Hyprlandのセッション内で次を実行する。

```sh
hyprctl keyword 'device[bcm5974]:sensitivity' 0.0
hyprctl keyword 'device[bcm5974]:scroll_factor' 0.7
```

好みの値が決まったらNix定義に記入し、上記のホスト構成の適用コマンドで永続化する。

MacBookでは、2本指で押し込むクリックと2本指タップを右クリックに割り当てる。
3本指の左右スワイプでワークスペース（仮想デスクトップ）を切り替える。
クリック設定は `settings.device`、スワイプ設定は `settings.gesture` にある。
3本指の上スワイプでは、[HyprExpo](https://github.com/sandwichfarm/hyprexpo)で
ワークスペースを縮小した一覧を開く。3本指の下スワイプまたはEscで閉じる。
プレビューをクリックすると、そのワークスペースへ移動する。
macOSのMission Controlに近い用途だが、表示はワークスペース単位のグリッドになる。

HyprExpoは `nixos/hosts/macbook-air/hyprexpo.nix` で対応版を固定し、
ホストと同じHyprlandの依存関係でビルドする。Hyprland更新時にはプラグインの互換性も確認する。

### MacBookの機能キー

上段のキーを単独で押すと、キーに描かれた明るさ・音量の操作になる。
通常のF1〜F12として使う場合はFnを押しながら操作する。

| キー | 操作 |
| --- | --- |
| F1 / F2 | 画面を暗くする / 明るくする（5%刻み） |
| F5 / F6 | キーボード照明を暗くする / 明るくする（10%刻み、消灯可） |
| F10 | 音声のミュートを切り替える |
| F11 / F12 | 音量を下げる / 上げる（5%刻み、最大100%） |

明るさと音量は長押しでも調整でき、画面ロック中も操作できる。
画面輝度は完全消灯を避けるため最小値を1に制限する。
キー割り当てはHyprland設定、Fnの動作は `macbook-hardware.nix` の `hid_apple fnmode=1` で管理する。

### Scrollingレイアウト

MacBookではHyprland標準の `scrolling` レイアウトを使用する。
ウィンドウを画面内に詰め込むのではなく、横方向に伸びる列へ並べ、フォーカスした列を表示範囲へ移動する。
列が1つだけの場合は画面いっぱいに広がり、複数ある場合は隣の列が一部見える。

| キー | 操作 |
| --- | --- |
| Super + H / L | 左／右の列へフォーカス移動 |
| Super + Shift + H / L | 現在の列を左／右の列と入れ替え |
| Super + , / . | 列幅をプリセットで縮小／拡大（1/3、1/2、2/3、全幅） |
| Super + P | 現在のウィンドウを独立した列へ移動 |
| Super + Shift + P | 現在のウィンドウを専用列から取り出す |
| Super + Ctrl + P | 前の列へウィンドウを統合、または独立列化 |
| Super + I | 現在の列を表示範囲に合わせる |

3本指左右スワイプはワークスペース切替、上下スワイプはHyprExpoの一覧表示の開閉に割り当てている。
Scrollingレイアウトの詳細は[Hyprland公式ドキュメント](https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/)を参照。

## Bash の略語展開

`flake.nix` の `localPackagesOverlay` が [bash-abbrev-alias](https://github.com/momo-lab/bash-abbrev-alias)
の固定コミットとハッシュから `pkgs.bash-abbrev-alias` を定義する。
`home-manager/packages/common.nix` で他のパッケージと同様にインストールし、
`home-manager/shell/bash.nix` がパッケージ内のライブラリを参照して、`$XDG_CONFIG_HOME/bash/abbrev-alias.plugin.bash`
（既定では `~/.config/bash/abbrev-alias.plugin.bash`）を配置する。
[dotfiles PR #16](https://github.com/himihiromu/dotfiles/pull/16) の `.bashrc` が Nix 管理の対話 Bash の
Emacs モードで読み込み、`la`・`ll`・`lal` を登録する。
NixOS/Home Manager の通常の適用と、対応する chezmoi 設定の適用が必要。
`.bashrc` の管理は引き続き chezmoi が担当する。
ライブラリ未配置の場合も既存 alias は利用できる。

## ChatGPT Linux アプリ

Linux のパッケージ一覧に公式 Debian x64 配布物を NixOS 向けに調整した `chatgpt` を含める。
パッケージ定義は `pkgs/chatgpt/default.nix`。
更新される `latest` URL は使わず、公式リポジトリ内のバージョン付き URL と SHA-256 を固定する。
更新時は `version` と `src.hash` を変更し、再ビルドと起動確認を行う。

通常の NixOS / Home Manager 適用後、アプリケーションメニューの ChatGPT または
`chatgpt` コマンドで起動する。ランチャーに `--ozone-platform=x11` を設定しているため、
Hyprland では XWayland を使う。既存の Hyprland 設定で XWayland は有効。
ネイティブ Wayland は今回の対象にしない。

確認時は、まず `chatgpt --version` が `26.1013.40934` と表示されることを確認し、
続いて起動・ブラウザ経由のログイン・日本語入力と変換・チャット送信を確認する。
既に別バージョンの ChatGPT が起動中なら、終了してから確認する。

2026-10-18 に固定配布物のハッシュ検証、パッケージビルド、バージョン表示、
一時 HOME と仮想 X サーバーでのウィンドウ生成を確認した（仮想環境の検証では `--disable-gpu` を追加）。
Home Manager の activation derivation 評価、インストール対象、Hyprland の XWayland 有効化も確認した。
実環境への適用、実際の XWayland / GPU、ログイン、日本語入力、チャット送信は未確認。

NixOS は公式サポート対象外であり、公式のネイティブ Wayland 対応も実験段階。
対応範囲の出典: [公式 Linux アプリガイド](https://learn.chatgpt.com/docs/linux/linux-app)（確認日: 2026-10-18）。

## Orca の SSH 設定（Linux）

Linux の Orca は `pkgs/orca/default.nix` の起動環境で
`ORCA_SSH_FORCE_SYSTEM_TRANSPORT=1` と `ORCA_SYSTEM_SSH_PATH`
（Nix の OpenSSH の実行パス）を設定する。
アプリケーションメニューと `orca-ide` コマンドのどちらから起動しても適用される。
設定変更後はパッケージを再ビルド・適用し、Orca を通常終了してから開き直す。
この設定は SSH の実装を切り替えるもので、接続元とサーバーの Orca のバージョン制約は残る。

## Orca Bots の利用と更新（Linux）

`orca-bots-lab` は Bots 対応版の Orca を既存の設定・会話履歴で起動するランチャー。
通常の `orca-ide` と同じ `${XDG_CONFIG_HOME:-$HOME/.config}/orca` を使う。
同じユーザーのファイルやエージェント認証を使うため、権限を隔離するサンドボックスではない。
本体は `pkgs/orca/default.nix`、ランチャーは `pkgs/orca/lab.nix` で管理する。

```sh
# 未導入の場合
nix profile add .#orca-ide .#orca-bots-lab
orca-ide
```

アプリケーションメニューの **Orca** と **Orca Bots Lab**、または `orca-bots-lab` からも起動できる。
ユーザープロファイルの `orca-ide` がシステム側の旧版に優先する。
切り替え後は稼働中の Orca を通常終了してから開き直す。OSの再起動は不要。
CLI も同じ既存プロファイルを対象にする。

```sh
orca-bots-lab status --json
orca-bots-lab bot list --json
```

初回は先にチャットの既定権限を **Ask for approval** に変更してから Codex の Bot を1体作る。
作成後も Bot 自身の権限を **Ask for approval**、依頼者を自分だけに設定して確認する。
Slack・GitHub・Google・MCP等の接続、定期実行、Look around、Memory upkeep は有効にせず、
機密を含まない内容の要約から手動で試す。認証は既存の Codex のものを利用する。

パッケージのバージョンとハッシュはローカル定義に固定しているため、
`nix flake update` だけでは Orca 本体の版は変わらない。
定義を更新してから `nix profile upgrade orca-ide orca-bots-lab` でユーザー用パッケージを更新する。
ユーザー用パッケージを外す場合はアプリを閉じ、`nix profile remove orca-ide orca-bots-lab` を実行する。
設定・会話・Botのファイルは残る。新版で移行されたデータを旧版でそのまま開かず、
旧版へ戻す場合は切り替え前のバックアップを使う。

2026-11-23 に既存の Orca 設定と Codex/Claude の保存済み会話・設定を
`~/.local/state/orca-backups/<UTC日時>/` へ保存し、ハッシュとデータベースの整合性を検査した。
Codex の再取得可能な packages/cache/.tmp/tmp と実行時のロック・IPCはバックアップから除外した。
以前の試用プロファイル `~/.config/orca-bots-lab` は残しており、既存プロファイルへは統合していない。

確認日: 2026-11-23。1.4.271 のビルド・別プロファイルでの起動は確認済み。
通常の起動先と `orca-bots-lab` を既存プロファイルへ揃えた。
既存プロファイルでの新版起動・セッション復元は、ユーザーによるアプリ再起動後に確認する。
Bot の作成・応答・承認待ちの実験は未実施。
出典: [Bots quickstart](https://api.onorca.dev/docs/bots)、
[Bot security](https://api.onorca.dev/docs/bots/security)、
[公式リリース](https://github.com/stablyai/orca/releases/tag/v1.4.271)。

## Mozc と SKK の切り替え

Hyprland では **Super+Space** で Mozc と SKK を切り替える。
英数入力中に押すと Mozc を選択する。日本語入力のオン・オフは従来の
Ctrl+Space や、MacBook のかな・英数キーを使う。
Vicinae ランチャーは **Alt+Space** で起動する。

`home-manager/desktop/hyprland/toggle-japanese-input.nix` のコマンドを Hyprland のキーに登録する。
Mozc / SKK の両方が利用可能で、現在の入力メソッドグループに登録済みの場合だけ切り替える。
どちらかが不足していればエラー終了し、選択中の入力メソッドやグループの設定を変えない。
このコマンドはインストール・自動登録を行わない。
インストールは既存の `nixos/system/desktop.nix` の定義を使う。
グループへの登録は別途必要で、インストール済みというだけでは切り替え対象にならない。

NixOS / Home Manager の設定を適用して Hyprland を再読み込みした後、
文字入力欄で Super+Space を押して切り替えを確認する。
切り替わらない場合は `fcitx5-remote -n` で選択中の入力メソッド名を確認できる。

検証は `tests/test_japanese_input.py` で専用の D-Bus / Fcitx5 と一時 HOME を作成して行う。
Python の `dbus-next` と、次の実行ファイルを環境変数で指定する。

- `FCITX5_TEST_BIN`: Mozc・SKK を含む `config.i18n.inputMethod.package` の `bin/fcitx5`
- `FCITX5_WITHOUT_SKK_TEST_BIN`: addons から `fcitx5-skk` を外した同パッケージの `bin/fcitx5`
- `FCITX5_WITHOUT_MOZC_TEST_BIN`: addons から `fcitx5-mozc` を外した同パッケージの `bin/fcitx5`
- `TOGGLE_JAPANESE_INPUT_BIN`: `toggle-japanese-input.nix` をビルドした `bin/toggle-japanese-input`
- `DBUS_DAEMON_TEST_BIN`: Nixpkgs の `dbus` の `bin/dbus-daemon`

`python3 tests/test_japanese_input.py -v` で登録済みエンジンの切り替え、英数入力からの選択、
既存グループ・配列の保持、各エンジンの未登録・未インストール時に切り替えも設定変更もしないことを確認する。

SKKは変換確定のEnterをアプリへ渡さないよう、`EggLikeNewLine=True` をNixで設定する。
通常のEnterはアプリへ渡る。確定前後の挙動も上記統合テストで検証する。
文字の混入・クリックで復帰する症状の調査結果と再発時の状態採取は
[日本語入力の調査](docs/japanese-input.md)を参照する。

## OBSによるゲーム録画

物理Linuxデスクトップ向けの構成と初回GUI設定、キーバインド、実機確認は
[OBS録画手順](docs/obs-recording.md)を参照してください。
OBSの書き込み可能な設定はchezmoi、WebSocket認証は端末ローカルで管理します。

## local-options の検証

`local-options` は `username`（空でない文字列）と `isDesktop`（bool）を含む属性セット。
環境変数からユーザー名・秘密情報を読み込まない。chezmoiが生成したファイルを従来どおり
`--override-input local-options "path:$HOME/.config/nix/local-input/default.nix"` で渡す。
未指定・不正な値は、入力方法を示すエラーにする。

個人設定なしの検証には `--override-input local-options path:./tests/fixtures/local-options.nix`
を使う。このfixtureは評価・ビルド専用で、実ユーザーへswitchしない。
入力検査だけなら `nix-instantiate --eval --strict tests/check-local-options.nix` で実行できる。

## flake output とsystemの指定

ホスト構成は `nixosConfigurations.<host>`、`homeConfigurations.<name>`、
`darwinConfigurations.<name>` に置く。`packages.<system>` はビルド可能なパッケージ専用。
従来の `packages.<system>.*Configurations` を直接参照する独自スクリプトは更新する。

`myHomeConfig` と `mac-config` の構成名は維持する。local-optionsに、そのPCの
`system = "x86_64-linux";` 等を追加する（Linux/Darwin × x86_64/aarch64）。
古い入力は一時的に `--impure` で実行ホストのsystemを利用できる。
明示名 `myHomeConfig-x86_64-linux`、`myHomeConfig-aarch64-darwin`、
`mac-config-aarch64-darwin`、`mac-config-x86_64-darwin` も利用できる。
NixOSの各ホストのsystemは構成側で固定し、実行PCのsystemから独立させる。

## Home Managerの用途別profile

local-optionsの `homeProfiles` を省略すると、従来の `isDesktop` / OS / WSLによる
導入内容を維持する。明示する場合は、例えば `homeProfiles = [ "gui-apps" ];` で
ゲーム・Hyprland常駐設定なしのGUI環境にできる。共通CLIのbaseは常に含まれる。

| profile | 内容 |
| --- | --- |
| base | CLI・シェル・Neovim・Takt・Zedリモート接続 |
| gui-apps | GUIアプリ・Bruno・Zed。LinuxではWezTermと汎用マルチメディアツールも含む |
| hyprland-tools | Hyprland関連パッケージ。従来のWSL構成の互換用にも利用 |
| hyprland | 上記ツールとセッション設定・Waybar・壁紙・ロック |
| gaming | Heroic・Minecraft |
| recording | OBSとHyprlandキー連携。Hyprlandセッションと併用する |
| darwin | Lima・skhd・Docker認証ヘルパー |

`isDesktop` は引き続きNixOS側のGUI機能を選ぶ。homeProfilesはHome Manager側だけを選択する。
WSLではhyprland / recordingを選べない。WSLgのGUIアプリはgui-appsで選択する。

## 変更・依存更新時の検証

共通の入口は `python3 scripts/verify.py`。実行ディレクトリによらずこのリポジトリを対象にし、
匿名のlocal-optionsで純粋評価する。switchは実行しない。

```sh
python3 scripts/verify.py eval
python3 scripts/verify.py eval --desktop
python3 scripts/verify.py checks
python3 scripts/verify.py packages --desktop
python3 scripts/verify.py packages --package chatgpt
python3 scripts/verify.py systems --host nixos-wsl
python3 scripts/verify.py systems --desktop --host nixos
python3 scripts/verify.py all --desktop --host nixos --minecraft
# macOSの実行環境から
python3 scripts/verify.py systems --host mac-config
python3 scripts/verify.py systems --host home
```

毎回行う検査はlocal-options・profile選択・profile独立性・NixOS経由のoverlay・
WSLのCLI/GUI両構成・Minecraft生成メタデータ・OBS制御テスト。
CIはこれらをLinuxで実行し、実機switchやローカルMOD資産を必要とするテストは行わない。
Minecraftの永続化テストは資産登録後に `--minecraft` で追加できる。
日本語入力の専用D-Bus統合テストは前節の実行環境を準備して実行する。

依存更新では評価→影響パッケージのビルド→対象システムのビルドの順に進める。
`nix flake update nixpkgs` と `nix flake update takt` 等を別の差分にし、失敗した段階と
input・パッケージ・対象ホストをPRに記録する。LinuxのCI成功をDarwin実機の検証とは扱わない。
Darwinでは `--system` またはその実行環境のcurrentSystemを使い、macOS固有ビルドを確認する。
キャッシュ未提供のパッケージ・ローカル資産の有無・ビルド所要時間に応じ、更新対象の範囲を選ぶ。

### Intel macOSの既存制約

現在使用しているNixpkgsはx86_64-darwinをサポートしないため、
Intel macOS向けのHome Manager・nix-darwin出力は評価できない。
構成名は残すが、利用には26.05系のNixpkgsと対応するモジュール群の別途固定が必要。
Apple Silicon向けは評価対象とする。
