#!/usr/bin/env bash
# Общие функции: исходники и рабочие данные хранятся отдельно.
set -Eeuo pipefail
umask 077
readonly SOURCE_COMMIT=a8e72530bb3ea70bd44fb0a90b2c89fa0080b8f9
readonly SDK_NAME=KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166_ru.deb
readonly SDK_PREFIX=/opt/KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DEPLOYMENT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
export RTK_HOME=${RTK_HOME:-"$HOME/RTK_LAB"}
export RTK_RUNTIME="$RTK_HOME/runtime"
export RTK_IMAGE=rtk-vm1-simulator:a8e7253-kce130166
REPO="$RTK_HOME/src/RTK-Security-Testbed"
STATE="$RTK_HOME/state"
LOGS="$RTK_HOME/logs"
COMPOSE="$DEPLOYMENT_DIR/config/compose-vm1.yml"
die() { printf 'ОШИБКА: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null || die "Не найдена команда $1"; }
init_log() {
    mkdir -p -- "$STATE" "$LOGS" "$RTK_RUNTIME"
    local name=${1:?}
    exec > >(tee -a "$LOGS/$(date -u +%Y%m%dT%H%M%SZ)-$name-$$.log") 2>&1
    trap 'printf "ОШИБКА: строка %s, код %s\n" "$LINENO" "$?" >&2' ERR
}
require_user() {
    [[ $EUID -ne 0 ]] || die 'Запустите от обычного пользователя Ubuntu: sudo используется только для установки пакетов.'
}
require_ubuntu() {
    # shellcheck source=/dev/null
    source /etc/os-release
    [[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || die 'Требуется Ubuntu 22.04 x86_64.'
    [[ $(uname -m) == x86_64 ]] || die 'Требуется архитектура x86_64.'
}
docker_ready() {
    need docker
    docker info >/dev/null || die 'Docker недоступен. Проверьте службу и права пользователя; после добавления в docker выйдите и войдите в Ubuntu.'
    docker compose version >/dev/null 2>&1 || die 'Нет Docker Compose plugin. Выполните 03_Install_Dependencies.sh.'
}
dc() { docker compose --project-name rtkvm1 -f "$COMPOSE" "$@"; }
assert_source() {
    [[ -d "$REPO/.git" ]] || die 'Сначала выполните 04_Deploy_RTK.sh.'
    [[ $(git -C "$REPO" rev-parse HEAD) == "$SOURCE_COMMIT" ]] || die 'Коммит исходников отличается от контрольного.'
    [[ -z $(git -C "$REPO" status --porcelain --untracked-files=normal) ]] || die 'Исходники изменены. Изменения сохранены; продолжение остановлено.'
}
image_id() { docker image inspect "$RTK_IMAGE" --format '{{.Id}}'; }
assert_image() {
    [[ -s "$STATE/image-id.txt" ]] || die 'Нет паспорта Docker-образа. Выполните 04_Deploy_RTK.sh.'
    [[ $(image_id) == "$(cat "$STATE/image-id.txt")" ]] || die 'Тег Docker указывает на другой образ. Продолжение остановлено.'
}
assert_run() {
    [[ -s "$STATE/current-run.json" ]] || die 'Нет данных запуска. Выполните 05_Run_RTK.sh.'
}
assert_runtime() {
    [[ -s $RTK_RUNTIME/.rtk-vm1-runtime ]] || die 'Рабочее дерево не подготовлено шагом 04.'
    [[ $(cat "$RTK_RUNTIME/.rtk-vm1-runtime") == "$SOURCE_COMMIT" ]] || die 'Рабочее дерево относится к другому коммиту.'
    python3 - "$REPO" "$RTK_RUNTIME" <<'PY'
import pathlib, subprocess, sys
src, dst = map(pathlib.Path, sys.argv[1:])
names = subprocess.check_output(['git', '-C', str(src), 'ls-files', '-z', 'kos', 'ardupilot', 'planner']).split(b'\0')
for raw in names:
    if not raw: continue
    name = raw.decode()
    if not (dst/name).is_file() or (src/name).read_bytes() != (dst/name).read_bytes():
        raise SystemExit('Изменён или отсутствует рабочий исходник: ' + name)
PY
}
