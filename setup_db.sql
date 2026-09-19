CREATE USER lifelink WITH PASSWORD 'lifelink';
CREATE DATABASE lifelink OWNER lifelink;
GRANT ALL PRIVILEGES ON DATABASE lifelink TO lifelink;
GRANT ALL PRIVILEGES ON DATABASE lifelink_test TO lifelink;