# Building Starxlz4 1.0 RC3

## Host

Use a Linux x86-64 host, Bash, Python 3.9 or later, GNU make, Clang/LLVM with lld, a native C toolchain and headers, Perl, flex, bison, bc, gzip, standard Unix utilities and the host libraries required by Linux Kbuild. The reference environment used Clang 22 with LLVM IAS, LLVM binutils, ThinLTO and a local host-compiler sysroot wrapper. The compiler binaries and sysroot are external. Match the LLVM tool versions and ensure clang, ld.lld, llvm-ar, llvm-nm, llvm-objcopy and llvm-objdump are on PATH.

Extract into a new Linux directory outside any existing kernel checkout. Use a path without spaces. For WSL, keep the tree in the distribution filesystem. The repo contains case-sensitive paths and a relative source link. The archive format preserves both.

## Local boot input

Only the boot image and recovery ZIP packaging steps require a local boot ramdisk. Use the extractor with an original Starxlz4 RC3 boot image that you are authorized to use. The SHA-256 must match packaging/ramdisk.sha256. The kernel Image, DTB and Manager builds do not require this file.

## Commands

```sh
cd Starxlz4-Kernel
bash tests/run.sh
JOBS=8 bash build.sh G960F G960N G965F G965N N960F N960N
python3 packaging/extract_ramdisk.py /path/to/original-RC3-boot.img
python3 packaging/package.py universal manager
python3 tests/installer.py
```

For a single model, use for example `bash build.sh SM-N960F` followed by `python3 packaging/package.py N960F`. The packaging CLI takes the short code. Manager alone can be built with `python3 packaging/package.py manager`. No SDK, Android application signing key or phone is required for the module build.

Set HOSTCC to a compatible native Clang command or wrapper if required. Use CC_FOR_BUILD for the test compiler. The default build job count is eight. Lower JOBS for memory-constrained hosts. ThinLTO uses a separate worker pool. Build sequentially in one checkout. The kernel Makefiles write in the source directory. Use a fresh extraction for a clean rebuild. 

## Selection and output

- build.sh loads configs/MODEL.config, exports the product and region make selector, runs olddefconfig and compares enabled values with the recorded release. The merged MODEL_defconfig files document the original fragment order. Do not rely on the common machine choice alone to select a device.
- Each successful build copies Image, dtb.img, .config, System.map and SHA256SUMS to out/MODEL. A git suffix and build timestamps can change kernel bytes.
- packaging/package.py uses the DTBH entry identity and exact payload SHA-256 in boards.json. It refuses unapproved or ambiguous trees. After intentional device-tree changes, review the hardware identity and new payload before updating the manifest. The boot header, 2048-byte alignment, ramdisk input, enforcing command line and Samsung trailer follow the existing RC3 release.
- The universal target requires all six builds. It creates six boot.img files and a recovery ZIP. The installer verifies bootloader, device family, partition capacity, header, image length and digest. tests/installer.py tests a temporary regular-file copy of the installer. Run it only against this project’s own output.

## Diagnostics

The reference build emitted a modpost section mismatch from testmgr_crypto_proc_init to crypto_init_proc. Earlier builds also emitted this warning. Keep it visible when evaluating stability. The integrated KernelSU code uses its source-snapshot fallback version code 32767 when no separate Git checkout is available. The optional preinit runner requires exported kernel headers and was disabled in the local build.

