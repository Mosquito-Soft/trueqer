# syntax=docker/dockerfile:1

# ==============================================================================
# Stage 1: Dependencies & TypeScript Build
# ==============================================================================
FROM node:22-alpine AS builder

WORKDIR /app

COPY package.json package-lock.json tsconfig.json ./
RUN npm ci --no-audit --no-fund

COPY functions ./functions
RUN npm run build

# ==============================================================================
# Stage 2: Local Development (Hot Reload with tsx)
# ==============================================================================
FROM builder AS dev

COPY database ./database
COPY docs ./docs

ENV NODE_ENV=development
ENV PORT=5001

EXPOSE 5001

CMD ["npx", "tsx", "watch", "functions/src/index.ts"]

# ==============================================================================
# Stage 3: Production Runtime (Default Target for GHCR)
# ==============================================================================
FROM node:22-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production
ENV PORT=5001

COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund && npm cache clean --force

COPY --from=builder /app/dist ./dist
COPY database ./database
COPY docs ./docs

USER node

EXPOSE 5001

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 5001) + '/health').then((r) => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "dist/index.js"]
