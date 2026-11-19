FROM node:20-alpine

RUN apk add --no-cache bash curl docker-cli docker-cli-buildx git openssh-client

WORKDIR /app

COPY package.json ./
COPY src ./src
COPY public ./public
COPY config/deployments.example.json ./config/deployments.example.json

ENV NODE_ENV=production
ENV PORT=7010
ENV HOST=0.0.0.0

EXPOSE 7010

CMD ["node", "src/server.js"]
