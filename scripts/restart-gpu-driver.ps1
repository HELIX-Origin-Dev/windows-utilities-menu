<#
.SYNOPSIS
    Triggers the native Windows graphics driver reset shortcut (Win+Ctrl+Shift+B).
.DESCRIPTION
    Uses Win32 SendInput to safely send Win+Ctrl+Shift+B and guarantees all
    modifier keys are released in a finally block. Designed for PowerShell 7.x
    (pwsh.exe), with clean compatibility if invoked from an older host.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class WumGpuReset {
    private const uint INPUT_KEYBOARD = 1;
    private const uint KEYEVENTF_KEYUP = 0x0002;

    private const ushort VK_LWIN     = 0x5B;
    private const ushort VK_LCONTROL = 0xA2;
    private const ushort VK_LSHIFT   = 0xA0;
    private const ushort VK_B        = 0x42;

    [StructLayout(LayoutKind.Sequential)]
    private struct INPUT {
        public uint type;
        public InputUnion U;
    }

    [StructLayout(LayoutKind.Explicit)]
    private struct InputUnion {
        [FieldOffset(0)] public MOUSEINPUT mi;
        [FieldOffset(0)] public KEYBDINPUT ki;
        [FieldOffset(0)] public HARDWAREINPUT hi;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MOUSEINPUT {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct KEYBDINPUT {
        public ushort wVk;
        public ushort wScan;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct HARDWAREINPUT {
        public uint uMsg;
        public ushort wParamL;
        public ushort wParamH;
    }

    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

    private static INPUT MakeKey(ushort vk, bool keyUp) {
        return new INPUT {
            type = INPUT_KEYBOARD,
            U = new InputUnion {
                ki = new KEYBDINPUT {
                    wVk = vk,
                    wScan = 0,
                    dwFlags = keyUp ? KEYEVENTF_KEYUP : 0,
                    time = 0,
                    dwExtraInfo = IntPtr.Zero
                }
            }
        };
    }

    public static uint TriggerReset() {
        INPUT[] down = new INPUT[] {
            MakeKey(VK_LWIN, false),
            MakeKey(VK_LCONTROL, false),
            MakeKey(VK_LSHIFT, false),
            MakeKey(VK_B, false)
        };
        INPUT[] up = new INPUT[] {
            MakeKey(VK_B, true),
            MakeKey(VK_LSHIFT, true),
            MakeKey(VK_LCONTROL, true),
            MakeKey(VK_LWIN, true)
        };

        uint sent = 0;
        try {
            sent = SendInput((uint)down.Length, down, Marshal.SizeOf(typeof(INPUT)));
            System.Threading.Thread.Sleep(60);
        }
        finally {
            SendInput((uint)up.Length, up, Marshal.SizeOf(typeof(INPUT)));
        }
        return sent;
    }
}
"@

$sent = [WumGpuReset]::TriggerReset()
if ($sent -eq 0) {
    Write-Warning 'SendInput returned 0 events. Your screen may not have reset (an elevated window may have focus).'
    Start-Sleep -Seconds 3
    exit 1
}
