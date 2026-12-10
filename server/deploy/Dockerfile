FROM dart:stable AS compile
WORKDIR /app
RUN printf 'name: gym_core\nenvironment:\n  sdk: ">=3.8.0 <4.0.0"\ndependencies:\n  crypto: ^3.0.6\n  sqlite3: 2.7.5\n' > pubspec.yaml && dart pub get
COPY lib/domain/club.dart lib/domain/gym_workspace.dart lib/domain/
COPY server/gym.dart server/
RUN dart compile exe server/gym.dart -o /app/gym-core

FROM node:24-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends libsqlite3-0 ca-certificates && rm -rf /var/lib/apt/lists/* && mkdir /data && chown node:node /data
WORKDIR /app
COPY --from=compile /app/gym-core /app/gym-core
COPY server/member.mjs server/
COPY assets/member_catalog.json assets/
ENV GYM_DB=/data/gyms.sqlite
USER node
CMD ["node","server/member.mjs"]
