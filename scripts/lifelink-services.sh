#!/usr/bin/env bash
# LifeLink AI - Service Management Script
# Usage: ./lifelink-services.sh [start|stop|restart|status|logs] [service]
# Description: Manage LifeLink AI services via Docker Compose

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.yml"

# Color output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n=== LifeLink AI Services ==="
}

print_success() {
    echo -e "${GREEN}$1${NC}"
}

print_info() {
    echo -e "$1"
}

# Check if docker compose is available
check_docker_compose() {
    if ! command -v docker compose &>/dev/null && ! command -v docker-compose &>/dev/null; then
        print_error "Docker Compose is not installed or not in PATH"
        exit 1
    fi
}

# Start services
services_start() {
    print_header
    print_info "Starting LifeLink AI services..."
    
    if [[ -n "${2:-}" && "$2" != "all" ]]; then
        # Start specific service
        print_info "Starting service: $2"
        cd "$PROJECT_DIR"
        if docker compose up -d "$2" 2>&1; then
            print_success "Service '$2' started successfully"
        else
            print_error "Failed to start service '$2'"
            exit 1
        fi
    else
        # Start all services
        print_info "Starting all LifeLink AI services..."
        cd "$PROJECT_DIR"
        if docker compose up -d --build 2>&1; then
            print_success "All services started successfully"
        else
            print_error "Failed to start all services"
            exit 1
        fi
    fi
    
    # Wait for healthy services
    print_info "Waiting for services to become healthy..."
    cd "$PROJECT_DIR"
    docker compose ps --filter "status=healthy" 2>/dev/null || true
}

# Stop services
services_stop() {
    print_header
    print_info " stopping LifeLink AI services..."
    
    if [[ -n "${2:-}" && "$2" != "all" ]]; then
        print_info "Stopping service: $2"
        cd "$PROJECT_DIR"
        if docker compose stop "$2" 2>&1; then
            print_success "Service '$2' stopped successfully"
        else
            print_error "Failed to stop service '$2'"
            exit 1
        fi
    else
        print_info "Stopping all LifeLink AI services..."
        cd "$PROJECT_DIR"
        if docker compose down 2>&1; then
            print_success "All services stopped successfully"
        else
            print_error "Failed to stop all services"
            exit 1
        fi
    fi
}

# Restart services
services_restart() {
    print_header
    print_info "Restarting LifeLink AI services..."
    
    if [[ -n "${2:-}" && "$2" != "all" ]]; then
        print_info "Restarting service: $2"
        cd "$PROJECT_DIR"
        if docker compose restart "$2" 2>&1; then
            print_success "Service '$2' restarted successfully"
        else
            print_error "Failed to restart service '$2'"
            exit 1
        fi
    else
        print_info "Restarting all LifeLink AI services..."
        cd "$PROJECT_DIR"
        if docker compose down && docker compose up -d --build 2>&1; then
            print_success "All services restarted successfully"
        else
            print_error "Failed to restart all services"
            exit 1
        fi
    fi
}

# Service status
services_status() {
    print_header
    print_info "LifeLink AI Service Status:"
    
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        docker compose ps 2>/dev/null || echo "Could not retrieve status"
    else
        echo "No docker-compose.yml found in $PROJECT_DIR"
        # Fallback: check docker ps
        docker ps --format "table {{.Name}}\t{{.Status}}" 2>/dev/null || echo "Docker not available"
    fi
}

# Service logs
service_logs() {
    print_header
    
    if [[ -n "${2:-}" && "$2" != "all" ]]; then
        print_info "Showing logs for: $2"
        cd "$PROJECT_DIR"
        docker compose logs -f "$2" 2>&1
    else
        print_info "Showing all services logs..."
        cd "$PROJECT_DIR"
        docker compose logs -f 2>&1
    fi
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

main() {
    check_docker_compose
    
    if [[ $# -lt 1 ]]; then
        echo "Usage: $0 {start|stop|restart|status|logs} [service_name]"
        echo "       $0 start all     - Start all services"
        echo "       $0 stop all      - Stop all services"
        echo "       $0 restart all   - Restart all services"
        exit 1
    fi
    
    local action="$1"
    local target="${2:-all}"
    
    case "$action" in
        start) services_start "$target" ;;
        stop) services_stop "$target" ;;
        restart) services_restart "$target" ;;
        status) services_status ;;
        logs) service_logs "$target" ;;
        *) echo "Unknown action: $action"; exit 1 ;;
    esac
}

main "$@"