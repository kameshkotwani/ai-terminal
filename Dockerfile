FROM ubuntu:latest

RUN apt-get update && apt-get install -y \
    curl \
    git \
    python3 \
    python3-pip \
    sudo \
    ca-certificates \
    unzip \
    wget \
    build-essential \
    jq \
    vim \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Virtual desktop you can watch from your browser: Xvfb + openbox + x11vnc + noVNC
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    xvfb \
    openbox \
    x11vnc \
    novnc \
    websockify \
    x11-utils \
    procps \
    openssl \
    fonts-liberation \
    fonts-noto-color-emoji \
    fonts-noto-cjk \
    && rm -rf /var/lib/apt/lists/*

# Google Chrome (this package is amd64 only)
RUN curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
    && apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends /tmp/chrome.deb \
    && rm -rf /tmp/chrome.deb /var/lib/apt/lists/*

# Desktop scripts (sed strips Windows line endings, which would break them)
COPY start-desktop.sh /usr/local/bin/start-desktop
COPY entrypoint.sh /usr/local/bin/entrypoint
RUN sed -i 's/\r$//' /usr/local/bin/start-desktop /usr/local/bin/entrypoint \
    && chmod 755 /usr/local/bin/start-desktop /usr/local/bin/entrypoint

# Give ubuntu user sudo access
RUN echo "ubuntu ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

USER ubuntu
WORKDIR /home/ubuntu



# Install NVM and Node.js v24
RUN curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | bash

# Source NVM and install Node.js v24
RUN bash -c '. "$HOME/.nvm/nvm.sh" && nvm install 24 && ln -s "$HOME/.nvm/versions/node/$(nvm version 24)" "$HOME/.nvm/versions/node/current" && node -v && npm -v'

# Set PATH early so installation scripts can detect it
ENV PATH="/home/ubuntu/.local/bin:/home/ubuntu/.bun/bin:/home/ubuntu/.nvm/versions/node/current/bin:$PATH"

# Install Claude CLI and Bun
RUN curl -fsSL https://claude.ai/install.sh | bash
RUN curl -fsSL https://bun.sh/install | bash

# Browser MCP servers (keep versions in sync with workspace/.mcp.json)
RUN npm install -g @playwright/mcp@0.0.88 chrome-devtools-mcp@1.17.0

# Created here so the volume mounted on it is owned by ubuntu
RUN mkdir -p /home/ubuntu/.chrome-profile

# # copilot CLI
# RUN curl -fsSL https://gh.io/copilot-install | bash

# # Install Codex and Gemini CLI globally
# RUN npm install -g @openai/codex @google/gemini-cli 

ENV DISPLAY=:99
EXPOSE 6080

WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint"]
CMD ["/bin/bash"]
