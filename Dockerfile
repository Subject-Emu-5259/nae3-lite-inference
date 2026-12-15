# Nae 3 Lite — OpenShip CPU service (llama.cpp server).
# Weights are NOT baked in and NOT public: entrypoint downloads from a
# private Hugging Face repo (HF_REPO + HF_TOKEN env in OpenShip),
# SHA-256 verified, fail-closed.
# Mini variant: MODEL_FILE=Nae-3-Mini-Q2_K.gguf
#   MODEL_SHA256=f3bdbe38c5dcb341c3fcf7ffe38e6dc2346c1761a6050d98556ef131cf858100
FROM ghcr.io/ggml-org/llama.cpp:server
RUN apt-get update && apt-get install -y --no-install-recommends python3 ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENV MODEL_FILE=Nae-3-Lite-IQ4_XS.gguf PORT=8080
EXPOSE 8080
ENTRYPOINT ["/entrypoint.sh"]
