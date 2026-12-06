# AI-INSTALL.md — 설치 계약서 (AI agent contract)

You are an AI agent installing **jcode + Alibaba token-plan** on the user's PC.
Follow this contract exactly. Ask the user **only** for the API key.

## Rules (non-negotiable)

1. **Never put the key in argv, logs, files in the repo, or your reply.** It may only
   travel via stdin into `jcode provider add … --api-key-stdin`, or be typed by the user
   into the installer prompt.
2. **Never export `OPENAI_COMPAT_API_KEY`** (or any provider-key env var) in a shell that
   will run jcode afterwards. It overrides profile key resolution and poisons
   `~/.jcode/auth-validation.json` with a cached failure.
3. **Judge success by a real inference round-trip**, not by `jcode auth-test`.
   v1.4.0's `provider_smoke` hits `/models` without the bearer header and reports a
   spurious 401 even when everything works.
4. Do not delete or modify the user's existing jcode profiles other than `token-plan`.
   `provider add` on an existing profile requires `--overwrite` — confirm with the user first.

## Procedure

### Windows (PowerShell 5.1+)

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

Or step-by-step:

```powershell
# 1. install jcode if missing (official, SHA256-verified)
if (-not (Get-Command jcode -EA 0)) {
  irm https://jcode.sh/install.ps1 | iex
  $env:Path = [Environment]::GetEnvironmentVariable('Path','User') + ';' +
              [Environment]::GetEnvironmentVariable('Path','Machine')
}
# 2. register the profile — pipe the key via stdin, never as an argument
#    (prompt the user to paste it with hidden input, then:)
$key | jcode provider add token-plan `
  --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
# 3. verify
jcode --provider-profile token-plan run 'Reply exactly SETUP_OK'
```

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.sh | bash
# or the same 3 steps manually: official installer → printf '%s' "$KEY" | jcode provider add … → run
```

## Known traps (also in README §함정)

| Trap | Symptom | Fix |
|---|---|---|
| TUI first-run imports dead `~/.claude` OAuth | `hi` → "No tokens/providers left" even though `run` works | Launch TUI with `--provider-profile token-plan`, or pick it via `/model` |
| Legacy conhost can't handle CSI-u keyboard protocol | typed text leaks `hi[104;1:3u`, emoji mojibake | Run in Windows Terminal (`wt`) or Alacritty |
| Installer PATH applies to new windows only | `'jcode' 용어가 … 인식되지 않습니다` | `$env:Path += ";$env:LOCALAPPDATA\jcode\bin"` or new window |
| Polluted validation cache | router refuses the working profile | delete `~/.jcode/auth-validation.json` + `auth-refresh-state.json`, then `jcode server stop --force`, then re-run step 3 |

## Report back to the user

Print the evidence table only (no secrets):

- `GET /models` → HTTP code, model count
- `jcode … run` → exact reply + `[Tokens]` line
- `jcode provider current` → resolved provider
- Where the key file lives (`%APPDATA%\jcode\provider-token-plan.env` / `~/.config` equivalent)

`scripts/verify.ps1 -ApiKey …` produces this table automatically.
