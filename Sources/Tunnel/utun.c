#include <stdint.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/ioctl.h>
#include <unistd.h>

// iOS 的 sys/kern_control.h 不在公开 SDK 里，这里按 Darwin ABI 自行声明。
#define PROXYAPP_AF_SYSTEM     32
#define PROXYAPP_CTLIOCGINFO   0xc0644e03UL

struct proxyapp_ctl_info {
    char ctl_name[96];
    uint32_t ctl_id;
};

struct proxyapp_sockaddr_ctl {
    uint8_t  sc_len;
    uint8_t  sc_family;
    uint16_t ss_sysaddr;
    uint32_t sc_id;
    uint32_t sc_unit;
    uint32_t sc_reserved[5];
};

/// 返回系统分配给 NetworkExtension 的 utun 文件描述符，失败返回 -1。
int proxyapp_find_utun_fd(void) {
    struct proxyapp_ctl_info info;
    struct proxyapp_sockaddr_ctl addr;
    memset(&info, 0, sizeof(info));
    strncpy(info.ctl_name, "com.apple.net.utun_control",
            sizeof(info.ctl_name) - 1);

    for (int fd = 0; fd <= 1024; fd++) {
        socklen_t len = (socklen_t)sizeof(addr);
        memset(&addr, 0, sizeof(addr));
        if (getpeername(fd, (struct sockaddr *)&addr, &len) != 0) continue;
        if (addr.sc_family != PROXYAPP_AF_SYSTEM) continue;
        if (info.ctl_id == 0) {
            if (ioctl(fd, PROXYAPP_CTLIOCGINFO, &info) != 0) continue;
        }
        if (addr.sc_id == info.ctl_id) return fd;
    }
    return -1;
}
