// The package's entry point (WindowSeat.exe). Compiled in CI by the csc.exe that ships with .NET Framework 4.x; never on the
// user's machine. A WinExe has no console, and conhost --headless gives PowerShell none either.
// conhost must stay: the PowerShell it starts runs outside the package (no package identity), so the app, the scheduled
// task it registers and any Lively it starts are never tied to the package. PowerShell started directly would run inside it.
using System;
using System.Diagnostics;
using System.IO;

static class Launcher
{
    static void Main()
    {
        string root = Path.GetDirectoryName(typeof(Launcher).Assembly.Location);
        string system = Environment.GetFolderPath(Environment.SpecialFolder.System);
        string script = Path.Combine(root, @"src\App.ps1");
        string powershell = Path.Combine(system, @"WindowsPowerShell\v1.0\powershell.exe");
        ProcessStartInfo psi = new ProcessStartInfo(Path.Combine(system, "conhost.exe"),
            "--headless \"" + powershell + "\" -NoProfile -ExecutionPolicy Bypass -File \"" + script + "\"");
        psi.UseShellExecute = false;
        // Every program the app starts inherits this; the package folder would be the worst choice (it changes per version).
        psi.WorkingDirectory = system;
        Process.Start(psi);
    }
}
