# Каталог ПО / Software catalog

Первоначальная цель — воспроизводимые измерения вычислительных модулей и учебная симуляция, не готовая система управления физическими приводами. / Initial scope: reproducible computing tests and classroom simulation, not a physical actuator-control stack.

| ПО / Software | Назначение / Purpose | Источник / Upstream |
|---|---|---|
| Armbian community | ARM Linux | https://github.com/ophub/amlogic-s9xxx-armbian |
| Rufus | Запись носителей / Image writing | https://rufus.ie/ |
| Etcher | Запись и верификация / Image writing and verification | https://github.com/balena-io/etcher |
| Python 3 + sqlite3 | Журналирование локальных измерений / Local measurements | https://docs.python.org/3/library/sqlite3.html |
| stress-ng | Проверка устойчивости / Stability stress test | https://github.com/stress-ng/stress-ng |
| iperf3 | Измерения в локальной сети / LAN throughput tests | https://github.com/esnet/iperf |
| ROS 2 docs | Учебная архитектура обмена сообщениями / Educational middleware | https://github.com/ros2/ros2_documentation |
| turtlesim | Экранная учебная симуляция / Screen-based simulation | https://github.com/ros/ros_tutorials |
| rosbag2 | Запись и воспроизведение синтетических данных / Simulated data recording | https://github.com/ros2/rosbag2 |
| Gazebo Harmonic | Симуляция на ПК / PC-based simulation | https://gazebosim.org/docs/harmonic/ros_installation/ |
| OpenCV | Обработка статических тестовых изображений / Static test images | https://docs.opencv.org/4.x/ |
| ESP-IDF | Учебные опыты со светодиодами и датчиками / Classroom LED and sensor exercises | https://docs.espressif.com/projects/esp-idf/en/stable/esp32/ |
| Arduino IDE | Учебная разработка / Classroom development | https://docs.arduino.cc/software/ide/ |

Базовый профиль: Linux CLI + Python + SQLite. Расширенный: ROS 2 Jazzy на совместимой Ubuntu 24.04 ARM64; Gazebo Harmonic предпочтительно на отдельном ПК. Совместимость с конкретной сборкой приставки не подтверждена. Сайт документации ROS 2 ограничил доступ при проверке; доступен оригинальный GitHub-репозиторий документации.
Base profile: Linux CLI + Python + SQLite. Extended: ROS 2 Jazzy on compatible Ubuntu 24.04 ARM64; Gazebo Harmonic preferably on a separate PC. Device-specific compatibility is untested. ROS documentation website denied automated access; upstream docs repository is reachable.

При фиксации версии записать пакет, релиз, архитектуру, лицензию, URL, хеш и статус проверки. / Record package, version, architecture, license, URL, hash and validation status. No unverified binary bundles.
