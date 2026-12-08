![jcode → Alibaba token-plan](docs/images/banner.png)

# jcode-alibaba-token-plan

[한국어](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Español](README.es.md)

![license](https://img.shields.io/badge/license-MIT-22d3ee) ![jcode](https://img.shields.io/badge/jcode-v1.4.0-0ea5e9) ![platform](https://img.shields.io/badge/verified_on-Windows%2011-f59e0b) ![model](https://img.shields.io/badge/model-qwen3.8__max%20%2F%20flash-22d3ee)

**jcode** 코딩 에이전트를 **Alibaba Cloud Model Studio token-plan** 엔드포인트에 붙인다.
이미 쓰고 있는 OpenAI-호환 키(`sk-sp-…`) 그대로, 회원가입 없이. 커맨드 두 개로 끝난다:

```powershell
jcode provider add token-plan --base-url https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1 `
  --model qwen3.8-flash --api-key-stdin --set-default
jcode --provider-profile token-plan run 'hello'
```

첫 명령에 키를 표준입력으로 흘려보내면(화면·히스토리 노출 없음) jcode가
`~/.jcode/config.toml` 프로필과 키 파일을 만든다. 두 번째가 실전 검증이다.

📝 배경 설명 글: **https://sovit79.github.io/jcode-alibaba-token-plan/** (5함정 실측 기록) ·
[markdown 원본은 README §함정 5개]

![실제 실행 — qwen3.8-max 왕복](docs/images/terminal-run.png)

이 저장소는 한 대의 Windows PC에서 실제로 검증한 절차와, 걸렸던 함정 다섯 개만 담는다.
토큰은 저장소에 없다(템플릿만 제공). 사용하는 구독·키의 약관을 지키는 것은 사용자 책임이다.

---

## 30초 설치

**Windows PowerShell**:

```powershell
irm https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.ps1 | iex
```

키를 물으면 붙여넣는다. 입력은 화면에 보이지 않고(`Read-Host -AsSecureString`),
설치가 끝나면 `SETUP_OK` 왕복까지 자동으로 검증한다.

**macOS / Linux**:

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-alibaba-token-plan/main/install.sh | bash
```

**AI에게 맡기기**: 아래 링크를 AI(Claude Code / Codex / Hermes / ChatGPT)에게 주면 끝난다.

```text
Install this repo on my PC: https://github.com/sovit79/jcode-alibaba-token-plan
Read AI-INSTALL.md and follow it exactly. Ask me only for the API key.
```

[`AI-INSTALL.md`](AI-INSTALL.md)는 AI가 그대로 따라 하는 설치 계약서다. 금지 사항(평문 키 로그 금지,
`OPENAI_COMPAT_API_KEY` export 금지 등)이 들어 있다.

---

## 동작 구조

![요청 경로](docs/images/model-flow.png)

| 항목 | 값 |
|---|---|
| 프로필 정의 | `~/.jcode/config.toml` → `[providers.token-plan]` |
| 기본 라우팅 | 같은 파일 `[provider]` → `default_provider = "token-plan"`, `default_model = "qwen3.8-flash"` |
| 키 저장 위치 | `%APPDATA%\jcode\provider-token-plan.env` (변수 `JCODE_PROVIDER_TOKEN_PLAN_API_KEY`) |
| 전송 방식 | `Authorization: Bearer <key>` (OpenAI-호환 `chat/completions`) |
| 지역 | base URL의 region을 바꾸면 다른 리전으로 (`token-plan.ap-southeast-1…` → `token-plan.cn-beijing…` 등) |

`jcode run`과 TUI는 같은 `config.toml`을 읽는다. 단 TUI에는 함정이 하나 있다 — 아래 5함정 §1.

---

## 모델 선택 — 실제 목록 (2026-12-06, `/models` 200 응답에서 추출)

이 토큰-플랜 키 하나로 아래 채팅 모델들을 전부 쓸 수 있다. **23개 중 텍스트 생성 12개**가 jcode에서 쓸 수 있다:

| jcode 사용 | 모델 ID | 비고 |
|---|---|---|
| ✅ | `qwen3.8-max` | 최상위. `-m qwen3.8-max` |
| ✅ | `qwen3.8-flash` | 기본값. 빠르고 cheap |
| ✅ | `qwen3.7-max`, `qwen3.7-plus`, `qwen3.6-flash` | 이전 세대 |
| ✅ | `deepseek-v4-pro`, `deepseek-v4-pro-0813`, `deepseek-v4.1-flash`, `deepseek-v4-flash-0731` | 딥시크 계열 |
| ✅ | `glm-5.2`, `glm-5.3`, `glm-5.4` | GLM 계열 |
| ✅ | `auto` | 서버 라우팅에 위임 |
| ❌ | `qwen-audio-3.0-*`, `qwen-image-3.0-pro`, `wan2.7-*`, `wan3.0-video`, `decision-model` | 채팅 완료 모델이 아님 (TTS/ASR/이미지/비디오) |

실행 시 지정:

```powershell
jcode --provider-profile token-plan -m qwen3.8-max run 'refactor this module'
```

TUI 안에서는 `/model` → `token-plan` → 모델 선택. 선택은 세션 이후로 유지된다.

---

## 함정 5개 (직접 걸린 것들)

### §1 — TUI가 죽은 oauth:claude를 기본으로 점유한다

jcode TUI 첫 실행은 머신의 `~/.claude`, `~/.codex`, `~/.gemini`, Cursor 자격증명을
**자동 가져오기**하고, 계정에 라우터를 우선 붙인다. Claude 구독 OAuth가 만료/거부된 PC에서는
`hi` 한 줄에 **"No tokens/providers left"** 가 뜬다 — API 프로필이 살아 있어도 TUI가 그쪽을 안 본다.

- 회피: TUI도 플래그와 함께 → `jcode --provider-profile token-plan`
- 이미 걸렸으면: TUI에서 `/model` → token-plan 선택(유지됨)
- 라우터가 주저하는 경우(검증 캐시 오염)는 §5

### §2 — `jcode auth-test`의 401은 프로필이 아니라 프로브 버그다

v1.4.0의 `provider_smoke`는 `/models`를 부르면서 헤더를 빼먹어(spurious *"Missing bearer
authentication in header"*) 401을 반환한다. 같은 키를 curl로 직접 붙이면 200이 나오고
`jcode run`은 정상 동작한다. **판정은 auth-test가 아니라 `run` 왕복으로 하라** (본문 §검증).

### §3 — 레거시 콘솔은 jcode의 키보드 프로토콜을 못 받는다

`powershell.exe` 기본 창(conhost)에서 입력이 `hi[104;1:3u[105;1:3u`처럼 깨져 보이고
헤더의 이모지도 ``로 출력된다. 104/105는 `h`/`i`의 코드포인트, `;1:3u`는 키 릴리즈 이벤트 —
CSI-u 확장 키보드 프로토콜을 conhost가 소모하지 못해 리터널로 새는 것이다. 설정 문제 아니고
**Windows Terminal(`wt`) 또는 Alacritty로 실행**하면 끝. (jcode 인스톨러가 Alacritty 설치를
option으로 제공하는 것도 같은 이유다.)

### §4 — PATH는 "새 창"에만 반영된다

jcode 인스톨러는 사용자 PATH에 `%LOCALAPPDATA%\jcode\bin`을 추가하지만, 이미 열려 있던
창은 옛 PATH를 물고 있다. `'jcode' 용어가 … 인식되지 않습니다`가 뜨면 재부팅 말고 **창만 새로** 열거나:

```powershell
$env:Path += ";$env:LOCALAPPDATA\jcode\bin"
```

### §5 — 검증 캐시가 한 번 오염되면 라우터가 영구 불신한다

`~/.jcode/auth-validation.json`은 프로바이더별 검증 결과를 캐시한다. 잘못된 키로 한 번
실패하면 `OPENAI_COMPAT_API_KEY` 같은 env 변수가 프로필 키 해석을 덮어써서 이 캐시가
`success:false`로 오염될 수 있다. 정리법(실제 성공한 절차):

```powershell
Remove-Item "$HOME\.jcode\auth-validation.json","$HOME\.jcode\auth-refresh-state.json" -EA 0
jcode server stop --force
jcode --provider-profile token-plan run 'Reply exactly ROUTE_OK'   # 라우터 재시딩
```

---

## 검증 — 성공 판정은 결과물로만

```powershell
pwsh scripts/verify.ps1 -ApiKey <sk-sp-…>
```

| 증거 | 통과 조건 | 실제 (2026-12-06) |
|---|---|---|
| `GET /models` | HTTP 200 + 23 모델 | ✅ 200, 23 IDs |
| `jcode … run` (flash) | 응답 텍스트 + `[Tokens]` 줄 | ✅ `연결 확인되었습니다.` / cache_read 11264 |
| `jcode … -m qwen3.8-max run` | `MAX_MODEL_ALIVE` | ✅ 반환 |
| `jcode provider current` | `resolved_provider  token-plan` | ✅ |
| 키 파일 | 평문이 히스토리·저장소에 없음 | ✅ stdin 파이프 + `%APPDATA%` env 파일 |

실패 판정 기준은 `auth-test`가 아니다 (§2).

---

## 요구사항

- Windows 11 + PowerShell 5.1+ (macOS/Linux는 `install.sh`)
- jcode v1.4.0 이상 (설치되어 없으면 `install.ps1`이 공식 스크립트로 설치 — SHA256 검증 포함)
- Alibaba Cloud Model Studio **token-plan** API 키 (`sk-sp-…`)
- 터미널: Windows Terminal 또는 Alacritty (§3)

## 관련 프로젝트

- [1jehuang/jcode](https://github.com/1jehuang/jcode) — 에이전트 하네스 (Rust, YC S26)
- [sovit79/lazzy-anthropic-alibaba](https://github.com/sovit79/lazzy-anthropic-alibaba) — 같은 token-plan 키를 Lazzy Claude 세션에 라우팅
- [sovit79/jcode-termux](https://github.com/sovit79/jcode-termux) — Android Termux용 jcode 네이티브 빌드

## 라이선스

MIT — 토큰-플랜 구독의 약관 준수는 사용자 책임.


---

## ☕ 후원 (Solana)

```
7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm
```

SOL·USDC·USDT 모두 이 주소 하나로 받는다 (SPL 네트워크). **SPL 외 네트워크로 보내면 회수 불가**이며, 이 주소와 다른 주소를 요구하는 사람은 전부 사기다. 유료 애는 스토어 구매가 가장 좋은 후원, 코인은 그 다음이다.
