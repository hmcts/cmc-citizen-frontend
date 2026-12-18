FROM hmctspublic.azurecr.io/base/node:26-alpine

USER root

WORKDIR /usr/src/app

COPY --chown=hmcts:hmcts .yarn ./.yarn
COPY --chown=hmcts:hmcts package.json yarn.lock .yarnrc.yml /usr/src/app/

ENV PATH="/usr/src/app/.yarn/bin:$PATH"
RUN mkdir -p .yarn/bin \
    && printf '%s\n' '#!/bin/sh' \
      'exec node "/usr/src/app/$(sed -n "s/^yarnPath:[[:space:]]*//p" "/usr/src/app/.yarnrc.yml")" "$@"' \
      > .yarn/bin/yarn \
    && chmod +x .yarn/bin/yarn \
    && yarn config set httpProxy "$http_proxy" \
    && yarn config set httpsProxy "$https_proxy" \
    && PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true yarn install --immutable \
    && yarn cache clean
USER hmcts

COPY tsconfig.json types default.conf.js saucelabs.conf.js /usr/src/app/
COPY ./config /usr/src/app/config
COPY ./src/main/app/client /usr/src/app/src/main/app/client
COPY ./src/main/app/logging /usr/src/app/src/main/app/logging
COPY ./src/integration-test /usr/src/app/src/integration-test

ENTRYPOINT [ "yarn" ]
CMD [ "test:integration" ]
