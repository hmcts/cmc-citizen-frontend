# ---- Base image ----
FROM hmctsprod.azurecr.io/base/node:26-alpine as base

ENV PUPPETEER_SKIP_DOWNLOAD=true
ENV PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true

USER root
RUN apk add --no-cache git
USER hmcts

COPY --chown=hmcts:hmcts .yarn ./.yarn
COPY --chown=hmcts:hmcts config ./config
COPY --chown=hmcts:hmcts package.json yarn.lock .yarnrc.yml tsconfig.json ./

# Node 25+ no longer bundles Corepack. Run the Yarn release pinned in .yarnrc.yml.
ENV PATH="$WORKDIR/.yarn/bin:$PATH"
RUN mkdir -p .yarn/bin \
    && printf '%s\n' '#!/bin/sh' \
      'exec node "$WORKDIR/$(sed -n "s/^yarnPath:[[:space:]]*//p" "$WORKDIR/.yarnrc.yml")" "$@"' \
      > .yarn/bin/yarn \
    && chmod +x .yarn/bin/yarn \
    && yarn --version \
    && yarn workspaces focus --all --production \
    && yarn cache clean

# ---- Build image ----
FROM base as build
COPY --chown=hmcts:hmcts . ./
RUN PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true yarn install --immutable
COPY tsconfig.json gulpfile.js server.js ./
COPY --chown=hmcts:hmcts src/main ./src/main
RUN yarn setup

# ---- Runtime image ----
FROM base as runtime
COPY --from=build $WORKDIR/src/main ./src/main
COPY --from=build $WORKDIR/server.js $WORKDIR/tsconfig.json ./
COPY config ./config
EXPOSE 3000
