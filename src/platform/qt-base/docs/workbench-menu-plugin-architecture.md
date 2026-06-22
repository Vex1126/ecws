# 工业上位机：可配置多级菜单 + 动态 DLL 插件 — 完整实现方案

本文档描述在 **qt-base** 中落地「菜单完全配置化、DLL 插件化、权限在 SQLite、登录后按角色过滤、切换流畅」的目标架构，并与现有 **`WorkbenchModuleHost`** / **`wb_get_exports`** 机制对齐，分阶段演进。

---

## 1. 现状与目标

| 维度 | 现状（简要） | 目标 |
|------|----------------|------|
| 顶栏 / 二级栏 | `Main.qml` 中 `buildTopTabLabels` / `buildSecondaryMenuGroups` 含 **写死**「开始 / 系统 / 帮助」及内置 `viewIndex` | **零写死**：全部由 **`menu.json`** 生成 |
| 插件 | DLL 导出 **`WorkbenchModuleExports`**（`wb_get_exports`），一级对应一个 `moduleId` + `secondary_menu_json` | 保留该 C ABI；**扩展**三级节点与 **`IMenuModule`**（见 §4） |
| 权限 | `DatabaseManager::currentUserHasFunction(key)` + 内置 `nav.*` 映射 | **菜单项**绑定 **`function_key`**，与 **`sys_function`** / **角色-功能** 表一致 |
| 性能 | `Loader` + `StackLayout` 切换路由 | 明确 **常驻 Loader 池**、**懒加载 QML**、**DLL 常驻不反复卸载** |

---

## 2. 整体架构

```mermaid
flowchart TB
  subgraph config[配置层]
    MJ[menu.json<br/>菜单树 + 插件 dll/loadOrder]
  end
  subgraph security[权限层 SQLite]
    SF[sys_function]
    RF[sys_role_function]
    UR[sys_user_role]
    MM[sys_menu_permission 新增]
  end
  subgraph shell[qt-base 壳]
    MC[MenuCatalogModel C++]
    WPH[WorkbenchModuleHost]
    ROUTE[Route / StackLayout]
  end
  subgraph plugins[进程内 DLL]
    D1[业务 DLL A]
    D2[业务 DLL B]
  end
  MJ --> MC
  MJ --> WPH
  MC --> ROUTE
  SF --> MC
  RF --> MC
  UR --> MC
  MM --> MC
  WPH --> D1
  WPH --> D2
  MC -->|过滤后菜单树| ROUTE
```

**原则**

1. **菜单树唯一真相源**：运行时以 **`menu.json`**（及可选环境覆盖）为准；版本管理可放仓库，部署时复制到 `applicationDir()/config/menu.json`。
2. **插件加载**：**同一 `menu.json`** 中 `type: plugin` 节点提供 **`dll`**、**`loadOrder`**（及 **`isHome`** 等），`WorkbenchModuleHost::reloadFromManifest()` 遍历后 **`loadOne`**；与菜单树共用 **`moduleId`**，无需单独 manifest 文件。
3. **权限真相源**：SQLite（**sys** 库）。菜单项带 **`permissionId` 或 `function_key`**，登录后解析会话角色 → 过滤菜单树（见 §5）。
4. **三级插件**：一级可对应「整页插件」（现有 `WorkbenchModuleExports`）；二级、三级可对应 **同 DLL 内不同 route** 或 **独立 `IMenuModule` 实例**（见 §4）。

---

## 3. `menu.json` 配置规范

### 3.1 文件位置

建议：`config/menu.json`（与可执行文件相对路径），构建时复制到输出目录（与 `brand-config.json` 同类）。

### 3.2 嵌套结构（示例见 `config/menu.json`）

每个节点字段：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | string | 全局唯一，用于权限绑定、路由 |
| `title` | string | 显示名（可配合 lupdate 或独立 i18n key） |
| `icon` | string | 与 `SVG.qml` / 图标名一致 |
| `level` | int | 1 / 2 / 3（冗余字段，便于校验） |
| `type` | string | `plugin` \| `builtin` \| `separator` |
| `moduleId` | string | 对应插件 `WorkbenchModuleExports::module_id`；builtin 可为空或 `qtbase` |
| `dll` | string | **`type: plugin` 时必填**（供宿主 `QLibrary` 加载）；`loadOrder` 控制加载顺序（缺省则按树遍历次序推后） |
| `hostProcess` | string | **所属进程**：`primary` \| `daemon` \| `child:<name>`（与现场多进程部署一致） |
| `route` | string | 统一路由，如 `plugin:tune_calib/tune`、`builtin:settings` |
| `functionKey` | string | 与 **`sys_function.func_key`** 对应；空表示登录即可见或仅认证 |
| `loadOrder` | int | 仅 **`type: plugin`**；宿主加载 DLL 的排序键；缺省为「树遍历序号 + 大偏移」 |
| `isHome` | bool | 仅 **`type: plugin`**；是否将 `builtin:home` 路由到该模块主 QML |
| `children` | array | 子菜单；三级为叶子或再接子节点（若产品允许四级，建议扁平为 route） |

**路由约定**（与现有 `Main.qml` 一致并扩展）：

- 插件：`plugin:<moduleId>` 或 `plugin:<moduleId>/<itemId>`
- 内置：`builtin:home`、`builtin:settings` 等

---

## 4. DLL 插件规范：`IMenuModule` + `createMenuModule()`

### 4.1 与现有 `wb_get_exports` 的关系

