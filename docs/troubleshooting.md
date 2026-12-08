# Server Troubleshooting Guide

## Overview

This guide provides systematic troubleshooting procedures for the LifeLink AI application stack.
Use the provided bash scripts in `scripts/` for common operations.

## Systematic Troubleshooting Approach

### Step 1: Initial Health Check

```bash
# Run the monitoring script
bash scripts/lifelink-monitor.sh --all

# Or check service status
bash scripts/lifelink-services.sh status
```

### Step 2: Container Status

```bash
# List all services and their status
docker compose ps

# Detailed status with ports
docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
```

### Step 3: Log Inspection

```bash
# Follow all service logs
docker compose logs -f

# Backend-specific logs
docker compose logs -f backend

# Nginx-specific logs
docker compose logs -f nginx
```

### Step 4: Port Availability

```bash
# Check required ports
bash scripts/lifelink-debug.sh --ports
```

### Step 5: Dependency Verification

```bash
# Check network connectivity
bash scripts/lifelink-debug.sh --network

# Check volume status
bash scripts/lifelink-debug.sh --volumes
```

## Common Issues and Solutions

### Issue 1: Services Won't Start

**Symptoms:** `docker compose up -d` shows services in "restarting" or "error" state.

**Solutions:**
1. Check resource limits: `docker stats` - ensure CPU/memory isn't exhausted
2. Review logs: `docker compose logs backend` for application errors
3. Check disk space: `df -h` - disk full prevents container startup
4. Verify environment variables: `cat .env` - missing required vars
5. Restart services: `docker compose down && docker compose up -d --build`

### Issue 2: Backend API Not Responding

**Symptoms:** `curl localhost:8000/api/v1/health` returns connection refused.

**Solutions:**
1. Verify backend is running: `docker compose ps | grep backend`
2. Check nginx proxy: `docker compose ps | grep nginx`
3. Test direct backend access: `docker compose exec backend curl -s http://127.0.0.1:8000/health`
4. Check backend health endpoint exists at `/health`
5. Review backend logs: `docker compose logs backend --tail=50`

### Issue 3: Nginx Not Forwarding Requests

**Symptoms:** `localhost:80` shows default page or error instead of app.

**Solutions:**
1. Check nginx container status: `docker compose ps | grep nginx`
2. Verify nginx configuration: `nginx -t` inside the nginx container
3. Check port bindings: `docker compose port nginx 80`
4. Review nginx error logs: `docker compose logs nginx`
5. Ensure backend and frontend containers are running and healthy
6. Verify upstream configuration matches container names

### Issue 4: Database Connection Failures

**Symptoms:** `DATABASE_URL` errors, `psql: could not connect to server`.

**Solutions:**
1. Check PostgreSQL status: `docker compose ps | grep postgres`
2. Verify PostgreSQL is healthy: `docker inspect --format='{{.State.Health.Status}}' <postgres_container_id>`
3. Check network connectivity: `docker network inspect lifelink`
4. Verify POSTGRES_USER/POSTGRES_PASSWORD in .env
5. Check if postgres_exporter is scraping metrics correctly
6. Test direct connection: `docker compose exec postgres pg_isready`

### Issue 5: Redis Connectivity Issues

**Symptoms:** Redis operations fail, `redis-cli ping` returns error.

**Solutions:**
1. Check Redis status: `docker compose ps | grep redis`
2. Verify Redis ping: `docker compose exec redis redis-cli ping`
3. Check Redis exporter: `docker compose ps | grep redis-exporter`
4. Review Redis logs: `docker compose logs redis`

### Issue 6: MinIO Object Storage Issues

**Symptoms:** File uploads fail, MinIO console errors.

**Solutions:**
1. Check MinIO status: `docker compose ps | grep minio`
2. Verify MinIO console accessibility: http://localhost:9001
3. Test MinIO connectivity: `docker compose exec minio mc alias set local http://localhost:9000 minioadmin minioadmin && mc mb local/lifelink`
4. Check MinIO logs: `docker compose logs minio`
5. Verify MINIO_ROOT_USER/MINIO_ROOT_PASSWORD in .env
6. Ensure MINIO_SECURE setting matches configuration

### Issue 7: SSL/HTTPS Problems

**Symptoms:** Browser warns about invalid certificate, HTTP instead of HTTPS.

