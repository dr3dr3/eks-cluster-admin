# Staging EKS Cluster

Access and management guide for the **staging** AWS EKS cluster.

## 📋 Cluster Details

| Property | Value |
|----------|-------|
| **Name** | `stg-eks-auto-mode` |
| **Environment** | Staging |
| **Region** | `ap-southeast-2` (Sydney) |
| **Mode** | EKS Auto Mode |
| **Authentication** | AWS IAM + SSO |
| **1Password Item** | `EKS-staging-stg-eks-auto-mode` |
| **Kubeconfig Context** | `staging-stg-eks-auto-mode` |

## ⚠️ Important: Staging is Production-Like

The staging environment mirrors production as closely as possible:

- Similar cluster configuration and sizing
- Same software versions as production
- Representative workload patterns
- Production-like traffic patterns for testing
- Same security policies and network controls

**Treat staging with the same care as production.**

## 🚀 Quick Access

### Connect to Staging Cluster

```bash
# Automatic setup (recommended)
./scripts/setup-kubeconfig.fish

# Or connect to this cluster specifically
./scripts/connect.fish staging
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

Access to the staging cluster is controlled by AWS IAM:

### Development Team
- **Access**: Read-only cluster observation
- **Permissions**: View pods, logs, describe resources
- **Restrictions**: Cannot modify resources

### Staging Team
- **Access**: Staging-specific resources
- **Permissions**: Create, modify, delete in staging namespaces
- **Restrictions**: Cannot access production namespaces

### Platform Team
- **Access**: Full cluster administration
- **Permissions**: Create, modify, delete any resource
- **Restrictions**: None

## 🧪 Testing and Validation

### Pre-Production Testing

Use staging to test before production deployment:

```bash
# Deploy application
kubectl apply -f deployment.yaml

# Monitor deployment
kubectl rollout status deployment/my-app
kubectl logs -f deployment/my-app

# Run load tests
# (Use your testing tools)

# Verify metrics and logs
kubectl top pods
```

### Blue-Green Deployments

```bash
# Deploy to blue environment
kubectl set image deployment/app app=image:v1.1.0 --record

# Monitor metrics
kubectl rollout status deployment/app

# If successful, production deployment follows same pattern
# If failed, rollback:
kubectl rollout undo deployment/app
```

### Load Testing

```bash
# Port forward to staging service
kubectl port-forward svc/my-service 8080:8080

# Run load test (e.g., with ab, hey, k6, etc.)
ab -n 1000 -c 10 http://localhost:8080/
```

## 📝 Common Tasks

### Deploy an Application

```bash
# Using kubectl
kubectl apply -f deployment.yaml

# Using helm
helm install my-release my-chart --namespace staging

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
kubectl logs -f deployment/my-app --tail=100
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

### Performance Issues

```bash
# Check resource usage
kubectl top nodes
kubectl top pods -A

# Check pod resource requests and limits
kubectl describe pod pod-name

# Check HPA status
kubectl get hpa -A
```

### Cannot Connect to Cluster

```bash
# Verify AWS credentials
aws sts get-caller-identity

# Verify cluster access
aws eks describe-cluster --name stg-eks-auto-mode --region ap-southeast-2

# Refresh kubeconfig
./scripts/connect.fish staging
```

## 📚 Namespaces

Staging cluster typically includes:

| Namespace | Purpose | Notes |
|-----------|---------|-------|
| `default` | Default workloads | Staging applications |
| `staging` | Staging workloads | Primary staging namespace |
| `kube-system` | Kubernetes system | Core cluster services |
| `kube-public` | Public resources | Publicly readable resources |
| `kube-node-lease` | Node heartbeats | Cluster health |
| `amazon-cloudwatch` | CloudWatch observability | AWS monitoring |
| `aws-load-balancer-controller` | Load balancer controller | AWS ALB/NLB management |

## 🔄 Change Management

### Staged Rollouts

Implement gradual rollouts in staging before production:

```bash
# Canary deployment (5% traffic)
kubectl set image deployment/app app=image:v1.1.0
kubectl patch deployment app -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'

# Monitor metrics
watch kubectl get pods -l app=my-app
kubectl logs -f deployment/my-app

# Complete rollout
kubectl rollout status deployment/app
```

### Database Migrations

```bash
# Test migration in staging
kubectl run migration-test --image=app:v1.1.0 -- ./migrate.sh

# Monitor migration job
kubectl get jobs
kubectl logs job/migration-test

# If successful, proceed to production
```

## 💡 Best Practices

### Before Production Changes

- [ ] Deploy to staging first
- [ ] Run full test suite
- [ ] Perform load testing
- [ ] Verify monitoring and logging
- [ ] Test rollback procedure
- [ ] Get approval from platform team
- [ ] Schedule maintenance window if needed

### Namespace Management

```bash
# Create isolated namespaces for testing
kubectl create namespace feature-test-001

# Verify network policies
kubectl get networkpolicies -n feature-test-001

# Clean up after testing
kubectl delete namespace feature-test-001
```

## 📞 Support and Escalation

For issues in staging:

1. Check troubleshooting section above
2. Review main repository README
3. Consult ADR-016 for architecture details
4. Contact platform engineering team
5. **Do NOT make production changes based on staging-only issues**

## 📚 Related Documentation

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Development Cluster README](../1development/README.md)
- [Production Cluster README](../3production/README.md)
- [Main Repository README](../../README.md)
- [ADR-016: EKS Access Strategy](../../docs/reference/architecture-decision-register/LINK-ADR-016-eks-cross-repo-access.md)