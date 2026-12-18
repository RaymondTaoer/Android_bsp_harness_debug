---
name: android-selinux
description: Android SELinux（RK3562/AOSP13）权限问题定位与修复流程：从 logcat/dmesg AVC 报错取证、按 scontext→tcontext→tclass→perm 归类、区分 allow 缺失 / neverallow / MLS 约束 / domain transition，按 system_ext 与 vendor 分区落规则，并做上机回归。用于任何 avc denied、SELinux enforcing 导致功能失败、新业务补 sepolicy 的场合。
---

# Android SELinux 权限排查与修复

## 何时用

- logcat / kmsg 出现 `avc: denied { ... }`，功能在 enforcing 下失败、在 permissive/disabled 下正常。
- 新增预置 APK、native service、init 脚本、容器/设备节点访问，需要补或审查 sepolicy。
- 需要判断某条 denied 是功能缺口、应用越权还是调试噪音。

配合 `adb-device-debug`（设备纪律）、`flash-verify`（先证明设备跑的是本次构建）、
`debugdoc-kb`（查已有分析记录）。本技能沉淀自 RK3562 CODESYS HMI 项目 2026-12 的实战，
新案例追加到 `references/cases.md`。

## 0. 硬纪律

1. 不靠 `setenforce 0` / 全局 permissive 当方案；只允许架构上不可解的域显式 `permissive`，并记录理由。
2. 不改 `system/sepolicy` 公共策略来迁就单板（freeze test / CTS 会拦，且影响全平台）；
   规则落在 `device/rockchip/rk3562/sepolicy`（system_ext private）或
   `device/rockchip/rk3562/sepolicy_vendor`（vendor）。
3. 代理不擅自编译/刷机；改源码后给用户整包构建+烧写，再上机复测。
4. 不把 `adb shell` 自己的 denied 当功能问题：`shell` 域读 `/proc/kmsg`、`/sys` 通用节点、
   遍历 `/system/bin/*` 等是调试态正常噪音。
5. 对 denied 先看 `permissive=`：
   - `permissive=0`：真实拦截，优先修；
   - `permissive=1`：域本身是 permissive，仅审计日志；有功能诉求才补显式 allow，否则 dontaudit。

## 1. 快速取证

```bash
S=<serial>
# 1) 基础态
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' adb -s "$S" shell \
  'getenforce; getprop ro.build.date; getprop ro.build.fingerprint; cat /proc/uptime'

# 2) 全量 AVC 归类（脚本见本 skill scripts/avc-matrix.sh）
timeout 30 adb -s "$S" logcat -b all -d -t 20000 2>&1 | tr -d '\r' \
  > /tmp/avc.log
bash features/.harness/skills/android-selinux/scripts/avc-matrix.sh /tmp/avc.log

# 3) 确认设备策略与本次构建一致（policy 是编译产物，不是源码）
sha256sum out/target/product/rk3562_t/system_ext/etc/selinux/system_ext_sepolicy.cil \
          out/target/product/rk3562_t/system/etc/selinux/plat_sepolicy.cil
adb -s "$S" shell 'sha256sum /system_ext/etc/selinux/system_ext_sepolicy.cil /system/etc/selinux/plat_sepolicy.cil'

# 4) 反查具体节点/域归属
adb -s "$S" shell 'ls -laZ /dev/video3 /dev/socket/camera_tool 2>&1'
adb -s "$S" shell 'ps -AZ | tail -n +2 | awk "\$1 ~ /codesys|hal_/ {print}"'
```

设备端 `grep` 不支持 `\|` 交替（toybox grep），多关键词用多次 `grep -F` 或 `-e`。

## 2. 修复前必须判定的四类根因

