# Optimized production Dockerfile for Claude Code Arena
FROM node:20-alpine AS base

# Install security updates and system dependencies
RUN apk update && \
    apk upgrade && \
    apk add --no-cache \
        ca-certificates \
        tzdata \
        dumb-init \
        curl \
        python3 \
        py3-pip \
        && \
    rm -rf /var/cache/apk/*

# Set timezone and environment
ENV TZ=UTC \
    NODE_ENV=production \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

# Create non-root user
RUN addgroup -g 1001 -S appuser && \
    adduser -S appuser -u 1001

# Dependencies stage
FROM base AS deps
WORKDIR /app

# Copy dependency files for better caching
COPY package*.json ./
COPY requirements.txt ./

# Install dependencies
RUN npm ci --only=production && npm cache clean --force
RUN pip3 install --no-cache-dir -r requirements.txt

# Builder stage
FROM base AS builder
WORKDIR /app

# Copy dependencies
COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /usr/local/lib/python*/site-packages /usr/local/lib/python*/site-packages

# Copy source code
COPY . .

# Build application
RUN npm run build

# Production stage
FROM base AS production

# Create app directories
WORKDIR /app
RUN mkdir -p logs uploads temp && \
    chown -R appuser:appuser /app

# Copy built application and dependencies
COPY --from=deps --chown=appuser:appuser /app/node_modules ./node_modules
COPY --from=deps --chown=appuser:appuser /usr/local/lib/python*/site-packages /usr/local/lib/python*/site-packages
COPY --from=builder --chown=appuser:appuser /app/dist ./dist
COPY --from=builder --chown=appuser:appuser /app/public ./public
COPY --from=builder --chown=appuser:appuser /app/*.py ./
COPY --from=builder --chown=appuser:appuser /app/package*.json ./

# Set permissions for scripts
RUN chmod +x scripts/*.sh || true

# Switch to non-root user
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:3000/health || exit 1

# Expose port
EXPOSE 3000

# Set entrypoint and start application
ENTRYPOINT ["dumb-init", "--"]
CMD ["npm", "start"]