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
 
# Fetch Running pods and prepare data
kubectl get pods -n default -o json \
| jq -r '.items[]
    | select(.status.phase=="Running")
    | {
        service: (.spec.containers[].image | split("/")[-1] | split(":")[0]),
        tag: (.spec.containers[].image | split("/")[-1] | split(":")[1]),
        status: .status.phase,
        age: .metadata.creationTimestamp
      }
    | "\(.service)@@\(.tag)@@\(.status)@@\(.age)"' \
| sort \
| awk -F'@@' '
{
  key = $1 $2 $3       # BSD awk: concatenate
  services[key] = $1 "@@" $2 "@@" $3 "@@" $4
}
END {
  printf "%-40s %-50s %-12s %-8s\n", "SERVICE", "TAG", "STATUS", "AGE"
  printf "%-40s %-50s %-12s %-8s\n", "-------", "---", "------", "---"
  
  # Get current time once
  "date -u +%s" | getline now
  
  # Create array to store service data for sorting
  n = 0
  for (svc in services) {
    split(services[svc], fields, "@@")
    age_ts = fields[4]
    
    # Parse the ISO timestamp to epoch seconds (UTC)
    # Kubernetes timestamps are in UTC format like "2024-09-19T14:30:15Z"
    gsub(/Z$/, "", age_ts)  # Remove Z if present
    gsub(/T/, " ", age_ts)  # Replace T with space
    
    # Convert to epoch time using UTC
    cmd = "date -u -j -f \"%Y-%m-%d %H:%M:%S\" \"" age_ts "\" \"+%s\" 2>/dev/null"
    cmd | getline creation_ts
    close(cmd)
    
    if (creation_ts == "" || creation_ts == 0) {
      # Fallback method for GNU date (Linux)
      cmd2 = "date -u -d \"" fields[4] "\" \"+%s\" 2>/dev/null"
      cmd2 | getline creation_ts
      close(cmd2)
    }
    
    if (creation_ts == "" || creation_ts == 0) creation_ts = now
    
    diff = now - creation_ts
    if (diff < 0) diff = 0
    
    if (diff < 60) age = diff "s"
    else if (diff < 3600) age = int(diff/60) "m"
    else if (diff < 86400) age = int(diff/3600) "h"
    else if (diff < 31536000) age = int(diff/86400) "d"
    else age = int(diff/31536000) "y"
    
    # Store data with service name as sort key
    output_lines[++n] = fields[1] "@@" fields[2] "@@" fields[3] "@@" age
  }
  
  # Manual bubble sort by service name (compatible with all awk versions)
  for (i = 1; i <= n-1; i++) {
    for (j = i+1; j <= n; j++) {
      split(output_lines[i], fields_i, "@@")
      split(output_lines[j], fields_j, "@@")
      if (fields_i[1] > fields_j[1]) {
        temp = output_lines[i]
        output_lines[i] = output_lines[j]
        output_lines[j] = temp
      }
    }
  }
  
  # Print sorted results
  for (i = 1; i <= n; i++) {
    split(output_lines[i], fields, "@@")
    printf "%-40s %-50s %-12s %-8s\n", fields[1], fields[2], fields[3], fields[4]
  }
}'
