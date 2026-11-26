FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 COMMERCE_ROOT=/var/lib/commerce COMMERCE_SECRETS=/run/commerce
WORKDIR /app
COPY backend/requirements.lock /tmp/requirements.lock
RUN pip install --no-cache-dir --only-binary=:all: --require-hashes -r /tmp/requirements.lock \
    && groupadd -g 10001 commerce && useradd -r -u 10001 -g commerce commerce \
    && install -d -m 0700 -o commerce -g commerce /var/lib/commerce
COPY backend/*.py /app/backend/
COPY resources/store/products.json /app/resources/store/
COPY resources/balance/economy.tres /app/resources/balance/
USER 10001:10001
ENTRYPOINT ["python", "-m", "backend.server"]
