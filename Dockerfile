# ---------- Étape 1 : dépendances de production uniquement (D1, D2) ----------
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# ---------- Étape 2 : image finale minimale (D1, D3 à D7) ----------
FROM node:22-alpine AS runtime
ENV NODE_ENV=production
WORKDIR /app

# Durcissement : npm/yarn sont inutiles à l'exécution, on les retire
# (moins de surface d'attaque, moins de CVE remontées par Trivy)
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx \
           /opt/yarn-* /usr/local/bin/yarn /usr/local/bin/yarnpkg

# Uniquement le strict nécessaire (D3). Fichiers laissés propriété de root :
# l'utilisateur node peut les lire mais pas les modifier.
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Utilisateur non-root fourni par l'image officielle (D5)
USER node

# Port documenté + healthcheck toutes les 30 s, timeout 3 s (D6)
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:3000/health || exit 1

# Forme exec : node est PID 1 et reçoit directement SIGTERM (D7)
CMD ["node", "src/server.js"]
