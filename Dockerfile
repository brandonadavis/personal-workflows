# Multi-stage build using uv.
# NOTE: trixie (Debian 13) ships SQLite >= 3.42, which DBOS's SQLite system
# database needs for the `unixepoch('subsec')` default expression it uses on
# Python >= 3.12. bookworm's SQLite (3.40.1) predates that, silently
# evaluates it to NULL, and trips a NOT NULL constraint on launch.
FROM ghcr.io/astral-sh/uv:python3.13-trixie-slim AS builder
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy
WORKDIR /app

# Install deps first (cached layer) using the lockfile only.
COPY pyproject.toml uv.lock ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-install-project --no-dev

# Now install the project itself.
COPY . .
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev

FROM python:3.13-slim-trixie
WORKDIR /app
COPY --from=builder /app /app
ENV PATH="/app/.venv/bin:$PATH"
EXPOSE 8080
CMD ["python", "-m", "harness.cli", "serve"]
