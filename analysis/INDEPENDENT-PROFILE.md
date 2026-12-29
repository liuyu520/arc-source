# 完整继承后独立保存

用户已明确选择独立副本。工作区和标签继续使用现有 `ArcConfigurationImporter`、`ArcConfigurationVerifier` 与 `StateRepository`，配置模式由一个纯策略模块处理；没有另写平行的导入流程。

`ArcConfigurationPolicy` 对旧会话默认迁移为 `independent`，关闭旧版自动跟随但保留工作区、快照和本机修改。模式随会话保存；启动、手动导入和重启都遵守这一选择。需要重新读取 Arc 时，在设置中手动操作，覆盖前仍使用现有备份逻辑。

## Chromium 副本

原 Arc 退出且原 Profile 不再被活进程占用时，`clone_arc_profile.py` 创建独立 Chromium 用户数据副本。当前副本包含 8284 个文件、387667621 字节。关键文件的副本与来源逐字节相同，4 个复制数据库通过 SQLite `quick_check`，来源指纹未变。报告见 `independent-profile-copy-checks.json`。

目标为 `~/Library/Application Support/ArcReplica/Chromium/User Data`，目录和来源清单位于用户的受限 Application Support 目录，普通数据文件为 `0600`。Cookie、密码、历史、扩展数据不进入项目、日志或源码/应用压缩包；不导出系统钥匙串密钥。复制仅保留原数据格式，实际可用性仍需原内核验证。

复用已有 SHA-256 工具核对 `Local State`、Preferences、Cookies、Login Data、History 和 Web Data；复制前后再检查来源，发现变化则不安装半成品。源目录不允许与目标重叠；项目/交付目录不能作为个人数据目标。仅排除属于旧进程的 `Singleton*`、DevToolsActivePort 和运行版本链接，保留普通文件、数据库及扩展数据。

再次运行默认复用现有副本，原 Arc 后续更新不会覆盖它。显式 `--refresh` 才先备份旧副本再重新复制。工具没有提供静默覆盖已有未知目录的入口。

```sh
python3 tools/clone_arc_profile.py
python3 tools/check_profile_clone.py
```

合成夹具检查覆盖复制一致性、数据库完整性、进程锁排除、文件权限、复用幂等、独立修改保留、手动刷新备份和目标路径边界。

## 原生验证边界

原生宿主先使用临时 Profile 和合成 Cookie 测试，不把真实原目录交给内核。隔离模式的网页标题、原生视图挂载、测试 Cookie 及实际文件落点已经通过。随后使用上述独立副本进行单独验证；只有 `--independent-profile` 会选它，C 宿主同时拒绝其他个人目录。测试钥匙串模式只能用于临时目录，不能用于独立个人副本。

```sh
python3 tools/native_probe.py --independent-profile --report-prefix native-independent --timeout 0
```

独立副本加载需要 macOS 系统钥匙串授权/解锁。正式应用当前仍为 WebKit；隔离网页跑通不代表所有原登录、扩展、画布或整套 Arc 已完成接入。真实副本的结果以 `native-independent-status.json` 为准。
