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

        [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IPropertyStore
        {
            [PreserveSig] int GetCount(out uint count);
            [PreserveSig] int GetAt(uint index, out PropertyKey key);
            [PreserveSig] int GetValue(ref PropertyKey key, out PropVariant value);
            [PreserveSig] int SetValue(ref PropertyKey key, ref PropVariant value);
            [PreserveSig] int Commit();
        }

        [StructLayout(LayoutKind.Sequential)]
        struct PropertyKey
        {
            public Guid FormatId;
            public int PropertyId;
        }

        // Only vt and the string pointer are used; the second pointer pads it to the real PROPVARIANT size.
        [StructLayout(LayoutKind.Sequential)]
        struct PropVariant
        {
            public ushort VarType;
            ushort r1, r2, r3;
            public IntPtr Pointer;
            IntPtr pad;
        }

        const ushort VT_EMPTY = 0;
        const ushort VT_LPWSTR = 31;
        static readonly Guid AppUserModelKeys = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
        const int PID_RelaunchCommand = 2, PID_RelaunchIconResource = 3, PID_RelaunchDisplayNameResource = 4, PID_ID = 5;

        [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        [DllImport("shell32.dll")]
        static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid riid, out IPropertyStore store);

        static void SetValues(IntPtr hwnd, int[] ids, string[] values)
        {
            if (hwnd == IntPtr.Zero) { return; }
            try
            {
                Guid iid = typeof(IPropertyStore).GUID;
                IPropertyStore store;
                if (SHGetPropertyStoreForWindow(hwnd, ref iid, out store) != 0 || store == null) { return; }
                try
                {
                    for (int i = 0; i < ids.Length; i++)
                    {
                        PropertyKey key = new PropertyKey { FormatId = AppUserModelKeys, PropertyId = ids[i] };
                        PropVariant v = new PropVariant();
                        if (values != null)
                        {
                            v.VarType = VT_LPWSTR;
                            v.Pointer = Marshal.StringToCoTaskMemUni(values[i]);
                        }
                        try { store.SetValue(ref key, ref v); }
                        finally { if (v.Pointer != IntPtr.Zero) { Marshal.FreeCoTaskMem(v.Pointer); } }
                    }
                    store.Commit();
                }
                finally { Marshal.ReleaseComObject(store); }
            }
            catch
            {
            }
        }

        // The window belongs to powershell.exe, so without its own app ID the taskbar shows it as PowerShell.
        // The relaunch values are set before the ID: a pinned button reads them when the ID appears.
        public static void SetAppId(IntPtr hwnd, string appId, string relaunchCommand, string displayName, string iconResource)
        {
            SetValues(hwnd,
                new[] { PID_RelaunchCommand, PID_RelaunchDisplayNameResource, PID_RelaunchIconResource, PID_ID },
                new[] { relaunchCommand, displayName, iconResource, appId });
        }

        // Windows requires these to be cleared before the window is destroyed.
        public static void ClearAppId(IntPtr hwnd)
        {
            SetValues(hwnd, new[] { PID_ID, PID_RelaunchCommand, PID_RelaunchDisplayNameResource, PID_RelaunchIconResource }, null);
        }
    }
}