#!/usr/bin/env python3
import concurrent.futures, json, os, re, subprocess, sys, time, urllib.request
from pathlib import Path

STATE = Path('/var/lib/swarm-health-watch/status.json')
def command(args, timeout=22):
    return subprocess.check_output(args, timeout=timeout, text=True, stderr=subprocess.PIPE)

def probe(name, host, since):
    script = """set -eu
df -Pk / | awk 'NR==2 {print $5,$4}'
cat /proc/pressure/io
cat /sys/block/sda/stat
journalctl -k --since @SINCE -q -o cat --no-pager -g 'DID_TIME_OUT|I/O error, dev sda|Buffer I/O error on dev sda' || [ "$?" -eq 1 ]
""".replace('SINCE',str(since))
    args=['runuser','-u','tidcadmin','--','ssh','-o','StrictHostKeyChecking=yes','-o','BatchMode=yes','-o','ConnectTimeout=6',host,script]
    lines=command(args).splitlines()
    used,free=lines[0].split()
    issues={}
    if int(used.rstrip('%'))>=85 or int(free)<15728640:
        issues[name+' space']=f'/ {used}, free {int(free)/1048576:.2f} GiB'
    psi=float(re.search(r'avg60=([\d.]+)',next(x for x in lines if x.startswith('full '))).group(1))
    stat=list(map(int,lines[3].split()))
    sample=[stat[0]+stat[4],stat[3]+stat[7]]
    if psi>=10 or len(lines)>4:
        issues[name+' I/O']=f'sda: full I/O pressure (60s) {psi:.2f}%, kernel errors {len(lines)-4}'
    return issues,sample

def main():
    now=int(time.time())
    old=json.loads(STATE.read_text()) if STATE.exists() else {}
    since=old.get('time',now-300)
    active={}
    samples={}
    with concurrent.futures.ThreadPoolExecutor() as pool:
        jobs={name:pool.submit(probe,name,host,since) for name,host in [('worker1','192.168.1.7'),('worker2','192.168.1.8')]}
        for name,future in jobs.items():
            try:
                issues,sample=future.result()
                active.update(issues)
                prev=old.get('samples',{}).get(name)
                if prev and sample[0]>prev[0] and sample[1]>=prev[1]:
                    await_ms=(sample[1]-prev[1])/(sample[0]-prev[0])
                    if await_ms>=100:
                        key=name+' I/O'
                        active[key]=(active.get(key,'sda')+f', avg latency {await_ms:.0f} ms')
                samples[name]=sample
            except Exception:
                active[name+' probe']='SSH or metric collection failed'
    try:
        nid=command(['docker','network','inspect','ingress','--format','{{.Id}}']).strip()
        result=subprocess.run(['journalctl','-u','docker','--since','@'+str(since),'--no-pager','-q','-o','cat','-g','could not find an available IP'],capture_output=True,text=True,timeout=22)
        if result.returncode not in (0,1) or result.stderr: raise RuntimeError('journal read failed')
        log=result.stdout
        count=sum(nid in line for line in log.splitlines())
        if count: active['manager ingress']=f'IP allocation failures: {count}'
    except Exception:
        active['manager probe']='ingress check failed'
    sent=old.get('sent',{})
    due={k:v for k,v in active.items() if now-sent.get(k,0)>=3600}
    if due:
        msg='Swarm Alert • DockerSwarm-NEW\n'+'\n'.join(k+' — '+v for k,v in due.items())
        req=urllib.request.Request(os.environ['DISCORD_WEBHOOK_URL'],json.dumps({'content':msg,'allowed_mentions':{'parse':[]}}).encode(),{'Content-Type':'application/json','User-Agent':'SwarmHealthWatch/1.0'})
        with urllib.request.urlopen(req,timeout=15) as res:
            if not 200<=res.status<300: raise RuntimeError('notification failed')
    state={'time':now,'samples':samples,'sent':{k:now if k in due else sent[k] for k in active}}
    temp=STATE.with_suffix('.tmp')
    temp.write_text(json.dumps(state))
    temp.replace(STATE)
    print('checked:',','.join(samples),'alerts:',list(active))
if __name__=='__main__': main()
