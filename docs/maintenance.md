# LifeLink AI - Project Maintenance Guide

## Overview

This guide covers ongoing maintenance tasks for the LifeLink AI application to ensure reliability, security, and performance over time.

## Daily Maintenance

### Check Service Health

```bash
# Run daily health check
bash scripts/lifelink-monitor.sh --all

# Or quick check
docker compose ps --filter "status=healthy"

# Verify all expected services are running
docker compose ps --format "table {{.Name}}\t{{.Status}}"
```

### Review Logs for Errors

```bash
# Check for new errors in backend logs
docker compose logs backend --tail=50 | grep -i "error\|exception\|fail" | tail -5

# Check nginx error logs
docker compose logs nginx --tail=20 | grep -E "5\d{2}|4\d{2}" | tail -5

# Check for abnormal patterns
docker compose logs --tail=100 | grep -c "Connection refused"  # Should be 0
```

### Disk Space Check

```bash
# Verify disk usage is acceptable
df -h /
# Should be under 80% usage

# Check Docker system disk usage
docker system df

# Clean up unused resources if needed
docker system prune -a --volumes
```

## Weekly Maintenance

### Update Dependencies

```bash
# Pull latest image versions
docker compose pull

# Or rebuild backend after code changes
docker compose build backend
docker compose up -d backend

# Update OS packages (Ubuntu)
sudo apt update && sudo apt upgrade -y

# Renew SSL certificates if using Let's Encrypt
# sudo certbot renew
```

### Backup Verification

```bash
# Test PostgreSQL backup restore (weekly)
bash scripts/lifelink-backup.sh --postgres --dir /tmp/test_backup

# Verify backup file exists and is not corrupted
gunzip -t /backups/postgres_lifelink_*.sql.gz && echo "Backup integrity: OK"

# List recent backups
ls -lt /backups/*lifelink* | head -5

# Check backup age - ensure we have recent backups
find /backups -name "*.sql.gz" -mtime +7 | wc -l  # Should be <= 7 for weekly
```

### Container Resource Review

```bash
# Check resource usage stats
docker stats --no-stream --format "={{.Name}}: {{.CPUPerc}} {{.MemUsage}}"

# Identify containers using excessive resources
# If any container consistently uses >80% CPU or memory, investigate

# Review resource limits vs actual usage
docker compose top
```

### Security Check

```bash
# Check for CVE vulnerabilities in running images
docker scan lifeylink/backend:latest  # If Docker Scout is available

# Verify no containers running as root (if configured)
docker compose ps --format "{{.Name}}: {{.Image}}" | grep -v "non-root"

# Check firewall status
sudo ufw status || sudo firewall-cmd --state

# Review .env for any accidentally committed secrets
git log --oneline --all -- .env 2>/dev/null | head -5
# If .env appears in git history, rotate all credentials immediately
```

### Nginx Configuration Review

```bash
# Test nginx configuration validity
nginx -t

# Check for configuration drift
diff ./nginx/nginx.conf ./nginx/nginx.conf.bak 2>/dev/null && echo "No changes" || echo "Changes detected"

# Reload nginx after config changes
docker compose exec nginx nginx -s reload
```

### Database Performance

```bash
# Check PostgreSQL performance metrics
docker compose exec postgres psql -U lifelink -d lifelink -c "
  SELECT datname, numbackends, xact_commit, xact_rollback;
  SELECT wait_event_type, count(*) FROM pg_stat_activity GROUP BY wait_event_type;
"

# Check for long-running queries
docker compose exec postgres psql -U lifelink -d lifelink -c "
  SELECT pid, state, query_start, now() - query_start as duration
  FROM pg_stat_activity
  WHERE state = 'active' AND query_start < now() - interval '5 minutes';
"

# Run ANALYZE if tables have significant changes
docker compose exec postgres psql -U lifelink -d lifelink -c "ANALYZE;"
```

## Monthly Maintenance

### Full System Health Check

```bash
# Run comprehensive monitoring
bash scripts/lifelink-monitor.sh --all

# Check all ports
bash scripts/lifelink-debug.sh --ports

# Verify network connectivity between services
bash scripts/lifelink-debug.sh --network

# Review system resources
free -h
df -h
```

### Dependency Vulnerability Scan

```bash
# Scan Python dependencies
cd backend
pip list --outdated 2>/dev/null | head -10

# Scan for known vulnerabilities
safety check 2>/dev/null || echo "safety not installed"

# Check Node.js dependencies
cd ../frontend
npm audit --audit-level=high 2>/dev/null | tail -20
```

### Log Rotation & Cleanup

