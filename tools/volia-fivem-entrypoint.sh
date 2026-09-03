#!/bin/bash
set -Eeuo pipefail

/usr/local/bin/generate-fivem-environment-config

exec "$@"
