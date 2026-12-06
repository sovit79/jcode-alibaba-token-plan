#!/usr/bin/env bash
# jcode + Alibaba Cloud Model Studio token-plan — macOS/Linux installer
set -euo pipefail
MODEL="${1:-qwen3.8-flash}"
BASE_URL="${JCODE_TOKENPLAN_BASE_URL:-https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1}"
PROFILE=token-plan

# 1) locate or install jcode
if ! command -v jcode >/dev/null 2>&1; then
  if [ -x "$HOME/.local/bin/jcode" ]; then
    export PATH="$HOME/.local/bin:$PATH"
  else
    echo "[1/4] installing jcode from jcode.sh (SHA256-verified)…"
    curl -fsSL https://jcode.sh/install | bash
    export PATH="$HOME/.local/bin:$PATH"
  fi
fi
command -v jcode >/dev/null || { echo "jcode not found after install"; exit 1; }
echo "[1/4] jcode: $(command -v jcode)"

# 2) key prompt, no echo, never in argv
read -rs -p "[2/4] Paste your token-plan API key (sk-sp-…): " KEY; echo
case "$KEY" in
  sk-*) : ;;
  *) echo "key does not look like a token-plan key"; exit 1 ;;
esac

# 3) profile (key via stdin only)
OVERWRITE=()
if grep -q "\[providers\.$PROFILE\]" "$HOME/.jcode/config.toml" 2>/dev/null; then
  read -r -p "[3/4] profile '$PROFILE' exists — overwrite? [y/N] " A
  [ "$A" = "y" ] || { echo "aborted"; exit 1; }
  OVERWRITE=(--overwrite)
fi
printf '%s' "$KEY" | jcode provider add "$PROFILE" \
  --base-url "$BASE_URL" --model "$MODEL" --api-key-stdin --set-default "${OVERWRITE[@]}"
unset KEY

# 4) verify by real round-trip
echo "[4/4] smoke: one real inference round-trip…"
if jcode --provider-profile "$PROFILE" run 'Reply exactly SETUP_OK' 2>&1 | grep -q SETUP_OK; then
  echo "SUCCESS — jcode is wired to the token-plan endpoint."
  echo "Run: jcode --provider-profile $PROFILE   (switch models with /model)"
else
  echo "round-trip FAILED — do not trust jcode auth-test (README §2); check key/region."
  exit 1
fi