```bash
# Clean old Docker logs
find /var/log/docker -name "*.log" -mtime +30 -delete 2>/dev/null || true

# Clean old pytest/cache directories
find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
find . -type d -name ".ruff_cache" -exec rm -rf {} + 2>/dev/null || true
find . -type d -name ".mypy_cache" -exec rm -rf {} + 2>/dev/null || true

# Remove old Next.js cache
rm -rf /app/.next/cache/ 2>/dev/null || true

# Clean egg-info
rm -rf ./backend/lifelink_backend.egg-info/ 2>/dev/null || true
```

### Configuration Review

```bash
# Review .env for outdated values
cat .env | grep -E "CHANGE_ME|change_me" | head -5
# Update any placeholders that have been in use too long

# Check docker-compose for configuration drift
docker compose config > /dev/null && echo "Config valid" || echo "Config errors"

# Review nginx security headers
nginx -T 2>&1 | grep -E "X-Frame|X-Content|Strict-Transport" || echo "Review nginx headers"

# Verify backup strategy is current
ls -lh /backups/ | head -10
```

### Database Maintenance

```bash
# PostgreSQL VACUUM (if tables have high churn)
docker compose exec postgres psql -U lifelink -d lifelink -c "VACUUM ANALYZE;"

# Check database growth rate
docker compose exec postgres psql -U lifelink -d lifelink -c "
  SELECT schemaname, tablename, n_live_tup, n_dead_tup
  FROM pg_stat_user_tables
  ORDER BY n_dead_tup DESC
  LIMIT 5;
"

# Check replication status (if read replicas configured)
# docker exec postgres pg_replication_slots
```

### MinIO Storage Audit

```bash
# Check bucket sizes
docker compose exec minio mc ls -R local/ | awk '{print $3, $4}' | sort -h

# Check for large objects
docker compose exec minio mc ilm local/lifelink 2>/dev/null || echo "ILM not configured"

# Verify bucket replication (if configured)
docker compose exec minio mc pipe local/lifelink /dev/null | wc -l

# Check MinIO server logs
docker compose logs minio --tail=30 | grep -i "error\|warning" | tail -5
```

## Quarterly Maintenance

### Full Security Audit

```bash
# Rotate all secrets
# 1. Generate new values
# 2. Update .env file
# 3. Rotate database passwords
# 4. Rotate MinIO access keys
# 5. Rotate JWT secret keys

# Update .env.example with new placeholder patterns
# Ensure all new developers copy .env.example and fill in real values

# Review access controls
# - Verify CORS origins are correct
# - Check file upload permissions
# - Review user roles and permissions

# Run security scan
docker compose -f docker-compose.yml pull
docker scan analyze  # If available
```

### Performance Optimization

```bash
# Review resource limits in docker-compose.yml
# Adjust CPU/memory based on actual usage patterns

# Check if keepalive is working in Nginx
# Test persistent connections

# Review database query performance
# Add missing indexes if identified

# Optimize MinIO storage lifecycle
# Configure transition and expiration policies
```

### Disaster Recovery Test

```bash
# Full system recovery test (quarterly)
# 1. Spin up fresh environment on different host
# 2. Restore PostgreSQL from backup
bash gunzip -c /backups/postgres_lifelink_*.sql.gz | docker exec -i postgres psql -U lifelink -d lifelink

# 3. Restore MinIO from backup
tar -xzf /backups/minio_lifelink_*.tar.gz -C /tmp/
docker exec -T minio mc cp -r /tmp/lifelink_*/* local/lifelink/

# 4. Verify data integrity
docker exec postgres psql -U lifelink -d lifelink -c "SELECT count(*) FROM users;"
docker exec minio mc ls local/lifelink/ | wc -l

# 5. Test application functionality
# curl http://localhost:8000/api/v1/health
# curl http://localhost:3000

# Document RTO and RPO
# RTO (Recovery Time Objective): __ hours
# RPO (Recovery Point Objective): __ hours/days
```

### Documentation Update

```bash
# Update this maintenance guide with any changes
# - Note any configuration changes
# - Document new issues found
# - Update backup procedures if storage changes
# - Record any performance optimizations

# Review and approve changes with team
# - Schedule quarterly review meeting
# - Update runbooks as needed
# - Archive old documentation
```

### Version Bump & Changelog

```bash
# Record version changes
# - Patch: bug fixes
# - Minor: new features, backward compatible
# - Major: breaking changes

# Update CHANGELOG.md
# - Add entries for all changes since last release
# - Include security fixes
# - Note any deprecations

# Tag release in git
# git tag -a v1.2.3 -m "Release version 1.2.3"
# git push origin v1.2.3
```