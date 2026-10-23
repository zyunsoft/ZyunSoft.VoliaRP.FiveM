#!/usr/bin/env bash
set -Eeuo pipefail

readonly mode="${1:-}"
readonly manifest_path="txData/server/resources/volia/fxmanifest.lua"

case "${mode}" in
  prod)
    ui_page="ui/index.html"
    ;;
  dev)
    : "${UI_DEV_HOST:?UI_DEV_HOST має бути заданий для dev-режиму}"
    ui_page="https://${UI_DEV_HOST}"
    ;;
  *)
    echo "Використання: $0 <dev|prod>" >&2
    exit 1
    ;;
esac

[[ -f "${manifest_path}" ]] || {
  echo "Маніфест не знайдено: ${manifest_path}" >&2
  exit 1
}

temporary_path="$(mktemp "${manifest_path}.tmp.XXXXXX")"

cleanup() {
  rm -f "${temporary_path}"
}

trap cleanup EXIT

escaped_ui_page="$(printf '%s' "${ui_page}" | sed 's/[\\&@]/\\&/g')"

sed -E \
  -e "s@^-- ui-mode: (dev|prod)\$@-- ui-mode: ${mode}@" \
  -e "s@^[[:space:]]*ui_page([[:space:]]+['\"].*['\"]|[[:space:]]*\\([[:space:]]*['\"].*['\"][[:space:]]*\\))[[:space:]]*\$@ui_page('${escaped_ui_page}')@" \
  "${manifest_path}" > "${temporary_path}"

grep -Fqx -- "-- ui-mode: ${mode}" "${temporary_path}" || {
  echo "Не знайдено маркер ui-mode у ${manifest_path}" >&2
  exit 1
}

grep -Fqx -- "ui_page('${ui_page}')" "${temporary_path}" || {
	echo "Не вдалося встановити ui_page: ${ui_page}" >&2
	exit 1
}

chmod --reference="${manifest_path}" "${temporary_path}"
mv "${temporary_path}" "${manifest_path}"
trap - EXIT

echo "UI-режим: ${mode} (${ui_page})"
