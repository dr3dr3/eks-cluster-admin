# EKS Access Configuration - Implementation Todo

**Purpose**: Configure EKS cluster access entries to enable kubectl access for AWS SSO users

**Target Repository**: `dr3dr3/terraform` (infrastructure repository)

**Reference**: ADR-016 Phase 3: IAM Access Configuration

---

## Background

The EKS cluster has been created, but AWS SSO users cannot access it via kubectl because they haven't been granted access through EKS Access Entries. By default, only the IAM principal that created the cluster has access.

**Current Error**:
```
error: You must be logged in to the server (the server has asked for the client to provide credentials)
```

**Root Cause**: 
The `PlatformEngineerAccess` role (and other SSO roles) are not in the EKS access entries.

---

## Implementation Checklist

### ☐ Step 1: Create Access Configuration File

**Location**: `terraform/env-development/platform-layer/eks-auto-mode/access.tf`

**Action**: Create new file with EKS access entry resources

### ☐ Step 2: Add Administrator Access Entry

Configure full cluster admin access for administrators:

```hcl
# Administrator Access Entry
resource "aws_eks_access_entry" "sso_admins" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_AdministratorAccess_*"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "sso_admins" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_eks_access_entry.sso_admins.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}
```

**Maps to**:
- SSO Profile: `dev-admin`
- SSO Role: `AdministratorAccess`
- User Persona: `admin-user` (Administrators group)
- Kubernetes Permission: Full cluster admin

---

### ☐ Step 3: Add Platform Engineer Access Entry

Configure full Kubernetes access for platform engineers:

```hcl
# Platform Engineer Access Entry
resource "aws_eks_access_entry" "sso_platform_engineers" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_PlatformEngineerAccess_*"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "sso_platform_engineers" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_eks_access_entry.sso_platform_engineers.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}
```

**Maps to**:
- SSO Profile: `dev-platform`
- SSO Role: `PlatformEngineerAccess`
- User Persona: `platform-user` (Platform-Engineers group)
- Kubernetes Permission: Full cluster access (cannot modify IAM)

**⚠️ This is the critical entry needed to fix current kubectl access issue**

---

### ☐ Step 4: Add Developer Access Entry

Configure namespace-scoped access for developers:

```hcl
# Developer Access Entry
resource "aws_eks_access_entry" "sso_developers" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_DeveloperAccess_*"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "sso_developers" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_eks_access_entry.sso_developers.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type       = "namespace"
    namespaces = ["dev", "default"]
  }
}
```

**Maps to**:
- SSO Profile: `dev-dev`
- SSO Role: `DeveloperAccess`
- User Persona: `dev-user` (Developers group)
- Kubernetes Permission: Can deploy pods, view logs, cannot access secrets directly
- Scope: Limited to `dev` and `default` namespaces

**Note**: Adjust `namespaces = []` list based on your namespace strategy

---

### ☐ Step 5: Add Auditor Access Entry (Production Only)

Configure read-only access for auditors:

```hcl
# Auditor Access Entry (Production only)
resource "aws_eks_access_entry" "sso_auditors" {
  count = var.environment == "production" ? 1 : 0
  
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_AuditorAccess_*"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "sso_auditors" {
  count = var.environment == "production" ? 1 : 0
  
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = aws_eks_access_entry.sso_auditors[0].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSViewPolicy"

  access_scope {
    type = "cluster"
  }
}
```

**Maps to**:
- SSO Profile: `prod-audit`
- SSO Role: `AuditorAccess`
- User Persona: `audit-user` (Auditors group)
- Kubernetes Permission: Read-only access to all resources
- Environment: Production account only

---

### ☐ Step 6: (Optional) Add Namespace Admin Access Entry

**Note**: Only implement if you create a `NamespaceAdminAccess` IAM role in AWS SSO

```hcl
# Namespace Admin Access Entry
# Uncomment when NamespaceAdminAccess role is created in AWS SSO
# 
# resource "aws_eks_access_entry" "sso_namespace_admins" {
#   cluster_name  = aws_eks_cluster.main.name
#   principal_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_NamespaceAdminAccess_*"
#   type          = "STANDARD"
# }
#
# resource "aws_eks_access_policy_association" "sso_namespace_admins" {
#   cluster_name  = aws_eks_cluster.main.name
#   principal_arn = aws_eks_access_entry.sso_namespace_admins.principal_arn
#   policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminPolicy"
#
#   access_scope {
#     type       = "namespace"
#     namespaces = ["team-a", "team-b"]
#   }
# }
```

**Maps to**:
- SSO Role: `NamespaceAdminAccess` (not yet created)
- User Persona: `ns-admin-user` (Namespace-Admins group)
- Kubernetes Permission: Full control within assigned namespaces only

---

### ☐ Step 7: Add Documentation Header

Add this documentation block at the top of `access.tf`:

