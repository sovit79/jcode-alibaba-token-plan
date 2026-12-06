[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · **Español**

# jcode × Alibaba Cloud token-plan — guía de conexión

Conecta el agente de código [jcode](https://github.com/1jehuang/jcode) a **Alibaba Cloud
Model Studio token-plan** (endpoint compatible con OpenAI) usando tu clave `sk-sp-…`
existente. Dos comandos:

```powershell
jcode provider add token-plan --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
jcode --provider-profile token-plan run 'hello'
```

La clave viaja solo por stdin (sin historial ni argv), queda en
`%APPDATA%\jcode\provider-token-plan.env`; el perfil vive en `~/.jcode/config.toml`.

![ida y vuelta real](docs/images/terminal-run.png)

## Instalación en 30 segundos

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

macOS/Linux: `curl -fsSL …/install.sh | bash`. ¿Dejárselo a una IA? Pásale
[`AI-INSTALL.md`](AI-INSTALL.md) — lo único que te preguntará es la clave.

## Las cinco trampas (probadas en una máquina Windows 11 real)

1. **OAuth importado secuestra el TUI**: el primer arranque importa credenciales de
   `~/.claude`/`.codex`/`.gemini`/Cursor y puede enrutar a un `oauth:claude` muerto —
   "No tokens/providers left" aunque el perfil API funcione. Lanza el TUI con
   `--provider-profile token-plan` o elígelo una vez en `/model` (persiste).
2. **No uses `jcode auth-test` como juez**: el probe `/models` de v1.4.0 omite el header
   bearer y devuelve 401 espurio. Jueza con un `run` real.
3. **Conhost heredado corrompe la entrada** (`hi[104;1:3u` — eventos CSI-u de liberación de
   tecla filtrados; emojis rotos). Usa Windows Terminal o Alacritty. No es config.
4. **PATH solo aplica a ventanas nuevas**: `'jcode' no se reconoce` → reabre la terminal o
   `$env:Path += ";$env:LOCALAPPDATA\jcode\bin"`.
5. **Caché de validación contaminada**: borra `~/.jcode/auth-validation.json` +
   `auth-refresh-state.json`, `jcode server stop --force`, y resiembra con un `run`.
   Nunca exportes `OPENAI_COMPAT_API_KEY` junto a jcode.

## Modelos (`/models` en vivo, 2026-12-06: 12 de 23 aptos para chat)

`qwen3.8-max`, `qwen3.8-flash`, `qwen3.7-max`, `deepseek-v4-pro`, `glm-5.4`, `auto`…
Los endpoints audio/imagen/vídeo no sirven como modelos de jcode. Cambia con `-m <id>`
o `/model`.

## Verificación

`pwsh scripts/verify.ps1 -ApiKey …` — tabla de evidencia: `/models` 200, ida y vuelta
flash/max con centinelas exactos, `provider current` resuelve `token-plan`. MIT. Este
repo no guarda claves; cumplir los términos de tu suscripción corre a tu cargo.
