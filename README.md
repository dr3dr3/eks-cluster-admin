# EKS Cluster Admin

Devcontainer environment for managing AWS EKS clusters using 1Password and AWS SSO for authentication.

This repository implements **ADR-016: EKS Cluster Credentials and Cross-Repository Access Strategy** from the Terraform infrastructure repository.

## 🧑 Quick Start

### Prerequisites

- Docker/Dev Container support
- 1Password CLI installed and authenticated
- AWS SSO configured
- AWS CLI v2

### Initial Setup

1. **Clone this repository**
   ```bash
   git clone https://github.com/dr3dr3/eks-cluster-admin.git
   cd eks-cluster-admin
   ```

2. **Open in Dev Container**
   ```bash
   # In VS Code: Ctrl+Shift+P → "Dev Containers: Reopen in Container"
   # Or via command line:
   devcontainer open .
   ```

3. **Initialize AWS SSO**
   ```bash
   aws sso login --profile default
   ```

4. **Configure all EKS clusters**
   ```bash
   ./scripts/setup-kubeconfig.fish
   ```

### Daily Workflow

```bash
# View available clusters
kubectl config get-contexts

# Switch to a cluster
kubectl config use-context development-dev-eks-auto-mode

# Or use the interactive context switcher
kubectl krew install ctx
kubectl ctx

# Start the k9s terminal UI
k9s
```

## 📋 Directory Structure

```
.
├── .devcontainer/           # Dev Container configuration
│   ├── Dockerfile          # Container image definition
│   └── devcontainer.json   # VS Code dev container settings
├── scripts/
│   ├── connect.fish        # Connect to a specific cluster
│   ├── load-env.fish       # Load environment variables
│   └── setup-kubeconfig.fish # Initial cluster discovery and setup
├── clusters/               # Cluster-specific documentation
│   ├── 1development/
│   ├── 2staging/
│   └── 3production/
└── README.md              # This file
```

## 🔐 Authentication Strategy

This repository uses a secure, short-lived credential approach:

### Authentication Flow

1. **1Password** stores non-secret cluster connection details (endpoint, name, region)
2. **AWS SSO** provides temporary, auto-rotating credentials
3. **EKS API** validates requests using AWS IAM
4. **kubectl** uses AWS credentials to authenticate

### What's Stored Where

| Data | Storage | Sensitivity |
|------|---------|-------------|
| Cluster name, endpoint, region | 1Password | Low |
| AWS IAM roles/permissions | AWS IAM | Medium |
| Kubectl tokens | Memory (auto-generated) | High |
| AWS credentials | AWS SSO session | High |

**Key Security Principles:**
- ✅ No long-lived secrets stored locally
- ✅ All credentials auto-rotated by AWS
- ✅ Access logged in AWS CloudTrail
- ✅ IAM-based access control with least privilege

## 📖 Documentation

### Repository Documentation

- [Development Cluster](./clusters/1development/README.md) - Dev EKS cluster access guide
- [Staging Cluster](./clusters/2staging/README.md) - Staging EKS cluster access guide
- [Production Cluster](./clusters/3production/README.md) - Production EKS cluster access guide

### Related Documentation

