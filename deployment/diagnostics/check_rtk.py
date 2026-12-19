#!/usr/bin/env python3
"""Проверка VM1. Опции evidence являются явным подтверждением наблюдений оператора."""
import argparse
import datetime as dt
import getpass
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import uuid

SOURCE_COMMIT = 'a8e72530bb3ea70bd44fb0a90b2c89fa0080b8f9'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--telemetry-evidence', type=Path, help='Подтверждаю телеметрию в APM Planner: файл снимка/записи')
parser.add_argument('--mission-evidence', type=Path, help='Подтверждаю завершение штатной виртуальной миссии: журнал/запись')
parser.add_argument('--kos-evidence', type=Path, help='Подтверждаю работу модуля безопасности KOS: журнал/запись')
parser.add_argument('--vm-uuid', help='UUID VM1 из VBoxManage, если DMI недоступен')
args = parser.parse_args()
home = Path(os.environ.get('RTK_HOME', Path.home()/'RTK_LAB')).resolve()
state = home/'state'
deployment = Path(__file__).resolve().parents[1]
report_dir = home/'logs'/('check-' + dt.datetime.now(dt.timezone.utc).strftime('%Y%m%dT%H%M%SZ') + '-' + uuid.uuid4().hex[:8])
evidence_dir = report_dir/'evidence'
evidence_dir.mkdir(parents=True)
run = json.loads((state/'current-run.json').read_text())
expected_image = (state/'image-id.txt').read_text().strip()
base = ['docker', 'compose', '--project-name', 'rtkvm1', '-f', str(deployment/'config/compose-vm1.yml')]
checks = {}
details = {}

def command(argv, timeout=30):
    try:
        p = subprocess.run(argv, capture_output=True, text=True, timeout=timeout, errors='replace')
        return p.returncode, p.stdout + p.stderr
    except (OSError, subprocess.TimeoutExpired) as exc:
        return 1, str(exc)

def save(name, value):
    path = evidence_dir/name
    path.write_text(value, encoding='utf-8')
    return {'path': str(path.relative_to(report_dir)).replace(os.sep, '/'),
            'sha256': hashlib.sha256(path.read_bytes()).hexdigest()}

automated_evidence = []
checks['source_commit'] = run.get('source_commit') == SOURCE_COMMIT
checks['image_id'] = run.get('image_id') == expected_image
checks['build_completed'] = (state/'build-succeeded-utc.txt').is_file()
for service in ['kos', 'arducopter', 'mavproxy']:
    rc, ids = command(base + ['ps', '--all', '-q', service])
    cid = ids.strip() if rc == 0 else ''
    status = {}
    if cid and '\n' not in cid:
        rc, raw = command(['docker', 'inspect', cid])
        automated_evidence.append(save(service+'-inspect.json', raw))
        if rc == 0:
            status = json.loads(raw)[0]
    checks[service+'_running'] = bool(status.get('State', {}).get('Running'))
    checks[service+'_image'] = status.get('Image') == expected_image
    rc, logs = command(base + ['logs', '--no-color', '--timestamps', '--since', run['started_at_utc'], service])
    automated_evidence.append(save(service+'.log', logs))
    if service == 'kos':
        runtime_logs = re.sub(r'\x1b\[[0-?]*[ -/]*[@-~]', '', logs)
        # CMake выводит исходную строку в warning: это ещё не готовность работающего KOS.
        checks['kos_ready_to_arm'] = rc == 0 and bool(re.search(
            r'\[\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\]\[info\]\[Flight Controller\] Ready to arm\r?$',
            runtime_logs, re.MULTILINE))
        rc, processes = command(['docker', 'top', cid, '-eo', 'pid,args']) if cid else (1, 'Нет контейнера KOS')
        automated_evidence.append(save('kos-processes.txt', processes))
        checks['qemu_running'] = rc == 0 and 'qemu-system-aarch64' in processes
        checks['kos_image_present'] = any(p.is_file() and p.stat().st_size > 0 for p in (home/'runtime/kos/build').rglob('kos-qemu-image'))

