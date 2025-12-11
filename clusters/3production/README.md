# Production EKS Cluster

Access and management guide for the **production** AWS EKS cluster.

⚠️ **CRITICAL**: This cluster runs live services. Changes require careful planning and approval.

## 📋 Cluster Details

| Property | Value |
|----------|-------|
| **Name** | `prod-eks-auto-mode` |
| **Environment** | Production |
| **Region** | `ap-southeast-2` (Sydney) |
| **Mode** | EKS Auto Mode |
| **Authentication** | AWS IAM + SSO |
| **1Password Item** | `EKS-production-prod-eks-auto-mode` |
| **Kubeconfig Context** | `production-prod-eks-auto-mode` |

## 🚨 Access Controls

Production cluster access is **strictly controlled**:

### Access Levels

| Role | Access | Operations |
|------|--------|------------|
| **Developers** | Read-only | View deployments, logs, pods |
| **Staging Team** | Limited | Troubleshoot only (no changes) |
| **Platform Team** | Full admin | Create, modify, delete resources |
| **On-Call Engineer** | Incident response | Restart pods, scale services (emergency only) |

### Change Request Process

**All changes to production require:**

1. ✅ Code review (GitHub)
2. ✅ Approval from platform engineering lead
3. ✅ Test in staging environment
4. ✅ Scheduled maintenance window (if required)
5. ✅ Change notification to team
6. ✅ Monitoring and rollback plan documented

## 🚀 Quick Access

### Connect to Production Cluster

```bash
# Automatic setup (recommended)
./scripts/setup-kubeconfig.fish

# Or connect to this cluster specifically
./scripts/connect.fish production
```

### Verify Access

```bash
# Check current context
kubectl config current-context

# View cluster nodes
kubectl get nodes
```

## 📊 Cluster Monitoring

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

### View Production Workloads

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

### Interactive Monitoring

```bash
# Launch k9s terminal UI for monitoring
k9s

# Switch contexts within k9s
# Press ":contexts" then Enter

# Switch namespaces within k9s
# Press ":ns" then Enter
```

## 🔐 Security Practices

### Read-Only Access for Troubleshooting

```bash
# View pod status
kubectl get pods -n namespace

# View pod details
kubectl describe pod pod-name -n namespace

# View logs (non-destructive)
kubectl logs pod-name -n namespace --tail=100
```

### No Exec/Debug in Production

✖️ **DO NOT** use `kubectl exec` or `kubectl debug` in production unless absolutely necessary for incident response.

```bash
# Only if absolutely required during incident:
kubectl exec -it pod-name -n namespace -- /bin/bash
```

### No Direct Pod Modification

✖️ **DO NOT** directly edit pods. Use deployments:

```bash
# DON'T do this:
kubectl edit pod pod-name

# DO THIS instead:
kubectl set image deployment/app app=image:v1.1.0 --record
```

## 📝 Permitted Tasks

### Viewing Production Status

```bash
# Check deployment status
kubectl get deployments -n namespace
kubectl describe deployment app-name -n namespace

# View service information
kubectl get svc -n namespace

# Check ingress configuration
kubectl get ingress -n namespace

# View recent events
kubectl get events -n namespace --sort-by='.lastTimestamp'
```

### Troubleshooting (Read-Only)

```bash
# View pod logs
kubectl logs pod-name -n namespace --tail=100

# Follow pod logs in real-time
kubectl logs -f pod-name -n namespace

# View logs from previous container (if crashed)
kubectl logs pod-name -n namespace --previous

# Get resource specifications
kubectl get pod pod-name -n namespace -o yaml | kubectl neat
```

### Emergency Incident Response

Only authorized on-call engineer:

```bash
# Scale deployment (emergency only)
kubectl scale deployment app --replicas=3 -n namespace

# Delete problematic pod (will auto-restart)
kubectl delete pod pod-name -n namespace

# Set environment variable (emergency workaround)
kubectl set env deployment/app VAR=value -n namespace
```

## ✖️ Prohibited Actions

**These actions are NOT permitted in production:**

- ✖️ Direct pod editing: `kubectl edit pod`
- ✖️ Direct resource modification: `kubectl patch`
- ✖️ Manual file execution: `kubectl exec`
- ✖️ Secret modification: `kubectl create secret`
- ✖️ Namespace deletion: `kubectl delete namespace`
- ✖️ RBAC changes: `kubectl create rolebinding`
- ✖️ Network policy changes: `kubectl apply -f network-policy.yaml`
- ✖️ Storage class changes: `kubectl create storageclass`

## 🔄 Production Deployments

### Standard Deployment Process

1. **Merge to main branch** → triggers GitHub Actions
2. **CI/CD pipeline** → builds, tests, pushes image
3. **Update staging deployment** → verify on staging
4. **Create deployment PR** → update manifests
5. **Code review** → approve and merge
6. **CD pipeline** → deploys to production
7. **Monitor** → watch metrics and logs
8. **Verify** → confirm service is healthy

### Deployment Command (Platform Team Only)

```bash
# ONLY after all approvals and testing:
kubectl set image deployment/app app=image:v1.1.0 \
  -n production \
  --record

# Monitor rollout
kubectl rollout status deployment/app -n production

# Verify health
kubectl get pods -n production
kubectl get svc -n production
```

### Rollback Procedure (Emergency Only)

```bash
# If deployment is failing:
kubectl rollout undo deployment/app -n production

# Verify rollback
kubectl rollout status deployment/app -n production

# Notify team immediately
```

