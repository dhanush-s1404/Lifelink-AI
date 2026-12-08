# Linux Commands Quick Reference - LifeLink AI

## File & Directory Operations

| Command | Description | Example |
|---------|-------------|---------|
| `ls` | List directory contents | `ls -la /app` |
| `cd` | Change directory | `cd ./backend` |
| `pwd` | Print working directory | `pwd` |
| `mkdir -p` | Create directory and parents | `mkdir -p /backups/2024` |
| `rm -rf` | Remove recursively force | `rm -rf /tmp/cache` |
| `cp -r` | Copy directory recursively | `cp -r config/ config_backup/` |
| `mv` | Move/rename file | `mv old.conf new.conf` |
| `touch` | Create empty file | `touch .env` |
| `cat` | Display file content | `cat docker-compose.yml` |
| `less` | View file scrollably | `less nginx.conf` |
| `head` | Show first lines | `head -n 20 settings.py` |
| `tail` | Show last lines | `tail -f logfile.log` |
| `wc -l` | Count lines | `wc -l .env` |
| `file` | Determine file type | `file docker-compose.yml` |

## Permissions & Ownership

| Command | Description | Example |
|---------|-------------|---------|
| `chmod` | Change permissions | `chmod +x script.sh` |
| `chmod 755` | Read/write/execute for owner | `chmod 755 script.sh` |
| `chmod 644` | Read/write for owner, read for others | `chmod 644 .env` |
| `chown` | Change owner | `chown lifelink:lifelink .env` |
| `chown -R` | Recursive change owner | `chown -R appuser:appuser ./backend` |
| `ls -la` | List with permissions | `ls -la /app` |
| `stat` | Show file status | `stat docker-compose.yml` |

## Process Management

| Command | Description | Example |
|---------|-------------|---------|
| `ps aux` | List all processes | `ps aux \| grep python` |
| `top` | Interactive process viewer | `top` |
| `htop` | Enhanced process viewer | `htop` |
| `kill` | Terminate by PID | `kill 1234` |
| `kill -9` | Force terminate | `kill -9 1234` |
| `pgrep` | Find PID by name | `pgrep -u root python` |
| `pkill` | Kill by name | `pkill -f uvicorn` |
| `bg` | Background job | `^Z` then `bg` |
| `fg` | Foreground job | `fg %1` |
| `jobs` | List background jobs | `jobs` |

## System Information

| Command | Description | Example |
|---------|-------------|---------|
| `uname -a` | System kernel info | `uname -a` |
| `lsb_release -a` | Distribution info | `lsb_release -a` |
| `cat /etc/os-release` | OS version | `cat /etc/os-release` |
| `free -h` | Memory usage | `free -h` |
| `df -h` | Disk usage | `df -h` |
| `du -sh` | Directory size | `du -sh /var/log` |
| `cat /proc/cpuinfo` | CPU details | `head -n 5 /proc/cpuinfo` |
| `vcgencmd` (Raspberry Pi) | Pi status | `vcgencmd get_throttled` |

## Network Commands

| Command | Description | Example |
|---------|-------------|---------|
| `ping -c 4` | Test connectivity | `ping -c 4 8.8.8.8` |
| `curl -I` | HTTP header check | `curl -I http://localhost:8000` |
| `wget` | Download file | `wget https://example.com/file` |
| `ss -tlnp` | List listening ports | `ss -tlnp` |
| `netstat -tlnp` | Alternative port check | `netstat -tlnp` |
| `netstat -plant` | Show all listening+active | `netstat -plant` |
| `traceroute` | Trace network path | `traceroute 8.8.8.8` |
| `tracepath` | Path discovery (no root needed) | `tracepath google.com` |
| `nslookup` | DNS lookup | `nslookup lifelink.local` |
| `dig` | DNS query | `dig google.com A` |
| `ip addr` | Network interfaces | `ip addr show eth0` |
| `ip route` | Routing table | `ip route show` |
| `ifconfig` | Interface config (deprecated) | `ifconfig eth0` |

## Docker & Compose Commands

| Command | Description | Example |
|---------|-------------|---------|
| `docker --version` | Docker version | `docker --version` |
| `docker compose version` | Compose version | `docker compose version` |
| `docker ps` | List running containers | `docker ps` |
| `docker ps -a` | List all containers | `docker ps -a` |
| `docker images` | List images | `docker images` |
| `docker images -a` | List all images | `docker images -a` |
| `docker logs` | View container logs | `docker logs container_name` |
| `docker exec` | Execute in container | `docker exec -it container_name bash` |
| `docker stop` | Stop container | `docker stop container_name` |
| `docker start` | Start container | `docker start container_name` |
| `docker restart` | Restart container | `docker restart container_name` |
| `docker rm` | Remove container | `docker rm container_name` |
| `docker rmi` | Remove image | `docker rmi image_name` |
| `docker system df` | Disk usage summary | `docker system df` |
| `docker system prune` | Clean up unused | `docker system prune -a` |
| `docker compose up -d` | Start services | `docker compose up -d` |
| `docker compose up -d --build` | Start with rebuild | `docker compose up -d --build` |
| `docker compose down` | Stop services | `docker compose down` |
| `docker compose down -v` | Stop and remove volumes | `docker compose down -v` |
| `docker compose ps` | Service status | `docker compose ps` |
| `docker compose exec` | Run cmd in service | `docker compose exec backend bash` |
| `docker compose logs` | Service logs | `docker compose logs -f` |
| `docker compose config` | Validate config | `docker compose config` |
| `docker compose pull` | Pull updates | `docker compose pull` |
| `docker compose restart` | Restart services | `docker compose restart` |

