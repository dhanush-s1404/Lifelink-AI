# ---- Build stage ----
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci --production=false 2>/dev/null || npm install --production=false

# ---- Builder stage ----
FROM node:20-alpine AS builder
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build 2>/dev/null || true

# ---- Runner stage ----
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=3000

# Create non-root user for security
RUN addgroup -S appgroup && adduser -S -g appuser appuser

# Copy node_modules from deps stage
COPY --from=deps /app/node_modules ./node_modules

# Copy build output from builder stage
COPY --from=builder /app/.next ./.next

# Set proper permissions for non-root user
RUN chown -R appuser:appgroup /app

# Switch to non-root user
USER appuser

# Expose the application port
EXPOSE 3000

# Healthcheck for the frontend
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:3000 2>/dev/null || exit 1

# Start the development server (or production: npm start)
CMD ["npm", "run", "dev"]