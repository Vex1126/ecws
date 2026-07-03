# ec-host 电化学工作站

`ec-host` 是基于 Qt 6/QML 的电化学工作站主程序。当前工程以 `ecws-daemon` 为启动入口，通过守护进程拉起多个业务子进程；主界面由 `Ms.PrimaryUI|MainView` 加载，设备连接、EIS、数据处理、报告等能力以 QML 模块或动态库形式部署到运行目录。

## 技术栈

- C++17
- Qt 6.5+（Core、Gui、Qml、Quick、QuickControls2、Svg）
- CMake + Ninja/MinGW（Windows 本地开发环境）
- QML 模块化 UI
- Bentchtop L0/L1：日志、权限、审计、系统设置、系统日志等平台能力

## 运行架构

默认启动目标是 `daemon`，生成 `bin/ecws-daemon.exe`。进程配置位于 `src/platform/qt-daemon/config/daemon/processes.json`：

- `ecws-master`：主守护进程，负责进程调度和窗口可见性控制。
- `ecws-slave`：备用守护进程。
- `device-host`：加载 `Ms.EquipmentConnection|ChildWindow`，负责设备连接后台能力。
- `primary-host`：加载 `Ms.PrimaryUI|MainView`，负责登录、首页和主要业务界面。
- `data-host`：加载 `Ms.ECControl|MainView`，用于后台数据/控制进程。

主界面内集成了 Bentchtop L1 的用户管理、系统设置、系统日志、安全审计等页面，并接入工程自身的设备管理、EIS 仿真与拟合、数据处理和报告模块。

## 本地配置

推荐复制 `.local.env.example` 为 `.local.env`，按本机环境配置 Qt 和 Bentchtop 前缀。当前 Windows/MinGW 开发常用配置类似：

```env
CMAKE_PREFIX_PATH=D:/Qt/6.5.3/mingw_64
PATH_ADD=D:\Qt\Tools\mingw1120_64\bin;D:\Qt\Tools\CMake_64\bin;D:\Qt\Tools\Ninja;D:\Qt\6.5.3\mingw_64\bin
PROJECT_BUILD=build-mingw65-Debug
BENTCHTOP_PREFIX=F:/work/projects/ec-host/bentchtop-prefix
```

`BENTCHTOP_PREFIX` 与 `MSPlatform/ms-workstation` 保持一致，指向多平台安装根，CMake 会自动解析到 `bentchtop-prefix/windows`、`bentchtop-prefix/ubuntu`、`bentchtop-prefix/kylin` 或 `bentchtop-prefix/mac`。该平台子目录需要同时包含 `BentchtopCore` 与 `BentchtopPlatform` 的 CMake 包：

```text
bentchtop-prefix/
└── windows/
    ├── bin/
    ├── include/
    ├── lib/cmake/BentchtopCore/BentchtopCoreConfig.cmake
    └── lib/cmake/BentchtopPlatform/BentchtopPlatformConfig.cmake
```

ec-host 只消费预编译的 L0/L1 产物，不在本仓库编译 `bentchtop_core` 或 `bentchtop_platform`。请从 `https://gitcode.com/keyi-zhiyi/BentchtopCore.git` 和 `https://gitcode.com/keyi-zhiyi/BentchtopPlatform.git` 构建并安装到上述 `bentchtop-prefix/<platform>` 后再配置本项目；未安装 L1/L0 包时 CMake 会直接失败。

开发环境可显式运行独立安装脚本生成该 prefix；这一步不会被 `run.py` 或 CMake 自动触发：

```powershell
python scripts/install_bentchtop_prefix.py --clone --platform windows --build-type Release -j 8
```

该脚本会把两个上游源码仓克隆到 `.deps/bentchtop/`，再委托 `BentchtopPlatform/scripts/run.py` 产出 `bentchtop-prefix/windows`。已有源码时可改用 `--core-dir` 和 `--platform-dir` 指定本地路径。

## 构建与运行

最简单的开发入口：

