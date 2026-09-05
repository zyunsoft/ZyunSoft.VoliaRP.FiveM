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

	[[ -n "${value}" ]] || return 0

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
write_convar Service__Events__PollIntervalMilliseconds
write_convar Service__Events__PollRetryDelayMilliseconds
write_convar Service__Events__StartupDelayMilliseconds
write_convar Service__Events__PollTake
write_convar Service__Events__PollLeaseSeconds
write_convar World__Halloween__Enabled
write_convar World__Halloween__PeriodStart
write_convar World__Halloween__PeriodEnd
write_convar World__Halloween__NightStartHour
write_convar World__Halloween__NightEndHour
write_convar World__Halloween__NightOnly
write_convar World__Christmas__Enabled
write_convar World__Christmas__PeriodStart
write_convar World__Christmas__PeriodEnd
write_convar World__Christmas__NightStartHour
write_convar World__Christmas__NightEndHour
write_convar World__Christmas__NightOnly