**Solutions:**
1. Replace SSL placeholder comments in nginx.conf with real certificates
2. Ensure SSL certificates are PEM format
3. Verify certificate matches the server hostname
4. Check Nginx SSL configuration: `docker exec <nginx_container> nginx -t`
5. Verify HSTS settings are correct
6. For local dev: Add `/etc/hosts` entry and self-signed certs

### Issue 8: High Resource Usage

**Symptoms:** Server slow, high CPU/RAM usage.

**Solutions:**
1. Monitor resource usage: `bash scripts/lifelink-monitor.sh --cpu --ram`
2. Check which containers use most resources: `docker stats --no-stream`
3. Review if any container is in an error loop
4. Consider increasing resource limits in docker-compose.yml
5. Check for memory leaks in application code
6. Scale up server resources if consistently at capacity

### Issue 9: Slow Performance

**Symptoms:** API responses slow, page load times increased.

**Solutions:**
1. Check if keepalive connections are working in Nginx upstream
2. Verify Redis caching is enabled and working
3. Check database query performance (use pgAdmin or psql `.timing on`)
4. Review Nginx access logs for slow requests
5. Check if database backups are impacting performance
6. Verify MinIO isn't throttling uploads

### Issue 10: Backup Failures

**Symptoms:** Backup script fails, no recent backups available.

**Solutions:**
1. Run backup manually: `bash scripts/lifelink-backup.sh --all`
2. Check source containers are running before backing up
3. Verify sufficient disk space in backup directory
4. Ensure mc (MinIO client) is installed if backing up MinIO
5. Check PostgreSQL permissions for pg_dump
6. Review backup script output for specific error messages

## Emergency Procedures

### Service Recovery

```bash
# Restart all services
bash scripts/lifelink-services.sh restart all

# Or manually
docker compose down
docker compose up -d --build
```

### Data Preservation

```bash
# Create backup before major changes
bash scripts/lifelink-backup.sh --all --dir /mnt/backups/lifelink_$(date +%Y%m%d)

# PostgreSQL backup location
# ./backups/postgres_lifelink_YYYYMMDD_HHMMSS.sql.gz

# MinIO backup location  
# ./backups/minio_lifelink_YYYYMMDD_HHMMSS.tar.gz
```

### Rollback Procedure

```bash
# If recent change caused issues:
docker compose down -v        # WARNING: removes data
docker compose up -d --build  # Restarts with original configuration

# Or restore from backup:
bash scripts/lifelink-backup.sh --postgres  # Restore PostgreSQL
# Manual MinIO restore from tar archive
```

## Nginx-Specific Troubleshooting

### Request Forwarding Issues

1. **Verify Nginx is listening:**
   ```bash
   docker compose exec nginx nginx -t
   ```

2. **Check upstream health:**
   ```bash
   docker compose ps | grep -E "backend|frontend"
   ```

3. **Test direct proxy:**
   ```bash
   # Bypass nginx and test backend directly
   docker compose exec backend curl -s http:8000/api/v1/health
   ```

4. **Check Nginx error logs:**
   ```bash
   docker compose logs nginx 2>&1 | tail -30
   ```

5. **Verify proxy headers:**
   - `X-Real-IP` should pass real client IP
   - `X-Forwarded-For` should contain chain of IPs
   - `X-Forwarded-Proto` should indicate http/https

6. **Test SSL offloading:**
   - HTTP to HTTPS redirect works: `curl -I http://localhost/`
   - HTTPS termination: `curl -I https://localhost/` (if certs configured)

### Common Nginx Configuration Errors

| Error | Cause | Fix |
|-------|-------|-----|
| 502 Bad Gateway | Backend not running or unhealthy | Start/restart backend service |
| 504 Gateway Timeout | Backend response too slow | Increase `proxy_read_timeout` |
| 403 Forbidden | CORS or permission issue | Check CORS origins and file permissions |
| 404 Not Found | Wrong proxy path | Verify location blocks match API routes |
| Connection refused | Nginx can't reach backend | Check backend network connectivity |

## Database Troubleshooting

### PostgreSQL Issues

