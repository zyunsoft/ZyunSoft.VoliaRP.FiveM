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
write_convar Service__PlayerRateLimitWindowMilliseconds
write_convar Service__PlayerRateLimitMaxRequests
write_convar Service__EventsPollIntervalMilliseconds
write_convar Service__EventsPollRetryDelayMilliseconds
write_convar Service__EventsPollTake
write_convar Service__EventsPollLeaseSeconds
write_convar Service__EventsHealthTimeoutMilliseconds
write_convar Service__EventsFailureGraceMilliseconds
