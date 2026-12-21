ARG APP_DIR
FROM docker.io/library/node:22-alpine AS build
ARG APP_DIR
ARG NUXT_PUBLIC_API_BASE
ARG NUXT_PUBLIC_SITE=default
ARG NUXT_PUBLIC_SITE_URL=https://elinea.com.br
ARG NUXT_PUBLIC_HUB_URL
ARG NUXT_PUBLIC_CORE_API_BASE
ARG NUXT_PUBLIC_CORE_SIGN_ON_ENABLED
ARG NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN
ARG NUXT_PUBLIC_ECOMMERCE_ADMIN_URL
ARG NUXT_PUBLIC_ECOMMERCE_CHECKOUT_URL
ARG NUXT_PUBLIC_AI_URL
ARG NUXT_PUBLIC_AI_API_BASE
ARG NUXT_PUBLIC_SUPPORT_URL
ARG NUXT_PUBLIC_BILLING_API_BASE
ENV NUXT_PUBLIC_API_BASE=$NUXT_PUBLIC_API_BASE NUXT_PUBLIC_SITE=$NUXT_PUBLIC_SITE
ENV NUXT_PUBLIC_SITE_URL=$NUXT_PUBLIC_SITE_URL NUXT_PUBLIC_HUB_URL=$NUXT_PUBLIC_HUB_URL
WORKDIR /workspace
COPY elinea-sdk ./elinea-sdk
COPY elinea-ui ./elinea-ui
COPY ${APP_DIR} ./${APP_DIR}
WORKDIR /workspace/${APP_DIR}
RUN npm ci \
    && ln -s /workspace/${APP_DIR}/node_modules /workspace/node_modules \
    && npm run generate \
    && mkdir -p /workspace/nginx-routes \
    && if [ "$APP_DIR" = "elinea-site" ]; then \
        node --experimental-strip-types scripts/render-redirects.mjs > /workspace/nginx-routes/site.conf \
        && test -s /workspace/nginx-routes/site.conf; \
    fi

FROM docker.io/library/nginx:1.28-alpine
ARG APP_DIR
COPY --from=nginx_config static.conf /etc/nginx/conf.d/default.conf
COPY --from=build /workspace/nginx-routes/ /etc/nginx/app-routes/
COPY --from=build /workspace/${APP_DIR}/.output/public /usr/share/nginx/html
RUN nginx -t