```bash
# Check if PostgreSQL is running
docker compose ps | grep postgres

# Check PostgreSQL health
docker inspect --format='{{.State.Health.Status}}' $(docker compose ps -q postgres)

# Test PostgreSQL connectivity
docker compose exec postgres pg_isready -U lifelink

# Check database size
docker compose exec postgres psql -U lifelink -d lifelink -c "SELECT pg_size_pretty(pg_total_size('users'));" 

# View recent connections
docker compose exec postgres psql -U lifelink -d lifelink -c "SELECT pid, state, query FROM pg_stat_activity LIMIT 5;"

# Check for long-running queries
docker compose exec postgres psql -U lifelink -d lifelink -c "SELECT * FROM pg_stat_activity WHERE state = 'active' AND query_start < now() - interval '5 minutes';"
```

### Redis Issues

```bash
# Check if Redis is running
docker compose ps | grep redis

# Test Redis connectivity
docker compose exec redis redis-cli ping

# Check Redis version and info
docker compose exec redis redis-cli info server

# Test basic Redis operations
docker compose exec redis redis-cli set test_key "test_value"
docker compose exec redis redis-cli get test_key

# Check Redis memory usage
docker compose exec redis redis-cli info memory

# Flush Redis (use with caution!)
docker compose exec redis redis-cli FLUSHALL
```

## MinIO Troubleshooting

### Object Storage Issues

```bash
# Check MinIO status
docker compose ps | grep minio

# Test MinIO connectivity via mc
docker compose exec minio mc alias set local http://localhost:9000 minioadmin minioadmin
docker compose exec minio mc mb local/lifelink
docker compose exec minio mc pipe local/lifelink /tmp/test_file

# Check MinIO browser console: http://localhost:9001
# Login: minioadmin / MINIO_ROOT_PASSWORD

# List buckets
docker compose exec minio mc ls local/

# Check bucket existence
docker compose exec minio mc ls local/lifelink

# Check bucket policy
docker compose exec minio mc policy set public local/lifelink
```

### Common MinIO Issues

| Issue | Cause | Fix |
|-------|-------|-----|
| "mc: command not found" | mc not installed | Install: `brew install minio/tools/mc` or download from min.io |
| Connection refused | MinIO not running or wrong port | `docker compose ps | grep minio` |
| "AccessDenied" | Wrong credentials | Check MINIO_ROOT_USER/MINIO_ROOT_PASSWORD in .env |
| Bucket not found | Bucket not created | Create: `mc mb local/lifelink` |
| SSL errors | MINIO_SECURE mismatch | Ensure MINIO_SECURE=false for http, true for https |
```

## Linux Command Reference

### Essential LifeLink Linux Commands

#### System Information
```bash
# Show system uptime and load
uptime

# Display memory usage
free -h

# Disk space usage
df -h

# Show CPU information
lscpu

# Show kernel and system info
uname -a

# Show disk usage by directory
du -sh /path/to/directory
```

#### Process Management
```bash
# List running processes
ps aux

# Show processes with specific name
ps -ef | grep [process_name]

# Kill a process by PID
kill <PID>

# Force kill a process
kill -9 <PID>

# Show top CPU consuming processes
top

# Show top memory consuming processes
htop or free -m
```

#### Docker & Container Commands
```bash
# Start all Docker Compose services
docker compose up -d

# Stop all Docker Compose services
docker compose down

# Restart services
docker compose restart [service_name]

# View logs
docker compose logs -f [service_name]

# Execute command in container
docker compose exec [service_name] [command]

# Check container status
docker compose ps

# View Docker system information
docker system df

# Remove unused Docker resources
docker system prune -a

# Check Docker version
docker --version

# Check Docker Compose version
docker compose version
```

#### File & Directory Management
```bash
# Change file permissions
chmod +x script.sh

# Change file ownership
chown user:group file.txt

# Recursively change permissions
chmod -R 755 /path/to/directory

# Recursively change ownership
chown -R user:group /path/to/directory

# Create directory with path
mkdir -p /path/to/directory

# Remove directory recursively
rm -rf /path/to/directory

# Copy directory recursively
cp -r /source /destination

# Find files modified in last 24 hours
find /path -type f -mtime -1

# Search for text in files
grep -r "search_term" /path/to/directory

# Show file contents
cat file.txt

# Tail file (last 10 lines)
tail -n 10 file.txt

# Tail file and follow (real-time)
tail -f file.txt
```

#### Network Commands
```bash
# Check listening ports
ss -tlnp

