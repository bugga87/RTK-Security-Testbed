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
