FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

# Common tools available to every agent.
RUN apt-get update && apt-get install -y \
    build-essential \
    ca-certificates \
    curl \
    git \
    nodejs \
    npm \
    python3 \
    python3-pip \
    python3-venv \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# Common Codex runtime.
RUN npm install -g \
    @openai/codex \
    @openai/codex-responses-api-proxy

# Nothing above this point depends on the selected agent.
ARG AGENT

# Agent-specific image setup.
COPY agents/${AGENT}/image-setup.sh /tmp/agent-image-setup.sh

RUN chmod +x /tmp/agent-image-setup.sh \
    && /tmp/agent-image-setup.sh \
    && rm /tmp/agent-image-setup.sh

WORKDIR /workspace

CMD ["bash"]