# Test network connectivity
ping -c 4 hostname_or_ip

# Trace route to host
traceroute hostname_or_ip

# Check open ports on local system
netstat -tlnp

# Show network interfaces
ip addr show

# Test HTTP connectivity
curl -I http://hostname:port

# Download file
wget http://example.com/file

# Resolve domain name
nslookup hostname_or_ip

# Dig for DNS records
dig hostname_or_ip
```

#### User & Permission Management
```bash
# Show current user
whoami

# Show current user details
id

# Add new user
adduser username

# Add user to group
usermod -aG groupname username

# Switch user
su - username

# Check sudo privileges
sudo -l

# Show group memberships
groups
```

#### Log Management
```bash
# View last N lines of a log
tail -n 100 /var/log/syslog

# Follow log in real-time
tail -f /var/log/auth.log

# Search for errors in log
grep -i "error" /var/log/app.log | head -20

# Count log entries
wc -l /var/log/app.log

# Rotate and archive old logs
logrotate -f /etc/logrotate.conf

# Find large log files
find /var/log -type f -size +100M
```

#### System Monitoring (Custom Scripts)

```bash
# Run LifeLink monitoring script
bash /opt/lifelink/scripts/lifelink-monitor.sh --all

# Check service status
bash /opt/lifelink/scripts/lifelink-services.sh status

# Create backup
bash /opt/lifelink/scripts/lifelink-backup.sh --all

# Run debug troubleshooting
bash /opt/lifelink/scripts/lifelink-debug.sh --all
```

### Disk Space Monitoring Commands

```bash
# Check disk usage percentage
df -h | grep -v "Filesystem" | awk '{print $5 " " $1}'

# Alert if disk usage > 80%
df -h / | tail -1 | awk '{exit ($5 >= 80 ? 1 : 0)}'
echo "Exit code: $? (1 = above 80%)"