- **保留** `WorkbenchModuleExports`：负责 **QML 主入口**、**二级 JSON**、`on_engine_init` 注册类型 — 适合「一个业务模块 = 一个 DLL」。
- **新增** `IMenuModule`（C++ 抽象接口）：用于需要 **命令执行、页面生命周期、多实例** 的工业模块；**仅当插件与 qt-base 使用同一工具链** 时可直接虚调用。

头文件：`framework/src/plugins/IMenuModule.h`。

### 4.2 C 导出工厂（推荐符号名）

```cpp
extern "C" Q_DECL_EXPORT IMenuModule* createMenuModule();
```

宿主通过 `QLibrary::resolve("createMenuModule")` 获取工厂；返回的 `IMenuModule*` 由 `destroyMenuModule(IMenuModule*)` 释放（对称导出，避免跨 DLL delete）。

**跨编译器注意**：MSVC 与 MinGW 混用会导致 **ABI 不兼容**。工业现场应 **统一** 与 qt-base 相同的 Qt kit 编译插件。

### 4.3 可选：纯 C ABI（与 `WorkbenchModuleExports` 同级）

若需 **极致稳定 ABI**，可定义 `MenuModuleExports` 结构体（函数指针表），类似 `WorkbenchModuleExports`，避免 C++ 虚表。

---

## 5. 菜单权限（SQLite）

在现有 **sys** 库基础上扩展（名称可按项目前缀调整）：

### 5.1 表 `sys_menu`

| 列 | 说明 |
|----|------|
| `menu_id` | PK，与 `menu.json` 的 `id` 一致 |
| `function_id` | FK → `sys_function.func_id`（或直接存 `func_key` 字符串二选一） |

### 5.2 权限判定（登录后）

已有：`sys_user` → `sys_user_role` → `sys_role_function` → `sys_function`。

新增逻辑：

1. 解析 `menu.json` 得到树。
2. 对每个节点，若配置了 `functionKey`，则 `currentUserHasFunction(functionKey)`；未配置则按产品规则（仅管理员可见 / 全部登录用户可见）。
3. **剪枝**：无权限的节点移除；若父节点下无可见子项，则隐藏父项。

**实现位置建议**：C++ `MenuPermissionFilter`，输入 `QJsonObject` 树 + `DatabaseManager*`，输出过滤后的模型给 QML `MenuCatalogModel`。

---

## 6. 登录后过滤与刷新

1. `LoginView` 登录成功 → `databaseManager` 会话就绪。
2. 调用 **`MenuCatalogModel::reload()`**：重新读 `menu.json` + 重新跑权限过滤。
3. 发出信号刷新 `TopNavBar` / `SecondaryNavBar` / `SideBar` 绑定（替换当前 `refreshNavAccess` 手写逻辑）。

---

## 7. 切换流畅（不卡顿）

| 措施 | 说明 |
|------|------|
| **DLL 常驻** | `WorkbenchModuleHost` 已 `QLibrary` 保持加载；不要每次切换 `unload` |
| **QML 懒加载** | 使用 `Loader` + `active: currentRoute === xxx`；已访问过的页面 `Loader` 可设保持实例（不 destroy） |
| **单引擎** | 仅一个 `QQmlEngine`，插件在 `on_engine_init` 注册单例类型 |
| **避免主线程重活** | 大模型数据在 worker 线程加载，通过 `QAbstractItemModel` 回主线程 |
| **菜单数据在内存** | `menu.json` 启动时解析一次；权限变更再过滤，不重读磁盘 |

---

## 8. 分阶段落地建议

| 阶段 | 内容 |
|------|------|
| **P0** | 落地 `menu.json`；实现 `MenuCatalogModel` 读 JSON 生成与现有兼容的 `topTabLabels` / `menuGroups` 结构 |
| **P1** | `sys_menu` / `functionKey` 过滤；登录后 `reload()` |
| **P2** | 三级 route 与 `StackLayout` 统一；插件 DLL 可选实现 `IMenuModule` |
| **P3** | 工具链：菜单编辑器（可选）、`menu.json`（含插件节点）校验 CI |

---

## 9. 与现有代码映射

- `WorkbenchModuleHost::reloadFromManifest()` → 从 **`config/menu.json`** 收集 **`type: plugin`** 节点并加载 **DLL**；与 **`MenuCatalogModel`** 共用同一文件（`MenuJson::loadRoot`）。
- `Main.qml` 中 `buildSecondaryMenuGroups` → 逐步替换为 **`MenuCatalogModel` 输出**（或同一数据结构的 JS 绑定）。

---

## 10. SQLite 表示例（权限扩展）

```sql
-- 菜单与功能点绑定（func_key 与 sys_function.func_key 一致）
CREATE TABLE IF NOT EXISTS sys_menu (
  menu_id   TEXT PRIMARY KEY,
  func_id   INTEGER,
  FOREIGN KEY (func_id) REFERENCES sys_function(func_id)
);
-- 若直接使用 func_key 字符串，可用单列：func_key TEXT

CREATE INDEX IF NOT EXISTS idx_sys_menu_func ON sys_menu(func_id);
```

运行时过滤：`WHERE EXISTS (用户角色 → sys_role_function → sys_function)` 与 `menu.json` 中 `functionKey` 匹配。

---

## 11. 参考文件

- `framework/src/plugins/workbench_module_api.h` — 现有 C ABI
- `framework/src/plugins/WorkbenchModuleHost.cpp` — 插件加载
- `framework/src/plugins/IMenuModule.h` — 可选 C++ 插件接口
- `config/menu.json` — 菜单配置
