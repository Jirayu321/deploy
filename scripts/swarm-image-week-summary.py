#!/usr/bin/env python3
import csv
import hashlib
import io
import json
import subprocess
import sys
from datetime import datetime, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import urlsplit, urlunsplit
import os

AUDIT = Path('/home/tidcadmin/maintenance/worker-image-audit-20261112')
SENT = Path('/var/lib/swarm-image-summary/sent')
WORKERS = ('worker1', 'worker2')

def render(history, directory):
    seen = {w: set() for w in WORKERS}
    for rows in history:
        for row in rows:
            if row['decision'] == 'keep':
                seen[row['worker']].add(row['image_id'])
    lines = ['รายงาน Docker image ครบ 7 วัน • 12–19 พ.ย. 2026',
             f'เก็บสำเร็จ {len(history)} รอบ รวมรอบตรวจหลังล้าง']
    removed = [r for r in history[0] if r['worker'] == 'worker1' and r['decision'] == 'candidate']
    ids = ' '.join(sorted(r['image_id'] for r in removed))
    if hashlib.sha256(ids.encode()).hexdigest() != '82193f5c6c089da31704aae9b2a4c0c7a2a213a60052e81f37091c771e4bd4a2':
        raise ValueError('cleanup manifest does not match the 21 verified image IDs')
    if len(history) < 2:
        raise ValueError('post-cleanup snapshot required')
    files = []
    for worker in WORKERS:
        rows = [r for r in history[-1] if r['worker'] == worker]
        if not rows:
            raise ValueError('incomplete final snapshot')
        path = directory / (worker + '.csv')
        files.append(path)
        candidates = keep = total = 0
        with path.open('w', encoding='utf-8-sig', newline='') as out:
            writer = csv.writer(out)
            writer.writerow(['image_id','tags_and_digests','decision','reason','estimated_reclaim_GiB'])
            if worker == 'worker1':
                for old in removed:
                    writer.writerow([old['image_id'], old['references'], 'removed', 'worker1 cleanup 2026-11-13', '0.0000'])
                lines.append('worker1 — ลบไปแล้ว 21 image • พื้นที่ว่างเพิ่มขึ้นประมาณ 40.26 GiB ในรอบล้าง')
            for row in rows:
                candidate = row['decision']=='candidate' and row['image_id'] not in seen[worker]
                amount = int(row['estimated_unique_bytes']) if candidate else 0
                candidates += int(candidate)
                keep += int(not candidate)
                total += amount
                writer.writerow([row['image_id'],row['references'],'candidate' if candidate else 'keep',
                                 row['reason'] or ('unused in observed snapshots' if candidate else 'protected in earlier snapshot'),
                                 f'{amount/2**30:.4f}'])
        lines.append(f'{worker} ล่าสุด — เก็บ {keep} image • ล้างเพิ่มได้ {candidates} image • คาดว่าคืนเพิ่มได้ {total/2**30:.2f} GiB')
    lines.append('ดู tag, digest และเหตุผลราย image ในไฟล์แนบ: run = ใช้รัน, rollback = รุ่นก่อนหน้า, rollback-unconfirmed = กันไว้เพราะยังยืนยันรุ่นไม่ได้')
    return '\n'.join(lines), files

def main():
    preview = sys.argv[1:] == ['--preview']
    if not preview and (SENT.exists() or not (AUDIT/'finished').is_file()):
        return
    paths = sorted(AUDIT.glob('20??????-??????.csv'))
    fmt = '%Y%m%d-%H%M%S'
    if not preview and datetime.strptime(paths[-1].stem, fmt) < datetime.strptime(paths[0].stem, fmt) + timedelta(days=7) - timedelta(minutes=1):
        raise ValueError('final snapshot not yet available')
    history = []
    for p in paths:
        data = subprocess.check_output(['runuser','-u','tidcadmin','--','cat',str(p)],text=True)
        history.append(list(csv.DictReader(io.StringIO(data))))
    with TemporaryDirectory() as tmp:
        msg, files = render(history, Path(tmp))
        if preview:
            print(msg)
            print([(f.name,f.stat().st_size) for f in files])
            return
        url = urlsplit(os.environ['DISCORD_WEBHOOK_URL'])
        target = urlunsplit(url._replace(query=(url.query+'&' if url.query else '')+'wait=true'))
        args=['curl','-fsS','--max-time','45','--form-string','payload_json='+json.dumps({'content':msg,'allowed_mentions':{'parse':[]}})]
        for i,p in enumerate(files):
            args.extend(['-F',f'files[{i}]=@{p};type=text/csv'])
        result=json.loads(subprocess.check_output(args+[target]))
        if not result.get('id') or len(result.get('attachments',[]))!=2:
            raise ValueError('Discord did not confirm both attachments')
        stamp=SENT.with_suffix('.tmp')
        stamp.write_text(result['id'])
        stamp.replace(SENT)
if __name__=='__main__':
    main()
