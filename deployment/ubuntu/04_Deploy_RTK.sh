#!/usr/bin/env bash
# Пример: bash 04_Deploy_RTK.sh "$HOME/Downloads/KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166_ru.deb"
source "$(dirname -- "$0")/common.sh"
require_user
require_ubuntu
init_log deploy
docker_ready
for cmd in git rsync sha256sum dpkg-deb python3; do need "$cmd"; done
[[ $# == 1 ]] || die "Укажите единственный аргумент: путь к $SDK_NAME"
sdk=$(realpath -- "$1")
[[ -f $sdk && $(basename -- "$sdk") == "$SDK_NAME" ]] || die "Нужен файл $SDK_NAME"
version=$(dpkg-deb -f "$sdk" Version)
[[ $version == 1.3.0.166 || $version == 1.3.0.166-* ]] || die "Версия DEB $version не соответствует 1.3.0.166."
dpkg-deb -c "$sdk" > "$STATE/sdk-contents.txt"
grep -q './opt/KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166/' "$STATE/sdk-contents.txt" || die 'В DEB нет ожидаемого каталога SDK RaspberryPi4b.'
sdk_hash=$(sha256sum "$sdk" | cut -d' ' -f1)
printf '%s\n' "$sdk_hash" > "$STATE/sdk-sha256.txt"
mkdir -p "$RTK_HOME/src"
if [[ ! -e $REPO ]]; then
    git clone --filter=blob:none --no-checkout --single-branch --branch main \
        https://github.com/bugga87/RTK-Security-Testbed.git "$REPO"
    git -C "$REPO" checkout --detach "$SOURCE_COMMIT"
fi
assert_source

# Отдельный build context: лицензионный DEB не попадает в клонированный репозиторий.
context="$RTK_HOME/build-context"
if [[ -e $context && ! -f $context/.rtk-vm1-context ]]; then
    die "Каталог $context уже существует без метки стенда. Он сохранён."
fi
mkdir -p "$context"
printf '%s\n' "$SOURCE_COMMIT" > "$context/.rtk-vm1-context"
for part in ardupilot kos tests; do rsync -a "$REPO/$part/" "$context/$part/"; done
if [[ -e $context/$SDK_NAME ]]; then
    [[ $(sha256sum "$context/$SDK_NAME" | cut -d' ' -f1) == "$sdk_hash" ]] || die 'В build context уже лежит другой SDK; перезапись остановлена.'
else
    cp -- "$sdk" "$context/$SDK_NAME"
fi
cp -- "$DEPLOYMENT_DIR/config/Dockerfile.vm1" "$context/Dockerfile"
recipe_hash=$(sha256sum "$context/Dockerfile" | cut -d' ' -f1)
printf '.rtk-vm1-context\n' > "$context/.dockerignore"
if docker image inspect "$RTK_IMAGE" >/dev/null 2>&1; then
    [[ $(docker image inspect "$RTK_IMAGE" --format '{{index .Config.Labels "org.rtk.sdk.sha256"}}') == "$sdk_hash" ]] || die 'Существующий Docker-образ собран с другим SDK.'
    [[ $(docker image inspect "$RTK_IMAGE" --format '{{index .Config.Labels "org.rtk.source"}}') == "$SOURCE_COMMIT" ]] || die 'Тег занят другим Docker-образом.'
    [[ $(docker image inspect "$RTK_IMAGE" --format '{{index .Config.Labels "org.rtk.recipe.sha256"}}') == "$recipe_hash" ]] || die 'Рецепт существующего образа отличается; автоматическая замена образа остановлена.'
    [[ $(docker image inspect "$RTK_IMAGE" --format '{{index .Config.Labels "org.rtk.uid"}}') == "$(id -u)" ]] || die 'UID пользователя отличается от UID существующего образа.'
    [[ $(docker image inspect "$RTK_IMAGE" --format '{{index .Config.Labels "org.rtk.gid"}}') == "$(id -g)" ]] || die 'GID пользователя отличается от GID существующего образа.'
    printf 'Используется ранее собранный образ, пересборка не требуется.\n'
else
    [[ $(df -Pk "$RTK_HOME" | awk 'NR==2 {print $4}') -ge 52428800 ]] || die 'Для первой сборки требуется минимум 50 GiB свободного места внутри ВМ.'
    docker build --build-arg "RTK_UID=$(id -u)" --build-arg "RTK_GID=$(id -g)" \
        --label "org.rtk.source=$SOURCE_COMMIT" --label "org.rtk.sdk.sha256=$sdk_hash" \
        --label "org.rtk.recipe.sha256=$recipe_hash" --label "org.rtk.uid=$(id -u)" --label "org.rtk.gid=$(id -g)" \
        -t "$RTK_IMAGE" "$context"
fi
image_id > "$STATE/image-id.txt"
docker image inspect "$RTK_IMAGE" > "$STATE/image-inspect.json"
docker run --rm "$RTK_IMAGE" sh -c 'set -eu; dpkg-query -W; python3 -m pip freeze; command -v qemu-system-aarch64; qemu-system-aarch64 --version' > "$STATE/container-packages.txt"

# Рабочие деревья содержат сборку, EEPROM и журналы; их не чистим при повторном запуске.
if [[ ! -f $RTK_RUNTIME/.rtk-vm1-runtime ]]; then
    for part in ardupilot kos planner mavproxy; do
        [[ ! -e $RTK_RUNTIME/$part ]] || die "Существующий каталог $RTK_RUNTIME/$part не принадлежит этому комплекту. Он сохранён."
    done
    for part in ardupilot kos planner; do cp -a -- "$REPO/$part" "$RTK_RUNTIME/$part"; done
    printf '%s\n' "$SOURCE_COMMIT" > "$RTK_RUNTIME/.rtk-vm1-runtime"
fi
assert_runtime
mkdir -p "$RTK_RUNTIME/mavproxy" "$RTK_RUNTIME/ardupilot/logs"
chmod u+x "$RTK_RUNTIME/planner/APM_Planner.AppImage"
# cross-build --target sim не завершается: он запускает QEMU. Поэтому сборка проверяется отдельной целью.
docker run --rm -v "$RTK_RUNTIME/kos:/home/user/kos" -w /home/user/kos "$RTK_IMAGE" \
    bash -c 'set -euo pipefail; s=/opt/KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166; export PATH="$s/toolchain/bin:$PATH"; "$s/toolchain/bin/cmake" -G "Unix Makefiles" -S . -B build -D SIMULATION=TRUE -D SERVER=FALSE -D UNIT_TESTS=FALSE -D PAL_TESTS=FALSE -D BOARD_ID= -D SIMULATOR_IP=172.28.0.2 -D SERVER_IP=172.28.0.4 -D MQTT_IP=172.28.0.5 -D COORD_SRC=1 -D ALT_SRC=1 -D CMAKE_BUILD_TYPE=Debug -D CMAKE_INSTALL_PREFIX=/home/user/kos/install -D CMAKE_FIND_ROOT_PATH="$s/sysroot-aarch64-kos" -D CMAKE_TOOLCHAIN_FILE="$s/toolchain/share/toolchain-aarch64-kos.cmake"; "$s/toolchain/bin/cmake" --build build --target kos-qemu-image --parallel 2 --verbose'
dc config --quiet
printf '%s\n' "$(date -u +%FT%TZ)" > "$STATE/build-succeeded-utc.txt"
printf 'Образ и KasperskyOS собраны. Коммит: %s. Журналы: %s\n' "$SOURCE_COMMIT" "$LOGS"
