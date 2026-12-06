[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · **日本語** · [Español](README.es.md)

# jcode × Alibaba Cloud token-plan 接続ガイド

[jcode](https://github.com/1jehuang/jcode) コーディングエージェントを **Alibaba Cloud
Model Studio token-plan**（OpenAI 互換エンドポイント）に接続する。既存の `sk-sp-…`
キーのまま、新規登録なし。コマンド2つ：

```powershell
jcode provider add token-plan --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
jcode --provider-profile token-plan run 'hello'
```

キーは stdin でのみ渡す（コマンド履歴・argv に残らない）。保存先:
`%APPDATA%\jcode\provider-token-plan.env`、設定: `~/.jcode/config.toml`。

![実往復](docs/images/terminal-run.png)

## 30秒インストール

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

macOS/Linux は `install.sh`。AI に任せる場合は [`AI-INSTALL.md`](AI-INSTALL.md) を渡す —
AI がユーザーに聞くのはキーだけ。

## 5つの落とし穴（実機で全て踏んだ）

1. **TUI 初回起動の OAuth 乗っ取り**：`~/.claude`/`.codex`/`.gemini` の認証情報を自動
   インポートし、失効した `oauth:claude` を優先して "No tokens/providers left" になる。
   TUI も `--provider-profile token-plan` で起動、または `/model` で一度選択すれば固定される。
2. **`jcode auth-test` を判定に使わない**：v1.4.0 の `/models` プロブは bearer ヘッダーを
   送らず 401 を返すバグ。判定は `run` の実往復で。
3. **旧コンソールは CSI-u を処理できない**：入力が `hi[104;1:3u` と化け、絵文字も文字化け。
   Windows Terminal か Alacritty を使う。設定問題ではない。
4. **PATH は新規ウィンドウのみ**：`'jcode' は認識されません` → ウィンドウを開き直すか
   `$env:Path += ";$env:LOCALAPPDATA\jcode\bin"`。
5. **検証キャッシュの汚染**： router が有効なプロフィールを不信したら
   `~/.jcode/auth-validation.json` + `auth-refresh-state.json` を削除し
   `jcode server stop --force` → `run` 1発で再シード。`OPENAI_COMPAT_API_KEY` の
   export は厳禁（キー解決を上書きしてキャッシュを汚す）。

## モデル（2026-12-06 実測 `/models`：23件中12件がチャット可）

`qwen3.8-max` / `qwen3.8-flash` / `qwen3.7-max` / `deepseek-v4-pro` / `glm-5.4` / `auto` など。
audio/image/video エンドポイントは jcode モデルとして使用不可。`-m` または `/model` で切替。

## 検証

`pwsh scripts/verify.ps1 -ApiKey …` — 証拠テーブル：models 200、flash/max 往復センチネル、
`provider current` が token-plan を解決。このリポジトリにキーは無い。MIT。
利用規約の遵守は利用者責任。
