#!/usr/bin/env bash
# LifeLink AI - Debug & Troubleshooting Script
# Usage: ./lifelink-debug.sh [--network] [--volumes] [--containers] [--logs] [--debug]
# Description: Troubleshoot LifeLink AI deployment issues

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.yml"

# Color output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n=== LifeLink AI - Debug & Troubleshooting ==="
}

print_info() {
    echo -e "$1"
}

print_success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Check Docker environment
check_docker_env() {
    echo -e "\n--- Docker Environment ---"
    if command -v docker &>/dev/null; then
        print_success "Docker is installed: $(docker --version)"
    else
        print_error "Docker is not installed"
    fi
    
    if docker compose version &>/dev/null 2>&1 || docker-compose version &>/dev/null 2>&1; then
        print_success "Docker Compose is available"
    else
        print_error "Docker Compose is not available"
    fi
}

# Check network connectivity
check_network() {
    echo -e "\n--- Network Connectivity ---"
    
    # Check if custom bridge network exists
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        local network_name
        network_name=$(grep -o 'lifelink[^ ]*' "$PROJECT_DIR/$COMPOSE_FILE" | head -1)
        if [[ -n "$network_name" ]]; then
            if docker network ls --format "{{.Name}}" | grep -q "$network_name"; then
                print_success "Custom network '$network_name' exists"
            else
                print_error "Custom network '$network_name' not found"
                print_info "Run: docker compose up -d to create networks"
            fi
        fi
        
        # Test connectivity between services
        print_info "Testing service connectivity..."
        cd "$PROJECT_DIR"
        docker compose ps --filter "status=running" --format "{{.Name}}" 2>/dev/null | while read -r container; do
            # Extract just the service name (remove _1 suffix if present)
            local service_name
            service_name=$(echo "$container" | sed 's/_[0-9]*.*//')
            if [[ -n "$service_name" ]]; then
                print_info "  Container: $service_name - running"
            fi
        done
    fi
}

# Check volumes
check_volumes() {
    echo -e "\n--- Volume Status ---"
    
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        echo "Defined volumes:"
        docker compose config --volumes 2>/dev/null | grep ":" || echo "  No volumes defined"
        
        echo "Volume listings:"
        docker volume ls --filter "label=com.docker.compose.project=lifelink" 2>/dev/null || \
        docker volume ls 2>/dev/null | head -10 || echo "  Could not list volumes"
    else
        echo "No docker-compose.yml found"
    fi
}

# Check container ports and ports
check_ports() {
    echo -e "\n--- Port Availability ---"
    
    # Common ports for LifeLink AI
    declare -A port_services
    port_services=( ["80"]="Nginx HTTP" ["443"]="Nginx HTTPS" ["8000"]="Backend API" ["3000"]="Frontend" ["5432"]="PostgreSQL" ["6379"]="Redis" ["9000"]="MinIO API" ["9001"]="MinIO Console" )
    
    for port in "${!port_services[@]}"; do
        if ss -tlnp "sport = :$port" >/dev/null 2>&1; then
            print_success "Port $port: OPEN (${port_services[$port]})"
        else
            print_error "Port $port: CLOSED (${port_services[$port]})"
        fi
    done
}

# Check service health
check_health() {
    echo -e "\n--- Service Health Checks ---"
    
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        echo "Service health status:"
        docker compose ps --format "{{.Name}}: {{.Status}}" 2>/dev/null || echo "Could not determine health"
        
        # Check individual health status
        echo ""
        echo "Health check details:"
        docker inspect --format='{{.State.Health.Status}}' $(docker compose ps -q 2>/dev/null | head -1) 2>/dev/null || echo "  Health status unavailable"
    else
        echo "No docker-compose.yml found"
    fi
}

# Check logs for errors
check_logs_debug() {
    echo -e "\n--- Recent Logs (last 50 lines) ---"
    
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        echo "=== All Services ==="
        docker compose logs --tail=50 2>/dev/null || echo "Could not retrieve logs"
        
        echo ""
        echo "=== Backend ==="
        docker compose logs --tail=20 backend 2>/dev/null || echo "Backend logs unavailable"
        
        echo ""
        echo "=== Nginx ==="
        docker compose logs --tail=20 nginx 2>/dev/null || echo "Nginx logs unavailable"
    else
        echo "No docker-compose.yml found"
        # Fallback to docker ps logs
        docker logs $(docker ps -q --filter "name=lifelink" 2>/dev/null | head -5) 2>/dev/null || echo "Could not retrieve logs"
    fi
}

# Fix common issues
fix_common_issues() {
    echo -e "\n--- Common Fixes ---"
    
    # Restart all services
    print_info "Option: Restart all services (docker compose down && docker compose up -d)"
    
    # Clear docker compose cache
    print_info "Option: Clear caches: rm -rf .venv/.pytest_cache .ruff_cache"
    
    # Reset volumes (WARNING)
    print_warning "Option: Reset data: docker compose down -v (will lose all data)"
}

main() {
    local check_network=false
    local check_volumes=false
    local check_ports=false
    local check_health=false
    local check_logs=false
    local fix=false
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --network) check_network=true ;;
            --volumes) check_volumes=true ;;
            --ports) check_ports=true ;;
            --health) check_health=true ;;
            --logs) check_logs=true ;;
            --debug) fix=true ;;
            *) echo "Unknown option: $1"; exit 1 ;;
        esac
        shift
    done
    
    # If no specific options, run all
    if [[ $# -eq 0 ]]; then
        check_network=true
        check_volumes=true
        check_ports=true
        check_health=true
        check_logs=true
    fi
    
    print_header
    echo "System: $(uname -a)"
    echo "Date: $(date)"
    echo "========================================="
    
    if [[ "$check_network" == true ]]; then
        check_network
    fi
    
    if [[ "$check_volumes" == true ]]; then
        check_volumes
    fi
    
    if [[ "$check_ports" == true ]]; then
        check_ports
    fi
    
    if [[ "$check_health" == true ]]; then
        check_health
    fi
    
    if [[ "$check_logs" == true ]]; then
        check_logs_debug
    fi
    
    if [[ "$fix" == true ]]; then
        fix_common_issues
    fi
    
    echo -e "\n========================================="
    echo "Debug troubleshooting complete"
    echo "========================================="
}

main "$@"