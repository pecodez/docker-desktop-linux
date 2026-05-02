#!/bin/bash

# --- Color & Style Constants ---
BOLD='\033[1m'
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
RESET='\033[0m'

# Semantic Combinations
ERROR="${BOLD}${RED}"
SUCCESS="${BOLD}${GREEN}"
WARN="${BOLD}${YELLOW}"
INFO="${BOLD}${BLUE}"

# --- Pre-flight Checks ---
if ! command -v yq &> /dev/null; then
    echo -e "${ERROR}Error: 'yq' is not installed.${RESET}"
    echo "This wrapper requires 'yq' to manage resource allocations."
    echo "Install it via: 'sudo snap install yq' or 'brew install yq'"
    exit 1
fi

# Configuration Paths
GLOBAL_CONF="$HOME/.docker/resource-defaults.yml"
PROJECT_CONF="./docker-compose-resources.yml"
OVERRIDE_FILE=".auto_resources.tmp.yml"

# --- 1. Establish Baseline Defaults ---
# Defaults if no files exist
G_CPU=$(yq '.cpu_limit // "0.5"' "$GLOBAL_CONF" 2>/dev/null || echo "0.5")
G_MEM=$(yq '.mem_limit // "512M"' "$GLOBAL_CONF" 2>/dev/null || echo "512M")

# --- 2. Project-Wide Defaults (Override Global) ---
P_CPU=$(yq ".cpu_limit // \"$G_CPU\"" "$PROJECT_CONF" 2>/dev/null || echo "$G_CPU")
P_MEM=$(yq ".mem_limit // \"$G_MEM\"" "$PROJECT_CONF" 2>/dev/null || echo "$G_MEM")

# --- 3. Execution Logic ---
if [ -f "docker-compose.yml" ] || [ -f "docker-compose.yaml" ]; then
    SERVICES=$(docker compose config --services 2>/dev/null)
    
    if [ ! -z "$SERVICES" ]; then
        echo "services:" > "$OVERRIDE_FILE"
        echo -e "${INFO}--- Docker Resource Allocation ---${RESET}"

        for SERVICE in $SERVICES; do
            # Check for Service-Specific Overrides in the project file
            S_CPU=$(yq ".services.\"$SERVICE\".cpu_limit // \"$P_CPU\"" "$PROJECT_CONF" 2>/dev/null || echo "$P_CPU")
            S_MEM=$(yq ".services.\"$SERVICE\".mem_limit // \"$P_MEM\"" "$PROJECT_CONF" 2>/dev/null || echo "$P_MEM")

            # Log the allocation with semantic colors
            echo -e "  ${SUCCESS}✔${RESET} $SERVICE: ${WARN}CPU: $S_CPU, MEM: $S_MEM${RESET}"

            # Append to override file
            cat <<EOF >> "$OVERRIDE_FILE"
  $SERVICE:
    deploy:
      resources:
        limits:
          cpus: '$S_CPU'
          memory: $S_MEM
EOF
        done
        echo -e "${INFO}----------------------------------${RESET}"

        # Run modern docker compose with the merged config
        docker compose -f docker-compose.yml -f "$OVERRIDE_FILE" "$@"
        
        # Immediate cleanup
        rm "$OVERRIDE_FILE"
    else
        docker compose "$@"
    fi
else
    # Fallback for non-compose commands (version, help, etc.)
    docker compose "$@"
fi
