// Tiny DWM helper for App.ps1. Compiled on the build machine (tools/Build-WsCaption.ps1 / CI), never on the user's PC.
using System;
using System.Runtime.InteropServices;

namespace Windowseat
{
    public static class WsCaption
    {
        const int DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
        const int DWMWA_USE_IMMERSIVE_DARK_MODE_LEGACY = 19;
        const int DWMWA_BORDER_COLOR = 34;
        const int DWMWA_CAPTION_COLOR = 35;
        const int DWMWA_TEXT_COLOR = 36;
        const int DWMWA_COLOR_DEFAULT = unchecked((int)0xFFFFFFFF);

        [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        [DllImport("dwmapi.dll")]
        static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);

        static int ColorRef(byte r, byte g, byte b)
        {
            return r | (g << 8) | (b << 16);
        }

        static void TrySet(IntPtr hwnd, int attr, int value)
        {
            int v = value;
            DwmSetWindowAttribute(hwnd, attr, ref v, Marshal.SizeOf(typeof(int)));
        }

        // Dark title bar matches nav (#1A1C21); light matches the window (#FFFFFF). Win10 uses immersive dark mode only.
        public static void Apply(IntPtr hwnd, bool dark)
        {
            if (hwnd == IntPtr.Zero) { return; }
            try
            {
                int on = dark ? 1 : 0;
                TrySet(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, on);
                TrySet(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE_LEGACY, on);
                if (dark)
                {
                    TrySet(hwnd, DWMWA_CAPTION_COLOR, ColorRef(0x1A, 0x1C, 0x21));
                    TrySet(hwnd, DWMWA_BORDER_COLOR, ColorRef(0x3A, 0x3E, 0x47));
                    TrySet(hwnd, DWMWA_TEXT_COLOR, ColorRef(0xF0, 0xF0, 0xF0));
                }
                else
                {
                    TrySet(hwnd, DWMWA_CAPTION_COLOR, ColorRef(0xFF, 0xFF, 0xFF));
                    TrySet(hwnd, DWMWA_BORDER_COLOR, ColorRef(0xE3, 0xE6, 0xEB));
                    TrySet(hwnd, DWMWA_TEXT_COLOR, ColorRef(0x1A, 0x1A, 0x1A));
                }
            }
            catch
            {
            }
        }
    }
}