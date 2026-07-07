/**
 * @file LoggerDll.h
 * @brief 工业级质谱仪上位机日志 DLL - 纯 C 接口
 * @details 对外暴露纯 C 接口，仅依赖 Qt Core，跨 Windows/Linux
 * @version 1.0
 */

#ifndef LOGGERDLL_H
#define LOGGERDLL_H

#ifdef __cplusplus
extern "C" {
#endif

#include <stddef.h>

/* ========== 导出宏定义（跨 Windows/Linux） ========== */
#if defined(LOGGERDLL_LIBRARY)
#  if defined(_WIN32) || defined(_WIN64)
#    define LOGGERDLL_EXPORT __declspec(dllexport)
#  else
#    define LOGGERDLL_EXPORT __attribute__((visibility("default")))
#  endif
#else
#  if defined(_WIN32) || defined(_WIN64)
#    define LOGGERDLL_EXPORT __declspec(dllimport)
#  else
#    define LOGGERDLL_EXPORT
#  endif
#endif

/* ========== 错误码枚举 ========== */
#define LOGGER_OK                0   /**< 成功 */
#define LOGGER_ERR_INIT          1   /**< 初始化失败 */
#define LOGGER_ERR_ALREADY_INIT  2   /**< 重复初始化 */
#define LOGGER_ERR_NOT_INIT      3   /**< 未初始化 */
#define LOGGER_ERR_PARAM         4   /**< 参数错误 */
#define LOGGER_ERR_QUEUE_FULL    5   /**< 队列已满（最大10000条） */
#define LOGGER_ERR_WRITE         6   /**< 写入失败 */
#define LOGGER_ERR_CONFIG        7   /**< 配置解析失败 */
#define LOGGER_ERR_INTERNAL      8   /**< 内部错误 */

/* ========== 日志级别 ========== */
#define LOGGER_LEVEL_FATAL  0
#define LOGGER_LEVEL_ERROR  1
#define LOGGER_LEVEL_WARN   2
#define LOGGER_LEVEL_INFO   3
#define LOGGER_LEVEL_DEBUG  4
#define LOGGER_LEVEL_TRACE  5

/* ========== 核心接口 ========== */

/**
 * @brief 初始化日志系统
 * @param configPath 配置文件路径，可为 NULL 使用默认配置
 * @return LOGGER_OK 成功，其他为错误码
 */
LOGGERDLL_EXPORT int Logger_Init(const char* configPath);

/**
 * @brief 释放日志系统，刷盘并销毁单例
 * @return LOGGER_OK 成功
 */
LOGGERDLL_EXPORT int Logger_Release(void);

/**
 * @brief 立即刷盘，将队列中所有日志写入文件
 * @return LOGGER_OK 成功
 */
LOGGERDLL_EXPORT int Logger_Flush(void);

/**
 * @brief 运行时切换日志目录（线程安全；刷盘后关闭当前文件，后续写入新路径）
 * @param utf8Path 目录绝对路径（UTF-8）
 */
LOGGERDLL_EXPORT int Logger_SetLogDirectory(const char* utf8Path);

/**
 * @brief 查询当前日志目录（UTF-8），写入 outBuf（含终止符）
 * @return LOGGER_OK 成功；LOGGER_ERR_PARAM 缓冲区过小
 */
LOGGERDLL_EXPORT int Logger_GetLogDirectory(char* outBuf, size_t outBufSize);

/**
 * @brief 运行时切换日志文件基础名（线程安全；刷盘后关闭当前文件，后续写入新文件）
 * @param utf8BaseName 文件基础名（UTF-8），非法文件名字符会被替换为下划线
 */
LOGGERDLL_EXPORT int Logger_SetLogBaseName(const char* utf8BaseName);

/**
 * @brief 将当前 logDir 写回 \<applicationDir\>/config/logger.conf（仅覆盖 [Logger] logDir）
 */
LOGGERDLL_EXPORT int Logger_PersistLogDirectoryToConfigFile(void);

/**
 * @brief 通用日志接口（支持可变参数）
 * @param level 日志级别 (LOGGER_LEVEL_FATAL ~ LOGGER_LEVEL_TRACE)
 * @param userId 用户ID，可为 NULL 表示 "system"
 * @param fmt 格式化字符串（同 printf）
 * @param ... 可变参数
 * @note 无模块参数时，落盘模块字段为 "-"
 * @return LOGGER_OK 成功，LOGGER_ERR_QUEUE_FULL 队列已满
 */
LOGGERDLL_EXPORT int Logger_Log(int level, const char* userId, const char* fmt, ...);

/**
 * @brief 通用日志接口（带模块）
 * @param module 模块名，可为 NULL 或空，落盘为 "-"
 */
LOGGERDLL_EXPORT int Logger_LogM(int level, const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Fatal 级别日志
 */
LOGGERDLL_EXPORT int Logger_Fatal(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_FatalM(const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Error 级别日志
 */
LOGGERDLL_EXPORT int Logger_Error(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_ErrorM(const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Warn 级别日志
 */
LOGGERDLL_EXPORT int Logger_Warn(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_WarnM(const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Info 级别日志
 */
LOGGERDLL_EXPORT int Logger_Info(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_InfoM(const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Debug 级别日志
 */
LOGGERDLL_EXPORT int Logger_Debug(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_DebugM(const char* userId, const char* module, const char* fmt, ...);

/**
 * @brief Trace 级别日志
 */
LOGGERDLL_EXPORT int Logger_Trace(const char* userId, const char* fmt, ...);
LOGGERDLL_EXPORT int Logger_TraceM(const char* userId, const char* module, const char* fmt, ...);

#ifdef __cplusplus
}

/**
 * @brief 在 QCoreApplication 创建后调用：依次尝试 \<appDir\>/config/logger.conf、\<appDir\>/logger.conf，否则使用内置默认
 * @note 可多次调用；已初始化时返回 LOGGER_OK
 */
LOGGERDLL_EXPORT int Logger_BootstrapFromAppDir(void);

/**
 * @brief 安装 Qt 消息处理器，将 qDebug/qInfo/qWarning/qCritical 及 QML 日志写入 LoggerDll
 */
LOGGERDLL_EXPORT void Logger_InstallQtMessageHandler(void);

#endif

#endif /* LOGGERDLL_H */
