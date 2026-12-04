#!/bin/bash
# 在 clone 出来的 lede 源码树里执行（工作目录 = openwrt/）
#
# 做三件事，全部是"上游默认值不符合我们需求"的补偿：
#   1. 砍掉 Lean 塞给所有路由器的默认应用大礼包（ssr-plus/vsftpd/vlmcsd/upnp/...）
#      不改这里，`make defconfig` 每次都会把它们重新拉回来。
#   2. 去掉 helloworld feed —— 里面的 ssr-plus 的 INCLUDE_* 开关默认 y，
#      会 select xray-core 和 3proxy，光删包删不掉。
#   3. 给 mac80211 打内核 6.18.65 的 ns_common 签名补丁（backports 的条件还停在 >=7.0）。
set -euo pipefail

# ---------- 1. 精简 DEFAULT_PACKAGES.router ----------
python3 - <<'PY'
import re, pathlib

p = pathlib.Path('include/target.mk')
s = p.read_text()
start = s.index('DEFAULT_PACKAGES.router:=')
end = s.index('ifneq ($(DUMP),)')
minimal = """DEFAULT_PACKAGES.router:=\\
\tdnsmasq-full firewall4 nftables-json iptables ppp ppp-mod-pppoe odhcp6c odhcpd-ipv6only ip6tables libip6tc kmod-ipt-nat6 \\
\tblock-mount kmod-nf-nathelper kmod-ipt-raw kmod-tun \\
\tiptables-mod-tproxy iptables-mod-extra ipset ip-full default-settings luci luci-proto-ipv6 \\
\tcurl ca-certificates \\
\tkmod-sched-core kmod-sched-bpf kmod-xdp-sockets-diag kmod-veth

"""
p.write_text(s[:start] + minimal + s[end:])
print('[1/3] DEFAULT_PACKAGES.router trimmed')
PY

# ---------- 2. 去掉 helloworld feed ----------
if [ -f feeds.conf.default ]; then
  sed -i 's|^src-git helloworld|#src-git helloworld|' feeds.conf.default
  cp feeds.conf.default feeds.conf
  echo '[2/3] helloworld feed disabled'
else
  echo '[2/3] feeds.conf.default missing' >&2
  exit 1
fi

# ---------- 3. mac80211 ns_common 签名补丁 ----------
PATCH_DIR=package/kernel/mac80211/patches-qualcommbe/build
mkdir -p "$PATCH_DIR"
cat > "$PATCH_DIR/505-ns-common-guard-for-6_18_65.patch" <<'PATCH'
--- a/net/wireless/sysfs.c
+++ b/net/wireless/sysfs.c
@@ -186,4 +186,4 @@
-#if LINUX_VERSION_IS_GEQ(7,0,0)
+#if LINUX_VERSION_IS_GEQ(6,18,65)
 static const struct ns_common *wiphy_namespace(const struct device *d)
 {
 	struct wiphy *wiphy = container_of(d, struct wiphy, dev);
PATCH
echo '[3/3] mac80211 ns_common patch added'
