param(
    [Parameter(Mandatory = $true)][string]$OutFile,
    [string]$ProcessName = 'Lumina'
)
$ErrorActionPreference = 'Stop'

# Captures the visible Lumina window (client area) to a PNG, for visual QA
# evidence: proves the window really is sized to the video's aspect.
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies 'System.Drawing' -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class WinCap
{
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }

    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();

    public static string Capture(IntPtr hwnd, string path)
    {
        SetProcessDPIAware();
        SetForegroundWindow(hwnd);
        System.Threading.Thread.Sleep(400);

        RECT client;
        if (!GetClientRect(hwnd, out client)) return "no client rect";
        POINT origin = new POINT { X = 0, Y = 0 };
        ClientToScreen(hwnd, ref origin);
        int w = client.Right - client.Left;
        int h = client.Bottom - client.Top;
        if (w <= 0 || h <= 0) return "empty client rect";

        using (var bmp = new System.Drawing.Bitmap(w, h))
        using (var g = System.Drawing.Graphics.FromImage(bmp))
        {
            IntPtr dc = g.GetHdc();
            bool ok = PrintWindow(hwnd, dc, 3); // PW_CLIENTONLY | PW_RENDERFULLCONTENT
            g.ReleaseHdc(dc);
            if (!ok) return "PrintWindow failed";
            bmp.Save(path, System.Drawing.Imaging.ImageFormat.Png);
        }
        return w + "x" + h;
    }
}
'@

$proc = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $proc) { throw "No $ProcessName window found." }
$size = [WinCap]::Capture($proc.MainWindowHandle, (Resolve-Path -LiteralPath (Split-Path $OutFile -Parent)).Path + '\' + (Split-Path $OutFile -Leaf))
Write-Host "captured $size -> $OutFile"