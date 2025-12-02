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

echo "🔐 Discovering EKS clusters from 1Password vault: $VAULT"
echo ""

# Get all EKS items from 1Password (items starting with "EKS-")
# Using op item list with jq to filter and format
set -l CLUSTERS (op item list --vault "$VAULT" --format json | jq -r '.[] | select(.title | startswith("EKS-")) | .title')

if test -z "$CLUSTERS"
    echo "❌ No EKS clusters found in vault '$VAULT'"
    echo "   Ensure cluster items are named with 'EKS-' prefix (e.g., EKS-development-cluster-name)"
    exit 1
end

# Count clusters
set -l CLUSTER_COUNT (count $CLUSTERS)
echo "📋 Found $CLUSTER_COUNT EKS cluster(s):"
echo ""

# Display clusters in a table format
printf "%-40s %-20s %-20s\n" "CLUSTER ITEM" "ENVIRONMENT" "STATUS"
printf "%-40s %-20s %-20s\n" "----------------------------------------" "--------------------" "--------------------"

for CLUSTER_ITEM in $CLUSTERS
    # Extract environment from item name (e.g., "EKS-development-cluster" -> "development")
    set -l ENVIRONMENT (echo "$CLUSTER_ITEM" | sed 's/^EKS-//' | cut -d'-' -f1)
    
    if test "$LIST_ONLY" = true
        printf "%-40s %-20s %-20s\n" "$CLUSTER_ITEM" "$ENVIRONMENT" "available"
    else
        printf "%-40s %-20s %-20s\n" "$CLUSTER_ITEM" "$ENVIRONMENT" "pending"
    end
end

echo ""

# If list only, exit here
if test "$LIST_ONLY" = true
    echo "ℹ️  Run without --list to configure all clusters"
    exit 0
end

# Check AWS SSO session before proceeding
echo "🔑 Checking AWS SSO session..."
if not aws sts get-caller-identity &>/dev/null
    echo "⚠️  AWS session expired or not configured."
    echo "   Please run: aws sso login --profile <your-profile>"
    echo "   Then re-run this script."
    exit 1
end

echo "✅ AWS session valid"
echo ""

# Configure each cluster
echo "⚙️  Configuring kubeconfig for all clusters..."
echo ""

set -l SUCCESS_COUNT 0
set -l FAIL_COUNT 0

for CLUSTER_ITEM in $CLUSTERS
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📡 Configuring: $CLUSTER_ITEM"
    
    # Get cluster details from 1Password
    set -l CLUSTER_NAME (op read "op://$VAULT/$CLUSTER_ITEM/cluster_name" 2>/dev/null; or true)
    set -l CLUSTER_REGION (op read "op://$VAULT/$CLUSTER_ITEM/cluster_region" 2>/dev/null; or true)
    
    if test -z "$CLUSTER_NAME" -o -z "$CLUSTER_REGION"
        echo "   ❌ Failed to retrieve cluster details (cluster_name or cluster_region missing)"
        set FAIL_COUNT (math $FAIL_COUNT + 1)
        continue
    end
    
    # Extract environment for context alias
    set -l ENVIRONMENT (echo "$CLUSTER_ITEM" | sed 's/^EKS-//' | cut -d'-' -f1)
    set -l CONTEXT_ALIAS "$ENVIRONMENT-$CLUSTER_NAME"
    
    echo "   Name: $CLUSTER_NAME"
    echo "   Region: $CLUSTER_REGION"
    echo "   Context: $CONTEXT_ALIAS"
    
    # Update kubeconfig
    if aws eks update-kubeconfig \
        --region "$CLUSTER_REGION" \
        --name "$CLUSTER_NAME" \
        --alias "$CONTEXT_ALIAS" 2>/dev/null
        echo "   ✅ Successfully configured"
        set SUCCESS_COUNT (math $SUCCESS_COUNT + 1)
    else
        echo "   ❌ Failed to configure (check AWS permissions or cluster availability)"
        set FAIL_COUNT (math $FAIL_COUNT + 1)
    end
end

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "   ✅ Configured: $SUCCESS_COUNT"
echo "   ❌ Failed: $FAIL_COUNT"
echo ""

# Show available contexts
echo "📋 Available kubectl contexts:"
kubectl config get-contexts
echo ""

# Set default context if only one cluster was configured
if test $SUCCESS_COUNT -eq 1
    set -l FIRST_CONTEXT (kubectl config get-contexts -o name | head -1)
    kubectl config use-context "$FIRST_CONTEXT"
    echo "🎯 Default context set to: $FIRST_CONTEXT"
else
    echo "💡 Tip: Switch contexts with:"
    echo "   kubectl config use-context <context-name>"
    echo "   kubectl ctx  (if using kubectx plugin)"
end

echo ""
echo "✅ Setup complete!"