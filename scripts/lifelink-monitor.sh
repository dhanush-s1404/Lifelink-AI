#!/usr/bin/env bash
# LifeLink AI - Server Monitoring Script
# Usage: ./lifelink-monitor.sh [--cpu] [--ram] [--disk] [--containers] [--logs]
# Description: Comprehensive server health monitoring for LifeLink AI

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.yml"

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    local status="$1"
    local message="$2"
    if [[ "$status" == "ok" ]]; then
        echo -e "${GREEN}[OK]${NC} $message"
    elif [[ "$status" == "warn" ]]; then
        echo -e "${YELLOW}[WARN]${NC} $message"
    elif [[ "$status" == "critical" ]]; then
        echo -e "${RED}[CRITICAL]${NC} $message"
    fi
}

check_disk_space() {
    echo -e "\n=== Disk Space ==="
    df -h / | tail -1 | awk '{print "Used: "$5" ("$3" used of "$2" total), Avail: "$4" available"}'
    
    # Check if disk usage is above 80%
    usage=$(df / | tail -1 | awk '{print $5}' | tr -d '%')
    if [[ "$usage" -ge 80 ]]; then
        print_status "critical" "Disk usage above 80%: ${usage}%"
    elif [[ "$usage" -ge 60 ]]; then
        print_status "warn" "Disk usage above 60%: ${usage}%"
    else
        print_status "ok" "Disk usage: ${usage}%"
    fi
}

check_container_health() {
    echo -e "\n=== Container Health Status ==="
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        docker compose ps --format "{{.Name}} {{.Status}}" 2>/dev/null || echo "Docker compose not available"
    else
        echo "No docker-compose.yml found in $PROJECT_DIR"
        # Fallback: check running containers
        docker ps --format "{{.Name}} {{.Status}}" 2>/dev/null || echo "Docker not available"
    fi
}

check_cpu_ram() {
    echo -e "\n=== CPU & RAM Usage ==="
    
    # CPU usage
    cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | tr -d '%')
    if [[ -n "$cpu_usage" ]]; then
        if (( $(echo "$cpu_usage > 80" | bc -l) 2>/dev/null )) || (( $(echo "$cpu_usage > 80" | head -1) 2>/dev/null )); then
            print_status "critical" "CPU usage high: ${cpu_usage}%"
        elif (( $(echo "$cpu_usage > 60" | bc -l) 2>/dev/null )) || (( $(echo "$cpu_usage > 60" | head -1) 2>/dev/null )); then
            print_status "warn" "CPU usage moderate: ${cpu_usage}%"
        else
            print_status "ok" "CPU usage: ${cpu_usage}%"
        fi
    else
        echo -e "CPU usage: unable to determine${NC}"
    fi
    
    # RAM usage
    total_ram=$(free -m | awk 'NR==2 {print $2}')
    used_ram=$(free -m | awk 'NR==2 {print $3}')
    ram_usage_percent=$((used_ram * 100 / total_ram))
    
    if [[ "$ram_usage_percent" -ge 80 ]]; then
        print_status "critical" "RAM usage high: ${ram_usage_percent}% (used ${used_ram}MB of ${total_ram}MB)"
    elif [[ "$ram_usage_percent" -ge 60 ]]; then
        print_status "warn" "RAM usage moderate: ${ram_usage_percent}% (used ${used_ram}MB of ${total_ram}MB)"
    else
        print_status "ok" "RAM usage: ${ram_usage_percent}% (used ${used_ram}MB of ${total_ram}MB)"
    fi
}

check_container_ports() {
    echo -e "\n=== Port Availability ==="
    declare -a ports=("80:80" "8000:8000" "3000:3000" "5432:5432" "6379:6379" "9000:9000" "9001:9001")
    
    for port_mapping in "${ports[@]}"; do
        host_port="${port_mapping%%:*}"
        container_port="${port_mapping##*:}"
        
        if ss -tlnp "sport = :$host_port" >/dev/null 2>&1; then
            print_status "ok" "Port $host_port: OPEN"
        else
            print_status "critical" "Port $host_port: CLOSED"
        fi
    done
}

check_service_status() {
    echo -e "\n=== Service Status (Docker) ==="
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        cd "$PROJECT_DIR"
        docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || echo "Could not get service status"
    else
        echo "No docker-compose.yml found"
    fi
}

check_logs_errors() {
    echo -e "\n=== Recent Error Logs ==="
    local backend_log="$PROJECT_DIR/backend/backend-server.log"
    local frontend_log="$PROJECT_DIR/frontend/.next/logs/error.log" 2>/dev/null
    
    if [[ -f "$backend_log" ]]; then
        echo -e "\n--- Backend Errors (last 5 lines) ---"
        tail -n 5 "$backend_log" 2>/dev/null | grep -i "error\|fail\|exception" || echo "No errors found"
    else
        echo "Backend log not found: $backend_log"
    fi
    
    if [[ -f "$PROJECT_DIR/nginx/nginx.conf" ]]; then
        echo -e "\n--- Nginx Configuration Check ---"
        if nginx -t 2>&1; then
            print_status "ok" "Nginx configuration is valid"
        else
            print_status "critical" "Nginx configuration has errors"
        fi
    fi
}

main() {
    local check_cpu=false
    local check_ram=false
    local check_disk=false
    local check_containers=false
    local check_logs=false
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --cpu) check_cpu=true ;;
            --ram) check_ram=true ;;
            --disk) check_disk=true ;;
            --containers) check_containers=true ;;
            --logs) check_logs=true ;;
            --all) check_cpu=true; check_ram=true; check_disk=true; check_containers=true; check_logs=true ;;
            *) echo "Unknown option: $1"; exit 1 ;;
        esac
        shift
    done
    
    # If no specific checks requested, run all
    if [[ $# -eq 0 ]]; then
        check_cpu=true
        check_ram=true
        check_disk=true
        check_containers=true
        check_logs=true
    fi
    
    echo "========================================="
    echo "LifeLink AI - Server Monitoring"
    echo "========================================="
    echo "Date: $(date)"
    echo "Host: $(hostname)"
    echo "========================================="
    
    if [[ "$check_cpu" == true ]]; then
        check_cpu_ram
    fi
    
    if [[ "$check_ram" == true ]]; then
        # Already included in check_cpu_ram, skip separate call
        :
    fi
    
    if [[ "$check_disk" == true ]]; then
        check_disk_space
    fi
    
    if [[ "$check_containers" == true ]]; then
        check_container_health
        check_container_ports
        check_service_status
    fi
    
    if [[ "$check_logs" == true ]]; then
        check_logs_errors
    fi
    
    echo -e "\n========================================="
    echo "Monitoring complete"
    echo "========================================="
}

main "$@"