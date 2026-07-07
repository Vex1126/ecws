# 工业级质谱仪上位机日志 DLL

基于 Qt 6.5 和 C++17 的跨平台日志库，专为质谱仪等工业上位机设计，提供纯 C 接口、异步写入、结构化日志、审计追踪等能力。

## 功能特性

| 特性 | 说明 |
|------|------|
| **纯 C 接口** | 对外暴露 `extern "C"` 接口，可被 C/C++ 及各类语言（如 C# P/Invoke）调用 |
| **线程安全单例** | 多线程环境下安全使用，内部使用 QMutex 保护 |
| **异步写入** | QQueue + QTimer 批量写出，不阻塞调用线程 |
| **结构化日志** | 每行包含时间戳、线程 ID、用户 ID、级别、消息，便于审计与检索 |
| **文件滚动** | 按大小（单文件 100MB）和数量（保留 20 个）自动滚动 |
| **合规性** | 日志文件只读、MD5 校验、审计追踪字段 |
| **配置化** | 核心参数可通过 INI 配置文件调整 |
| **跨平台** | Windows（.dll + .lib）、Linux（.so） |

## 依赖

- Qt 6.5（仅 Core 模块）
- C++17
- CMake 3.16+

## 构建

```bash
mkdir build
cd build
cmake .. -DCMAKE_PREFIX_PATH=<Qt6 安装路径>
cmake --build .
```

**Windows** 输出：`LoggerDll.dll`、`LoggerDll.lib`  
**Linux** 输出：`libLoggerDll.so`

## 接口说明

| 接口 | 说明 |
|------|------|
| `Logger_Init(configPath)` | 初始化，`configPath` 可为 NULL 使用默认配置 |
| `Logger_Release()` | 释放资源，刷盘并销毁单例 |
| `Logger_Flush()` | 立即刷盘 |
| `Logger_Log(level, userId, fmt, ...)` | 通用日志，支持 printf 风格格式化 |
| `Logger_LogM(level, userId, module, fmt, ...)` | 通用日志（带模块名） |
| `Logger_Fatal/Error/Warn/Info/Debug/Trace(userId, fmt, ...)` | 各级别快捷接口（无模块时落盘为 `-`） |
| `Logger_*M(userId, module, fmt, ...)` | 各级别快捷接口（带模块） |

**错误码**：`LOGGER_OK`(0)、`LOGGER_ERR_QUEUE_FULL`(5) 等，详见 `LoggerDll.h`。

## 示例用法

### C 语言

```c
#include "LoggerDll.h"
#include <stdio.h>

int main(void) {
    /* 初始化：NULL 使用默认配置，或传入配置文件路径 */
    if (Logger_Init(NULL) != LOGGER_OK) {
        fprintf(stderr, "Logger init failed\n");
        return 1;
    }

    /* 记录日志，userId 可为 NULL 表示 system */
    Logger_Info("admin", "Application started");
    Logger_Warn("operator", "Pressure threshold: %d kPa", 120);
    Logger_Error("system", "Sensor %s disconnected", "MS-001");

    /* 需要时立即刷盘 */
    Logger_Flush();

    /* 程序退出前释放（atexit 也会自动刷盘） */
    Logger_Release();
    return 0;
}
```

### C++

```cpp
#include "LoggerDll.h"
#include <iostream>

int main() {
    if (Logger_Init("C:/app/logger.conf") != LOGGER_OK) {
        std::cerr << "Logger init failed\n";
        return 1;
    }

    Logger_Info("admin", "Spectrometer ready, model=%s", "MS-2000");
    Logger_Debug("engineer", "Calibration step %d/%d", 3, 10);

    Logger_Release();
    return 0;
}
```

### 链接方式

**Windows (MSVC)**：
```
cl /I<include路径> main.c LoggerDll.lib
```

**Linux**：
```
gcc -I<include路径> main.c -L<lib路径> -lLoggerDll -Wl,-rpath,<lib路径>
```

## 日志格式

每行格式（含模块；无模块或未使用 `*M` 接口时模块字段为 `-`）：

```
[2025-03-16 23:15:30.123][7f8a][admin][INFO][instrument] Application started
```

字段依次为：时间戳、线程 ID（十六进制）、用户 ID、级别、**模块**、消息。

兼容旧行（无模块字段，共 4 个方括号组）：

```
[2025-03-16 23:15:30.123][7f8a][admin][INFO] Application started
```

上位机解析时可先匹配 5 段再回退到 4 段。

## 配置文件

将 `config/logger.conf` 复制到可执行文件同目录或指定路径，按需修改：

```ini
[Logger]
logDir=C:/logs/ecws              # 日志目录
logBaseName=ecws                 # 文件基础名；daemon 会按进程名覆盖
maxFileSize=104857600            # 单文件 100MB
maxFileCount=20                  # 保留 20 个文件
queueSize=10000                  # 队列最大 10000 条
flushIntervalMs=100              # 刷盘间隔 100ms
enableMd5=true                   # 生成 .md5 校验文件
enableReadOnly=true              # 写入后设为只读
```

## 约束说明

- **禁止创建 QApplication**：仅使用 QCoreApplication（无 GUI）
- **队列上限**：10000 条，超出返回 `LOGGER_ERR_QUEUE_FULL`
- **单文件**：最大 100MB
- **保留文件**：最多 20 个

## 许可证

根据项目需求自行选择。
