#!/usr/bin/env bash
# LifeLink AI - Backup Script
# Usage: ./lifelink-backup.sh [--postgres] [--minio] [--all] [--dir /backup/directory]
# Description: Backup PostgreSQL database and MinIO object storage for LifeLink AI

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="docker-compose.yml"

# Color output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Default backup directory
BACKUP_DIR="${LIFELINK_BACKUP_DIR:-$PROJECT_DIR/backups}"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
OPTIONS=()

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --postgres) OPTIONS+=("postgres") ;;
        --minio) OPTIONS+=("minio") ;;
        --all) OPTIONS=("postgres" "minio") ;;
        --dir) BACKUP_DIR="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
    shift
done

# If no options specified, default to all
if [[ ${#OPTIONS[@]} -eq 0 ]]; then
    OPTIONS=("postgres" "minio")
fi

echo "========================================="
echo "LifeLink AI - Backup Operation"
echo "========================================="
echo "Timestamp: $TIMESTAMP"
echo "Backup directory: $BACKUP_DIR"
echo "========================================="

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# PostgreSQL backup
backup_postgres() {
    echo -e "\n--- PostgreSQL Backup ---"
    
    # Check if postgres container is running
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        local pg_status
        pg_status=$(docker compose -f "$PROJECT_DIR/$COMPOSE_FILE" ps --filter "name=postgres" --format "{{.Status}}" 2>/dev/null || echo "unknown")
        
        if echo "$pg_status" | grep -q "Up"; then
            local backup_file="$BACKUP_DIR/postgres_lifelink_$TIMESTAMP.sql"
            
            echo "Creating PostgreSQL backup..."
            docker compose -f "$PROJECT_DIR/$COMPOSE_FILE" exec -T postgres \
                pg_dump -U "${POSTGRES_USER:-lifelink}" -d "${POSTGRES_DB:-lifelink}" > "$backup_file" 2>&1
            
            if [[ -f "$backup_file" ]]; then
                local file_size
                file_size=$(du -h "$backup_file" | cut -f1)
                print_success "PostgreSQL backup created: $backup_file ($file_size)"
                
                # Compress the backup
                gzip -f "$backup_file"
                print_success "PostgreSQL backup compressed: ${backup_file}.gz"
            else
                print_error "Failed to create PostgreSQL backup"
                return 1
            fi
        else
            print_error "PostgreSQL container is not running"
            return 1
        fi
    else
        echo "No docker-compose.yml found, trying direct connection..."
        # Fallback: try direct pg_dump if postgres is running locally
        if pg_isready -q 2>/dev/null; then
            local backup_file="$BACKUP_DIR/postgres_lifelink_$TIMESTAMP.sql"
            pg_dump -U "${POSTGRES_USER:-lifelink}" -d "${POSTGRES_DB:-lifelink}" > "$backup_file" 2>&1
            if [[ -f "$backup_file" ]]; then
                gzip -f "$backup_file"
                print_success "PostgreSQL backup created (direct): ${backup_file}.gz"
            else
                print_error "Failed to create PostgreSQL backup (direct)"
                return 1
            fi
        else
            print_error "PostgreSQL is not available for backup"
            return 1
        fi
    fi
}

# MinIO backup
backup_minio() {
    echo -e "\n--- MinIO Backup ---"
    
    # Check if minio container is running
    if [[ -f "$PROJECT_DIR/$COMPOSE_FILE" ]]; then
        local minio_status
        minio_status=$(docker compose -f "$PROJECT_DIR/$COMPOSE_FILE" ps --filter "name=minio" --format "{{.Status}}" 2>/dev/null || echo "unknown")
        
        if echo "$minio_status" | grep -q "Up"; then
            # MinIO console is at http://localhost:9001
            # Download specific bucket using mc (MinIO Client)
            local backup_dir_minio="$BACKUP_DIR/minio_lifelink_$TIMESTAMP"
            mkdir -p "$backup_dir_minio"
            
            echo "MinIO backup: downloading bucket 'lifelink'..."
            
            # Check if mc is available
            if command -v mc &>/dev/null; then
                docker compose -f "$PROJECT_DIR/$COMPOSE_FILE" exec -T minio \
                    mc alias set local http://minio:9000 "${MINIO_ROOT_USER:-minioadmin}" "${MINIO_ROOT_PASSWORD:-minioadmin}" 2>/dev/null || \
                    mc alias set local http://localhost:9000 "${MINIO_ROOT_USER:-minioadmin}" "${MINIO_ROOT_PASSWORD:-minioadmin}"
                
                mc cp -r "local/lifelink" "$backup_dir_minio/" 2>&1
                
                if [[ -d "$backup_dir_minio" && "$(ls -A $backup_dir_minio)" ]]; then
                    local tar_file="$BACKUP_DIR/minio_lifelink_$TIMESTAMP.tar.gz"
                    tar -czf "$tar_file" -C "$BACKUP_DIR" "lifelink_$TIMESTAMP"
                    rm -rf "$backup_dir_minio"
                    print_success "MinIO backup created: $tar_file"
                else
                    print_warning "MinIO backup directory is empty or mc failed"
                fi
            else
                print_error "Failed to download MinIO backup"
                return 1
            fi
        else
            print_error "MinIO container is not running"
            return 1
        fi
    else
        echo "No docker-compose.yml found, trying direct mc connection..."
        # Fallback: try direct mc if minio is accessible
        if command -v mc &>/dev/null; then
            local backup_dir_minio="$BACKUP_DIR/minio_lifelink_$TIMESTAMP"
            mkdir -p "$backup_dir_minio"
            mc alias set local http://localhost:9000 minioadmin change_me_minio_root_password 2>/dev/null || mc alias set local http://localhost:9000 minioadmin minioadmin
            mc cp -r "local/lifelink" "$backup_dir_minio/" 2>&1
            
            if [[ -d "$backup_dir_minio" && "$(ls -A $backup_dir_minio)" ]]; then
                local tar_file="$BACKUP_DIR/minio_lifelink_$TIMESTAMP.tar.gz"
                tar -czf "$tar_file" -C "$BACKUP_DIR" "lifelink_$TIMESTAMP"
                rm -rf "$backup_dir_minio"
                print_success "MinIO backup created (direct): $tar_file"
            else
                print_error "Failed to create MinIO backup (direct)"
                return 1
            fi
        else
            print_error "mc (MinIO Client) is not installed, cannot backup MinIO"
            return 1
        fi
    fi
}

# Main execution
main() {
    print_header
    
    for option in "${OPTIONS[@]}"; do
        case "$option" in
            postgres)
                backup_postgres
                ;;
            minio)
                backup_minio
                ;;
        esac
    done
    
    echo -e "\n========================================="
    echo "Backup operation complete"
    echo "Backup files saved in: $BACKUP_DIR"
    echo "========================================="
    
    # List backup files
    if ls "$BACKUP_DIR"/*"$TIMESTAMP"* >/dev/null 2>&1; then
        echo "Generated files:"
        ls -lh "$BACKUP_DIR"/*"$TIMESTAMP"* 2>/dev/null || true
    fi
}

main "$@"