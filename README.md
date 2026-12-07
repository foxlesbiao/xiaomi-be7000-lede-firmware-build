# XiaoMi BE7000 lede 精简固件（云编译）

每天 03:00（北京时间）自动编译 `coolsnowwolf/lede` 的 `qualcommbe/ipq95xx/xiaomi_be7000` 固件，
**一次出两个变体**（并行 job）：

| 变体 | `DEFAULT_PACKAGES.router` | helloworld feed | 用途 |
|---|---|---|---|
| `minimal` | 精简清单 | 关闭 | 日常刷机 |
| `full` | **保留上游全部默认应用，但剔除 ssr-plus/xray-core/3proxy** | 保留 | 对照 / 回退；代理软件不进镜像（那组约 12MB，会把 40MB 槽撑爆） |

两个变体共用同一份 `.config`（目标板 + LuCI + 中文 + USB/extroot）；`full` 在 `make defconfig`
前把上游 `DEFAULT_PACKAGES.router` 里的包显式写进 `.config`，否则会被 `.config` 里那批
`is not set` 挡回去。清单从 `include/target.mk` 现读，不在仓库里另存硬编码。

周日那次额外发 Release（两个变体各一个 tag，合计保留最近 6 个），Actions 记录保留 7 天。

## 固件内容

基础系统 + LuCI + 中文语言包 + USB/extroot 支持，两个变体**都不含** ShellCrash / nikki-concord
（这两个装到 U 盘 extroot 里，避免挤爆 40MB 的 rootfs 槽）。

`minimal` 包数 251（剔除：ssr-plus / vsftpd / vlmcsd / upnp / wol / nlbwmon / arpbind /
autoreboot / ddns / filetransfer / design 主题 / coremark）。

`full` 保留这些默认应用（vsftpd / vlmcsd / ddns / upnp / wol / nlbwmon …），只排除
ssr-plus + xray-core + 3proxy：这三个由 helloworld feed 的 `INCLUDE_*` 默认 select 进来，
约 12MB，装上后 sysupgrade 47MB 直接超过 40MB 的 rootfs 槽。

## 为什么需要 `before-update-custom.sh`

三处上游默认值不合用，只能在编译前改：

| 改动 | 原因 |
|---|---|
| 精简 `include/target.mk` 的 `DEFAULT_PACKAGES.router`（仅 `minimal`） | Lean 默认给所有路由器装一整套应用，`make defconfig` 每次都会重新拉回来 |
| 注释 `feeds.conf.default` 里的 helloworld（仅 `minimal`） | ssr-plus 的 `INCLUDE_*` 开关默认 `y`，会 `select` xray-core / 3proxy，删包删不掉 |

`bash before-update-custom.sh full` 时这两步全部跳过。

mac80211 的 `ns_common` 补丁曾经也在这里，上游 `bc7f99d`（2026-11-26）已自己修好
（`patches-qualcommbe/build/150-sysfs-backport.patch`），本地再打会 `Hunk FAILED`，已移除。

## 刷机前提

BE7000 官方分区是 A/B 双 rootfs（各 40MB），sysupgrade 只写一个槽。
本固件 rootfs 约 20MB，留有余量；刷之前确认槽位没被前面塞满。

## 本地复现

```bash
git clone --depth 1 https://github.com/coolsnowwolf/lede.git
cd lede
bash /path/to/before-update-custom.sh minimal   # 或 full
./scripts/feeds update -a && ./scripts/feeds install -a
cp /path/to/.config .config && make defconfig
make -j$(nproc)
```
