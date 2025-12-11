# Development EKS Cluster

Access and management guide for the **development** AWS EKS cluster.

## 📋 Cluster Details

| Property | Value |
|----------|-------|
| **Name** | `dev-eks-auto-mode` |
| **Environment** | Development |
| **Region** | `ap-southeast-2` (Sydney) |
| **Mode** | EKS Auto Mode |
| **Authentication** | AWS IAM + SSO |
| **1Password Item** | `EKS-development-dev-eks-auto-mode` |
| **Kubeconfig Context** | `development-dev-eks-auto-mode` |

## 🚀 Quick Access

### Connect to Development Cluster

```bash
# Automatic setup (recommended)
./scripts/setup-kubeconfig.fish

# Or connect to this cluster specifically
./scripts/connect.fish development
```

### Verify Access

```bash
# Check current context
kubectl config current-context

# View cluster nodes
kubectl get nodes

# Show node details
kubectl describe nodes
```

## 📊 Cluster Management

### View Cluster Status

```bash
# Get nodes
kubectl get nodes -o wide

# Get pod statistics
kubectl top nodes
kubectl top pods -A

# Check cluster events
kubectl get events -A --sort-by='.lastTimestamp'
```

### View Workloads

```bash
# List all pods
kubectl get pods -A

# List deployments
kubectl get deployments -A

# List services
kubectl get svc -A

# List ingresses
kubectl get ingress -A
```

### Interactive Management

```bash
# Launch k9s terminal UI
k9s

# Switch contexts within k9s
# Press ":contexts" then Enter

# Switch namespaces within k9s
# Press ":ns" then Enter
```

## 🔐 Access Levels

Access to this development cluster is controlled by AWS IAM:

### Development Team
- **Access**: Read and execute pods
- **Permissions**: View pods, logs, describe resources
- **Restrictions**: Cannot modify resources

### Platform Team
- **Access**: Full cluster administration
- **Permissions**: Create, modify, delete any resource
- **Restrictions**: None

### Developers (via AWS SSO)
- **Access**: Application-specific namespaces only
- **Permissions**: Defined per namespace via RBAC
- **Restrictions**: Cannot access cluster-level resources

## 📝 Common Tasks

### Deploy an Application

```bash
# Using kubectl
kubectl apply -f deployment.yaml

# Using helm
helm install my-release my-chart --namespace default

# View deployment status
kubectl rollout status deployment/my-app
```

### View Logs

```bash
# View pod logs
kubectl logs -f pod-name

# View logs from a specific container
kubectl logs pod-name -c container-name

# View logs from all pods in a deployment
kubectl logs -f deployment/my-app
```

### Port Forwarding

```bash
# Forward local port to pod
kubectl port-forward pod/my-pod 8080:8080

# Forward local port to service
kubectl port-forward svc/my-service 8080:8080
```

### Execute Commands in Pod

```bash
# Execute command in pod
kubectl exec -it pod-name -- /bin/bash

# Execute command in specific container
kubectl exec -it pod-name -c container-name -- /bin/sh
```

### Copy Files

```bash
# Copy file from pod
kubectl cp namespace/pod-name:/path/to/file local-file

# Copy file to pod
kubectl cp local-file namespace/pod-name:/path/to/file
```

## 🔍 Troubleshooting

### Pod Won't Start

```bash
# Check pod status
kubectl describe pod pod-name

# View pod events
kubectl get events -n namespace

# Check logs
kubectl logs pod-name --previous  # If pod crashed
```

### Service Unreachable

```bash
# Check service
kubectl get svc service-name -o yaml

# Check endpoints
kubectl get endpoints service-name

# Check network policies
kubectl get networkpolicies -A
```

### Out of Resources

```bash
# Check node resources
kubectl describe nodes

# Check pod resource requests
kubectl describe pod pod-name

# Scale down or remove idle resources
kubectl scale deployment/app --replicas=0
```

### Cannot Connect to Cluster

```bash
# Verify AWS credentials
aws sts get-caller-identity

# Verify cluster access
aws eks describe-cluster --name dev-eks-auto-mode --region ap-southeast-2

# Refresh kubeconfig
./scripts/connect.fish development
```

## 📚 Namespaces

Development cluster typically includes:

| Namespace | Purpose | Notes |
|-----------|---------|-------|
| `default` | Default workloads | Used for development applications |
| `kube-system` | Kubernetes system | Core cluster services |
| `kube-public` | Public resources | Publicly readable resources |
| `kube-node-lease` | Node heartbeats | Cluster health |
| `amazon-cloudwatch` | CloudWatch observability | AWS monitoring |
| `aws-load-balancer-controller` | Load balancer controller | AWS ALB/NLB management |

## 🔄 Updates and Maintenance

### Check Cluster Version

```bash
# View cluster version
kubectl version --short

# View node versions
kubectl get nodes -o wide
```

### Review Recent Changes

```bash
# Check recent events
kubectl get events -A --sort-by='.lastTimestamp' | tail -20

# Check resource changes
kubectl diff -f manifest.yaml
```

## 💡 Tips and Best Practices

### Use Aliases for Common Commands

```bash
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kgd='kubectl get deployments'
alias kdesc='kubectl describe'
alias klogs='kubectl logs'
```

### Set Default Namespace

```bash
# Set for current context
kubectl config set-context --current --namespace=my-namespace

# Or use kubens plugin
kubectl krew install ns
kubectl ns my-namespace
```

### Use Resource Quotas

```bash
# Check namespace quotas
kubectl describe resourcequota -n namespace

# View current usage
kubectl describe namespace namespace
```

## 🆘 Getting Help

### Useful Commands

```bash
# Get help for kubectl command
kubectl help
kubectl [command] --help

# Explain Kubernetes resource
kubectl explain pod
kubectl explain pod.spec
```

### Documentation

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Main Repository README](../../README.md)
- [ADR-016: EKS Access Strategy](../../docs/reference/architecture-decision-register/LINK-ADR-016-eks-cross-repo-access.md)

## 📞 Support

For issues or questions:

1. Check troubleshooting section above
2. Review main repository README
3. Consult ADR-016 for architecture details
4. Contact platform engineering team