```hcl
# ==============================================================================
# EKS Access Entries Configuration
# ==============================================================================
# 
# This file configures AWS IAM principals (SSO roles) that can access the EKS
# cluster via kubectl. It implements the access control model defined in:
# - ADR-016: EKS Cluster Credentials and Cross-Repository Access Strategy
# - ADR-015: User Personas AWS SSO EKS
#
# Access is granted through EKS Access Entries, which map IAM principals to
# Kubernetes permissions using AWS-managed access policies.
#
# AWS EKS Access Policy Reference:
# - AmazonEKSClusterAdminPolicy: Full cluster admin (all resources)
# - AmazonEKSAdminPolicy: Full admin within namespace
# - AmazonEKSEditPolicy: Create/modify resources (no RBAC/secrets)
# - AmazonEKSViewPolicy: Read-only access
#
# Access Scope Types:
# - cluster: Policy applies to entire cluster
# - namespace: Policy applies only to specified namespaces
#
# Account-Specific Configuration:
# - Development: Admin, Platform, Developer roles
# - Staging: Admin, Platform roles
# - Production: Admin, Platform, Auditor roles
#
# ==============================================================================
```

---

### ☐ Step 8: Run Terraform Plan

**Action**: Review the changes before applying

```bash
cd terraform/env-development/platform-layer/eks-auto-mode
terraform plan
```

**Expected Output**: Should show 4-6 new resources to be created:
- `aws_eks_access_entry.sso_admins`
- `aws_eks_access_policy_association.sso_admins`
- `aws_eks_access_entry.sso_platform_engineers`
- `aws_eks_access_policy_association.sso_platform_engineers`
- `aws_eks_access_entry.sso_developers`
- `aws_eks_access_policy_association.sso_developers`

---

### ☐ Step 9: Apply Terraform Configuration

**Action**: Create the access entries

```bash
terraform apply
```

**Verification**: Check AWS Console → EKS → Cluster → Access tab to see the new access entries

---

### ☐ Step 10: Test kubectl Access

**Action**: Test connection from eks-cluster-admin repository

```bash
# In eks-cluster-admin repo
source scripts/load-env.fish
./scripts/connect.fish development
```

**Expected Result**: Should successfully connect and display cluster nodes

**If successful, you should see**:
```
✅ Successfully connected to dev-eks-auto
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Current kubectl context: development-dev-eks-auto

📋 Cluster nodes:
NAME                                                STATUS   ROLES    AGE   VERSION
ip-10-0-1-123.ap-southeast-2.compute.internal      Ready    <none>   1d    v1.31.2-eks-a737599
```

---

## Reference Information

### SSO Role ARN Pattern

```
arn:aws:iam::{account-id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_{RoleName}_{random-string}
```

The `*` wildcard handles the random string suffix that AWS adds to SSO roles.

### Account IDs

- **Development**: 126350206316
- **Sandbox**: 898468025925
- **Staging**: 163436765579
- **Production**: 820485071161
- **Management**: 169506999567

### Access Policy Summary Table

| User Persona | SSO Role | EKS Policy | Scope | What They Can Do |
|--------------|----------|------------|-------|------------------|
| admin-user | AdministratorAccess | AmazonEKSClusterAdminPolicy | cluster | Everything (IAM + K8s) |
| platform-user | PlatformEngineerAccess | AmazonEKSClusterAdminPolicy | cluster | All K8s operations, no IAM |
| ns-admin-user | NamespaceAdminAccess | AmazonEKSAdminPolicy | namespace | Full control in assigned namespaces |
| dev-user | DeveloperAccess | AmazonEKSEditPolicy | namespace | Deploy pods, view logs, limited namespaces |
| audit-user | AuditorAccess | AmazonEKSViewPolicy | cluster | Read-only everything |

---

## Troubleshooting

### Issue: Terraform can't find `aws_eks_cluster.main`

**Solution**: Verify the cluster resource name in your main EKS configuration. Update references if needed:
```hcl
# Find the actual resource name, might be:
# - aws_eks_cluster.main
# - aws_eks_cluster.this
# - module.eks.aws_eks_cluster.this
```

### Issue: "Invalid principal ARN" error

**Solution**: Verify the SSO role exists in IAM:
```bash
aws iam list-roles --profile dev-admin | grep AWSReservedSSO
```

### Issue: Access entry created but kubectl still fails

**Solution**: 
1. Check you're using the correct AWS profile
2. Verify SSO session is active: `aws sso login --profile dev-platform`
3. Check EKS access entry was created: AWS Console → EKS → Cluster → Access tab
4. Wait 1-2 minutes for access entry to propagate

---

## Post-Implementation

After successful implementation:

### ☐ Update 1Password cluster item
Add note about which SSO profiles have access

### ☐ Document in README
Add section about which profiles to use for each environment

### ☐ Replicate for other environments
- Copy configuration to staging/production
- Adjust `var.environment` conditionals
- Update account-specific namespaces

### ☐ Test all user personas
- Admin: Full access test
- Platform: Deploy test workload
- Developer: Limited namespace access test
- Auditor: Read-only verification (prod only)

---

## Related Documentation

- **ADR-016**: EKS Cluster Credentials and Cross-Repository Access Strategy
- **ADR-015**: User Personas AWS SSO EKS
- **AWS Docs**: [EKS Access Entries](https://docs.aws.amazon.com/eks/latest/userguide/access-entries.html)
- **AWS Docs**: [EKS Access Policies](https://docs.aws.amazon.com/eks/latest/userguide/access-policies.html)

---

**Last Updated**: 2025-12-06
**Status**: Ready for implementation
**Priority**: High (required for kubectl access)
