FROM dart:stable AS rules
WORKDIR /app
COPY lib/domain/club.dart lib/domain/gym_workspace.dart lib/domain/
COPY server/owner_rules.dart server/
RUN mkdir -p build/server && dart compile js -O2 server/owner_rules.dart -o build/server/owner_rules.js

FROM node:24-bookworm-slim
RUN mkdir /data && chown node:node /data
WORKDIR /app
COPY --from=rules /app/build/server/owner_rules.js build/server/
COPY server/member.mjs server/
COPY assets/member_catalog.json assets/
ENV GYM_DB=/data/gyms.sqlite
USER node
CMD ["node","server/member.mjs"]
