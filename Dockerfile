FROM nginx:1.28-alpine@sha256:a8b39bd9cf0f83869a2162827a0caf6137ddf759d50a171451b335cecc87d236
LABEL org.opencontainers.image.title="Spandana R S Portfolio" \
      org.opencontainers.image.source="https://github.com/dheerajgajula02/spandanaPortfolio"
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html styles.css script.js /usr/share/nginx/html/
COPY robots.txt sitemap.xml /usr/share/nginx/html/
COPY assets/ /usr/share/nginx/html/assets/
ARG REVISION=local
RUN printf '{"revision":"%s"}\n' "$REVISION" > /usr/share/nginx/html/version.json
RUN nginx -t
EXPOSE 80
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1/healthz || exit 1
