# qt-base

质谱仪上位机主壳（Qt Quick / Qt 6），提供登录会话、菜单与权限过滤、内置页面，以及基于 DLL 的业务模块加载能力。`qt-base` 作为共享库被宿主进程加载，UI 与配置随构建自动部署到运行目录。

## 功能概览

- 可配置菜单：从 `config/menu.json` 读取一级/二级菜单与路由。
- 角色权限：菜单项支持 `functionKey`，结合数据库权限控制可见性。
- 插件机制：支持按配置加载业务 DLL（`moduleId` + `dll` + `loadOrder`）。
- 内置页面：包含首页、系统设置、用户管理、安全审计、系统日志、帮助等视图。
- 主题组件：提供 `qtbase` QML 模块及通用组件（导航栏、状态栏、表单控件等）。

详细设计说明见：`docs/workbench-menu-plugin-architecture.md`

## 依赖

- CMake 3.16+
- Qt 6.5+（Core, Gui, Qml, Quick, QuickControls2, Network, Sql, Svg）
- C++17 编译器（推荐与插件使用同一 Qt Kit / 编译器工具链）

## 构建

```bash
# 创建构建目录
mkdir build
cd build

# 配置（示例）
cmake .. -DCMAKE_PREFIX_PATH="C:/Qt/6.5.0/mingw_64"

# 编译
cmake --build .
```

构建目标为共享库 `qt-base`（CMake target: `qt-base-core`）。

## 部署与运行时输出

构建后会自动执行部署：

- 将 QML 模块复制到 `bin/qtbase`
- 将项目配置复制到 `bin/config`
- 复制日志配置 `logger.conf` 到 `bin/config/logger.conf`

运行时通常由宿主进程（如 `host-daemon`）加载 `qt-base`，并从可执行文件同级 `config` 目录读取菜单与其他配置。

## 菜单与插件配置

主配置文件：`config/menu.json`

当前已包含：

- 顶级菜单：`首页`、`调谐`、`采集`、`数据`、`系统`、`帮助`
- 插件模块示例：`ms_core`、`tune_calib`、`ms_acquire_core`、`process_core`
- 内置路由示例：`builtin:home`、`builtin:settings`、`builtin:user`、`builtin:audit`、`builtin:log`、`builtin:about`、`builtin:license`

插件加载相关实现见：`framework/src/plugins/WorkbenchModuleHost.cpp`

## 目录结构

- `framework/`：壳层 C++ 与 QML 基础框架（主题、导航、插件宿主等）
- `config/`：菜单与运行时配置
- `settings/`：系统设置相关数据与界面
- `user/`：用户、角色、功能管理相关界面与模型
- `audit/`：安全审计页面
- `log/`：日志查看模型与日志页面
- `docs/`：架构设计与说明文档

## 相关文件

- `framework/src/plugins/workbench_module_api.h`：现有插件 C ABI
- `framework/src/plugins/IMenuModule.h`：可选 C++ 插件接口
- `framework/src/menu/MenuJson.h`：菜单 JSON 解析
- `framework/src/menu/MenuCatalogModel.h`：菜单模型
