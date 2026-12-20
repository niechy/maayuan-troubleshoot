# Windows MuMu 12 专项排查

依据 [MuMuManager 官方命令说明](https://mumu.163.com/help/20240807/40912_1170006.html)，适用于 Windows MuMu 12 v4.0.0.3179 及以上。Mac、旧版本、管理器缺失或输出不兼容时，改用模拟器界面和原有 ADB 流程，不把查询失败当成没有安装或没有启动。

## 先定位实例

根据本机已安装的 MuMu 快捷方式、运行程序路径或已确认的安装目录定位 MuMuManager.exe。官方示例在安装目录的 shell 子目录。只用可信安装目录内的程序。不要从网络另下同名文件。用 PowerShell 将 $mgr 设为确认过的管理器完整路径，$py 设为可信的随包 python\python.exe 或系统 Python 3.10+，$tool 设为本技能 scripts\mumu.py 的完整路径。

```powershell
& $py -I $tool --manager $mgr
```

脚本只读调用 info -v all，保留索引、状态和地址等必要字段。对照多开器、MaaYuan 当前连接和用户目标确认实例。未运行的实例可能没有地址。多开不可默认主实例或索引 0。若无法判定，只问要操作哪个窗口。把已确认的单个数字索引赋给 $vm 后查询当前设置。确知真实客户端包名时才加 --package $pkg 查询应用状态。两种命令选一条。

```powershell
& $py -I $tool --manager $mgr --index $vm
& $py -I $tool --manager $mgr --index $vm --package $pkg
```

Python 不可用或部分字段未返回时，用对应的原生命令按需补查。设置查询始终带 -v，省略索引读到的是新建实例默认值。不要使用批量控制、写配置或列出全部应用的命令。

```powershell
& $mgr info -v all
& $mgr info -v $vm
& $mgr setting -v $vm -k app_keptlive -k resolution_mode -k resolution_width.custom -k resolution_height.custom -k resolution_dpi.custom
& $mgr control -v $vm app info -pkg $pkg
```

## 按实际结果处理

- check_error：区分列表错误 error_code 和启动错误 launch_err_code。用单实例 info 查看 launch_err_msg 和 player_state，提取脱敏错误短语。vt_enabled 和 hyperv_enabled 只作线索，不据此直接改系统虚拟化设置。
- stopped：进程未启动。若用户已要求启动该实例，可用界面打开，再确认安卓就绪。不要先改端口或重装。
- android_not_ready：进程已在运行但安卓未完成启动。即使有端口也先等候，间隔约 10 秒复查两次，仍无变化再核对模拟器画面、启动阶段和错误信息。不能只因短暂等待就判定卡死。
- unknown / check_address：字段不足或端口不可用。核对多开器与模拟器的 ADB 设置，不按索引推算地址。
- android_ready：比对 adb_host_ip 和 adb_port 与 MaaYuan 连接框，确认本机目标后核对 ADB 设备状态。若实际端口不一致，按主流程保存自定义连接并复测。安卓就绪不能证明 ADB 在线。仅在需要恢复指定本机实例连接、已确认用户授权时，可用 `& $mgr adb -v $vm -c connect`，然后重查目标设备与 MaaYuan 连接。不要对 all 执行连接或断开。
- app.state 为 not_installed 时核对实例、区服、渠道及包名。stopped 表示已安装但未运行。running 仍需看前台是否处于正确页面。不要将文档示例的其他游戏包名用于 MaaYuan。
- 已连却误点、卡顿或任务无动作：查 app_keptlive（字符串 false 也表示关闭）、自动旋转、分辨率模式。只有使用自定义模式时才参考 .custom 宽高和 DPI。预设模式以界面或实际画面为准。核对竖屏 720×1280、DPI 和游戏全屏。只在后台出现卡顿时再对照动态降帧、低帧率限制和最高帧率，比较前后台表现后一次调整一项。
- 验证时分别说明进程、安卓、ADB、游戏前台和原任务各自已验证到哪步。报告只写脱敏现象和结论，如“实际端口与保存值不符”。不附管理器原始输出、实例名、包名清单、地址、进程号或窗口句柄。