- **Architecture Decision**: [ADR-016: EKS Cluster Credentials and Cross-Repository Access Strategy](./docs/reference/architecture-decision-register/LINK-ADR-016-eks-cross-repo-access.md)
- **Infrastructure Repository**: [Terraform EKS Configuration](https://github.com/dr3dr3/infrastructure)

## 🛠️ Scripts

### `setup-kubeconfig.fish`

Initial setup script that discovers all EKS clusters from 1Password and configures kubectl contexts.

```bash
# List available clusters without configuring
./scripts/setup-kubeconfig.fish --list

# Configure all clusters
./scripts/setup-kubeconfig.fish

# Use a specific 1Password vault
./scripts/setup-kubeconfig.fish --vault "Kubernetes-Clusters"
```

**What it does:**
1. Queries 1Password for all items starting with `EKS-`
2. Validates AWS SSO session
3. Configures kubectl context for each cluster
4. Creates consistent context naming: `<environment>-<cluster-name>`
5. Sets default context if only one cluster is configured

### `connect.fish`

Connect to a specific EKS cluster with a single command.

```bash
./scripts/connect.fish development
./scripts/connect.fish staging
./scripts/connect.fish production
```

**What it does:**
1. Retrieves cluster details from 1Password
2. Checks AWS SSO session validity
3. Updates kubeconfig
4. Shows kubectl nodes

### `load-env.fish`

Load environment variables for the current session.

```bash
source ./scripts/load-env.fish
```

## 🔧 Common Tasks

### View Cluster Status

```bash
# Get nodes
kubectl get nodes

# Get all pods across namespaces
kubectl get pods -A

# Show node and pod metrics
kubectl top nodes
kubectl top pods -A
```

### Switch Between Clusters

```bash
# List available contexts
kubectl config get-contexts

# Switch context
kubectl config use-context development-dev-eks-auto-mode

# Or use interactive switcher (kubectl ctx plugin)
kubectl ctx
```

### Launch Terminal UI

```bash
# k9s provides a terminal UI for Kubernetes cluster management
k9s
```

Press `?` in k9s for help, `:contexts` to switch clusters.

### Inspect Resources

```bash
# Pretty print resource (remove clutter)
kubectl get pod <name> -o yaml | kubectl neat

# Score resource configuration
kubectl score pod <name>

# Find unused resources
kubectl kor all
```

## 📊 Available Tools

The dev container includes these Kubernetes tools:

### Core Tools
- **kubectl** - Kubernetes command-line tool
- **helm** - Kubernetes package manager
- **aws-cli** - AWS Command Line Interface
- **eksctl** - Amazon EKS command-line tool

### Useful Plugins (via kubectl krew)
- **ctx** - Switch contexts easily
- **ns** - Switch namespaces easily
- **neat** - Remove clutter from yaml output
- **score** - Score Kubernetes manifests
- **kor** - Find unused resources

### Additional Tools
- **k9s** - Terminal UI for Kubernetes
- **gum** - Scripting toolkit for shell
- **jq** - JSON query tool
- **yq** - YAML query tool
- **git** - Version control

## 🚀 Troubleshooting

### AWS SSO Session Expired

```bash
aws sso login --profile default
```

### Cannot Connect to Cluster

```bash
# Verify AWS credentials
aws sts get-caller-identity

# Verify cluster exists in 1Password
op item list --vault "Infrastructure" | grep EKS-

# Check kubeconfig
kubectl config view
```

### 1Password Authentication Issues

```bash
# Check 1Password CLI status
op whoami

# Sign in to 1Password CLI
eval $(op signin)
```

### Kubectl Commands Fail

```bash
# Verify current context
kubectl config current-context

# Ensure cluster is accessible
kubectl get nodes

# Check AWS credentials
aws eks describe-cluster --name <cluster-name> --region <region>
```

## 📝 Environment Variables

Optional environment variables to customize behavior:

```bash
# 1Password vault to use (default: Infrastructure)
OP_VAULT="Kubernetes-Clusters"

# AWS SSO profile (default: default)
AWS_PROFILE="development"

# 1Password service account token (for automation)
OP_SERVICE_ACCOUNT_TOKEN="op://Automation/Service-Account/token"
```

## 🔄 Updating Cluster Configuration

When new EKS clusters are added to the Terraform repository:

1. Ensure cluster details are stored in 1Password under `EKS-<environment>-<cluster-name>`
2. Required fields:
   - `cluster_name`: Name of the EKS cluster
   - `cluster_endpoint`: Endpoint for the cluster API
   - `cluster_region`: AWS region (e.g., ap-southeast-2)
   - `aws_account_id`: AWS account ID
3. Run `./scripts/setup-kubeconfig.fish` to discover and configure

## 📚 Related Resources

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [1Password CLI Documentation](https://developer.1password.com/docs/cli/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [k9s Documentation](https://k9scli.io/)
- [Helm Documentation](https://helm.sh/docs/)

## 🤝 Contributing

For changes to scripts or documentation:

1. Test changes in the dev container
2. Update relevant README files
3. Submit pull request

## 📞 Support

For issues or questions:

1. Check [troubleshooting section](#-troubleshooting) above
2. Review cluster-specific READMEs in `clusters/`
3. Check ADR-016 for architecture details
4. Contact platform engineering team

## 📄 License

MIT