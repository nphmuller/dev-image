# syntax=docker/dockerfile:1

# Let BuildKit revalidate the remote package independently of the image layers.
FROM scratch AS chrome-package
ADD --chmod=0644 https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb /google-chrome.deb

FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG NODE_MAJOR=24
ENV SHELL=/bin/bash
ENV PATH="/root/.opencode/bin:${PATH}"

RUN apt-get update \
    && apt-get install --yes --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        gh \
        git \
        gnupg \
        libgcc-s1 \
        libstdc++6 \
        ripgrep \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
        | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" \
        > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install --yes --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG ACTIONLINT_VERSION=1.7.12
ARG ACTIONLINT_SHA256=8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8
RUN curl -fsSL "https://github.com/rhysd/actionlint/releases/download/v${ACTIONLINT_VERSION}/actionlint_${ACTIONLINT_VERSION}_linux_amd64.tar.gz" \
        -o /tmp/actionlint.tar.gz \
    && echo "${ACTIONLINT_SHA256}  /tmp/actionlint.tar.gz" | sha256sum -c - \
    && tar -xzf /tmp/actionlint.tar.gz -C /usr/local/bin actionlint \
    && rm /tmp/actionlint.tar.gz \
    && actionlint -version

RUN --mount=type=bind,from=chrome-package,source=/google-chrome.deb,target=/tmp/google-chrome.deb \
    apt-get update \
    && apt-get install --yes --no-install-recommends /tmp/google-chrome.deb \
    && rm -rf /var/lib/apt/lists/* \
    && google-chrome --version

ARG AGENT_BROWSER_VERSION=0.43.0
ARG CLOUDFLARE_CLI_VERSION=1.1.0
ENV AGENT_BROWSER_EXECUTABLE_PATH=/usr/bin/google-chrome
RUN node --version \
    && npm --version \
    && npm install --global pnpm@10 "agent-browser@${AGENT_BROWSER_VERSION}" "cf@${CLOUDFLARE_CLI_VERSION}" \
    && pnpm --version \
    && agent-browser --version \
    && cf --version

ARG OPENCODE_VERSION
RUN curl -fsSL https://opencode.ai/v2/install | bash -s -- --version "${OPENCODE_VERSION}" \
    && /root/.opencode/bin/opencode2 --version

RUN git config --global user.name "Nick Muller" \
    && git config --global user.email "3781551+nphmuller@users.noreply.github.com"

WORKDIR /home/workspace

VOLUME ["/home/workspace", "/root/.config/gh", "/root/.config/opencode", "/root/.local/share/opencode"]

EXPOSE 4096

ENTRYPOINT ["/root/.opencode/bin/opencode2"]
CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
