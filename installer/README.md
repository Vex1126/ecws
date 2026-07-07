# Windows 安装程序

本目录包含 **Qt Installer Framework (IFW)** 配置，用于生成 `ec-host`（`ecws-daemon.exe`）的 Windows 离线安装包。

## 前置条件

1. **Release 构建环境**：Qt 6.5+ MinGW、CMake、Ninja
2. **Qt Installer Framework**（推荐）：[Qt IFW](https://doc.qt.io/qtinstallerframework/)，安装后将 `binarycreator.exe` 加入 PATH，或设置环境变量 `QTIFW_DIR`
3. **备选 NSIS**：若未安装 IFW，构建脚本会尝试用 CMake CPack 生成 NSIS 安装包（需安装 NSIS）

## 一键构建

在仓库根目录执行：

```powershell
# 默认：自动选择 IFW，否则回退 NSIS
powershell -ExecutionPolicy Bypass -File scripts/build-windows-installer.ps1

# 指定构建目录
powershell -ExecutionPolicy Bypass -File scripts/build-windows-installer.ps1 -BuildDir build-mingw65-Release

# 强制使用 Qt IFW
powershell -ExecutionPolicy Bypass -File scripts/build-windows-installer.ps1 -Generator IFW

# 强制使用 CPack NSIS
powershell -ExecutionPolicy Bypass -File scripts/build-windows-installer.ps1 -Generator NSIS
```

环境变量（也可写入仓库根 `.local.env`）：

```ini
CMAKE_PREFIX_PATH=D:/Qt/6.5.3/mingw_64
QTIFW_DIR=D:/Qt/Tools/QtInstallerFramework/4.8
PATH_ADD=D:/Qt/Tools/mingw1120_64/bin;D:/Qt/6.5.3/mingw_64/bin
```

## 构建流程

1. `cmake` 配置 Release 并编译 `daemon` 目标
2. `stage-windows-installer` 将 `build-*/bin/` 复制到 `installer/packages/com.mshost.core/data/`
3. 若存在 `doc/ec-host-user-guide.md`，同步到 `installer/packages/com.mshost.docs/data/doc/`（可选文档组件）
4. **`windeployqt`** 部署 `Qt6*.dll`、`platforms/`、`qml/` 等 Qt 运行时（共享 Qt 构建必需）
5. 剔除 `*_selftest.exe` 等开发产物，并复制 MinGW 运行时 DLL
6. `binarycreator` 或 CPack NSIS 生成安装包到 `dist/`

## 目录结构

```
installer/
├── config/
│   ├── config.xml          # IFW 全局配置（版本/厂商由脚本从 brand-config.json 同步）
│   └── controller.js
└── packages/
    ├── com.mshost.core/
    │   ├── meta/
    │   │   ├── package.xml        # 主程序（必选）
    │   │   ├── installscript.qs   # 开始菜单与桌面快捷方式
    │   │   └── LICENSE.txt
    │   └── data/                  # 构建时填充，已 gitignore
    └── com.mshost.docs/
        ├── meta/package.xml       # 文档（可选）
        └── data/doc/              # ec-host-user-guide.md，构建时填充
```

## 手动步骤（分步）

```powershell
cmake -G Ninja -S . -B build-mingw65-Release `
  -DCMAKE_BUILD_TYPE=Release `
  -DCMAKE_PREFIX_PATH=D:/Qt/6.5.3/mingw_64

cmake --build build-mingw65-Release --target daemon
cmake --build build-mingw65-Release --target stage-windows-installer

binarycreator --offline-only `
  -c installer/config/config.xml `
  -p installer/packages `
  dist/ec-host-3.2.1-win64-offline.exe
```

## 安装结果

- 默认安装路径：`C:\Program Files\INESA\ecws\`
- 主程序：`ecws-daemon.exe`
- 可选文档：勾选「文档」组件后安装 `doc/ec-host-user-guide.md`
- 快捷方式：开始菜单与桌面「电化学工作站」
- 维护工具：`maintenancetool.exe`（IFW 安装包附带，用于修复/卸载）

安装器组件说明：

- **主程序**（必选）：运行时、Qt、Bentchtop L1、业务模块等
- **文档**（可选）：仅包含 `doc/ec-host-user-guide.md`；未勾选则不安装

版本号与产品名称从 `config/brand-config.json` 自动读取。