```powershell
python run.py --cleanup-stale-lock
```

`run.py` 会加载 `.local.env`，调用 `scripts/build.py` 增量构建，然后启动 `ecws-daemon`。`--cleanup-stale-lock` 会清理残留守护进程和锁文件，适合调试期间重复启动。

也可以手动构建：

```powershell
cmake -S . -B build-mingw65-Debug -G Ninja -DCMAKE_PREFIX_PATH="D:/Qt/6.5.3/mingw_64"
cmake --build build-mingw65-Debug --target daemon -j 8
.\build-mingw65-Debug\bin\ecws-daemon.exe
```

常用验证命令：

```powershell
cmake --build build-mingw65-Debug --target qt-base-core daemon -j 8
```

调试单个子进程可使用独立模式：

```powershell
cd build-mingw65-Debug\bin
$env:MSHOST_CHILD_STANDALONE='1'
.\ecws-daemon.exe --child=primary-host
```

登录测试账号来自 L1 运行时 `platform.db`：默认管理员为 `admin` / `admin123`。

## 主要目录

```text
ec-host/
├── CMakeLists.txt                         # 根构建入口
├── run.py                                 # 构建并启动 daemon
├── config/brand-config.json               # ec-host 品牌配置，构建时部署到 bin/config
├── cmake/                                 # Bentchtop 链接、部署、打包辅助脚本
├── src/platform/
│   ├── qt-log/                            # LoggerDll 和 Qt 日志桥
│   ├── qt-base/                           # L1/L0 服务接入、登录/主壳兼容能力
│   └── qt-daemon/                         # 守护进程、子进程启动和 IPC
├── src/modules/
│   ├── primary_ui/                        # 主界面、首页、业务入口
│   ├── eis/                               # EIS 仿真与拟合
│   ├── global_setting/                    # 全局设置模块
│   ├── method_library/                    # 方法库
│   ├── experiments_seq/                   # 实验序列
│   └── realtime_monitor/                  # 实时监控
├── instruments/equipment_connection/      # 设备连接模块
├── methods/method_management/             # 方法管理
├── dataprocess/                           # 数据处理、电化学控制/图形/数据处理模块
└── report/report_generation/              # 报告生成
```

## Bentchtop L0/L1 集成

平台公共能力由 Bentchtop 提供：

- BentchtopCore(L0)：日志、模块注册、审计公共接口、基础服务契约。
- BentchtopPlatform(L1)：用户权限、系统设置、系统日志、审计日志、通用 QML 页面。

`src/platform/qt-base/framework/src/bentchtop/` 负责初始化 L1 服务，并将 `userBackend`、`userMgmtBackend`、`auditBackend`、`systemLogBackend`、`systemSettingsBackend` 注册到 QML context。日志系统使用长生命周期 `LoggingPolicy` 和主线程日志代理，避免 Qt/QML 日志跨线程写系统日志。

运行时配置优先使用 `bin/config`；如存在预置 `config/seed/platform.db`，会将 Bentchtop 运行数据部署到用户可写目录，避免安装目录不可写导致权限/系统设置初始化失败。

## 模块部署注意事项

- 自定义 QML 模块部署到 `bin/Ms/<Module>/`，daemon 构建目标会依赖必要插件，避免子进程运行时报 `No module "Ms.*"`。
- Bentchtop QML 部署到 `bin/qml/Bentchtop/`。
- 构建后会执行补丁脚本修正部分 QML `qmldir prefer` 和 Bentchtop Theme 循环 import，确保磁盘模块加载稳定。
- `brand-config.json` 会由根目录 `config/` 覆盖平台默认配置。

## Windows 安装包

Windows 打包逻辑在 `cmake/WindowsPackaging.cmake` 和 `scripts/build-windows-installer.ps1` 中维护：

```powershell
powershell -File scripts/build-windows-installer.ps1
```

安装包会包含 `ecws-daemon.exe`、Qt 运行时、`Ms.*` QML 模块、Bentchtop QML/动态库以及 `config` 运行配置。
