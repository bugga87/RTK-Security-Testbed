#!/usr/bin/env bash
# bash 05_Run_RTK.sh [--stop | --no-planner]
source "$(dirname -- "$0")/common.sh"
require_user
require_ubuntu
init_log run
docker_ready
assert_source
assert_image
mode=${1:-}
[[ $# -le 1 && ( -z $mode || $mode == --stop || $mode == --no-planner ) ]] || die 'Допустимы только --stop или --no-planner.'
if [[ $mode == --stop ]]; then
    archive="$LOGS/stop-$(date -u +%Y%m%dT%H%M%SZ)-$$"
    mkdir -p "$archive"
    dc logs --no-color --timestamps > "$archive/compose.log" 2>&1
    dc stop --timeout 30
    cp -a "$RTK_RUNTIME/mavproxy" "$archive/"
    cp -a "$RTK_RUNTIME/ardupilot/logs" "$archive/sitl-logs"
    printf 'Контейнеры остановлены; данные сохранены в %s. APM Planner закройте обычным способом.\n' "$archive"
    exit 0
fi
assert_runtime
[[ -s $STATE/build-succeeded-utc.txt ]] || die 'Нет отметки успешной сборки; выполните шаг 04.'
need python3
# Проверяем пересечение сети с чужими контейнерами, ничего не перенастраивая.
mapfile -t allnets < <(docker network ls -q)
if [[ ${#allnets[@]} -gt 0 ]]; then
    docker network inspect "${allnets[@]}" > "$STATE/networks.json"
    python3 - "$STATE/networks.json" <<'PY'
import ipaddress,json,sys
expected=ipaddress.ip_network('172.28.0.0/16')
for n in json.load(open(sys.argv[1])):
    if (n.get('Labels') or {}).get('com.docker.compose.project') == 'rtkvm1': continue
    for cfg in n.get('IPAM',{}).get('Config',[]) or []:
        raw=cfg.get('Subnet')
        if raw and ipaddress.ip_network(raw).version==4 and expected.overlaps(ipaddress.ip_network(raw)):
            raise SystemExit('Сеть 172.28.0.0/16 пересекается с сетью '+n['Name']+'. Чужая сеть сохранена.')
PY
fi
mapfile -t active < <(dc ps --status running -q)
if [[ ${#active[@]} -eq 0 ]]; then
    # Сохраняем предыдущие телеметрические данные перед повторным запуском MAVProxy.
    prior="$LOGS/prior-$(date -u +%Y%m%dT%H%M%SZ)-$$"
    mkdir -p "$prior"
    cp -a "$RTK_RUNTIME/mavproxy" "$prior/"
    cp -a "$RTK_RUNTIME/ardupilot/logs" "$prior/sitl-logs"
    python3 - "$STATE/current-run.json" "$SOURCE_COMMIT" "$(image_id)" <<'PY'
import datetime,json,sys,uuid
json.dump(dict(run_id=str(uuid.uuid4()),started_at_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),source_commit=sys.argv[2],image_id=sys.argv[3]),open(sys.argv[1],'w'),indent=2)
PY
    dc up -d --no-build
elif [[ ${#active[@]} -eq 3 ]]; then
    assert_run
    printf 'Компоненты уже запущены. Сохраняется текущий run_id.\n'
else
    die 'Часть компонентов запущена, часть остановлена. Сначала выполните диагностику 06; для согласованного перезапуска используйте 05 --stop.'
fi
dc ps
if [[ $mode != --no-planner ]]; then
    [[ -n ${DISPLAY:-} ]] || die 'Нет графической сессии Ubuntu. Контейнеры запущены; войдите в Desktop и повторите 05 без sudo.'
    if [[ -f $STATE/planner.pid ]] && kill -0 "$(cat "$STATE/planner.pid")" 2>/dev/null; then
        printf 'Процесс APM Planner из предыдущего запуска ещё активен.\n'
    else
        nohup "$RTK_RUNTIME/planner/APM_Planner.AppImage" > "$LOGS/apm-$(date -u +%Y%m%dT%H%M%SZ).log" 2>&1 < /dev/null &
        printf '%s\n' "$!" > "$STATE/planner.pid"
    fi
fi
printf 'Штатный offline-режим запущен. В APM Planner используйте UDP14550. Выполните 06 для проверки готовности; сборка/загрузка KOS может занять несколько минут.\n'
