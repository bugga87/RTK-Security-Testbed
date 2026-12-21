# Программа сравнительных испытаний / Comparative test protocol

План, не экспериментальные результаты. / Plan, not experimental results.

1. Зафиксировать модель, ревизию, версию ОС, ядра, объём RAM, накопитель, условия охлаждения, температуру среды и цену приобретения.
2. Измерить потребляемую мощность в простое и при фиксированной нагрузке. Указать, измеряется ли мощность на входе БП или на низковольтной стороне; не смешивать точки измерения.
3. Проверить повторяемость запусков, доступность USB, накопителя и сети. Измерить пропускную способность Ethernet между двумя собственными узлами при одинаковых условиях.
4. Проверить устойчивость под ограниченной нагрузкой, с наблюдением температуры. stress-ng используется как тест устойчивости, а не как универсальный индекс производительности. Остановить нагрузку при перегреве, ошибках питания или нестабильности.
5. Выполнить одинаковую локальную вычислительную задачу на всех устройствах, фиксируя время, объём памяти и энергию. Повторить минимум 5 раз как предварительный план, указать разброс и медиану.
6. Сравнить полную стоимость подготовки, не только цену приставки. Не подменять отсутствие наблюдаемых отказов доказательством надёжности.

EN: record board and software versions, RAM/storage/cooling and ambient conditions; measure idle/load power at consistent points; check repeated boots and local interfaces; use bounded stress for stability with thermal monitoring; repeat an identical local task at least five times initially; compare total preparation cost and report uncertainty. No physical actuator load is included. Thresholds must be set before trials according to device documentation and study requirements.

Cost categories: purchase, storage, power supply, cooling, diagnostics, adaptation labor, electricity. Keep raw logs, measurement instrument details, scripts and versions. Do not infer safety certification or operational readiness from these tests.
