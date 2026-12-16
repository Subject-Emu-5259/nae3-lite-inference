#!/bin/sh
# Nae 3 Lite / Mini — OpenShip CPU service entrypoint.
# Weights are private: downloaded at boot from a private Hugging Face
# repo with HF_TOKEN (env, set in OpenShip dashboard — never in git),
# SHA-256 verified before serving. Fail closed on any mismatch.
set -eu
MODEL_FILE="${MODEL_FILE:-Nae-3-Lite-IQ4_XS.gguf}"
MODEL_SHA256="${MODEL_SHA256:-b5301f82081a06c7d38749290d0a500212876f9385cd3aa341562862dd2df866}"
HF_REPO="${HF_REPO:-}"
mkdir -p /models
if [ ! -f "/models/$MODEL_FILE" ]; then
  if [ -z "$HF_REPO" ] || [ -z "${HF_TOKEN:-}" ]; then
    echo "HF_REPO and HF_TOKEN env required (private weights source)" >&2
    exit 1
  fi
  python3 - <<'PY'
import os, urllib.request
repo = os.environ["HF_REPO"]; f = os.environ["MODEL_FILE"]
url = f"https://huggingface.co/{repo}/resolve/main/{f}"
req = urllib.request.Request(url, headers={"Authorization": "Bearer " + os.environ["HF_TOKEN"]})
with urllib.request.urlopen(req, timeout=600) as r, open(f"/models/{f}.part", "wb") as out:
    while True:
        chunk = r.read(1 << 20)
        if not chunk: break
        out.write(chunk)
os.rename(f"/models/{f}.part", f"/models/{f}")
PY
fi
echo "$MODEL_SHA256  /models/$MODEL_FILE" | sha256sum -c -
# Tuned CPU profile (measured VM, 2 threads = OpenShip Starter):
# Lite IQ4_XS tg ~3.0 tok/s, pp ~4.4 tok/s. KV q8_0 halves cache RAM,
# ctx 4096, parallel 1 (one turn at a time, queue in gateway).
BIN="$(command -v llama-server || echo /app/llama-server)"
exec "$BIN" -m "/models/$MODEL_FILE" \
  --host 0.0.0.0 --port "${PORT:-8080}" \
  --ctx-size 4096 -t 2 --parallel 1 \
  --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn auto \
  --repeat-penalty 1.15 --repeat-last-n 64 \
  ${NAE3_LITE_TOKEN:+--api-key "$NAE3_LITE_TOKEN"}
