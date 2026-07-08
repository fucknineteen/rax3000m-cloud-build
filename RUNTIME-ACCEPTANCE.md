# RAX3000M LuCI/rpcd 无线运行时诊断基线 — 验收说明

## 1. 背景

当前固件为诊断基线版本，用于隔离定位以下运行时问题：

- `rpcd crash loop`
- LuCI 登录会话反复失效
- 访问或编辑 `网络 → 无线` 后认证异常

## 2. 干净刷写要求

**必须执行不保留配置的干净刷写。恢复旧 `sysupgrade backup` 后再进行首次验收可能导致旧 overlay 中的问题复现，使基线验证无效。**

### 刷写步骤

1. **有线连接优先** — 首次测试无线配置时建议使用有线连接。

2. **通过 SSH 上传并验证固件：**

```bash
# 上传固件到路由器
scp <firmware>.itb root@192.168.2.1:/tmp/

# 兼容性测试（必须通过）
sysupgrade -T /tmp/<firmware>.itb
```

3. **只有 `sysupgrade -T` 通过后，才允许执行刷写：**

```bash
sysupgrade -n /tmp/<firmware>.itb
```

4. **LuCI 会话不稳定时** — 不得通过 LuCI Web 页面上传刷机。

5. **刷写操作必须等待用户单独确认** — Hermes 不得自行执行。

## 3. 诊断基线内容

### 默认配置

- **默认主题：** Bootstrap
- **LAN IP：** 192.168.2.1/24
- **代理：** OpenClash 和 Nikki 均默认关闭
- **无线驱动：** MediaTek mt_wifi 闭源驱动

### 包含的诊断工具

```bash
/usr/bin/rax3000m-runtime-check
```

支持三个子命令：
- `rax3000m-runtime-check snapshot` — 记录完整系统快照
- `rax3000m-runtime-check monitor [seconds]` — 监控 rpcd/uhttpd 稳定性（默认 900 秒）
- `rax3000m-runtime-check report` — 打包所有审计数据为 tar.gz

### 不包含的功能

诊断基线**未包含**以下功能（与原最终功能方案不同）：

- LiteHome 仪表板
- QuickStart 引导
- iStore 应用商店
- Android USB WAN
- Samba / Docker / MiniDLNA / DiskMan
- nas_packages / nas_luci / istore feed
- rax3000m-custom 最终功能包
- 额外 USB 网卡与 Modem 功能

## 4. 验收步骤

### 第一轮：Bootstrap 主题

1. 确认默认主题为 Bootstrap。

2. SSH 运行诊断监控：

```bash
rax3000m-runtime-check snapshot
rax3000m-runtime-check monitor 900
```

3. `monitor` 运行期间人工完成：

- 使用正确密码登录 LuCI，然后退出，重复 10 次
- 每次均从同一个管理地址访问（http://192.168.2.1）
- 打开 `网络 → 无线`
- 分别打开 2.4 GHz 和 5 GHz 的编辑页面
- 每个无线编辑页面至少打开和取消 10 次
- 通过有线连接进行一次无害配置修改并保存应用
- 确认保存后可重新登录

4. **必须满足以下条件：**

- `monitor` 输出 `RUNTIME_MONITOR_PASS`
- 无 `rpcd crash loop`
- `rpcd` PID 和启动时间未变化
- `uhttpd` PID 和启动时间未变化
- `ubus` 调用持续成功
- 两个无线编辑页面均能打开
- 保存应用后 LuCI 会话仍可继续使用

5. **不满足则输出：** `RUNTIME_BASELINE_BOOTSTRAP_FAIL`

### 第二轮：Argon 主题（仅 Bootstrap 通过后）

1. SSH 中切换主题：

```bash
uci set luci.main.mediaurlbase='/luci-static/argon'
uci set luci.themes.Argon='/luci-static/argon'
uci commit luci
/etc/init.d/uhttpd restart
```

2. 重新运行：

```bash
rax3000m-runtime-check monitor 900
```

3. 重复第一轮的登录、无线编辑和保存测试。

4. **如果 Argon 失败但 Bootstrap 通过：** `ARGON_RUNTIME_FAIL`

5. **如果两轮均通过：** `RUNTIME_BASELINE_PASS`

## 5. 后续流程

| 结果 | 下一步 |
|------|--------|
| `RUNTIME_BASELINE_PASS` | 允许进入最终功能阶段（QuickStart/iStore/USB WAN） |
| `RUNTIME_BASELINE_BOOTSTRAP_FAIL` | 停止，报告问题，不得继续 |
| `ARGON_RUNTIME_FAIL` | 最终功能固件不得将 Argon 设为默认主题 |

> 只有用户明确向 Hermes 提供 `RUNTIME_BASELINE_PASS` 后，才允许继续构建最终功能固件。
