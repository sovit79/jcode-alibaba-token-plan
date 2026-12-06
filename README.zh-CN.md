[한국어](README.md) · [English](README.en.md) · **中文** · [日本語](README.ja.md) · [Español](README.es.md)

# jcode 接入阿里云百炼 token-plan

把 [jcode](https://github.com/1jehuang/jcode) 编码代理接到 **Alibaba Cloud Model Studio
token-plan**（OpenAI 兼容端点）。你已有的 `sk-sp-…` 密钥即可，无需注册：

```powershell
jcode provider add token-plan --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
jcode --provider-profile token-plan run 'hello'
```

密钥只走 stdin（不进命令行、不进历史记录），存到
`%APPDATA%\jcode\provider-token-plan.env`；配置在 `~/.jcode/config.toml`。

![真实往返](docs/images/terminal-run.png)

## 30 秒安装

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

macOS/Linux 用 `install.sh`。让 AI 代装：把 [`AI-INSTALL.md`](AI-INSTALL.md) 交给它，
它只会向你要密钥。

## 五个坑（本机全部踩过）

1. **TUI 首跑劫持**：自动导入 `~/.claude`/`.codex`/`.gemini` OAuth，可能路由到已失效的
   claude 账号，报 "No tokens/providers left"。TUI 也带 `--provider-profile token-plan`
   启动，或在 `/model` 里选一次（会记住）。
2. **别信 `jcode auth-test`**：v1.4.0 的 `/models` 探测漏发 bearer 头，误报 401。
   以 `run` 真实往返为准。
3. **旧版控制台输入乱码**（`hi[104;1:3u` = CSI-u 按键释放事件泄漏）：用 Windows Terminal
   或 Alacritty，不是配置问题。
4. **PATH 只对新窗口生效**：报 "无法识别" 就重开终端或
   `$env:Path += ";$env:LOCALAPPDATA\jcode\bin"`。
5. **校验缓存污染**：删 `~/.jcode/auth-validation.json` + `auth-refresh-state.json`，
   `jcode server stop --force`，再 `run` 一次重新播种。切勿 export `OPENAI_COMPAT_API_KEY`。

## 可用模型（2026-12-06 实测 `/models`，23 项中 12 个可对话）

`qwen3.8-max` / `qwen3.8-flash` / `qwen3.7-max` / `deepseek-v4-pro` / `glm-5.4` / `auto` 等；
audio/image/video 端点不能作为 jcode 模型。`-m` 或 `/model` 切换。

## 验证

`pwsh scripts/verify.ps1 -ApiKey …` — 证据表：models 200、flash/max 往返哨兵词、
`provider current` 解析为 token-plan。本仓库不含任何密钥；订阅条款遵守责任在使用者。MIT。
