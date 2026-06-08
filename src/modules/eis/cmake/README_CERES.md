# Ceres Solver（EIS 拟合）

EIS 模块在检测到 **Ceres** 与 **pyimpspec** 时，使用 Google Ceres 对任意 CDC 电路做 CNLS 拟合。

## 依赖

- [Ceres Solver](https://ceres-solver.org/) 2.1+
- Python 3 + `pyimpspec`（与电路编辑器共用桥接脚本）

### Windows（vcpkg 示例）

```powershell
vcpkg install ceres:x64-windows
cmake -B build -DCMAKE_TOOLCHAIN_FILE=[vcpkg]/scripts/buildsystems/vcpkg.cmake
```

### Linux

```bash
sudo apt install libceres-dev
# 或从源码安装 Ceres
```

## CMake

- `MS_EIS_USE_CERES=ON`（默认）：尝试 `find_package(Ceres)`
- 未找到 Ceres 时自动回退到内置 Randles 占位拟合

## 运行时

- `EC_EIS_PYTHON`：Python 可执行文件
- `EC_EIS_PYIMPSPEC_SCRIPT`：桥接脚本路径（默认 `bin/scripts/eis_pyimpspec_bridge.py`）
