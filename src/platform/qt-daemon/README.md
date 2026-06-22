# qt-daemon

C++17 / Qt 6.5 守护进程工程，实现主备守护、心跳监控、进程恢复等功能。

## 依赖

- CMake 3.16+
- Qt 6.5+ (Core, Gui, Quick, StateMachine, Network)；守护进程自身**不使用** SQLite
- C++17 编译器

## 构建

```bash
# 创建构建目录
mkdir build
cd build

# 配置（指定 Qt 路径，若已在 PATH 中可省略）
cmake .. -DCMAKE_PREFIX_PATH="C:/Qt/6.5.0/msvc2019_64"   # Windows MSVC
# 或
cmake .. -DCMAKE_PREFIX_PATH="/opt/Qt/6.5.0/gcc_64"     # Linux

# 编译
cmake --build .
```

可执行文件输出到 `build/bin/host-daemon`（Windows 下为 `host-daemon.exe`）。

## 运行

从 `build/bin/` 目录运行。守护进程配置为 **JSON 文件**（构建时复制到输出目录，可对外分发后修改）：

- `config/daemon/supervisor.json` — Supervisor 心跳/恢复/监控等参数  
- `config/daemon/processes.json` — 子进程列表（name、startupOrder、parameter 等）  

另需 `ui/ConnectionStatus.qml`、`config/logger.conf` 与可执行文件相对路径一致（POST_BUILD 已复制）。子进程若加载 qt-base 仍可能使用 `qtbase.db`，与守护进程配置无关。

## 模块结构

- **supervisor/** - 主控逻辑
- **fsm/** - 状态机（Init/Active/Suspect/Recover/Standby）
- **heartbeat/** - 心跳服务与策略
- **ipc/** - 本地 IPC（IPCServer/IPCClient/MessageDef）
- **monitor/** - 系统与进程监控
- **recovery/** - 恢复规划与冷却
- **registry/** - 进程注册
- **config/** - 配置加载
- **log/** - 日志与审计
- **utils/** - 工具（ProcessLock、ProcessPerformanceMonitor 等）
