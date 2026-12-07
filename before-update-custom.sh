#!/bin/bash
# 在 clone 出来的 lede 源码树里执行（工作目录 = openwrt/）
# 用法: bash before-update-custom.sh [minimal|full]
#
# minimal（默认，只做两件"上游默认值不符合我们需求"的补偿）：
#   1. 砍掉 Lean 塞给所有路由器的默认应用大礼包（ssr-plus/vsftpd/vlmcsd/upnp/...）
#      不改这里，`make defconfig` 每次都会把它们重新拉回来。
#   2. 去掉 helloworld feed —— 里面的 ssr-plus 的 INCLUDE_* 开关默认 y，
#      会 select xray-core 和 3proxy，光删包删不掉。
#
# full：完全保留上游 DEFAULT_PACKAGES.router 与 helloworld feed，作为对照/回退版本。
#   rootfs 只有 40MB，full 版体积要盯。
#
# 曾经这里还有第 3 步：mac80211 的 ns_common 签名补丁（505）。
# 上游 bc7f99d（2026-11-26）已改 patches-qualcommbe/build/150-sysfs-backport.patch
# 自己处理 6.18.65+ 的 typed wiphy namespace 回调，再打我们的补丁只会 Hunk FAILED。
set -euo pipefail

VARIANT="${1:-minimal}"
case "$VARIANT" in
  minimal|full) ;;
  *) echo "unknown variant: $VARIANT (expect minimal|full)" >&2; exit 2 ;;
esac

if [ "$VARIANT" = "full" ]; then
  echo "[full] 源码树不动：保留上游 DEFAULT_PACKAGES.router 与 helloworld feed"
  exit 0
fi

# ---------- 1. 精简 DEFAULT_PACKAGES.router ----------
python3 - <<'PY'
import pathlib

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
print('[1/2] DEFAULT_PACKAGES.router trimmed')
PY

# ---------- 2. 去掉 helloworld feed ----------
if [ -f feeds.conf.default ]; then
  sed -i 's|^src-git helloworld|#src-git helloworld|' feeds.conf.default
  cp feeds.conf.default feeds.conf
  echo '[2/2] helloworld feed disabled'
else
  echo 'feeds.conf.default missing' >&2
  exit 1
fi
