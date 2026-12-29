#!/usr/bin/env python3
"""Exercise this project's fixed recovery installer on temporary regular files."""
from pathlib import Path
import zipfile,subprocess,tempfile
root=Path(__file__).resolve().parents[1]
zpath=root/'out/Starxlz4-Kernel-v1.0-RC3-KSU332-Universal.zip'
with zipfile.ZipFile(zpath) as z:
    template=(root/'packaging/update-binary.in').read_text()
    import hashlib
    entries=[]
    for m in ('G960F','G965F','N960F','G960N','G965N','N960N'):
        b=(root/'out'/m/'boot.img').read_bytes()
        if z.read('images/'+m+'.img')!=b:raise ValueError(m)
        entries.append(f' {m}) size={len(b)}; expected={hashlib.sha256(b).hexdigest()};;')
    script=template.replace('@ENTRIES@','\n'.join(entries))
    if z.read('META-INF/com/google/android/update-binary')!=script.encode():raise ValueError('Installer differs from source')
script=script.replace('/system/bin:/sbin:/vendor/bin:','').replace('[ -b','[ -f').replace('/dev/block/platform/11120000.ufs/by-name/BOOT','work/star7.mock').replace('\nsync\n','\n:\n')
if '/dev/block' in script or 'part=work/star7.mock' not in script:raise ValueError('Unexpected target')
with tempfile.TemporaryDirectory() as tmp:
    d=Path(tmp)
    (d/'work').mkdir()
    (d/'work/startest7.sh').write_text(script)
    (d/'outputs').mkdir()
    (d/'outputs'/zpath.name).symlink_to(zpath)
    for name in ('models.sh','reject.sh'):
        subprocess.run(['bash',str(root/'tests'/name)],cwd=d,check=True)
