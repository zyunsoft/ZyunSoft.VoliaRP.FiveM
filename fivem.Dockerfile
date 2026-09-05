FROM debian:bookworm-slim AS fivem-base

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        python3-minimal \
        python3-bs4 \
        tzdata \
        tar \
        xz-utils \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/fivem

RUN cat > /usr/local/bin/fivem-entrypoint <<'ENTRYPOINT'
#!/bin/bash
set -Eeuo pipefail

readonly INSTALL_ROOT="/opt/fivem"
readonly CURRENT_DIR="${INSTALL_ROOT}/current"
readonly UPDATE_DIR="${INSTALL_ROOT}/update"
readonly VERSION_FILE="${INSTALL_ROOT}/version"

CHANNEL="${FIVEM_CHANNEL:-enhanced}"

log() {
    printf '[fivem] %s\n' "$*"
}

start_current() {
    [[ -x "${CURRENT_DIR}/run.sh" ]] || {
        log "Локальна версія FiveM відсутня або пошкоджена"
        exit 1
    }

    log "Запуск FiveM..."
    exec "${CURRENT_DIR}/run.sh" "$@"
}

mkdir -p "${INSTALL_ROOT}"

HTML_FILE="$(mktemp)"
INFO_FILE="$(mktemp)"
ARCHIVE=""

cleanup() {
    rm -rf "${UPDATE_DIR}"

    rm -f \
        "${HTML_FILE}" \
        "${INFO_FILE}" \
        "${ARCHIVE}" \
        2>/dev/null || true
}

trap cleanup EXIT

log "Перевірка оновлень..."

if ! curl -fsSL \
    https://docs.fivem.net/docs/server-download/ \
    -o "${HTML_FILE}"; then
    log "Не вдалося перевірити оновлення; використовується локальна версія"
    start_current "$@"
fi

if ! python3 - "${HTML_FILE}" "${INFO_FILE}" "${CHANNEL}" <<'PY'
import json
import sys

from bs4 import BeautifulSoup

html_path = sys.argv[1]
info_path = sys.argv[2]
channel = sys.argv[3]

with open(html_path, encoding="utf-8") as f:
    soup = BeautifulSoup(f.read(), "html.parser")

script = soup.find("script", id="__NEXT_DATA__")

if script is None or not script.string:
    raise SystemExit("__NEXT_DATA__ not found")

data = json.loads(script.string)
page = data["props"]["pageProps"]

if channel == "enhanced":
    artifact = page["enhanced"]["linux"][0]
elif channel == "latest":
    artifact = page["legacy"]["latest"]["linux"][0]
elif channel == "recommended":
    artifact = page["legacy"]["recommended"]["linux"][0]
else:
    raise SystemExit(f"Unknown channel: {channel}")

download = artifact["downloadURL"]
parts = download.rstrip("/").split("/")

if channel == "enhanced":
    version = parts[4]
else:
    version = parts[-2]

with open(info_path, "w", encoding="utf-8") as f:
    f.write(f"{version}\n{download}\n")
PY
then
    log "Не вдалося прочитати інформацію про оновлення; використовується локальна версія"
    start_current "$@"
fi

LATEST_VERSION="$(sed -n '1p' "${INFO_FILE}")"
DOWNLOAD_URL="$(sed -n '2p' "${INFO_FILE}")"

CURRENT_VERSION=""

if [[ -f "${VERSION_FILE}" ]]; then
    CURRENT_VERSION="$(cat "${VERSION_FILE}")"
fi

if [[ "${CURRENT_VERSION}" != "${LATEST_VERSION}" ]]; then
    log "Поточна версія: ${CURRENT_VERSION:-<немає>}"
    log "Нова версія: ${LATEST_VERSION}"
    log "Завантаження..."

    ARCHIVE="$(mktemp --suffix=.tar.xz)"

    curl -fL \
        --retry 5 \
        --retry-delay 2 \
        -o "${ARCHIVE}" \
        "${DOWNLOAD_URL}"

    rm -rf "${UPDATE_DIR}"
    mkdir -p "${UPDATE_DIR}"

    log "Розпакування..."

    tar -xJf "${ARCHIVE}" -C "${UPDATE_DIR}"

    find "${UPDATE_DIR}" -type d -exec chmod 755 {} \;

    find "${UPDATE_DIR}" -type f \
        \( \
            -name "*.sh" \
            -o -name "cfx-server" \
            -o -name "ld-musl-x86_64.so.1" \
        \) \
        -exec chmod 755 {} \;

    [[ -x "${UPDATE_DIR}/run.sh" ]] || {
        log "run.sh не знайдено"
        exit 1
    }

    [[ -x "${UPDATE_DIR}/alpine/opt/cfx-server/cfx-server" ]] || {
        log "cfx-server не знайдено"
        exit 1
    }

    rm -rf "${CURRENT_DIR}"
    mv "${UPDATE_DIR}" "${CURRENT_DIR}"

    echo "${LATEST_VERSION}" > "${VERSION_FILE}"

    log "FiveM (${CHANNEL}) оновлено до ${LATEST_VERSION}"
else
    log "Вже встановлена остання версія (${LATEST_VERSION})"
fi

start_current "$@"
ENTRYPOINT

RUN chmod +x /usr/local/bin/fivem-entrypoint

FROM fivem-base AS volia-fivem

# ==================================================
# Volia integration
# ==================================================

COPY --chmod=755 tools/generate-fivem-environment-config.sh /usr/local/bin/generate-fivem-environment-config

RUN cat > /usr/local/bin/volia-fivem-entrypoint <<'ENTRYPOINT'
#!/bin/bash
set -Eeuo pipefail

/usr/local/bin/generate-fivem-environment-config

exec "$@"
ENTRYPOINT

RUN chmod +x /usr/local/bin/volia-fivem-entrypoint

EXPOSE 30120/tcp
EXPOSE 30120/udp
EXPOSE 40120/tcp

ENTRYPOINT ["/usr/local/bin/volia-fivem-entrypoint"]
CMD ["/usr/local/bin/fivem-entrypoint"]
