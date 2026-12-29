#ifndef KSU_FILE_WRAPPER_H
#define KSU_FILE_WRAPPER_H

#include <linux/file.h>
#include <linux/fs.h>

static inline int ksu_install_file_wrapper(int fd) { return -EOPNOTSUPP; }
void ksu_file_wrapper_init(void);

#endif // KSU_FILE_WRAPPER_H
