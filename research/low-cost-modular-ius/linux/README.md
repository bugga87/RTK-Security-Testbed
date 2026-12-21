# Подготовка ТВ-приставки / TV box preparation

Источники / Sources:
- Armbian guide: https://docs.armbian.com/getting-started/
- Support caveats: https://docs.armbian.com/user-guide/faq/
- Community Amlogic builds: https://github.com/ophub/amlogic-s9xxx-armbian
- Releases: https://github.com/ophub/amlogic-s9xxx-armbian/releases
- Model database: https://github.com/ophub/amlogic-s9xxx-armbian/blob/main/build-armbian/armbian-files/common-files/etc/model_database.conf
- RK3318/RK3328 community and Multitool: https://forum.armbian.com/topic/26978-csc-armbian-for-rk3318rk3328-tv-box-boards/
- Rufus: https://rufus.ie/
- Etcher: https://github.com/balena-io/etcher

## Контрольные точки / Gates
1. Идентификация SoC, маркировки PCB, RAM, eMMC, блока питания. / Identify SoC, PCB revision, RAM, eMMC and supply.
2. Найти документацию именно этой ревизии и штатный путь восстановления; сохранить заводской образ локально, если это поддерживается. / Find exact board documentation and recovery route; retain original image locally if supported.
3. Выбрать образ Debian или Ubuntu ARM64 из подходящего проекта. Проверить опубликованную контрольную сумму или подпись; записать источник и версию. / Choose matching ARM64 image, check upstream hash/signature and record origin/version.
4. Записать внешний носитель, не изменяя внутренний накопитель. Использовать только документированный способ загрузки для платы. / Prepare external media without altering internal storage; use board-specific documented boot method.
5. Первый запуск в изолированной лабораторной сети: сменить стандартные пароли, проверить CPU, RAM, USB, Ethernet, температуру. / Isolated first boot, replace default credentials, verify interfaces and temperatures.
6. Не переносить на eMMC до успешных повторных запусков и проверки восстановления. / No internal flash installation until repeated boot and recovery checks pass.

Read-only inventory commands: `uname -a`, `cat /etc/os-release`, `lscpu`, `free -h`, `lsblk`, `ip -br link`, `lsusb`. Before sharing logs, remove serial numbers, MAC addresses and credentials.

Сборки сообщества не равны официальной поддержке Armbian. Под одним торговым названием встречаются различные платы. Универсальный образ не гарантируется. / Community support is not official board support; model names do not guarantee identical hardware.

Offline bundle manifest: device/revision, image URL, release tag, SHA-256, license, dependency package versions, date, verification result. Keep binaries locally until redistribution rights are checked.
