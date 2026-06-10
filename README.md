# RAX3000M ImmortalWrt Cloud Build

云编译仓库 — 推送代码自动编译，固件产物在 GitHub Artifacts 下载。

## 触发条件

- 推送 `seed.config` 或 `.github/workflows/build.yml` 到主分支
- 手动触发：GitHub Actions → Build ImmortalWrt RAX3000M → Run workflow

## 编译参数

| 项目 | 值 |
|------|-----|
| 设备 | CMCC RAX3000M (NAND) |
| 目标 | mediatek/filogic |
| 源码 | padavanonly/immortalwrt-mt798x-6.6 |
| 分支 | openwrt-24.10-6.6 |
| 内核 | 6.6 |
| WiFi 驱动 | mt_wifi（闭源） |
| 编译时间 | ~2-3 小时 |

## 下载固件

编译完成后在 Actions → 对应 run → Artifacts 下载：
- `rax3000m-firmware` — 固件文件（sysupgrade + recovery + uboot）
- `build-log` — 完整编译日志

## 修改配置

编辑 `seed.config`，推送即可触发重新编译。
