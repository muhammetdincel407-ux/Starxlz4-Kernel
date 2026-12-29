#include <linux/version.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/module.h>
#include <linux/mm.h>
#include <linux/poll.h>
#include <linux/security.h>
#include <linux/uaccess.h>
#include <linux/cred.h>
#include <linux/sched.h>
#include <linux/task_work.h>
#include <linux/capability.h>
#include <linux/tracepoint.h>
#include <linux/audit.h>
#include <linux/sizes.h>
#include <linux/uidgid.h>
typedef unsigned int __poll_t;
#define EPOLLIN POLLIN
#define EPOLLRDNORM POLLRDNORM
#define EPOLLHUP POLLHUP
#ifndef fallthrough
#define fallthrough __attribute__((__fallthrough__))
#endif
#define TWA_RESUME true
#define CAP_OPT_NOAUDIT 0
#ifndef untagged_addr
#define untagged_addr(x) (x)
#endif
static inline void *kvcalloc(size_t n, size_t size, gfp_t flags) {
 if (size && n > SIZE_MAX / size) return NULL;
 return kvzalloc(n * size, flags);
}

#include "objsec.h"
#include "avc.h"
#ifndef MODULE_IMPORT_NS
#define MODULE_IMPORT_NS(x)
#endif
static inline ssize_t k49_read(struct file *f, void *buf, size_t n, loff_t *off) {
 int r=kernel_read(f,*off,buf,n); if(r>0)*off+=r; return r;
}
static inline ssize_t k49_write(struct file *f, const void *buf, size_t n, loff_t *off) {
 ssize_t r=kernel_write(f,buf,n,*off); if(r>0)*off+=r; return r;
}
#define kernel_read k49_read
#define kernel_write k49_write
#define selinux_cred(c) ((struct task_security_struct *)((c)->security))
#define selinux_inode(i) ((struct inode_security_struct *)((i)->i_security))
#define current_sid() (selinux_cred(current_cred())->sid)
