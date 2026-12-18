"""Из корня: python tools/duo_roundtrip.py путь_к_Godot после импорта game/."""
import os, subprocess, sys, tempfile
from pathlib import Path

def run(exe):
    with tempfile.TemporaryDirectory(dir='.') as tmp:
        work = Path(tmp).resolve()
        for step in ('create','resume'):
            jobs = []
            try:
                for role in ('host','guest'):
                    home = work / role
                    home.mkdir(exist_ok=True)
                    env = dict(os.environ, HOME=str(home), APPDATA=str(home), LOCALAPPDATA=str(home), DUO_TEST_PROFILE='isolated')
                    for key in ['DATA','CONFIG','CACHE','STATE']:
                        env['XDG_'+key+'_HOME'] = str(home/key)
                    log = work / (role+'.log')
                    with log.open('wb') as stream:
                        job = subprocess.Popen([exe,'--headless','--path','game','--script','res://tools/tests/duo_roundtrip.gd','--',role,step,str(work)],env=env,stdout=stream,stderr=subprocess.STDOUT)
                    jobs.append((job,log,role))
                for job,log,role in jobs:
                    job.wait(timeout=115)
            finally:
                for job,log,role in jobs:
                    if job.poll() is None: job.kill(); job.wait()
                    print(log.read_text(errors='replace')[-2500:])
            for job,log,role in jobs:
                txt=log.read_text(errors='replace')
                if job.returncode or 'SCRIPT ERROR' in txt or f'DUO_PASS {role} {step}' not in txt:
                    raise SystemExit(f'Не пройдено: {step} {role}')

if __name__=='__main__':
    run(str(Path(sys.argv[1]).resolve()))
