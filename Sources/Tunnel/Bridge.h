#ifndef ProxyAppBridge_h
#define ProxyAppBridge_h

#include <stddef.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/kern_control.h>
#include <net/if.h>

// hev-socks5-tunnel（静态库，见 Frameworks/HevSocks5Tunnel.xcframework）
int hev_socks5_tunnel_main_from_str(const unsigned char *config_str,
                                    unsigned int config_len, int tun_fd);
void hev_socks5_tunnel_quit(void);
void hev_socks5_tunnel_stats(size_t *tx_packets, size_t *tx_bytes,
                             size_t *rx_packets, size_t *rx_bytes);

#endif