# Monitor disk growth over time
du -sh /var/log/* 2>/dev/null | sort -hr | head -10

# Clean up old Docker artifacts
docker image prune -a
docker volume prune
docker system prune -a --volumes
```

### Service Status Checking Commands

```bash
# Check if a systemd service is running
systemctl status [service_name]

# Enable service to start on boot
systemctl enable [service_name]

# Disable service from starting on boot
systemctl disable [service_name]

# Start a service
systemctl start [service_name]

# Stop a service
systemctl stop [service_name]

# Check if port is in use
ss -tlnp | grep :[port_number]

# Check Docker service status
systemctl status docker
```

### Application Log Management

```bash
# Follow backend logs in real-time
docker compose logs -f backend

# Follow nginx logs
docker compose logs -f nginx

# Show last 50 lines of all logs
docker compose logs --tail=50

# Show logs from the last 30 minutes (if using json-cron logs)
docker compose logs --since=30m

# Export logs to file for analysis
docker compose logs > lifekeep_logs_$(date +%Y%m%d).txt

# Grep for specific errors in logs
docker compose logs backend | grep -i "error\|exception\|fail" | tail -20
```

### Network Connectivity Checks

```bash
# Test if port is open locally
nc -zv localhost 8080

# Test external connectivity
curl -s -o /dev/null -w "%{http_code}" http://example.com

# Check if service is reachable through nginx
curl -s http://localhost/api/v1/health

# Test DNS resolution
dig google.com

# Trace network path
traceroute 8.8.8.8

# Check routing table
ip route show
```

### Port Availability Checks

```bash
# Check if specific port is in use
if ss -tlnp "sport = :80" >/dev/null 2>&1; then
    echo "Port 80 is OPEN"
else
    echo "Port 80 is CLOSED"
fi

# Check multiple ports at once
for port in 80 8000 3000 5432 6379; do
    if ss -tlnp "sport = :$port" >/dev/null 2>&1; then
        echo "Port $port: OPEN"
    else
        echo "Port $port: CLOSED"
    fi
done

# Use netstat as alternative
netstat -tlnp 2>/dev/null | grep -E ":(80|8000|3000|5432|6379)" || echo "No ports found"
```

### Container Restart Procedures

```bash
# Restart a specific container
docker compose restart backend

# Restart all containers
docker compose restart

# Restart with new image version
docker compose pull backend
docker compose up -d backend

# Force restart (stop and start)
docker compose down
docker compose up -d --build

# Update and restart in one command
docker compose up -d --build --force-recreate
```

### Backup & Recovery Guide

#### PostgreSQL Backup & Recovery

```bash
# Create backup
bash scripts/lifelink-backup.sh --postgres --dir /backups

# Backup file location: ./backups/postgres_lifelink_YYYYMMDD_HHMMSS.sql.gz

# Verify backup integrity
gunzip -t /backups/postgres_lifelink_YYYYMMDD_HHMMSS.sql.gz && echo "Backup OK"

# List available backups
ls -lh /backups/postgres_*

# Restore PostgreSQL from backup
# 1. Stop the service (optional but recommended)
docker compose stop postgres

# 2. Start a fresh postgres container with the same data volume
docker compose up -d postgres

# 3. Restore the database
gunzip -c /backups/postgres_lifelink_YYYYMMDD_HHMMSS.sql.gz | \
  docker compose exec -T postgres \
  psql -U lifelink -d lifelink

# 4. Verify restoration
docker compose exec postgres psql -U lifelink -d lifelink -c "SELECT count(*) FROM users;"

# Alternative: Restore without stopping service
# docker compose exec postgres pg_restore -U lifelink -d lifelink /backups/file.sql
```

#### MinIO Backup & Recovery

```bash
# Create backup
bash scripts/lifelink-backup.sh --minio --dir /backups

# Backup file location: ./backups/minio_lifelink_YYYYMMDD_HHMMSS.tar.gz

# Verify backup exists and has content
ls -lh /backups/minio_*
tar -tzf /backups/minio_lifelink_YYYYMMDD_HHMMSS.tar.gz | head -10

# Restore MinIO from backup
# 1. Ensure MinIO is running
docker compose up -d minio

# 2. Create the bucket first
docker compose exec minio mc mb local/lifelink 2>/dev/null || true

# 3. Restore files from backup
tar -xzf /backups/minio_lifelink_YYYYMMDD_HHMMSS.tar.gz -C /tmp/
# Files are now in /tmp/lifelink_YYYYMMDD_HHMMSS/

# 4. Copy files to MinIO
docker compose exec -T minio \
  mc cp -r /tmp/lifelink_YYYYMMDD_HHMMSS/* local/lifelink/

# 5. Verify restoration
docker compose exec minio mc ls local/lifelink/

# Alternative: Using mc mirror
docker compose exec minio mc mirror /tmp/lifelink_YYYYMMDD_HHMMSS/ local/lifelink/
```

#### Combined Full Backup & Recovery

```bash
# Full system backup
bash scripts/lifelink-backup.sh --all --dir /backups/full_$(date +%Y%m%d_%H%M%S)

# Full system recovery
# 1. Create fresh environment
# 2. Start services: docker compose up -d
# 3. Restore PostgreSQL
gunzip -c /backups/full_*/postgres_lifelink_*.sql.gz | docker compose exec -T postgres psql -U lifelink -d lifelink
# 4. Restore MinIO
tar -xzf /backups/full_*/minio_lifelink_*.tar.gz -C /tmp/
docker compose exec -T minio mc cp -r /tmp/lifelink_*/** local/lifelink/

# Verify all data restored
docker compose exec postgres psql -U lifelink -d lifelink -c "SELECT count(*) FROM users;"
docker compose exec minio mc ls local/lifelink/
```

#### Backup Best Practices

```bash
# 1. Schedule regular backups
#   - PostgreSQL: Daily at 2 AM
#   - MinIO: Daily at 3 AM
#   - Retention: Keep 7 daily + 4 weekly + 12 monthly

# 2. Test restores regularly
#   - Schedule quarterly restore tests
#   - Document restore RTO (Reco Time Objective) and RPO (Reco Point Objective)

# 3. Monitor backup status
#   - Check backup script exit codes
#   - Verify backup files are not corrupted
#   - Monitor backup directory disk usage

# 4. Secure backup storage
#   - Encrypt backups: gpg -c backup.sql.gz
#   - Store backups in separate location/cloud
#   - Limit access to backup files

# 5. Backup integrity checks
#   - Run checksum verification: sha256sum backup.sql.gz
#   - Test random restore from different backup dates
#   - Compare record counts before/after restore
```