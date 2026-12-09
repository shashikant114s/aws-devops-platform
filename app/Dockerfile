# Builder stage
FROM python:3.11-slim-trixie AS builder

WORKDIR /build

ENV VIRTUAL_ENV=/opt/venv
ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"

RUN python -m venv "${VIRTUAL_ENV}"

COPY requirements.lock .

RUN pip install --no-cache-dir -r requirements.lock \
  && pip check \
  && python -m pip uninstall -y setuptools wheel pip


# Runtime stage
FROM python:3.11-slim-trixie AS runtime

ENV VIRTUAL_ENV=/opt/venv \
  PYTHONDONTWRITEBYTECODE=1 \
  PYTHONUNBUFFERED=1 \
  APP_NAME="AWS DevOps Platform" \
  APP_VERSION=1.0.0 \
  APP_ENV=production

ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"

RUN apt-get update \
  && apt-get upgrade -y \
  && rm -rf /var/lib/apt/lists/*

RUN /usr/local/bin/python -m pip uninstall -y setuptools wheel pip

RUN groupadd --gid 10001 appgroup \
  && useradd --uid 10001 \
  --gid appgroup \
  --no-create-home \
  --shell /usr/sbin/nologin \
  appuser

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv
COPY src/ ./src/

USER 10001:10001

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s \
  --start-period=10s --retries=3 \
  CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/live', timeout=2)"]

CMD ["python", "-m", "uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]