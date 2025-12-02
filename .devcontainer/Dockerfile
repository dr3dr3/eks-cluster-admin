ARG ALPINE_VERSION=latest
FROM alpine:${ALPINE_VERSION}

LABEL maintainer="André Dreyer"

# Fish Shell
RUN apk update && apk add fish

# Install basic utilities
RUN apk add --no-cache gum jq yq curl wget git gcompat openssl

# Install 1Password CLI
RUN echo https://downloads.1password.com/linux/alpinelinux/stable/ >> /etc/apk/repositories && \
    wget https://downloads.1password.com/linux/keys/alpinelinux/support@1password.com-61ddfc31.rsa.pub -P /etc/apk/keys && \
    apk update && apk add 1password-cli

# Install AWS CLI v2
RUN apk add --no-cache aws-cli

# Install Kubectl
# Useful aliases for kubectl: https://github.com/ahmetb/kubectl-aliases/blob/master/.kubectl_aliases
RUN apk add --no-cache kubectl

# Install Kubectl Krew plugin manager
RUN set -x; cd "$(mktemp -d)" && \
    OS="$(uname | tr '[:upper:]' '[:lower:]')" && \
    ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/\(arm\)\(64\)\?.*/\1\2/' -e 's/aarch64$/arm64/')" && \
    KREW="krew-${OS}_${ARCH}" && \
    curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}.tar.gz" && \
    tar zxvf "${KREW}.tar.gz" && \
    ./"${KREW}" install krew

# Set up PATH for krew
ENV PATH="/root/.krew/bin:${PATH}"

# Install Krew plugins
# https://github.com/ahmetb/kubectx
# https://github.com/yonahd/kor
# https://github.com/itaysk/kubectl-neat
# https://github.com/zegl/kube-score
RUN kubectl krew install ctx && \
    kubectl krew install ns && \
    kubectl krew install kor && \
    kubectl krew install neat && \
    kubectl krew install score

# Install Helm
RUN apk add --no-cache helm

# Install eksctl (optional, for EKS management)
RUN curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp && \
    mv /tmp/eksctl /usr/local/bin

# Install k9s (terminal UI for Kubernetes)
RUN wget https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz && \
    tar -xzf k9s_Linux_amd64.tar.gz -C /usr/local/bin && \
    rm k9s_Linux_amd64.tar.gz

# Install git and configure user
RUN apk add git github-cli && \
    git config --global user.name "André Dreyer" && \
    git config --global user.email "github@andredreyer.com"

# Install Nushell
RUN apk add --no-cache nushell

ENV SHELL=/usr/bin/fish

ENTRYPOINT ["/usr/bin/fish"]

