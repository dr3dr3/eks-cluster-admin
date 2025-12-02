#!/usr/bin/env fish
# scripts/setup-kubeconfig.fish - Initial setup to configure all EKS clusters from 1Password
#
# This script differs from connect.fish in that it:
# - Discovers and configures ALL EKS clusters at once (not just one)
# - Is intended for initial devcontainer setup or when new clusters are added
# - Sets up kubectl contexts with consistent naming for easy switching
#
# Usage:
#   ./scripts/setup-kubeconfig.fish           # Set up all clusters
#   ./scripts/setup-kubeconfig.fish --list    # List available clusters without configuring

set -l VAULT (set -q OP_VAULT; and echo $OP_VAULT; or echo "Infrastructure")
set -l LIST_ONLY false

# Parse arguments
argparse 'l/list' 'v/vault=' 'h/help' -- $argv
or exit 1

if set -q _flag_help
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --list, -l       List available EKS clusters without configuring"
    echo "  --vault, -v      Specify 1Password vault (default: Infrastructure)"
    echo "  --help, -h       Show this help message"
    exit 0
end

if set -q _flag_list
    set LIST_ONLY true
end

if set -q _flag_vault
    set VAULT $_flag_vault
end

echo "🔐 Discovering EKS clusters from 1Password vault: ${VAULT}"
echo ""

# Get all EKS items from 1Password (items starting with "EKS-")
# Using op item list with jq to filter and format
CLUSTERS=$(op item list --vault "${VAULT}" --format json | jq -r '.[] | select(.title | startswith("EKS-")) | .title')

if [ -z "$CLUSTERS" ]; then
    echo "❌ No EKS clusters found in vault '${VAULT}'"
    echo "   Ensure cluster items are named with 'EKS-' prefix (e.g., EKS-development-cluster-name)"
    exit 1
fi

# Count clusters
CLUSTER_COUNT=$(echo "$CLUSTERS" | wc -l)
echo "📋 Found ${CLUSTER_COUNT} EKS cluster(s):"
echo ""

# Display clusters in a table format
printf "%-40s %-20s %-20s\n" "CLUSTER ITEM" "ENVIRONMENT" "STATUS"
printf "%-40s %-20s %-20s\n" "----------------------------------------" "--------------------" "--------------------"

for CLUSTER_ITEM in $CLUSTERS; do
    # Extract environment from item name (e.g., "EKS-development-cluster" -> "development")
    ENVIRONMENT=$(echo "$CLUSTER_ITEM" | sed 's/^EKS-//' | cut -d'-' -f1)
    
    if [ "$LIST_ONLY" = true ]; then
        printf "%-40s %-20s %-20s\n" "$CLUSTER_ITEM" "$ENVIRONMENT" "available"
    else
        printf "%-40s %-20s %-20s\n" "$CLUSTER_ITEM" "$ENVIRONMENT" "pending"
    fi
done

echo ""

# If list only, exit here
if [ "$LIST_ONLY" = true ]; then
    echo "ℹ️  Run without --list to configure all clusters"
    exit 0
fi

# Check AWS SSO session before proceeding
echo "🔑 Checking AWS SSO session..."
if ! aws sts get-caller-identity &>/dev/null; then
    echo "⚠️  AWS session expired or not configured."
    echo "   Please run: aws sso login --profile <your-profile>"
    echo "   Then re-run this script."
    exit 1
fi

echo "✅ AWS session valid"
echo ""

# Configure each cluster
echo "⚙️  Configuring kubeconfig for all clusters..."
echo ""

SUCCESS_COUNT=0
FAIL_COUNT=0

for CLUSTER_ITEM in $CLUSTERS; do
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📡 Configuring: ${CLUSTER_ITEM}"
    
    # Get cluster details from 1Password
    CLUSTER_NAME=$(op read "op://${VAULT}/${CLUSTER_ITEM}/cluster_name" 2>/dev/null) || true
    CLUSTER_REGION=$(op read "op://${VAULT}/${CLUSTER_ITEM}/cluster_region" 2>/dev/null) || true
    
    if [ -z "$CLUSTER_NAME" ] || [ -z "$CLUSTER_REGION" ]; then
        echo "   ❌ Failed to retrieve cluster details (cluster_name or cluster_region missing)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi
    
    # Extract environment for context alias
    ENVIRONMENT=$(echo "$CLUSTER_ITEM" | sed 's/^EKS-//' | cut -d'-' -f1)
    CONTEXT_ALIAS="${ENVIRONMENT}-${CLUSTER_NAME}"
    
    echo "   Name: ${CLUSTER_NAME}"
    echo "   Region: ${CLUSTER_REGION}"
    echo "   Context: ${CONTEXT_ALIAS}"
    
    # Update kubeconfig
    if aws eks update-kubeconfig \
        --region "${CLUSTER_REGION}" \
        --name "${CLUSTER_NAME}" \
        --alias "${CONTEXT_ALIAS}" 2>/dev/null; then
        echo "   ✅ Successfully configured"
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        echo "   ❌ Failed to configure (check AWS permissions or cluster availability)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "   ✅ Configured: ${SUCCESS_COUNT}"
echo "   ❌ Failed: ${FAIL_COUNT}"
echo ""

# Show available contexts
echo "📋 Available kubectl contexts:"
kubectl config get-contexts
echo ""

# Set default context if only one cluster was configured
if [ "$SUCCESS_COUNT" -eq 1 ]; then
    FIRST_CONTEXT=$(kubectl config get-contexts -o name | head -1)
    kubectl config use-context "$FIRST_CONTEXT"
    echo "🎯 Default context set to: ${FIRST_CONTEXT}"
else
    echo "💡 Tip: Switch contexts with:"
    echo "   kubectl config use-context <context-name>"
    echo "   kubectl ctx  (if using kubectx plugin)"
fi

echo ""
echo "✅ Setup complete!"