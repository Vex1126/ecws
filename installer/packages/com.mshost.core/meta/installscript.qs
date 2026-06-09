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
    var exePath = targetDir + "/host-daemon.exe";

    component.addOperation("CreateShortcut", exePath,
        startMenuDir + "/" + appName + ".lnk",
        "workingDirectory=" + targetDir,
        "description=" + appName);

    component.addOperation("CreateShortcut", exePath,
        "@DesktopDir@/" + appName + ".lnk",
        "workingDirectory=" + targetDir,
        "description=" + appName);
}
