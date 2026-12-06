[한국어](README.md) · **English** · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

# jcode + Alibaba Cloud token-plan — wiring guide

Connect the [jcode](https://github.com/1jehuang/jcode) coding agent to **Alibaba Cloud Model
Studio token-plan** — the OpenAI-compatible endpoint you already pay for. Two commands:

```powershell
jcode provider add token-plan --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
jcode --provider-profile token-plan run 'hello'
```

The key travels over stdin only (no shell history, no argv), lands in
`%APPDATA%\jcode\provider-token-plan.env`, and the profile lives in `~/.jcode/config.toml`.

![real round-trip](docs/images/terminal-run.png)

## 30-second install

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

macOS/Linux: `curl -fsSL …/install.sh | bash`. Hand it to an AI: give it
[`AI-INSTALL.md`](AI-INSTALL.md) — the only thing it needs to ask you for is the key.

## Architecture

![request path](docs/images/model-flow.png)

| What | Where |
|---|---|
| Profile | `~/.jcode/config.toml` → `[providers.token-plan]` (openai-compatible, bearer) |
| Defaults | `[provider] default_provider = "token-plan"`, `default_model = "qwen3.8-flash"` |
| Key | `%APPDATA%\jcode\provider-token-plan.env` (`JCODE_PROVIDER_TOKEN_PLAN_API_KEY`) |
| Traffic | `POST …/compatible-mode/v1/chat/completions` |

## Models (from a live `/models` response, 2026-12-06)

Text-capable: `qwen3.8-max`, `qwen3.8-flash`, `qwen3.7-max`, `qwen3.7-plus`, `qwen3.6-flash`,
`deepseek-v4-pro`, `deepseek-v4.1-flash`, `glm-5.2/5.3/5.4`, `auto`.
Not usable as chat models: the audio/image/video endpoints (`qwen-audio-*`, `qwen-image-*`,
`wan*`), despite appearing in the list. Select with `-m <id>` or `/model` in the TUI.

## The five traps (all hit, all fixed, on a real Windows 11 box)

1. **TUI hijack by imported OAuth.** First TUI run auto-imports `~/.claude` / `~/.codex` /
   `~/.gemini` / Cursor credentials and may route to a dead `oauth:claude` — "No
   tokens/providers left" even while the API profile works. Launch the TUI with
   `--provider-profile token-plan`, or pick it once via `/model` (sticks).
2. **`jcode auth-test` is not the judge.** v1.4.0's `/models` probe omits the bearer header →
   spurious 401. Judge by a real `run` round-trip.
3. **Legacy conhost corrupts input** (`hi[104;1:3u` — CSI-u key-release events leak into the
   line; emoji mojibake). Use Windows Terminal or Alacritty. Not a config issue.
4. **PATH lands in new windows only.** `'jcode' is not recognized` → open a fresh terminal or
   `$env:Path += ";$env:LOCALAPPDATA\jcode\bin"`.
5. **Polluted validation cache.** If the router distrusts a working profile, delete
   `~/.jcode/auth-validation.json` + `auth-refresh-state.json`, `jcode server stop --force`,
   re-seed with one `run`. Never export `OPENAI_COMPAT_API_KEY` around jcode.

## Verification

```powershell
pwsh scripts/verify.ps1 -ApiKey sk-sp-…
```

| Evidence | Pass | Observed |
|---|---|---|
| `GET /models` | 200 + models listed | ✅ 23 models |
| flash round-trip | reply + `[Tokens]` | ✅ Korean reply, cache_read 11264 |
| `-m qwen3.8-max` | exact sentinel | ✅ `MAX_MODEL_ALIVE` |
| `provider current` | `resolved_provider  token-plan` | ✅ |

MIT license. Comply with your token-plan subscription's terms; this repo stores no keys.
