#include "hardwareutils.h"
#include <QCryptographicHash>
#include <QProcess>
#include <QNetworkInterface>
#include <QList>
#include <QStringList>
#include <QDebug>
#include <QFile>
#include <QTextStream>
#include <QThread>
#include <QDateTime>
#include <QSysInfo>

#ifdef Q_OS_WIN
#include <windows.h>
#include <iphlpapi.h>
#include <comdef.h>
#pragma comment(lib, "iphlpapi.lib")
#elif defined(Q_OS_LINUX)
#include <sys/utsname.h>
#include <fstream>
#include <sstream>
#endif

QString HardwareUtils::generateHardwareHash()
{
    try {
        QString rawString;
        
        // 获取MAC地址
        QString macAddress = getMacAddress();
        qDebug() << "[HardwareUtils] MAC地址:" << macAddress;
        rawString += macAddress;
        
        // 获取CPU信息
        QString cpuInfo = getCpuInfo();
        qDebug() << "[HardwareUtils] CPU信息:" << cpuInfo;
        rawString += cpuInfo;
        
        // 获取系统UUID
        QString systemUuid = getSystemUuid();
        qDebug() << "[HardwareUtils] 系统UUID:" << systemUuid;
        rawString += systemUuid;
        
        qDebug() << "[HardwareUtils] 原始拼接字符串:" << rawString;
        
        // 生成SHA-256哈希
        QString finalHash = sha256Hash(rawString);
        qDebug() << "[HardwareUtils] 最终哈希值:" << finalHash;
        
        return finalHash;
    } catch (...) {
        qWarning() << "[HardwareUtils] 生成硬件指纹失败";
        return QString("default-hash-%1").arg(QDateTime::currentMSecsSinceEpoch());
    }
}

QString HardwareUtils::getMacAddress()
{
    QStringList macAddresses;
    
    // 获取所有网络接口
    QList<QNetworkInterface> interfaces = QNetworkInterface::allInterfaces();
    
    for (const QNetworkInterface &iface : interfaces) {
        // 跳过回环接口和未激活的接口
        // 注意：Qt 6中移除了IsVirtual标志，我们通过接口名称来过滤虚拟接口
        if (iface.flags().testFlag(QNetworkInterface::IsLoopBack) ||
            !iface.flags().testFlag(QNetworkInterface::IsUp)) {
            continue;
        }
        
        QString name = iface.name().toLower();
        // 跳过Docker、VMware等虚拟网络接口
        if (name.contains("docker") ||
            name.contains("vmware") ||
            name.contains("veth") ||
            name.startsWith("br-") ||
            name.contains("virbr") ||
            name.contains("wsl")) {
            continue;
        }
        
        QString mac = iface.hardwareAddress();
        if (!mac.isEmpty() &&
            mac != "00:00:00:00:00:00" &&
            mac != "ff:ff:ff:ff:ff:ff") {
            macAddresses.append(mac);
            qDebug() << "[HardwareUtils] 找到有效MAC地址:" << mac << "(接口:" << iface.name() << ")";
        }
    }
    
    if (!macAddresses.isEmpty()) {
        macAddresses.sort();
        QString selectedMac = macAddresses.first();
        qDebug() << "[HardwareUtils] 选择MAC地址:" << selectedMac;
        return selectedMac;
    }
    
    qWarning() << "[HardwareUtils] 未找到有效MAC地址";
    return "unknown-mac";
}

QString HardwareUtils::getCpuInfo()
{
    QString osArch = QSysInfo::currentCpuArchitecture();
    int processors = QThread::idealThreadCount();
    QString cpuModel = getCpuModel();
    
    QString cpuInfo = QString("%1-%2-%3-%4")
                      .arg(osArch)
                      .arg(QSysInfo::kernelType())
                      .arg(processors)
                      .arg(cpuModel);
    
    qDebug() << "[HardwareUtils] CPU信息详情 - os.arch:" << osArch
             << ", processors:" << processors
             << ", cpuModel:" << cpuModel;
    
    return cpuInfo;
}

QString HardwareUtils::getCpuModel()
{
#ifdef Q_OS_WIN
    // Windows: 使用wmic命令获取CPU名称
    QString result = executeCommand("wmic cpu get name /value | findstr Name");
    if (!result.isEmpty()) {
        QString cpuModel = result.trimmed();
        if (cpuModel.startsWith("Name=")) {
            cpuModel = cpuModel.mid(5).trimmed();
        }
        qDebug() << "[HardwareUtils] Windows CPU型号:" << cpuModel;
        return cpuModel;
    }
#elif defined(Q_OS_LINUX)
    // Linux: 从/proc/cpuinfo读取
    QFile cpuInfoFile("/proc/cpuinfo");
    if (cpuInfoFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&cpuInfoFile);
        QString line;
        while (in.readLineInto(&line)) {
            if (line.startsWith("model name")) {
                int colonIndex = line.indexOf(':');
                if (colonIndex >= 0) {
                    QString cpuModel = line.mid(colonIndex + 1).trimmed();
                    qDebug() << "[HardwareUtils] Linux CPU型号:" << cpuModel;
                    return cpuModel;
                }
            }
        }
    }
