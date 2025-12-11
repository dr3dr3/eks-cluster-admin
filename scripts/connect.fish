#!/usr/bin/env fish
# scripts/connect.fish - Connect to an EKS cluster using 1Password
#
# This script follows ADR-016: EKS Cluster Credentials and Cross-Repository Access Strategy
# It retrieves cluster connection details from 1Password and uses AWS SSO for authentication.
#
# Usage: 
#   ./scripts/connect.fish [environment]
#
# Arguments:
#   environment - The environment to connect to (default: development)
#                 Valid values: development, staging, production
#
# Environment Variables (loaded from .env):
#   OP_SERVICE_ACCOUNT_TOKEN - 1Password service account token
#   AWS_PROFILE - AWS SSO profile to use (default: dev-platform)
#   OP_VAULT - 1Password vault name (default: terraform)
#
# Examples:
#   ./scripts/connect.fish
#   ./scripts/connect.fish development
#   ./scripts/connect.fish staging

# ============================================================================
# Configuration
# ============================================================================

set -l ENVIRONMENT (test -n "$argv[1]"; and echo "$argv[1]"; or echo "development")
set -l VAULT (set -q OP_VAULT; and echo $OP_VAULT; or echo "terraform")
set -l AWS_PROFILE_NAME (set -q AWS_PROFILE; and echo $AWS_PROFILE; or echo "dev-platform")

# ============================================================================
# Discover EKS Cluster in 1Password
# ============================================================================

echo "🔍 Discovering EKS cluster for environment: $ENVIRONMENT"
echo ""

# Search for EKS cluster item matching the environment
# Expected naming pattern: EKS-{environment}-*
set -l OP_ITEM_NAME (op item list --vault "$VAULT" --format json 2>/dev/null | \
    jq -r ".[] | select(.title | startswith(\"EKS-$ENVIRONMENT-\")) | .title" | \
    head -1)

if test -z "$OP_ITEM_NAME"
    echo "❌ No EKS cluster found for environment: $ENVIRONMENT"
    echo "   Searched for items starting with: EKS-$ENVIRONMENT-"
    echo "   In vault: $VAULT"
    echo ""
    echo "Available EKS clusters:"
    op item list --vault "$VAULT" --format json 2>/dev/null | \
        jq -r '.[] | select(.title | startswith("EKS-")) | "  - \(.title)"'
    exit 1
end

echo "✓ Found cluster: $OP_ITEM_NAME"
echo ""

# ============================================================================
# Retrieve Cluster Details from 1Password
# ============================================================================

echo "🔐 Retrieving cluster connection details from 1Password..."

set -l CLUSTER_NAME (op read "op://$VAULT/$OP_ITEM_NAME/cluster_name" 2>/dev/null)
set -l CLUSTER_REGION (op read "op://$VAULT/$OP_ITEM_NAME/cluster_region" 2>/dev/null)

if test -z "$CLUSTER_NAME" -o -z "$CLUSTER_REGION"
    echo "❌ Failed to retrieve required cluster details"
    echo "   Missing: cluster_name or cluster_region"
    echo "   Item: $OP_ITEM_NAME"
    exit 1
end

echo "✓ Cluster name: $CLUSTER_NAME"
echo "✓ Region: $CLUSTER_REGION"
echo "✓ AWS Profile: $AWS_PROFILE_NAME"
echo ""

# ============================================================================
# Authenticate with AWS SSO
# ============================================================================

echo "🔑 Checking AWS SSO session..."

if not aws sts get-caller-identity --profile "$AWS_PROFILE_NAME" &>/dev/null
    echo "⚠️  AWS session expired or not found"
    echo "   Initiating AWS SSO login..."
    echo ""
    
    if not aws sso login --profile "$AWS_PROFILE_NAME"
        echo ""
        echo "❌ AWS SSO login failed"
        echo "   Please check your AWS SSO configuration"
        exit 1
    end
end

# Verify authentication and display identity
set -l IDENTITY (aws sts get-caller-identity --profile "$AWS_PROFILE_NAME" --output json 2>/dev/null)
if test -z "$IDENTITY"
    echo "❌ Failed to verify AWS credentials"
    exit 1
end

set -l USER_ARN (echo "$IDENTITY" | jq -r '.Arn')
set -l ACCOUNT_ID (echo "$IDENTITY" | jq -r '.Account')

echo "✓ Authenticated as: $USER_ARN"
echo "✓ Account: $ACCOUNT_ID"
echo ""

# ============================================================================
# Configure kubectl
# ============================================================================

echo "⚙️  Configuring kubectl for cluster access..."

# Set AWS profile globally for this session
set -gx AWS_PROFILE "$AWS_PROFILE_NAME"

# Update kubeconfig using AWS CLI
# This command:
# - Creates/updates the kubeconfig file (~/.kube/config by default)
# - Adds cluster CA certificate automatically from EKS API
# - Configures aws eks get-token for authentication
# - Sets up context with a friendly alias
set -l CONTEXT_ALIAS "$ENVIRONMENT-$CLUSTER_NAME"

if not aws eks update-kubeconfig \
    --region "$CLUSTER_REGION" \
    --name "$CLUSTER_NAME" \
    --alias "$CONTEXT_ALIAS" \
    --profile "$AWS_PROFILE_NAME" 2>/dev/null
    
    echo "❌ Failed to update kubeconfig"
    echo "   This may indicate:"
    echo "   - Cluster does not exist or is not accessible"
    echo "   - Insufficient IAM permissions (need eks:DescribeCluster)"
    echo "   - Network connectivity issues"
    exit 1
end

echo "✓ Kubeconfig updated"
echo "✓ Context: $CONTEXT_ALIAS"
echo ""

# ============================================================================
# Verify Cluster Access
# ============================================================================

echo "🧪 Testing cluster connectivity..."

# Test basic cluster access
if kubectl cluster-info &>/dev/null
    echo "✓ Cluster API server is reachable"
else
    echo "⚠️  Unable to reach cluster API server"
    echo "   This may be a network or authentication issue"
end

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Successfully connected to $CLUSTER_NAME"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Current kubectl context: "(kubectl config current-context)
echo ""
echo "📋 Cluster nodes:"
kubectl get nodes
echo ""
echo "💡 Next steps:"
echo "   kubectl get pods -A          # List all pods"
echo "   kubectl get namespaces       # List namespaces"
echo "   k9s                          # Interactive cluster UI"
echo "   kubectl ctx                  # Switch contexts"
echo ""