## User & Group Management

| Command | Description | Example |
|---------|-------------|---------|
| `whoami` | Current user | `whoami` |
| `id` | User identity | `id` |
| `su -` | Switch user | `su - lifelink` |
| `sudo` | Run as superuser | `sudo docker compose up` |
| `sudo -l` | List sudo rights | `sudo -l` |
| `adduser` | Add new user | `adduser deploy` |
| `usermod` | Modify user | `usermod -aG docker lifelink` |
| `passwd` | Change password | `passwd` |
| `groups` | Show group memberships | `groups` |
| `getent group` | List groups | `getent group docker` |

## Package Management (Ubuntu/Debian)

| Command | Description | Example |
|---------|-------------|---------|
| `apt update` | Update package lists | `apt update` |
| `apt install` | Install package | `apt install docker-compose` |
| `apt remove` | Remove package | `apt remove apache2` |
| `apt upgrade` | Upgrade packages | `apt upgrade` |
| `apt search` | Search packages | `apt search nginx` |
| `apt show` | Show package info | `apt show nginx` |
| `apt autoremove` | Remove deps | `apt autoremove` |

## Disk & Storage Management

| Command | Description | Example |
|---------|-------------|---------|
| `df -h` | Human-readable disk usage | `df -h` |
| `df -h --total` | Total disk summary | `df -h --total` |
| `du -sh` | Directory size | `du -sh /var/log` |
| `du -sh *` | Directory sizes in cwd | `du -sh *` |
| `du -h --max-depth=1` | Top-level sizes | `du -h --max-depth=1 /opt` |
| `find -type f -size +100M` | Find large files | `find /var/log -type f -size +100M` |
| `pvswap` | Swap management | `fallocate -l 2G /swapfile` |
| `mkswap` | Setup swap | `mkswap /swapfile` |
| `swapon` | Enable swap | `swapon /swapfile` |
| `swapoff` | Disable swap | `swapoff /swapfile` |

## Log Management

| Command | Description | Example |
|---------|-------------|---------|
| `tail -f` | Follow log real-time | `tail -f /var/log/app.log` |
| `tail -n 50` | Last 50 lines | `tail -n 50 app.log` |
| `grep` | Search text | `grep "error" app.log` |
| `grep -i` | Case-insensitive search | `grep -i "error" app.log` |
| `grep -c` | Count matches | `grep -c "error" app.log` |
| `grep -v` | Invert match | `grep -v "success" app.log` |
| `awk` | Text processing | `awk '{print $1, $2}' app.log` |
| `sed` | Stream editor | `sed 's/error/ERROR/g' app.log` |
| `journalctl` | Systemd logs | `journalctl -u docker --no-pager` |
| `logrotate` | Log rotation | `logrotate -d /etc/logrotate.conf` |

## Backup & Recovery Commands

| Command | Description | Example |
|---------|-------------|---------|
| `tar -czf` | Create compressed archive | `tar -czf backup_$(date +%Y%m%d).tar.gz /data` |
| `tar -xzf` | Extract compressed archive | `tar -xzf backup.tar.gz` |
| `gunzip -c` | Decompress to stdout | `gunzip -c file.sql.gz` |
| `gzip -t` | Test integrity | `gzip -t file.sql.gz && echo "OK"` |
| `sha256sum` | Checksum verification | `sha256sum backup.sql.gz` |
| `cp -a` | Preserve attributes copy | `cp -a .env .env_backup` |
| `pg_dump` | PostgreSQL backup | `pg_dump -U user db > backup.sql` |
| `pg_restore` | PostgreSQL restore | `pg_restore -U user db backup.sql` |
| `mc` | MinIO client | `mc mb local/bucket` |
| `aws s3` | S3 CLI | `aws s3 cp s3://bucket/key .` |

## Service Management (Systemd)

| Command | Description | Example |
|---------|-------------|---------|
| `systemctl status` | Service status | `systemctl status nginx` |
| `systemctl start` | Start service | `systemctl start nginx` |
| `systemctl stop` | Stop service | `systemctl stop nginx` |
| `systemctl restart` | Restart service | `systemctl restart nginx` |
| `systemctl enable` | Enable on boot | `systemctl enable nginx` |
| `systemctl disable` | Disable on boot | `systemctl disable nginx` |
| `systemctl logs` | Service logs | `systemctl logs nginx` |
| `systemctl is-active` | Check if active | `systemctl is-active nginx` |
| `systemctl is-failed` | Check if failed | `systemctl is-failed nginx` |

## Quick Check Scripts

```bash
# Check disk space
df -h ;

# Check memory
free -m ;

# Check Docker services
docker compose ps ;

# Check listening ports
ss -tlnp ;

# Check nginx config
nginx -t ;

# Check running processes
ps aux \| grep -E "python|node|nginx" ;

# Disk usage by directory
du -sh /app /var/log /backups ;

# Verify SSL
openssl x509 -in /etc/ssl/cert.pem -text -noout 2>&1 | head -5
```