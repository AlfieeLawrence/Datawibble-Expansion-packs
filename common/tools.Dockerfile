# Helper image for hosts without zstd (Windows Git Bash). Not a pack.
FROM debian:trixie-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends zstd \
 && rm -rf /var/lib/apt/lists/*