| 现象特征 | 根因 | 修法 |
|---|---|---|
| 策略里找不到对应 `allow` | allow 缺失 | 在正确分区加最小 allow |
| allow 已经存在，仍然 `denied { write }`（常见 chr_file） | **MLS 约束**（见 §3.3） | 客体加 `mlstrustedobject` 或主体 `mlstrustedsubject` 或改级别 |
| 想补 allow 但疑似撞墙 | **neverallow**（AOSP 公共规则） | 不要硬补；改类型/标签/架构，或 `dontaudit` 静音 + 记录 |
| `execute_no_trans` / `entrypoint` / 域不对 | domain transition 失败 | 看 init rc `seclabel`、`domain_trans`、`seapp_contexts` |

辅助判定：`tclass` 与 `perm` 告诉你是文件/属性/socket/ioctl；`ioctlcmd=0x...` 要换算
（如 `0x8914` = `SIOCSIFADDR`，`0x125d` = `BLKROSET` 候选，需对照 `include/uapi/linux/*`）。

## 3. 四类坑的检查方法

### 3.1 策略分区归属（最容易写错文件）

- `device/rockchip/rk3562/sepolicy/` → `SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS`：
  编译为 `system_ext_sepolicy.cil`，编译时包含 **plat public+private**。
  可引用 plat 私有类型/域（`priv_app`、`system_suspend`、`sysfs`、`debugfs` 等），
  可定义新类型（`type xxx, file_type;`），**不能引用 vendor 私有域**（`hal_camera_default`、
  `rild`、`mediacodec`、`np_rockchip_drmservice`、`vendor-rockit-hal-1-0`）。
- `device/rockchip/rk3562/sepolicy_vendor/` → `BOARD_SEPOLICY_DIRS`：
  编译为 `vendor_sepolicy.cil`，只能引用 plat **public API** 类型/域 + vendor 类型。
  平台类型在编译时会被映射成 `*_33_0`，源码照常写基础名。
- 判断某类型在哪：`grep "(type X)"` 对比 `plat_sepolicy.cil` / `vendor_sepolicy.cil` /
  `system_ext_sepolicy.cil`。经验：HAL/多媒体/rild/drm 域在 vendor；system_server 等框架域和
  自定义 `codesys_*` 在 plat/system_ext。
- 交叉规则无法编译时，换标签方案或把规则放到能看到两者的层；不要在错误分区硬写。

### 3.2 neverallow 检查

补 allow 前先搜公共策略：

```bash
rg -n "neverallow.*<domain>|<domain>.*neverallow" system/sepolicy/{public,private}
rg -n "neverallow.*<target_type>" system/sepolicy/{public,private}
```

已知硬墙（RK3562 项目实测）：

- `domain.te`: 非 init/apexd/vold/zygote 等不得 `mount/relabelfrom` 新文件系统（容器 `-o context=` 挂 ext4 必撞）。
- `domain.te`: W^X，`/data` 上的非 exec_type 文件不可 `execute`（chroot 容器二进制必撞）。
- `system_internal_prop`: `neverallow { domain -coredomain } default_prop:file ...` → vendor HAL 读
  `default_prop` 无法补 allow，只能 `dontaudit`，必要时补 `property_contexts`。
- `serialno_prop`: 仅白名单域可读（system_app/hal_keymint_default 不在白名单，补 allow 会编译失败）。
- `fs_bpf_tethering`: `system_server` 不在读取豁免表，补 allow 会编译失败。
- `network_stack.te`: `neverallow ... fs_bpf_net_shared` 仅允许特定域。

### 3.3 MLS 约束（“明明有 allow 还 denied”）

`system/sepolicy/private/mls`：

```
mlsconstrain { file lnk_file sock_file chr_file blk_file } { write setattr append unlink link rename }
  (t2 == app_data_file_type or t2 == appdomain_tmpfs or l1 eq l2
   or t1 == mlstrustedsubject or t2 == mlstrustedobject);
```

普通 APP（含 `priv_app`）进程带 per-app 类别 `s0:c512,c768`，客体设备节点是 `s0`，
`l1 eq l2` 为假。若 `priv_app` 不在 `mlstrustedsubject`（且 `neverallow priv_app mlstrustedsubject:process fork`
阻止直接加），则只能给客体类型加 `mlstrustedobject`（如 `video_device`），或跑在自带类别/信任的域。
读约束是 `l1 dom l2`（`s0:c512,c768` 支配 `s0`），所以典型现象是 **只 denied write、不 denied read/open**。