#elif defined(Q_OS_MACOS)
    // macOS: 使用sysctl命令
    QString result = executeCommand("sysctl -n machdep.cpu.brand_string");
    if (!result.isEmpty()) {
        QString cpuModel = result.trimmed();
        qDebug() << "[HardwareUtils] macOS CPU型号:" << cpuModel;
        return cpuModel;
    }
#endif
    
    qWarning() << "[HardwareUtils] 未能获取CPU型号";
    return "unknown-model";
}

QString HardwareUtils::getSystemUuid()
{
    bool isVM = isVirtualMachine();
    qDebug() << "[HardwareUtils] 是否为虚拟机:" << isVM;
    
    if (isVM) {
        QString vmUuid = getVirtualMachineUuid();
        qDebug() << "[HardwareUtils] 虚拟机UUID:" << vmUuid;
        return vmUuid;
    } else {
        QString mbUuid = getMotherboardUuid();
        qDebug() << "[HardwareUtils] 主板UUID:" << mbUuid;
        return mbUuid;
    }
}

bool HardwareUtils::isVirtualMachine()
{
    QString osName = QSysInfo::kernelType().toLower();
    QString productType = QSysInfo::productType().toLower();
    
    // 检测常见的虚拟机标识
    if (productType.contains("vmware") ||
        productType.contains("virtualbox") ||
        productType.contains("qemu") ||
        productType.contains("xen") ||
        productType.contains("hyper-v") ||
        productType.contains("parallels")) {
        return true;
    }
    
#ifdef Q_OS_LINUX
    // Linux: 检查/sys/class/dmi/id/sys_vendor
    QFile vendorFile("/sys/class/dmi/id/sys_vendor");
    if (vendorFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&vendorFile);
        QString vendor = in.readAll().trimmed().toLower();
        if (vendor.contains("vmware") ||
            vendor.contains("virtualbox") ||
            vendor.contains("qemu") ||
            vendor.contains("xen") ||
            vendor.contains("microsoft corporation")) {
            return true;
        }
    }
#endif
    
    return false;
}

QString HardwareUtils::getVirtualMachineUuid()
{
#ifdef Q_OS_WIN
    return getWindowsMotherboardUuid();
#elif defined(Q_OS_LINUX)
    QFile uuidFile("/sys/class/dmi/id/product_uuid");
    if (uuidFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&uuidFile);
        QString uuid = in.readAll().trimmed();
        if (!uuid.isEmpty()) {
            return QString("vm-%1").arg(uuid);
        }
    }
#elif defined(Q_OS_MACOS)
    QString result = executeCommand("system_profiler SPHardwareDataType | grep \"Hardware UUID\"");
    if (!result.isEmpty()) {
        return QString("vm-mac-%1").arg(result.trimmed());
    }
#endif
    
    return "vm-uuid-unknown";
}

QString HardwareUtils::getMotherboardUuid()
{
#ifdef Q_OS_WIN
    return getWindowsMotherboardUuid();
#elif defined(Q_OS_LINUX)
    return getLinuxMotherboardUuid();
#elif defined(Q_OS_MACOS)
    QString result = executeCommand("system_profiler SPHardwareDataType | grep \"Hardware UUID\"");
    if (!result.isEmpty()) {
        return result.trimmed();
    }
#endif
    
    return "mb-uuid-unknown";
}

QString HardwareUtils::getWindowsMotherboardUuid()
{
    QString uuid = executeCommand("wmic csproduct get UUID /value | findstr UUID");
    if (!uuid.isEmpty()) {
        QString result = uuid.trimmed();
        if (result.startsWith("UUID=")) {
            result = result.mid(5).trimmed();
        }
        qDebug() << "[HardwareUtils] Windows主板UUID:" << result;
        return result;
    }
    return "mb-windows-unknown";
}

QString HardwareUtils::getLinuxMotherboardUuid()
{
    QFile uuidFile("/sys/class/dmi/id/product_uuid");
    if (uuidFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&uuidFile);
        QString uuid = in.readAll().trimmed();
        if (!uuid.isEmpty()) {
            qDebug() << "[HardwareUtils] Linux主板UUID:" << uuid;
            return uuid;
        }
    }
    return "mb-linux-unknown";
}

QString HardwareUtils::executeCommand(const QString &command)
{
    QProcess process;
    
#ifdef Q_OS_WIN
    process.start("cmd", QStringList() << "/c" << command);
#else
    process.start("/bin/sh", QStringList() << "-c" << command);
#endif
    
    if (!process.waitForFinished(5000)) {
        qWarning() << "[HardwareUtils] 命令执行超时:" << command;
        return QString();
    }
    
    QByteArray output = process.readAllStandardOutput();
    return QString::fromLocal8Bit(output).trimmed();
}

QString HardwareUtils::sha256Hash(const QString &input)
{
    QCryptographicHash hash(QCryptographicHash::Sha256);
    hash.addData(input.toUtf8());
    return hash.result().toHex();
}
