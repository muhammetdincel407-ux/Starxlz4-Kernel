// Built-in ARM64 ABI adapter for Linux 4.9. No runtime text or syscall table modifications.
#include <linux/syscalls.h>
#include <linux/sched.h>
#include <asm/ptrace.h>
#include "hook/syscall_hook.h"
#include "hook/syscall_event_bridge.h"
static bool ready;
static syscall_fn_t boot_fn[__NR_syscalls];
static long legacy_read(const struct pt_regs *r) { return sys_read((unsigned int)r->regs[0], (void __user *)r->regs[1], (size_t)r->regs[2]); }
asmlinkage long k49_sys_read(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_read(r);
 { syscall_fn_t cb=smp_load_acquire(&boot_fn[__NR_read]); return cb ? cb(r) : legacy_read(r); }
}
static long legacy_fstat(const struct pt_regs *r) { return sys_newfstat((unsigned int)r->regs[0], (void __user *)r->regs[1]); }
asmlinkage long k49_fstat(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_fstat(r);
 { syscall_fn_t cb=smp_load_acquire(&boot_fn[__NR_fstat]); return cb ? cb(r) : legacy_fstat(r); }
}
static long legacy_faccessat(const struct pt_regs *r) { return sys_faccessat((int)r->regs[0], (void __user *)r->regs[1], (int)r->regs[2]); }
asmlinkage long k49_faccessat(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_faccessat(r);
 return ksu_hook_faccessat(__NR_faccessat,r);
}
static long legacy_newfstatat(const struct pt_regs *r) { return sys_newfstatat((int)r->regs[0], (void __user *)r->regs[1], (void __user *)r->regs[2], (int)r->regs[3]); }
asmlinkage long k49_newfstatat(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_newfstatat(r);
 return ksu_hook_newfstatat(__NR_newfstatat,r);
}
static long legacy_execve(const struct pt_regs *r) { return sys_execve((void __user *)r->regs[0], (void __user *)r->regs[1], (void __user *)r->regs[2]); }
asmlinkage long k49_execve(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_execve(r);
 return ksu_hook_execve(__NR_execve,r);
}
static long legacy_execveat(const struct pt_regs *r) { return sys_execveat((int)r->regs[0], (void __user *)r->regs[1], (void __user *)r->regs[2], (void __user *)r->regs[3], (int)r->regs[4]); }
asmlinkage long k49_execveat(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_execveat(r);
 return ksu_hook_execveat(__NR_execveat,r);
}
static long legacy_setresuid(const struct pt_regs *r) { return sys_setresuid((unsigned int)r->regs[0], (unsigned int)r->regs[1], (unsigned int)r->regs[2]); }
asmlinkage long k49_setresuid(void)
{
 struct pt_regs *r=current_pt_regs();
 if (!smp_load_acquire(&ready)) return legacy_setresuid(r);
 return ksu_hook_setresuid(__NR_setresuid,r);
}
static syscall_fn_t orig49[__NR_syscalls]={
[__NR_read] = legacy_read,
[__NR_fstat] = legacy_fstat,
[__NR_faccessat] = legacy_faccessat,
[__NR_newfstatat] = legacy_newfstatat,
[__NR_execve] = legacy_execve,
[__NR_execveat] = legacy_execveat,
[__NR_setresuid] = legacy_setresuid,
};
syscall_fn_t *ksu_syscall_table=orig49;
void ksu_syscall_table_hook(int nr, syscall_fn_t fn, syscall_fn_t *old)
{
 if (nr!=__NR_fstat && nr!=__NR_read) return;
 *old=orig49[nr];
 smp_store_release(&boot_fn[nr],fn);
}
void ksu_syscall_table_unhook(int nr)
{
 if(nr==__NR_fstat || nr==__NR_read) WRITE_ONCE(boot_fn[nr],NULL);
}
void __init ksu_syscall_hook_init(void) {}
void __init k49_ready(void) { smp_store_release(&ready,true); }
