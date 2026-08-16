#!/usr/bin/env bash
set -Eeuo pipefail

readonly mode="${1:-}"
readonly manifest_path="txData/server/resources/volia/fxmanifest.lua"
readonly loadscreen_path="ui/loading/index.html"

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

temporary_path="$(mktemp)"

cleanup() {
  rm -f "${temporary_path}"
}

trap cleanup EXIT

sed -E \
  -e "s@^-- ui-mode: (dev|prod)\$@-- ui-mode: ${mode}@" \
  -e "s@^ui_page '.*'\$@ui_page '${ui_page}'@" \
  -e "s@^loadscreen '.*'\$@loadscreen '${loadscreen_path}'@" \
  "${manifest_path}" > "${temporary_path}"

grep -qx -- "-- ui-mode: ${mode}" "${temporary_path}" || {
  echo "Не знайдено маркер ui-mode у ${manifest_path}" >&2
  exit 1
}

grep -qx -- "ui_page '${ui_page}'" "${temporary_path}" || {
	echo "Не вдалося встановити ui_page: ${ui_page}" >&2
	exit 1
}

grep -qx -- "loadscreen '${loadscreen_path}'" "${temporary_path}" || {
	echo "Не вдалося встановити loadscreen: ${loadscreen_path}" >&2
	exit 1
}

mv "${temporary_path}" "${manifest_path}"
trap - EXIT

echo "UI-режим: ${mode} (${ui_page})"
