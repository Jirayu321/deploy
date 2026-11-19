#!/usr/bin/env python3
import csv, datetime as dt, json, os, re, shlex, subprocess, sys
from pathlib import Path

root = Path(__file__).resolve().parent
now = dt.datetime.now().astimezone()
end = dt.datetime.fromisoformat((root / 'until').read_text().strip())
stamp = now.strftime('%Y%m%d-%H%M%S')
def run(args):
    return subprocess.check_output(args, text=True, timeout=120)
def repo(ref):
    return re.sub(r':[^/:]+$', '', ref.split('@')[0])
def size(value):
    n, unit = re.fullmatch(r'([\d.]+)\s*([kKMGT]?B)', value).groups()
    return float(n) * 1000 ** ['B','KB','MB','GB','TB'].index(unit.upper())

def capture():
    ids = run(['docker','service','ls','-q']).split()
    fmt = '{{.Spec.Name}}|{{.Spec.TaskTemplate.ContainerSpec.Image}}|{{if .PreviousSpec}}{{.PreviousSpec.TaskTemplate.ContainerSpec.Image}}{{end}}'
    services = [line.split('|') for line in run(['docker','service','inspect','--format',fmt,*ids]).splitlines()]
    if not services: raise RuntimeError('empty cluster')
    records = []
    for worker,host in [('worker1','192.168.1.7'),('worker2','192.168.1.8')]:
        def remote(cmd):
            return run(['ssh','-o','BatchMode=yes','-o','StrictHostKeyChecking=yes','-o','ConnectTimeout=8',host,cmd])
        rows = json.loads(remote("docker system df -v --format '{{json .}}'"))['Images']
        fmt = '{{json .RepoTags}}|{{json .RepoDigests}}|{{.Id}}|{{.Created}}'
        cmd = 'set -eu; ids=$(docker image ls -aq --no-trunc | sort -u); docker image inspect --format '+shlex.quote(fmt)+' $ids'
        groups = {}
        for row in rows: groups.setdefault(row['ID'],[]).append(row)
        for line in remote(cmd).splitlines():
            tags,digests,i,created = line.split('|')
            tags,digests = json.loads(tags) or [],json.loads(digests) or []
            refs=set(tags+digests+[i])
            repos={repo(ref) for ref in tags+digests}
            reasons=[]
            for name,current,previous in services:
                for role,ref in [('run',current),('rollback',previous)]:
                    if ref and (ref in refs or ref.split('@')[0] in refs or ('@' in ref and repo(ref)+'@'+ref.split('@')[1] in refs)):
                        reasons.append(role+':'+name)
                if repo(current) in repos and (not previous or previous==current):
                    reasons.append('rollback-unconfirmed:'+name)
            stats=groups.get(i,[])
            if not stats: reasons.append('inventory changed')
            if any(int(r['Containers']) for r in stats): reasons.insert(0,'container')
            if (now-dt.datetime.fromisoformat(created.replace('Z','+00:00'))).total_seconds()<=72*3600: reasons.append('age <=72h')
            if not repos: reasons.append('no repository to verify rollback')
            records.append([worker,i,' '.join(tags+digests),'keep' if reasons else 'candidate',','.join(reasons),round(size(stats[0]['UniqueSize'])) if stats else 0])
    out=root/(stamp+'.csv')
    tmp=out.with_suffix('.tmp')
    with tmp.open('w',newline='') as f:
        w=csv.writer(f); w.writerow(['worker','image_id','references','decision','reason','estimated_unique_bytes']); w.writerows(records)
    tmp.replace(out)
    return out

def summarize():
    history=sorted(root.glob('20*.csv'))
    lines=[]
    for worker in ['worker1','worker2']:
        samples=[]
        for file in history:
            with file.open() as f: rows=[r for r in csv.DictReader(f) if r['worker']==worker and r['decision']=='candidate']
            samples.append((len(rows),sum(int(r['estimated_unique_bytes']) for r in rows)/2**30))
        count,latest=samples[-1]
        lines.append(f'{worker}: latest {count} candidates, {latest:.2f} GiB; range {min(s[1] for s in samples):.2f}..{max(s[1] for s in samples):.2f} GiB across {len(samples)} snapshots')
    report='\n'.join(lines)+'\n'
    (root/'summary.txt').write_text(report)
    print(report,end='')
if now <= end or not (root/'finished').exists():
    capture()
    summarize()
    if now >= end: (root/'finished').touch()
