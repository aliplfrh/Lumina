param([Parameter(Mandatory = $true)][string]$Ext)

# Creates a throwaway file with $Ext inside a temp folder, opens it through the
# same shell code path Explorer's double-click uses, and reports which process
# actually started. Used to prove the file association is live.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class ShellOpen3
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct SHELLEXECUTEINFO
    {
        public int cbSize;
        public uint fMask;
        public IntPtr hwnd;
        public string lpVerb;
        public string lpFile;
        public string lpParameters;
        public string lpDirectory;
        public int nShow;
        public IntPtr hInstApp;
        public IntPtr lpIDList;
        public string lpClass;
        public IntPtr hkeyClass;
        public uint dwHotKey;
        public IntPtr hIcon;
        public IntPtr hProcess;
    }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool ShellExecuteExW(ref SHELLEXECUTEINFO info);

    public static string Open(string file)
    {
        var info = new SHELLEXECUTEINFO();
        info.cbSize = Marshal.SizeOf(info);
        info.fMask = 0x00000040 | 0x00000400;
        info.lpVerb = "open";
        info.lpFile = file;
        info.nShow = 1;
        if (!ShellExecuteExW(ref info))
            return "FAILED win32=" + Marshal.GetLastWin32Error();
        return "OK";
    }
}
'@

$dir = Join-Path $env:TEMP 'opencode\assoc-verify'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$file = Join-Path $dir ("sample" + $Ext)
Copy-Item (Join-Path $env:TEMP 'opencode\aspect\scope.mp4') $file -Force

$before = @(Get-Process -Name Lumina -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
"open   : " + [ShellOpen3]::Open($file)
Start-Sleep -Seconds 4
$after = @(Get-Process -Name Lumina -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
$new = $after | Where-Object { $before -notcontains $_ }
if ($new) {
    "result : Lumina started (pid " + ($new -join ', ') + ")"
    $new | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
} else {
    "result : no new Lumina process"
}
Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue