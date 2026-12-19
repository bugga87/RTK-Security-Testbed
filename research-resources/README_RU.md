# Резервный фонд научного ПО

Дата формирования: 20.12.2026. Сохранены неизменённые выборочные файлы открытых проектов. Это не полные исходные деревья, не готовые дистрибутивы и не автономный комплект зависимостей. Оригинальные лицензии сохранены рядом с файлами. Лицензия основного репозитория не заменяет лицензии сторонних материалов.

## Состав и происхождение

| Проект | Исходный коммит | Лицензия | Назначение |
|---|---|---|---|
| pytest | [45dea6c](https://github.com/pytest-dev/pytest/tree/45dea6ca71ae2a13164154fb1f4c0fb7fd0b2587) | MIT | Тестирование Python |
| RDFLib | [1219020](https://github.com/RDFLib/rdflib/tree/121902025a56d501e4c308ede1cae34893c11e12) | BSD 3-Clause | RDF/SPARQL |
| PyMC | [c5d918d](https://github.com/pymc-devs/pymc/tree/c5d918d65cb992cc25606f410cf65cbd621b8872) | Apache 2.0; см. оригинальный LICENSE | Статистическое моделирование |
| PlotJuggler | [55256df](https://github.com/PlotJuggler/PlotJuggler/tree/55256df7ba5bb7001f14a5fb6c08b429b7bb0cff) | MPL 2.0 | Визуализация временных рядов |

## Проверка целостности

Git blob SHA исходного и сохранённого файла сопоставлены через GitHub. Это идентификаторы Git-объектов, не SHA-256 дистрибутивов.

| Файл | Git blob SHA источника | Совпадение |
|---|---|---|
| [pytest-dev/pytest/LICENSE](upstream/pytest-dev/pytest/LICENSE) | `c3f1657fce94589bd1ec7cead810639047f3d359` | да |
| [pytest-dev/pytest/README.rst](upstream/pytest-dev/pytest/README.rst) | `ae990f45ccb4d011407fdd5424719b6a70099fcc` | да |
| [pytest-dev/pytest/doc/en/getting-started.rst](upstream/pytest-dev/pytest/doc/en/getting-started.rst) | `47f5b8f09121fe76b40fe3823e1aa7a597502526` | да |
| [pytest-dev/pytest/doc/en/how-to/parametrize.rst](upstream/pytest-dev/pytest/doc/en/how-to/parametrize.rst) | `5de284727054632898135ab4b71e3f465cf08de5` | да |
| [pytest-dev/pytest/pyproject.toml](upstream/pytest-dev/pytest/pyproject.toml) | `d95d863768c860cb716380965e9faaf7cb52cae9` | да |
| [RDFLib/rdflib/LICENSE](upstream/RDFLib/rdflib/LICENSE) | `4972574c7b888f820f3f3e3ee50f06e05f7d4849` | да |
| [RDFLib/rdflib/README.md](upstream/RDFLib/rdflib/README.md) | `104ec2a113b5adb1b88fcc5005255ed2e7689f97` | да |
| [RDFLib/rdflib/examples/prepared_query.py](upstream/RDFLib/rdflib/examples/prepared_query.py) | `a297bcbe9e6ba4242ce7c838af5bffa790eb1f4c` | да |
| [RDFLib/rdflib/pyproject.toml](upstream/RDFLib/rdflib/pyproject.toml) | `f6a37b0ed2f234282644bd857cd032a3a8adc683` | да |
| [pymc-devs/pymc/LICENSE](upstream/pymc-devs/pymc/LICENSE) | `8a53247c40c863c3abb13c2e9fb059af7c1e0e47` | да |
| [pymc-devs/pymc/README.rst](upstream/pymc-devs/pymc/README.rst) | `42d134552988716f325201c171b8b0280c5fdb00` | да |
| [pymc-devs/pymc/pyproject.toml](upstream/pymc-devs/pymc/pyproject.toml) | `bb018658093e4610a33648bcd20043c06cfc0123` | да |
| [PlotJuggler/PlotJuggler/LICENSE](upstream/PlotJuggler/PlotJuggler/LICENSE) | `d0a1fa1482eea82e19510e7920cbe3a03e41f691` | да |
| [PlotJuggler/PlotJuggler/README.md](upstream/PlotJuggler/PlotJuggler/README.md) | `0d06e385e283561f64da21f5741f928933a4e49a` | да |

## Ограничения

- Выбраны текстовые файлы, метаданные, руководства и один пример Python; внешние изображения и ссылки в README могут требовать интернет.
- Зафиксированы коммиты разработки, а не проверенные стабильные релизы. Для PyMC в сохранённом pyproject.toml требуется Python >=3.12; совместимость с Python 3.11 не подтверждена. Версии для автономного рабочего места следует подбирать отдельно.
- Для полноценного архива потребуются исходные архивы или Git-клоны, полный комплект лицензий зависимостей, установочные пакеты и проверка автономной установки. Никакие зависимости здесь не устанавливались.
- Не публиковать закрытые материалы, локальные журналы, ключи или сторонние SDK без разрешения.


## Дополнение: выборочные файлы стабильных версий (20.12.2026)

Добавлено 20 оригинальных файлов. Общий объём фонда: 34 сторонних файла и данный каталог, 7 уникальных проектов. Версии ниже выбраны для дальнейшей проверки на Python 3.11; заявленные минимальные требования не исключают несовместимость зависимостей. Это частичные копии, а не установочные комплекты. Все 20 идентификаторов Git blob после записи совпали с источником.

| Проект и версия | Исходный коммит | Лицензия | Требование Python по метаданным | Файлов |
|---|---|---|---|---:|
| [lmfit/uncertainties 3.2.3](releases/lmfit/uncertainties/3.2.3) | [814e068](https://github.com/lmfit/uncertainties/tree/814e068d534a0fc4700c08984a7a0f7d67da688f) | BSD 3-Clause | >=3.8 | 7 |
| [networkx/networkx 3.4.2](releases/networkx/networkx/3.4.2) | [2acf159](https://github.com/networkx/networkx/tree/2acf1590f82757c01a57b81b8c5dfb79e60aa416) | BSD 3-Clause | >=3.10 | 5 |
| [pymc-devs/pymc 5.25.1](releases/pymc-devs/pymc/5.25.1) | [5d4c33c](https://github.com/pymc-devs/pymc/tree/5d4c33cf19626502bd8035d5acc36b4980fca731) | Apache 2.0; см. LICENSE | >=3.10 (setup.py) | 4 |
| [scipy/scipy 1.15.3](releases/scipy/scipy/1.15.3) | [e29dcb6](https://github.com/scipy/scipy/tree/e29dcb65a2040f04819b426a04b60d44a8f69c04) | BSD 3-Clause | >=3.10 | 4 |

### Идентификаторы исходных файлов

| Сохранённый файл | Git blob SHA | Совпадение |
|---|---|---|
| [lmfit/uncertainties/3.2.3/LICENSE.txt](releases/lmfit/uncertainties/3.2.3/LICENSE.txt) | `a5ed3c135bb01c19f3ed3699b69ec903f01200df` | да |
| [lmfit/uncertainties/3.2.3/README.rst](releases/lmfit/uncertainties/3.2.3/README.rst) | `3089a4b656cad73065c32d9a679b04fe3a3b2d0e` | да |
| [lmfit/uncertainties/3.2.3/pyproject.toml](releases/lmfit/uncertainties/3.2.3/pyproject.toml) | `e552acb1f2f2d46b5f138de87a8e0ba44c958313` | да |
| [lmfit/uncertainties/3.2.3/uncertainties/__init__.py](releases/lmfit/uncertainties/3.2.3/uncertainties/__init__.py) | `7b4fc17be6eb80ab46fe5ba3e2ea71d83128f84a` | да |
| [lmfit/uncertainties/3.2.3/uncertainties/core.py](releases/lmfit/uncertainties/3.2.3/uncertainties/core.py) | `f82db34304a7ec118d09963cf0c4ad5d19f8af67` | да |
| [lmfit/uncertainties/3.2.3/uncertainties/umath.py](releases/lmfit/uncertainties/3.2.3/uncertainties/umath.py) | `92d81367f1cd1313ef22e5a5d30aacdbf6d3b68e` | да |
| [lmfit/uncertainties/3.2.3/uncertainties/unumpy/core.py](releases/lmfit/uncertainties/3.2.3/uncertainties/unumpy/core.py) | `ddfbf5efa9224dc10ceefa2ff74778069f1a22d9` | да |
| [networkx/networkx/3.4.2/LICENSE.txt](releases/networkx/networkx/3.4.2/LICENSE.txt) | `100b4bffb00abd785f61fca42fea2ab74a70d7f7` | да |
| [networkx/networkx/3.4.2/README.rst](releases/networkx/networkx/3.4.2/README.rst) | `035aa9c69f0eddcc6739e36d033a7c5381666517` | да |
| [networkx/networkx/3.4.2/pyproject.toml](releases/networkx/networkx/3.4.2/pyproject.toml) | `18710f578d621febd844e04b6e6d23ce9d2b1fb2` | да |
| [networkx/networkx/3.4.2/examples/basic/plot_simple_graph.py](releases/networkx/networkx/3.4.2/examples/basic/plot_simple_graph.py) | `fcd7caf6ba0ddadbc22b6509b750912eb9229fc6` | да |
| [networkx/networkx/3.4.2/examples/drawing/plot_weighted_graph.py](releases/networkx/networkx/3.4.2/examples/drawing/plot_weighted_graph.py) | `0d9890c424d8a3bf636132558d35643f1cac7b45` | да |
| [pymc-devs/pymc/5.25.1/LICENSE](releases/pymc-devs/pymc/5.25.1/LICENSE) | `8a53247c40c863c3abb13c2e9fb059af7c1e0e47` | да |
| [pymc-devs/pymc/5.25.1/README.rst](releases/pymc-devs/pymc/5.25.1/README.rst) | `cec9cf4d56f18d04c021721e78a90845fa6bf2a9` | да |
| [pymc-devs/pymc/5.25.1/pyproject.toml](releases/pymc-devs/pymc/5.25.1/pyproject.toml) | `779a4e98d6edfb8ebfd5551031ffa94511e86392` | да |
| [pymc-devs/pymc/5.25.1/setup.py](releases/pymc-devs/pymc/5.25.1/setup.py) | `30e50981c3a3fc226d5a9833993e62f68c0247a8` | да |
| [scipy/scipy/1.15.3/LICENSE.txt](releases/scipy/scipy/1.15.3/LICENSE.txt) | `117117616e806a9bb960b1f32a552c8c912b0497` | да |
| [scipy/scipy/1.15.3/README.rst](releases/scipy/scipy/1.15.3/README.rst) | `84001ad56c21b1148935da3c40e046a82f25fff4` | да |
| [scipy/scipy/1.15.3/pyproject.toml](releases/scipy/scipy/1.15.3/pyproject.toml) | `0cf5122d85454f2d04eb593d0c078040d187e922` | да |
| [scipy/scipy/1.15.3/doc/source/tutorial/stats/analysing_one_sample.rst](releases/scipy/scipy/1.15.3/doc/source/tutorial/stats/analysing_one_sample.rst) | `40935a7f85454f99eb62d7ca1cf338c05033d5e4` | да |

Назначение: uncertainties — распространение неопределённости измерений; NetworkX — графы и их визуализация; PyMC — вероятностная статистика; SciPy — численные и статистические методы. Для будущей автономной установки нужно отдельно скачать полные исходники и бинарные пакеты с транзитивными зависимостями, проверить лицензии, зафиксировать SHA-256 и выполнить тест установки без сети. Ссылки на внешние ресурсы в скопированных README не являются локальными копиями.


## Переход к самостоятельной разработке

- [Порядок отбора компонентов и разработки](DEVELOPMENT_RU.md).
- [Машиночитаемый реестр 34 сторонних файлов](manifest.json).
- [Локальная утилита сверки архива и инструкция](tools/README_RU.md); [исходный код](tools/verify_archive.py), [тесты](tests/test_verify_archive.py).

Новые инструменты и документы не входят в число 34 сторонних файлов. Все материалы этой ветки публичны.
