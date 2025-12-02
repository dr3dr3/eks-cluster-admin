#!/usr/bin/env fish
# scripts/connect.fish - Connect to an EKS cluster using 1Password

set -l ENVIRONMENT (test -n "$argv[1]"; and echo "$argv[1]"; or echo "development")
set -l VAULT (set -q OP_VAULT; and echo $OP_VAULT; or echo "terraform")

echo "🔐 Retrieving cluster details from 1Password..."

# Get cluster details from 1Password
set -l CLUSTER_NAME (op read "op://$VAULT/EKS-$ENVIRONMENT/cluster_name")
set -l CLUSTER_REGION (op read "op://$VAULT/EKS-$ENVIRONMENT/cluster_region")

echo "📡 Cluster: $CLUSTER_NAME"
echo "🌍 Region: $CLUSTER_REGION"

# Check AWS SSO session
echo "🔑 Checking AWS SSO session..."
if not aws sts get-caller-identity &>/dev/null
    echo "⚠️  AWS session expired. Logging in via SSO..."
    set -l PROFILE (set -q AWS_PROFILE; and echo $AWS_PROFILE; or echo "default")
    aws sso login --profile "$PROFILE"
end

# Update kubeconfig
echo "⚙️  Updating kubeconfig..."
aws eks update-kubeconfig \
    --region "$CLUSTER_REGION" \
    --name "$CLUSTER_NAME" \
    --alias "$ENVIRONMENT-$CLUSTER_NAME"

echo "✅ Connected to $CLUSTER_NAME"
echo ""
echo "Current context: "(kubectl config current-context)
echo ""
kubectl get nodes