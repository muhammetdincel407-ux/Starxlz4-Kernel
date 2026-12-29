#!/usr/bin/env python3
"""Build the Starxlz4 RC3 Android artifacts from local inputs. No device I/O."""
from pathlib import Path
import argparse, hashlib, json, os, struct, subprocess, tempfile, zipfile
root = Path(__file__).resolve().parent.parent
out = root / 'out'
models = json.loads((root/'packaging/boards.json').read_text())
prefix = 'Starxlz4-Kernel-v1.0-RC3-KSU332'
def require(cond, message):
    if not cond:
        raise ValueError(message)
def digest(data):
    return hashlib.sha256(data).hexdigest()
def padded(data):
    return data + bytes(-len(data) % 2048)
def entry(z, name, data):
    i = zipfile.ZipInfo(name)
    i.create_system = 3
    i.external_attr = 0o100755 << 16
    z.writestr(i, data, 8, 3)
def save(path, data):
    tmp = path.with_suffix(path.suffix+'.tmp')
    tmp.write_bytes(data)
    tmp.replace(path)
def make_boot(m):
    d = out/m
    conf = lambda p: sorted(x for x in p.read_text().splitlines() if x.startswith('CONFIG_'))
    require(conf(d/'.config') == conf(root/'configs'/(m+'.config')), m+' configuration mismatch')
    kernel = (d/'Image').read_bytes()
    require(kernel[56:60]==b'ARM\x64' and b'4.9.337-Starxlz4-v1.0-RC3-KSU332' in kernel, 'Unexpected ARM64 kernel')
    require(b'me.weishu.kernelsu' in kernel, 'KernelSU manager identity missing')
    symbols=(d/'System.map').read_text()
    for symbol in ['kernelsu_init','ksu_supercalls_init','k49_execve','k49_setresuid']:
        require(' '+symbol+'\n' in symbols, 'KernelSU build incomplete: '+symbol)
    ram = (root/'packaging/ramdisk.cpio.gz').read_bytes()
    require(digest(ram)==(root/'packaging/ramdisk.sha256').read_text().strip(), 'Ramdisk mismatch')
    dt = (d/'dtb.img').read_bytes()
    require(dt[:8]==b'DTBH\x02\0\0\0','Unexpected DTBH version')
    count = struct.unpack_from('<I',dt,8)[0]
    require(0<count<=128,'Invalid board count')
    matches=[]
    for i in range(count):
        row = list(struct.unpack_from('<8I',dt,12+i*32))
        start, size = row[5:7]
        require(start+size<=len(dt) and size>0,'Invalid board offset')
        blob=dt[start:start+size]
        if row[:5]+row[7:] == models[m]['board'] and digest(blob)==models[m]['sha256']:
            row[5]=2048
            matches.append(padded(dt[:8]+struct.pack('<9I',1,*row))+blob)
    require(len(matches)==1, m+' must have exactly one approved board. Review device tree changes before updating boards.json.')
    tree=matches[0]
    flag=b'androidboot.selinux=permissive '
    require(tree.count(flag)==1,'Unexpected SELinux command line')
    tree=tree.replace(flag,b'androidboot.selinux=enforcing  ')
    header=bytearray(2048)
    header[:8]=b'ANDROID!'
    struct.pack_into('<10I',header,8,len(kernel),0x10008000,len(ram),0x11000000,0,0x10f00000,0x10000100,2048,len(tree),(13<<25)|(23<<4)|12)
    for offset,b in [(48,b'SRPQH16A013KU'),(64,b'androidboot.hardware=exynos9810 loop.max_part=7')]:
        header[offset:offset+len(b)]=b
    parts=(kernel,ram,b'',tree)
    header[576:596]=hashlib.sha1(b''.join(b+struct.pack('<I',len(b)) for b in parts)).digest()
    img=header+b''.join(map(padded,parts))+b'SEANDROIDENFORCE'
    require(len(img)<=40*1024*1024, 'Boot image exceeds 40 MiB')
    save(d/'boot.img',img)
    print(m,digest(img))
    return img
def universal():
    target=out/(prefix+'-Universal.zip')
    tmp=target.with_suffix('.partial')
    entries=[]
    with zipfile.ZipFile(tmp,'w') as z:
        for m in models:
            img=make_boot(m)
            entry(z,'images/'+m+'.img',img)
            entries.append(f' {m}) size={len(img)}; expected={digest(img)};;')
        s=(root/'packaging/update-binary.in').read_text()
        require(s.count('@ENTRIES@')==1,'Installer template mismatch')
        entry(z,'META-INF/com/google/android/update-binary',s.replace('@ENTRIES@','\n'.join(entries)))
        entry(z,'META-INF/com/google/android/updater-script','#MAGISK\n')
    with zipfile.ZipFile(tmp) as z:
        require(z.testzip() is None,'Archive check failed')
    tmp.replace(target)
    print(target.name,digest(target.read_bytes()))
def manager():
    mod=root/'manager/module'
    with tempfile.TemporaryDirectory() as tmp:
        elf=Path(tmp)/'wlan7'
        subprocess.run(['clang','--target=aarch64-linux-android','-fuse-ld=lld','-O2','-ffreestanding','-fno-stack-protector','-fno-strict-aliasing','-nostdlib','-static','-Wl,-z,noexecstack','-Wall','-Werror',str(root/'manager/native/wlan7.c'),'-o',str(elf)],check=True)
        require(elf.read_bytes()[18:20]==b'\xb7\0','Invalid AArch64 helper')
        dest=out/'Starxlz4-Manager-v1.0-RC3-KSU332.zip'
        with zipfile.ZipFile(dest,'w') as z:
            for name in (root/'manager/files.txt').read_text().splitlines():
                entry(z,name,(elf if name=='wlan7' else mod/name).read_bytes())
        print(dest.name,digest(dest.read_bytes()))
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('targets',nargs='+',choices=[*models,'universal','manager'])
    args=parser.parse_args()
    out.mkdir(exist_ok=True)
    for arg in args.targets:
        if arg=='universal': universal()
        elif arg=='manager': manager()
        else: make_boot(arg)