## 📊 Monitoring and Alerts

### Key Metrics to Monitor

```bash
# CPU and memory usage
kubectl top nodes
kubectl top pods -A

# Pod restart count
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.containerStatuses[0].restartCount}{"\n"}{end}'

# Service availability
kubectl get svc -A

# Recent errors
kubectl get events -A --sort-by='.lastTimestamp' | grep Warning
```

### Alerting Systems

Production cluster is monitored by:
- AWS CloudWatch (metrics, logs, alarms)
- Datadog/New Relic (application performance)
- PagerDuty (incident alerting)
- Slack (notifications)

### On-Call Runbooks

For common incidents, see:
- **Pod CrashLoopBackOff**: [Troubleshooting guide](#troubleshooting-pod-issues)
- **Service Unavailable**: [Service troubleshooting](#troubleshooting-services)
- **High CPU Usage**: Contact platform team
- **Out of Memory**: Contact platform team

## 🔍 Troubleshooting

### ⚠️ Important: Don't Modify While Troubleshooting

**Gather diagnostics first, then report to platform team.**

### Troubleshooting Pod Issues

```bash
# Check pod status
kubectl describe pod pod-name -n namespace

# View recent events
kubectl get events -n namespace --sort-by='.lastTimestamp'

# View logs
kubectl logs pod-name -n namespace --tail=50

# Check parent deployment
kubectl describe deployment app-name -n namespace

# **REPORT TO ON-CALL ENGINEER before any action**
```

### Troubleshooting Services

```bash
# Check service
kubectl get svc service-name -n namespace
kubectl describe svc service-name -n namespace

# Check endpoints
kubectl get endpoints service-name -n namespace

# Check if pods are running
kubectl get pods -l app=service-name -n namespace

# **REPORT TO PLATFORM TEAM before any action**
```

### Troubleshooting Node Issues

```bash
# Check node status
kubectl get nodes
kubectl describe node node-name

# Check node resources
kubectl top node node-name

# Check pods on node
kubectl get pods -A --field-selector=spec.nodeName=node-name

# **AWS infrastructure issues: Contact platform team**
```

## 📞 Incident Response

### Reporting an Incident

1. **Create incident ticket** (Jira/Linear)
2. **Alert on-call engineer** (Slack #incidents)
3. **Provide details**:
   - What service is affected?
   - What error messages?
   - When did it start?
   - What changed recently?
4. **Provide diagnostics**:
   ```bash
   kubectl describe pod pod-name -n namespace
   kubectl logs pod-name -n namespace --tail=100
   kubectl get events -n namespace --sort-by='.lastTimestamp'
   ```

### Escalation Matrix

| Issue | Severity | Escalate To |
|-------|----------|-------------|
| Pod in CrashLoop | High | On-call engineer |
| Service unreachable | Critical | On-call engineer + platform lead |
| Node unhealthy | High | Platform team |
| Data loss risk | Critical | CTO + Security team |
| DDoS attack | Critical | Security team + platform team |

## 📚 Namespaces

Production cluster typically includes:

| Namespace | Purpose | Notes |
|-----------|---------|-------|
| `default` | Core production workloads | Main production namespace |
| `production` | Application services | Production applications |
| `kube-system` | Kubernetes system | Core cluster services (read-only) |
| `kube-public` | Public resources | Publicly readable resources |
| `kube-node-lease` | Node heartbeats | Cluster health (read-only) |
| `amazon-cloudwatch` | CloudWatch observability | AWS monitoring (read-only) |
| `aws-load-balancer-controller` | Load balancer controller | AWS ALB/NLB management (read-only) |

## 🔐 Secret Management

⚠️ **DO NOT view or export secrets without explicit authorization**

```bash
# Check if secrets exist (view names only)
kubectl get secrets -n namespace

# DO NOT do this:
kubectl get secret secret-name -o yaml

# Request secret access from platform team through secure channels
```

## 💡 Best Practices

### When Accessing Production

- ✅ Use read-only commands whenever possible
- ✅ Verify current context before running commands: `kubectl config current-context`
- ✅ Document any changes or investigations
- ✅ Report any concerning metrics or logs
- ✅ Never assume you know the fix—escalate to specialists
- ✅ Use k9s for safe monitoring (difficult to accidentally modify)

### Communication Protocol

- 📢 Announce any production investigation in #incidents channel
- 📋 Create incident ticket before making any changes
- 📞 Get explicit approval from platform lead before modifying anything
- 📝 Document all actions taken during incident
- 🔄 Post-mortem after every significant incident

## 📚 Related Documentation

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [Kubernetes Security Best Practices](https://kubernetes.io/docs/concepts/security/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Development Cluster README](../1development/README.md)
- [Staging Cluster README](../2staging/README.md)
- [Main Repository README](../../README.md)
- [ADR-016: EKS Access Strategy](../../docs/reference/architecture-decision-register/LINK-ADR-016-eks-cross-repo-access.md)

## 🆘 Emergency Support

**For critical production incidents:**

1. **Page on-call engineer**: Slack #oncall or PagerDuty
2. **Create critical incident ticket**: Label as CRITICAL
3. **Post in #incidents**: Provide situation summary
4. **Do NOT modify cluster** without explicit approval
5. **Provide diagnostics** to help incident response

---

⚠️ **Remember: Production is live. When in doubt, escalate.**