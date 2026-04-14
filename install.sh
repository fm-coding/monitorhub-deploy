#!/bin/bash
set -e

echo "🚀 Starting MonitorHub Installation..."

INSTALL_DIR="monitorhub-deploy"

# Create deployment directory
mkdir -p "$INSTALL_DIR"
cd "$INSTALL_DIR"

echo "📁 Generating docker-compose.yml..."
cat << 'EOF' > docker-compose.yml
version: '3.8'

services:
  db:
    image: postgres:15-alpine
    container_name: monitorhub-db
    environment:
      POSTGRES_USER: monitor
      POSTGRES_PASSWORD: monitorpassword
      POSTGRES_DB: monitorhub
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/init.sql:ro
    restart: unless-stopped
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U monitor -d monitorhub"]
      interval: 5s
      timeout: 5s
      retries: 5
    networks:
      - monitorhub_network

  app:
    image: fmohamed17/monitorhub:1.0.0
    container_name: monitorhub-app
    depends_on:
      db:
        condition: service_healthy
    environment:
      - SPRING_PROFILES_ACTIVE=prod
      - SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/monitorhub
      - SPRING_DATASOURCE_USERNAME=monitor
      - SPRING_DATASOURCE_PASSWORD=monitorpassword
    ports:
      - "8080:8080"
    restart: unless-stopped
    networks:
      - monitorhub_network

volumes:
  postgres_data:

networks:
  monitorhub_network:
    driver: bridge
EOF

echo "⚙️ Generating init.sql..."
cat << 'EOF' > init.sql
CREATE TABLE IF NOT EXISTS users (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL, 
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO users (name, email, password, role, status)
VALUES ('Admin', 'monitorhub@gmail.com', '$2a$10$tZ2c/h.j0K.w7e1WXX47O.0jT8Ua52J/0r0y.fH/a77xNfMw5n9aK', 'ADMIN', 'ACTIVE')
ON CONFLICT (email) DO NOTHING;
EOF

echo "🐳 Pulling images and starting containers..."
# Run docker compose
docker-compose up -d || docker compose up -d

echo ""
echo "============================================================"
echo "✅ MonitorHub is now successfully installed and running!"
echo "🌐 Access the application at: http://localhost:8080 (or your server's IP address:8080)"
echo "📧 Default Admin Login: monitorhub@gmail.com"
echo "🔑 Default Password:    123456789"
echo "============================================================"
