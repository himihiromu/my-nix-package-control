{ pkgs }:
# 個人利用のCLIエージェントツール。
# 社用PC（local-options.pcType = "office_pc"）ではbase profileがこれらをインストールしない。
# 新しいCLIエージェントを追加する場合はここに1行追加する（例: pkgs.openclaw）。
[
  pkgs.codex
  pkgs.crush
  pkgs.opencode
  pkgs.antigravity-cli
]
