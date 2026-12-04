# XiaoMi BE7000 lede 精简固件（云编译）

每天 03:00（北京时间）自动编译 `coolsnowwolf/lede` 的 `qualcommbe/ipq95xx/xiaomi_be7000` 固件；
周日那次额外发 Release，Release 保留最近 3 个，Actions 记录保留 7 天。

## 固件内容

基础系统 + LuCI + 中文语言包 + USB/extroot 支持，**不含** ShellCrash / nikki-concord
（这两个装到 U 盘 extroot 里，避免挤爆 40MB 的 rootfs 槽）。

包数 259（默认的 Lean 应用大礼包已剔除：ssr-plus / vsftpd / vlmcsd / upnp / wol /
nlbwmon / arpbind / autoreboot / ddns / filetransfer / design 主题 / coremark）。

## 为什么需要 `before-update-custom.sh`

三处上游默认值不合用，只能在编译前改：

| 改动 | 原因 |
|---|---|
| 精简 `include/target.mk` 的 `DEFAULT_PACKAGES.router` | Lean 默认给所有路由器装一整套应用，`make defconfig` 每次都会重新拉回来 |
| 注释 `feeds.conf.default` 里的 helloworld | ssr-plus 的 `INCLUDE_*` 开关默认 `y`，会 `select` xray-core / 3proxy，删包删不掉 |
| 给 mac80211 打 `505-ns-common-guard-for-6_18_65.patch` | 内核 6.18.65 把 `class.namespace` 改成返回 `const struct ns_common *`，backports 的条件还停在 `>= 7.0.0`，不加会编译失败 |

## 刷机前提

BE7000 官方分区是 A/B 双 rootfs（各 40MB），sysupgrade 只写一个槽。
本固件 rootfs 约 20MB，留有余量；刷之前确认槽位没被前面塞满。

## 本地复现

```bash
git clone --depth 1 https://github.com/coolsnowwolf/lede.git
cd lede
bash /path/to/before-update-custom.sh
./scripts/feeds update -a && ./scripts/feeds install -a
cp /path/to/.config .config && make defconfig
make -j$(nproc)
```
