"""Extract the matching local ramdisk from an existing Starxlz4 RC3 boot image."""
import sys, hashlib, struct
from pathlib import Path
if len(sys.argv)!=2:raise SystemExit('Usage: python3 packaging/extract_ramdisk.py path/to/boot.img')
p=Path(__file__).resolve().parent
with open(sys.argv[1],'rb') as f:
    header=f.read(2048)
    if len(header)!=2048 or header[:8]!=b'ANDROID!' or struct.unpack_from('<I',header,36)[0]!=2048:
        raise SystemExit('Unexpected Android boot header')
    k,_,size=struct.unpack_from('<III',header,8)
    if size>40*1024*1024: raise SystemExit('Unexpected size')
    f.seek(2048+((k+2047)//2048)*2048)
    data=f.read(size)
if hashlib.sha256(data).hexdigest()!=(p/'ramdisk.sha256').read_text().strip():
    raise SystemExit('Ramdisk mismatch')
(p/'ramdisk.cpio.gz').write_bytes(data)
print('Verified local ramdisk')
