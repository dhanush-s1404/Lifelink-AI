# Production Hardening Guide

## Pre-Deployment Checklist

### Security
- [ ] Secrets moved to a secret manager (Docker secrets, HashiCorp Vault, K8s secrets)
- [ ] `.env` file never committed to version control (gitignored)
- [ ] Vault master keys managed by KMS, not env vars
- [ ] HTTPS terminated at the edge with valid SSL certificates
- [ ] HSTS enabled (configured in Nginx)
- [ ] CORS restricted to the real frontend origin (not localhost)
- [ ] Rate limiting enabled at API edge (Nginx `limit_req_zone`)
- [ ] File upload limits in place (Nginx `client_max_body_size`)
- [ ] Malware-scanning hook for uploaded files (clamAV integration)
- [ ] Database passwords rotated and not stored in plain .env

### Database & Storage
- [ ] Automated PostgreSQL backups configured (see Backup & Recovery guide)
- [ ] MinIO object storage backups configured
- [ ] Backup restore tested periodically
- [ ] Read-replica strategy documented for PostgreSQL
- [ ] MinIO bucket policies reviewed
- [ ] Database access restricted to internal networks only

### Observability
- [ ] Prometheus dashboards configured and live
- [ ] Grafana dashboards set up for all services
- [ ] Structured logs shipped to central sink (ELK, Loki, etc.)
- [ ] Alerting rules configured for critical metrics
- [ ] OpenTelemetry collector configured for tracing

### Container Security
- [ ] Containers running as non-root user (implemented in Dockerfiles)
- [ ] Minimal base images used (python:3.12-slim, node:20-alpine)
- [ ] No unnecessary packages installed in production images
- [ ] Dependency vulnerability scanning in CI/CD pipeline
- [ ] Container image signatures verified (Docker Content Trust or Notary)

### Network & Infrastructure
- [ ] Custom Docker bridge network configured (lifelink network)
- [ ] Ports unnecessarily open closed (only 80/443 exposed externally)
- [ ] Service discovery working via Docker Compose network
- [ ] Firewall rules configured (UFW, Firewalld, or cloud security groups)

### Compliance
- [ ] Data encryption at rest and in transit
- [ ] Access audit logging enabled
- [ ] GDPR/PIPEDA compliance checks for personal data
- [ ] Documentation updated and signed off

## Rolling Updates

```bash
# Safe rolling update pattern
docker compose pull
docker compose up -d --remove-orphans
```

## Health Validation Before Deployment

```bash
# Verify all services are healthy
docker compose ps --filter "status=healthy"

# Check resource usage
docker stats --no-stream

# Review recent logs for errors
docker compose logs --tail=50 | grep -i "error\|fail\|exception"
```