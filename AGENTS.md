# arc-replica 维护记录

- 这台 Mac 的终端可能运行在 Rosetta 下（`sysctl.proc_translated=1`），即使硬件是 Apple Silicon。本机 Release 构建和安装必须使用 `/usr/bin/arch -arm64 make build`，安装前核对 `source/.build/Arc Replica.app/Contents/MacOS/ArcReplica` 是 `Mach-O 64-bit executable arm64`。
- 验证正式安装副本使用 `/usr/bin/arch -arm64 python3 tools/validate.py --app '/Applications/Arc Replica.app' --foreground`；报告里的 `failed` 应为 0，且 `executable_sha256` 必须等于安装包内可执行文件的实际 SHA-256。