# Отдельный выход MAVProxy: проверка не занимает UDP14550 наземной станции.
heartbeat_code = '''
import json,sys,time
from pymavlink import mavutil
c=mavutil.mavlink_connection('udpin:172.28.5.254:14552')
end=time.monotonic()+18
seen=[]
while time.monotonic()<end and len(seen)<3:
 m=c.recv_match(type='HEARTBEAT',blocking=True,timeout=2)
 if m and m.type!=mavutil.mavlink.MAV_TYPE_GCS and m.autopilot!=mavutil.mavlink.MAV_AUTOPILOT_INVALID:
  seen.append(dict(system=m.get_srcSystem(),component=m.get_srcComponent(),autopilot=m.autopilot,type=m.type))
print(json.dumps(dict(heartbeats=seen)))
sys.exit(0 if len(seen)>=3 else 1)
'''
rc, hb = command(['docker', 'run', '--rm', '--network', 'host', os.environ['RTK_IMAGE'],
                  'python3', '-c', heartbeat_code], timeout=25)
automated_evidence.append(save('mavlink-heartbeats.json', hb))
checks['mavlink_heartbeat'] = rc == 0
for name in ['host-packages.tsv', 'container-packages.txt', 'image-inspect.json', 'sdk-sha256.txt', 'build-succeeded-utc.txt', 'current-run.json']:
    path = state/name
    if path.is_file():
        automated_evidence.append(save(name, path.read_text(errors='replace')))
checks['version_manifests'] = all((state/x).is_file() for x in ['container-packages.txt', 'image-inspect.json', 'sdk-sha256.txt'])

vm_uuid = ''
try:
    raw_uuid = args.vm_uuid or Path('/sys/class/dmi/id/product_uuid').read_text().strip()
    vm_uuid = str(uuid.UUID(raw_uuid))
except (ValueError, OSError):
    details['vm_uuid'] = 'UUID недоступен. Для контрольного снимка нужен --vm-uuid из VBoxManage showvminfo.'
manual = {}
start = dt.datetime.fromisoformat(run['started_at_utc'])
for criterion, path in [('telemetry_apm', args.telemetry_evidence), ('nominal_mission', args.mission_evidence), ('kos_security_module', args.kos_evidence)]:
    item = {'passed': False, 'evidence': []}
    if path:
        path = path.expanduser().resolve()
        try:
            stat = path.stat()
            if not path.is_file() or stat.st_size == 0:
                raise ValueError('Ожидается непустой обычный файл.')
            if stat.st_size > 250 * 1024 * 1024:
                raise ValueError('Файл больше 250 MiB; сохраните короткий фрагмент доказательств.')
            if stat.st_mtime < start.timestamp():
                raise ValueError('Файл старше текущего запуска. Нужны данные этой сессии.')
            suffix = path.suffix if re.fullmatch(r'\.[A-Za-z0-9]{1,10}', path.suffix) else '.bin'
            dest = evidence_dir/(criterion+suffix)
            dest.write_bytes(path.read_bytes())
            item['evidence'].append({'path': str(dest.relative_to(report_dir)).replace(os.sep, '/'),
                                     'sha256': hashlib.sha256(dest.read_bytes()).hexdigest()})
            item['passed'] = True
            item['operator'] = getpass.getuser()
        except (OSError, ValueError) as exc:
            item['error'] = str(exc)
    manual[criterion] = item
automated_passed = all(checks.values())
overall_passed = automated_passed and bool(vm_uuid) and all(x['passed'] for x in manual.values())
report = dict(schema_version=1, vm_name='VM1_RTK_KOS', vm_uuid=vm_uuid,
              checked_at_utc=dt.datetime.now(dt.timezone.utc).isoformat(), source_commit=SOURCE_COMMIT,
              run_id=run['run_id'], image_id=expected_image, mode='offline', checks=checks,
              automated_passed=automated_passed, manual=manual, overall_passed=overall_passed,
              automated_evidence=automated_evidence, details=details)
target = report_dir/'acceptance_report.json'
target.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False, indent=2))
print('Отчёт:', target)
print('Автоматические проверки:', 'ПРОЙДЕНЫ' if automated_passed else 'НЕ ПРОЙДЕНЫ')
print('Первый этап:', 'ПОДТВЕРЖДЁН' if overall_passed else 'НЕ ЗАВЕРШЁН')
sys.exit(0 if overall_passed else (2 if automated_passed else 1))
