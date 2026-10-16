ARG BASE_IMAGE=ubuntu:24.04
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

# Common tools available to every agent.
RUN apt-get update && apt-get install -y \
    build-essential \
    ca-certificates \
    curl \
    git \
    python3 \
    xz-utils \
    python3-pip \
    python3-venv \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# Use the same modern Node.js release on all base distributions.
ARG NODE_VERSION=22.23.2
RUN arch="$(dpkg --print-architecture)" \
    && case "$arch" in \
         amd64) node_arch=x64 ;; \
         arm64) node_arch=arm64 ;; \
         *) echo "Unsupported architecture: $arch" >&2; exit 1 ;; \
       esac \
    && file="node-v${NODE_VERSION}-linux-${node_arch}.tar.xz" \
    && curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/${file}" \
    && curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/SHASUMS256.txt" \
    && grep " ${file}$" SHASUMS256.txt | sha256sum -c - \
    && tar -xJf "$file" -C /usr/local --strip-components=1 \
    && rm "$file" SHASUMS256.txt \
    && node --version \
    && npm --version

# Common Codex / Claude runtime.
RUN npm install -g \
    @openai/codex@latest \
    @openai/codex-responses-api-proxy@latest \
    @anthropic-ai/claude-code@latest

# Nothing above this point depends on the selected agent.
ARG AGENT

# Agent-specific image setup.
COPY agents/${AGENT}/image-setup.sh /tmp/agent-image-setup.sh

RUN chmod +x /tmp/agent-image-setup.sh \
    && /tmp/agent-image-setup.sh \
    && rm /tmp/agent-image-setup.sh

WORKDIR /workspace

CMD ["bash"]
