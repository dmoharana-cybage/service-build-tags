#!/bin/bash

# USAGE INSTRUCTIONS
# ------------------
# This script displays running Kubernetes services with their image tags, status, and age.
#
# Prerequisites:
# 1. kubectl must be installed and configured
# 2. jq must be installed (brew install jq on macOS)
# 3. You must have access to the Kubernetes cluster
# 4. kubectl context should be set to the desired cluster
#
# To run:
# 1. Make the script executable: chmod +x get-build-tags.sh
# 2. Run the script: ./get-build-tags.sh
#
# The script will fetch data from the 'default' namespace by default.
# To change namespace, modify line 26 (replace 'default' with your namespace).

# Debug: Check if kubectl and jq are available and executable
echo "Debug: Checking kubectl at $(which kubectl)..."
if [ ! -x "$(which kubectl)" ]; then
    echo "Error: kubectl not found or not executable"
    exit 1
fi

echo "Debug: Checking jq at $(which jq)..."  
if [ ! -x "$(which jq)" ]; then
    echo "Error: jq not found or not executable"
    exit 1
fi

echo "Debug: Testing cluster connection..."
if ! kubectl cluster-info >/dev/null 2>&1; then
    echo "Error: Cannot connect to Kubernetes cluster"
    exit 1
fi

echo "Fetching Kubernetes services info from 'default' namespace..."

# Function: convert timestamp to Lens-style age
to_age() {
  ts="$1"
  if date --version >/dev/null 2>&1; then
    creation_ts=$(date -d "$ts" +%s)
  else
    creation_ts=$(date -j -f "%Y-%m-%dT%H:%M:%SZ" "$ts" +%s)
  fi
  now=$(date +%s)
  diff=$((now - creation_ts))
  if [ $diff -lt 60 ]; then
    echo "${diff}s"
  elif [ $diff -lt 3600 ]; then
    echo "$((diff/60))m"
  elif [ $diff -lt 86400 ]; then
    echo "$((diff/3600))h"
  elif [ $diff -lt 31536000 ]; then
    echo "$((diff/86400))d"
  else
    echo "$((diff/31536000))y"
  fi
}
 
# Print headers
printf "%-40s %-50s %-12s %-8s\n" "SERVICE" "TAG" "STATUS" "AGE"
printf "%-40s %-50s %-12s %-8s\n" "-------" "---" "------" "---"

# Get current time once
current_epoch=$(date +%s)

# Fetch pods and process them
kubectl get pods -n default -o json | jq -r '
  .items[] 
  | select(.status.phase=="Running")
  | [
      (.spec.containers[0].image | split("/")[-1] | split(":")[0]),
      (.spec.containers[0].image | split("/")[-1] | split(":")[1] // "latest"),
      .status.phase,
      .metadata.creationTimestamp
    ]
  | @tsv
' | while IFS=$'\t' read -r service tag status timestamp; do
    
    # Calculate age - try GNU date (Linux) first, then BSD date (macOS)
    if creation_epoch=$(date -d "$timestamp" +%s 2>/dev/null); then
        # GNU date (Linux)
        age_seconds=$((current_epoch - creation_epoch))
    elif creation_epoch=$(date -j -f "%Y-%m-%dT%H:%M:%SZ" "$timestamp" +%s 2>/dev/null); then
        # BSD date (macOS)
        age_seconds=$((current_epoch - creation_epoch))
    else
        age="unknown"
        printf "%-40s %-50s %-12s %-8s\n" "$service" "$tag" "$status" "$age"
        continue
    fi
    
    # Format age
    if [ $age_seconds -lt 60 ]; then
        age="${age_seconds}s"
    elif [ $age_seconds -lt 3600 ]; then
        age="$((age_seconds / 60))m"
    elif [ $age_seconds -lt 86400 ]; then
        age="$((age_seconds / 3600))h"
    elif [ $age_seconds -lt 31536000 ]; then
        age="$((age_seconds / 86400))d"
    else
        age="$((age_seconds / 31536000))y"
    fi
    
    # Output formatted line
    printf "%-40s %-50s %-12s %-8s\n" "$service" "$tag" "$status" "$age"
done | sort
