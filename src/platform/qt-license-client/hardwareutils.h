#ifndef HARDWAREUTILS_H
#define HARDWAREUTILS_H

#include "license-client_global.h"
#include <QString>

class LICENSE_CLIENT_EXPORT HardwareUtils
{
public:
    /**
     * 生成硬件指纹
     * @return 硬件指纹字符串（SHA-256哈希值）
     */
    static QString generateHardwareHash();

private:
    /**
     * 获取MAC地址
     */
    static QString getMacAddress();
    
    /**
     * 获取CPU信息
     */
    static QString getCpuInfo();
    
    /**
     * 获取系统UUID（虚拟机UUID或主板UUID）
     */
    static QString getSystemUuid();
    
    /**
     * 获取CPU型号
     */
    static QString getCpuModel();
    
    /**
     * 检测是否为虚拟机
     */
    static bool isVirtualMachine();
    
    /**
     * 获取虚拟机UUID
     */
    static QString getVirtualMachineUuid();
    
    /**
     * 获取主板UUID
     */
    static QString getMotherboardUuid();
    
    /**
     * Windows系统获取主板UUID
     */
    static QString getWindowsMotherboardUuid();
    
    /**
     * Linux系统获取主板UUID
     */
    static QString getLinuxMotherboardUuid();
    
    /**
     * 执行系统命令
     */
    static QString executeCommand(const QString &command);
    
    /**
     * 计算SHA-256哈希值
     */
    static QString sha256Hash(const QString &input);
};

#endif // HARDWAREUTILS_H
