FROM node:22.0.0-slim AS dev

USER node

RUN mkdir /home/node/app

WORKDIR /home/node/app

RUN --mount=type=bind,source=./package.json,target=package.json \
    --mount=type=bind,source=./package-lock.json,target=package-lock.json \
    --mount=type=cache,target=/home/node/.npm,uid=1000,gid=1000 \
    npm ci
    
COPY --chown=node:node . .

CMD ["npm", "run", "dev"]


FROM node:22.0.0-slim AS build

USER node

RUN mkdir /home/node/app

WORKDIR /home/node/app

RUN --mount=type=bind,source=./package.json,target=package.json \
    --mount=type=bind,source=./package-lock.json,target=package-lock.json \
    --mount=type=cache,target=/home/node/.npm,uid=1000,gid=1000 \
    npm ci

COPY --chown=node:node . .


RUN [ "npm", "run", "build" ]

FROM node:22-alpine AS production

ARG VERSION=1.0.0
ARG SOURCE=https://github.com/ViniciusAnderle/fc4-desafio-docker-node-api

LABEL org.opencontainers.image.title="fc4-desafio" \
    org.opencontainers.image.description="fc4-desafio-docker-node-api" \
    org.opencontainers.image.version="${VERSION}" \
    org.opencontainers.image.source="${SOURCE}"

ENV NODE_ENV=production

USER node

RUN mkdir /home/node/app

WORKDIR /home/node/app

COPY --from=build --chown=node:node /home/node/app/package*.json ./

RUN --mount=type=cache,target=/home/node/.npm,uid=1000,gid=1000 \
    npm ci --omit=dev

COPY --from=build --chown=node:node /home/node/app/dist ./dist

EXPOSE 3000

HEALTHCHECK --interval=30s \
    --timeout=5s \
    --start-period=10s \
    --retries=3 \
    CMD ["node", "-e", "fetch('http://127.0.0.1:3000/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"]

CMD ["node", "dist/server.js"]


