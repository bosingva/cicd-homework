# syntax=docker/dockerfile:1

# ---------- Stage 1: builder ----------
# Install dependencies into an isolated virtualenv that we copy into the final image.
FROM python:3.12-slim AS builder

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /build
COPY app/requirements.txt .

RUN python -m venv /opt/venv \
    && /opt/venv/bin/pip install --upgrade pip \
    && /opt/venv/bin/pip install -r requirements.txt \
    # pip isn't needed at runtime - drop it to shrink the image and the CVE surface
    && /opt/venv/bin/python -m pip uninstall -y pip


# ---------- Stage 2: runtime ----------
FROM python:3.12-slim AS runtime


ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

# Remove the system pip too, then create an unprivileged user with a fixed numeric UID
# (a numeric UID lets Kubernetes verify runAsNonRoot).
RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && python -m pip uninstall -y pip \
    && groupadd --system --gid 10001 appuser \
    && useradd --system --uid 10001 --gid appuser --no-create-home \
       --shell /usr/sbin/nologin appuser

WORKDIR /srv
COPY --from=builder /opt/venv /opt/venv
COPY app/ ./app/

USER 10001

EXPOSE 8080

# gunicorn = production WSGI server (Flask's built-in server is for development only).
# --worker-tmp-dir /dev/shm keeps working when the root filesystem is read-only in Kubernetes.
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", \
     "--worker-tmp-dir", "/dev/shm", "--access-logfile", "-", "app.main:app"]