### 3.4 domain transition / init `seclabel`

- `exec_background u:r:init:s0 -- /system/bin/sh ...`：显式 seclabel 等于 setexeccon(init)，
  跳过 `domain_trans(init, shell_exec, shell)`；且 init 对 `shell_exec` 只有 `execute` 无
  `execute_no_trans` → `avc: denied { execute_no_trans }`。
- 修法优先改 rc 而不是加 allow：`exec_background - shell shell sdcard_rw -- /system/bin/sh -c ...`
  （`-` 表示默认 seclabel 走自动转换；写 `/sdcard` FUSE 还需 shell 用户/组，root 无 dac_override）。
- 注意 DAC 与 FUSE：`/storage/emulated/0` 属主 `media_rw:media_rw 2770`，即使 SELinux 放行，
  root(uid 0) 在 appdomain 无能力也进不去；uid/gid 要对。

## 4. 修复分层与优先级

1. **功能规则**（`permissive=0`）：按最小权限补 allow / 标签 / 修 rc（改 rc 优先于放宽 SELinux）。
2. **容器/架构域**：若 neverallow 不可解（CODESYS chroot 容器），整域 `permissive` 是设计决策，
   但域内**仍需显式 allow** 覆盖核心能力（CAN/以太网/socket/设备节点），这样日志干净、
   后续拆分域或评估风险有依据；不可补的能力用 `dontaudit` 收敛噪音。
3. **应用越权**（`untrusted_app*`/`platform_app`/`bootanim` 读 serialno、setprop system_prop 等）：
   不补 allow，记录为应用整改项。
4. **调试噪音**：`shell`/`dumpsys`/kernel devtmpfs 等保持现状或 `dontaudit`，不追求 0 条。

## 5. 常用规则模板

```te
# 文件/设备节点（system_ext 或 vendor 按归属选）
allow <domain> <type>:chr_file { open read write getattr ioctl };

# 网卡 ioctl：SELinux 默认只拦未列出的 ioctl 号
allow <domain> self:{ tcp_socket udp_socket rawip_socket packet_socket can_socket } ioctl unpriv_sock_ioctls;
allowxperm <domain> self:{ tcp_socket udp_socket can_socket } ioctl {
    SIOCGIFINDEX SIOCGIFFLAGS SIOCSIFADDR SIOCSIFNETMASK SIOCSIFFLAGS SIOCSIFMTU };

# 属性读取（仅 coredomain/允许的域；public prop）
get_prop(<domain>, <prop_type>);

# 只读静音（撞 neverallow 或不影响功能）
dontaudit <domain> <type>:file read;

# 新 socket 文件标签（默认 socket_device 不是 file_type，init 建 socket 会被拒）
type <name>_socket, file_type;
# 并在 file_contexts 加：/dev/socket/<name> u:object_r:<name>_socket:s0
```

## 6. 回归验证（每次改规则后）

- 整包构建烧写后先 `flash-verify`，再跑：
  1. `getenforce` = Enforcing；`grep -a "(typepermissive" /system_ext/etc/selinux/system_ext_sepolicy.cil`
     只应有设计允许的域（当前仅 `codesys_daemon`）。
  2. 采集新 boot 全量 AVC 分组，对比改动前矩阵：功能性 `permissive=0` 应清零或只余已接受项。
  3. 功能点实测：HMI 相机（`VideoCapJNI Camera N opened /dev/videoN` + `VIDEO result ... rc=0`）、
     容器（`codesyscontrol` 存活、5900/1740/22 监听、`can0/can1 UP`）、PDF 拷贝到 `/sdcard`、
     CAN/以太网/socket、logo 升级、关机挂载清理。
  4. 查看 `/data/local/log/codesys/canup.log`、`container.log`（放行 `shell` 读 `codesys_data_file` 后
     adb 可直接读）确认无静默失败。
- 详细案例与 2026-12-18 回归矩阵见 `references/cases.md`。
