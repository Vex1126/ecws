function Component()
{
}

Component.prototype.createOperations = function()
{
    component.createOperations();
    if (system.value("os.kernelType") !== "winnt")
        return;

    var targetDir = installer.value("TargetDir");
    var startMenuDir = installer.value("StartMenuDir");
    var appName = "电化学工作站";
    var exePath = targetDir + "/ecws-daemon.exe";

    component.addOperation("CreateShortcut", exePath,
        startMenuDir + "/" + appName + ".lnk",
        "workingDirectory=" + targetDir,
        "iconPath=" + targetDir + "/app.ico",
        "iconId=0",
        "description=" + appName);

    component.addOperation("CreateShortcut", exePath,
        "@DesktopDir@/" + appName + ".lnk",
        "workingDirectory=" + targetDir,
        "iconPath=" + targetDir + "/app.ico",
        "iconId=0",
        "description=" + appName);
}
