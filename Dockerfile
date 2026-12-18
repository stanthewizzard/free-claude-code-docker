ARG PYTHON_VERSION=3.14.10
FROM python:${PYTHON_VERSION}-slim AS build
ARG UPSTREAM_TAG
ARG UPSTREAM_COMMIT
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$UPSTREAM_TAG" https://github.com/Alishahryar1/free-claude-code.git /source \
    && test "$(git -C /source rev-parse HEAD)" = "$UPSTREAM_COMMIT" \
    && git -C /source archive --format=tar.gz --prefix=free-claude-code/ HEAD > /upstream-source.tar.gz \
    && pip wheel --no-deps --wheel-dir /wheels /source

FROM python:${PYTHON_VERSION}-slim
ARG UPSTREAM_TAG
ARG UPSTREAM_COMMIT
LABEL org.opencontainers.image.title="Free Claude Code Docker" \
      org.opencontainers.image.source="https://github.com/stanthewizzard/free-claude-code-docker" \
      org.opencontainers.image.url="https://github.com/Alishahryar1/free-claude-code" \
      org.opencontainers.image.licenses="AGPL-3.0-only" \
      org.opencontainers.image.version="$UPSTREAM_TAG" \
      org.opencontainers.image.revision="$UPSTREAM_COMMIT"
COPY --from=build /wheels /wheels
RUN pip install --no-cache-dir /wheels/*.whl && rm -rf /wheels \
    && useradd -m -u 10001 fcc
COPY --from=build /upstream-source.tar.gz /usr/share/free-claude-code/upstream-source.tar.gz
COPY --from=build /source/LICENSE /usr/share/free-claude-code/LICENSE
USER fcc
ENV HOME=/home/fcc HOST=127.0.0.1 PORT=8082 FCC_OPEN_BROWSER=false
WORKDIR /home/fcc
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 CMD ["python", "-c", "import json,os,urllib.request; assert json.load(urllib.request.urlopen('http://127.0.0.1:'+os.environ.get('PORT','8082')+'/health',timeout=4))['status']=='healthy'"]
CMD ["fcc-server"]
