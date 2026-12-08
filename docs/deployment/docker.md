# Docker Deployment Guide

## Prerequisites

- Docker (v20.10 or higher)
- Docker Compose (v2.0 or higher)
- Git

## Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/yourlifelink/lifelink.git
cd lifelink

# 2. Copy and configure environment variables
cp .env.example .env
# Edit .env with your actual secrets (never commit real credentials!)

# 3. Start the stack
docker compose up -d --build

# 4. Wait for services to become healthy
docker compose ps
```

## Services and Access

| Service | Address | Description |
|---------|---------|-------------|
| Frontend | http://localhost:3000 | Next.js application |
| Backend API | http://localhost:8000 | FastAPI backend |
| API Documentation | http://localhost:8000/docs | Swagger/OpenAPI docs |
| MinIO S3 | http://localhost:9000 | Object storage API |
| MinIO Console | http://localhost:9001 | MinIO web interface |
| PostgreSQL | localhost:5432 | relational database |
| Redis | localhost:6379 | In-memory data store |
| Nginx | http://localhost:80 | Reverse proxy (HTTP) |
| Nginx HTTPS | https://localhost:443 | Reverse proxy (HTTPS, certs needed) |
| Prometheus | http://localhost:9090 | Monitoring dashboard |
| Grafana | http://localhost:3001 | Grafana dashboards |
| OpenTelemetry Collector | port 4317 | Metrics collection |

## Common Commands

```bash
# Start all services (detached mode with build)
docker compose up -d --build

# Start all services (foreground mode)
docker compose up --build

# Stop services (keeps volumes)
docker compose down

# Stop services and remove volumes (destroys data)
docker compose down -v

# View logs for a specific service
docker compose logs -f backend

# View logs for all services
docker compose logs -f

# Execute command inside a service container
docker compose exec backend bash
docker compose exec frontend bash

# Run database migrations
docker compose exec backend alembic upgrade head

# Check service health status
docker compose ps

# Restart a specific service
docker compose restart backend

# Restart all services
docker compose down && docker compose up -d --build
```

## Development Workflow

```bash
# Rebuild and restart services after code changes
docker compose up -d --build

# Or rebuild only specific service
docker compose build backend
docker compose up -d backend
```

## Production Deployment

For production environments:

1. **Use a `.env.production` file** with real secrets (never use development defaults)
2. **Terminate SSL at the edge** (Nginx or load balancer) - uncomment SSL config in nginx.conf
3. **Set MINIO_SECURE=true** and configure proper TLS certificates for MinIO
4. **Configure a real database backup strategy** (see Backup & Recovery guide)
5. **Use Docker secrets or a secret manager** for sensitive values
6. **Set resource limits** (already configured in docker-compose.yml)
7. **Run health checks** before deploying: `docker compose ps --filter "status=healthy"`
8. **Run database migrations** separately: `docker compose exec backend alembic upgrade head`
9. **Verify all services are healthy**: `docker compose ps`
10. **Check logs for errors**: `docker compose logs`

## Service Dependencies

The Docker Compose file defines the following service dependencies:

- **backend** depends on: postgres (healthy), redis (healthy), minio (healthy)
- **worker** depends on: postgres (healthy), redis (healthy), minio (healthy)
- **frontend** depends on: backend, nginx
- **nginx** depends on: backend, frontend

Health checks are defined for all critical services (postgres, redis, minio, backend) using the `condition: service_healthy` dependency condition.