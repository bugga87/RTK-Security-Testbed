#!/usr/bin/env bash
# Без evidence отчёт остаётся незавершённым: это ожидаемый результат диагностики.
source "$(dirname -- "$0")/common.sh"
require_user
require_ubuntu
init_log check
docker_ready
assert_source
assert_image
assert_runtime
assert_run
exec python3 "$DEPLOYMENT_DIR/diagnostics/check_rtk.py" "$@"
