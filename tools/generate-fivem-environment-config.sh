#!/bin/bash
set -Eeuo pipefail

data_path="${TXHOST_DATA_PATH:-/txData}"
environment_config="${data_path}/server/environment.cfg"

escape_cfg_value() {
	printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e ':a;N;$!ba;s/\n/ /g'
}

write_convar() {
	local name="$1"
	local value="${!name:-}"

	[[ -n "${value}" ]] || return

	printf 'set %s "%s"\n' "${name}" "$(escape_cfg_value "${value}")" >> "${environment_config}"
}

mkdir -p "$(dirname "${environment_config}")"
umask 077
: > "${environment_config}"

write_convar Service__BaseAddress
write_convar Service__AccessToken
write_convar Service__RequestTimeoutMilliseconds
