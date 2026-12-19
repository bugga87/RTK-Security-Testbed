#!/usr/bin/env bash
# Установка на чистой Ubuntu Desktop 22.04; системные обновления не выполняются.
source "$(dirname -- "$0")/common.sh"
require_user
require_ubuntu
init_log dependencies
need sudo
sudo -v
if ! dpkg-query -W -f='${Status}' software-properties-common 2>/dev/null | grep -q 'install ok installed'; then
    sudo apt-get update
    sudo apt-get install -y software-properties-common
fi
sudo add-apt-repository -y universe
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg git make rsync jq \
    python3 python3-pip libfuse2 libxcb-xinerama0 libxkbcommon-x11-0 \
    libgl1 libglib2.0-0 x11-utils

# Уже установленный Docker Engine сохраняется. Plugin устанавливается из официального репозитория.
if ! command -v docker >/dev/null || ! docker compose version >/dev/null 2>&1; then
    # Не добавляем второй источник с другим Signed-By, если официальный источник уже настроен.
    if grep -Rqs 'https://download.docker.com/linux/ubuntu' /etc/apt/sources.list /etc/apt/sources.list.d 2>/dev/null; then
        printf 'Используется существующий официальный APT-источник Docker.\n'
    else
    key_tmp=$(mktemp)
    trap 'rm -f -- "$key_tmp"' EXIT
    curl --fail --silent --show-error --location https://download.docker.com/linux/ubuntu/gpg -o "$key_tmp"
    actual=$(gpg --show-keys --with-colons "$key_tmp" | awk -F: '$1=="fpr" {print $10; exit}')
    [[ $actual == 9DC858229FC7DD38854AE2D88D81803C0EBFCD88 ]] || die 'Отпечаток ключа Docker не совпал.'
    sudo install -d -m 0755 /etc/apt/keyrings
    if [[ -e /etc/apt/keyrings/rtk-docker.asc ]]; then
        cmp -s "$key_tmp" /etc/apt/keyrings/rtk-docker.asc || die 'Существующий rtk-docker.asc отличается; файл сохранён.'
    else
        sudo install -m 0644 "$key_tmp" /etc/apt/keyrings/rtk-docker.asc
    fi
    apt_line="deb [arch=amd64 signed-by=/etc/apt/keyrings/rtk-docker.asc] https://download.docker.com/linux/ubuntu jammy stable"
    source_file=/etc/apt/sources.list.d/rtk-docker.list
    if [[ -e $source_file ]]; then
        [[ $(cat "$source_file") == "$apt_line" ]] || die 'Существующий rtk-docker.list отличается; файл сохранён.'
    else
        printf '%s\n' "$apt_line" | sudo tee "$source_file" >/dev/null
    fi
    fi
    sudo apt-get update
    if command -v docker >/dev/null; then
        sudo apt-get install -y docker-compose-plugin
    else
        sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    fi
fi
sudo systemctl enable --now docker
if ! id -nG | tr ' ' '\n' | grep -qx docker; then
    sudo usermod -aG docker "$USER"
    printf 'Пользователь добавлен в docker. Выйдите и снова войдите в Ubuntu перед шагом 04. Группа docker предоставляет административные права внутри ВМ.\n'
fi
dpkg-query -W > "$STATE/host-packages.tsv"
docker --version
docker compose version
printf 'Зависимости подготовлены. SDK устанавливается внутри образа на шаге 04 из локального законно полученного DEB.\n'
