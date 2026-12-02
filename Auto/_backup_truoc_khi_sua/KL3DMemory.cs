using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

namespace KL3DAuto.Bridge
{
    /// <summary>
    /// Cấu trúc lưu thông tin nhân vật đọc trực tiếp từ bộ nhớ KL3DClient.exe.
    /// </summary>
    public struct KL3DPlayerSnapshot
    {
        public int ProcessId;
        public IntPtr MainWindowHandle;
        public IntPtr BaseAddress;
        public IntPtr ObjectManagerPtr;
        public IntPtr PlayerMySelfPtr;
        public string Name;
        public float TargetHPPercent;
    }

    /// <summary>
    /// Lớp Auto-Attach và đọc con trỏ bộ nhớ của Kiếm Long (KL3DClient.exe).
    /// Toàn bộ RVA đều được trích xuất từ KL3DClient.exe (v100059) qua REA Ghidra.
    /// </summary>
    public sealed class KL3DMemory : IDisposable
    {
        // Window Class thực tế của KL3DClient.exe (thay cho "TianLongBaBu WndClass")
        public const string KL3D_WINDOW_CLASS = "WuXiaShiJie WndClass";

        // Các RVA tĩnh (ImageBase mặc định 0x400000) đã xác minh bằng Ghidra:
        public const int RVA_OBJECT_MANAGER = 0x0026F7C0; // DAT_0066f7c0 (CObjectManager*)
        public const int RVA_SCENE_MANAGER  = 0x0026F698; // DAT_0066f698 (GetSceneID)
        public const int RVA_SCRIPT_SYSTEM  = 0x002820E0; // DAT_006820e0 (CScriptSystem*)
        public const int RVA_WORLD_MANAGER  = 0x00282108; // DAT_00682108 (CWorldManager*)
        public const int RVA_MAIN_HWND      = 0x0026F620; // DAT_0066f620 (HWND)

        // Các Offset bên trong đối tượng CObjectManager / CObject_Character:
        public const int OFF_PLAYER_MYSELF  = 0x3C;       // *(CObjectManager + 0x3C)
        public const int OFF_CHAR_DATA_WRAP = 0x11C;      // obj[0x47]
        public const int OFF_DATA_INNER     = 0x08;       // *(obj[0x47] + 0x08)
        public const int OFF_HP_PERCENT     = 0x3C;       // float HPPercent
        public const int OFF_SSO_NAME       = 0x08;       // std::string Name trong DataInner

        private IntPtr _processHandle = IntPtr.Zero;
        public int ProcessId { get; private set; }
        public IntPtr WindowHandle { get; private set; }
        public IntPtr BaseAddress { get; private set; }
        public string LastErrorMessage { get; private set; }

        [DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
        private static extern IntPtr FindWindow(string lpClassName, string lpWindowName);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr OpenProcess(uint dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool ReadProcessMemory(IntPtr hProcess, IntPtr lpBaseAddress, byte[] lpBuffer, int dwSize, out int lpNumberOfBytesRead);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool CloseHandle(IntPtr hObject);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern uint MapVirtualKey(uint uCode, uint uMapType);

        private const uint WM_KEYDOWN = 0x0100;
        private const uint WM_KEYUP   = 0x0101;
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr VirtualAllocEx(IntPtr hProcess, IntPtr lpAddress, uint dwSize, uint flAllocationType, uint flProtect);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool WriteProcessMemory(IntPtr hProcess, IntPtr lpBaseAddress, byte[] lpBuffer, uint nSize, out int lpNumberOfBytesWritten);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr CreateRemoteThread(IntPtr hProcess, IntPtr lpThreadAttributes, uint dwStackSize, IntPtr lpStartAddress, IntPtr lpParameter, uint dwCreationFlags, IntPtr lpThreadId);

        [DllImport("kernel32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern IntPtr GetModuleHandle(string lpModuleName);

        [DllImport("kernel32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern IntPtr GetProcAddress(IntPtr hModule, string lpProcName);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern uint WaitForSingleObject(IntPtr hHandle, uint dwMilliseconds);

        [DllImport("kernel32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern IntPtr OpenFileMapping(uint dwDesiredAccess, bool bInheritHandle, string lpName);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr MapViewOfFile(IntPtr hFileMappingObject, uint dwDesiredAccess, uint dwFileOffsetHigh, uint dwFileOffsetLow, uint dwNumberOfBytesToMap);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool UnmapViewOfFile(IntPtr lpBaseAddress);

        [DllImport("user32.dll", CharSet = CharSet.Ansi, SetLastError = true)]
        private static extern uint RegisterWindowMessage(string lpString);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

        private const uint PROCESS_VM_READ = 0x0010;
        private const uint PROCESS_VM_WRITE = 0x0020;
        private const uint PROCESS_VM_OPERATION = 0x0008;
        private const uint PROCESS_CREATE_THREAD = 0x0002;
        private const uint PROCESS_QUERY_INFORMATION = 0x0400;
        private const uint PROCESS_INJECT_ACCESS = PROCESS_CREATE_THREAD | PROCESS_QUERY_INFORMATION | PROCESS_VM_OPERATION | PROCESS_VM_WRITE | PROCESS_VM_READ;
        private const uint FILE_MAP_ALL_ACCESS = 0xF001F;

        private uint _wmDoString = 0;

        /// <summary>
        /// Kiểm tra xem KL3DAuto.Core.dll đã được tiêm vào tiến trình game chưa.
        /// </summary>
        public bool IsCoreInjected()
        {
            if (ProcessId == 0) return false;
            IntPtr hMap = OpenFileMapping(FILE_MAP_ALL_ACCESS, false, "KL3DAuto_Lua_" + ProcessId);
            if (hMap != IntPtr.Zero)
            {
                CloseHandle(hMap);
                return true;
            }
            return false;
        }

        /// <summary>
        /// Tiêm KL3DAuto.Core.dll vào KL3DClient.exe (tương tự cơ chế tinydll.dll của GAuto).
        /// </summary>
        public bool EnsureCoreInjected(string dllPath)
        {
            if (_processHandle == IntPtr.Zero || ProcessId == 0) return false;
            if (IsCoreInjected()) return true;
            if (!File.Exists(dllPath)) return false;

            byte[] pathBytes = Encoding.Default.GetBytes(dllPath + "\0");
            IntPtr remoteMem = VirtualAllocEx(_processHandle, IntPtr.Zero, (uint)pathBytes.Length, 0x3000, 0x04);
            if (remoteMem == IntPtr.Zero) return false;

            int written;
            if (!WriteProcessMemory(_processHandle, remoteMem, pathBytes, (uint)pathBytes.Length, out written))
                return false;

            IntPtr loadLib = GetProcAddress(GetModuleHandle("kernel32.dll"), "LoadLibraryA");
            if (loadLib == IntPtr.Zero) return false;

            IntPtr hThread = CreateRemoteThread(_processHandle, IntPtr.Zero, 0, loadLib, remoteMem, 0, IntPtr.Zero);
            if (hThread == IntPtr.Zero) return false;

            WaitForSingleObject(hThread, 3000);
            CloseHandle(hThread);
            return IsCoreInjected();
        }

        /// <summary>
        /// Thực thi chuỗi Lua trực tiếp trên Main Thread của KL3DClient.exe.
        /// </summary>
        public bool ExecuteLua(string luaCode)
        {
            return SendLuaInternal(luaCode, false) != null;
        }

        /// <summary>
        /// Thực thi chuỗi Lua và đọc lại giá trị biến toàn cục __KL3D_OUT trả về từ game.
        /// </summary>
        public string QueryLua(string luaCode)
        {
            return SendLuaInternal(luaCode, true) ?? string.Empty;
        }

        private string SendLuaInternal(string luaCode, bool readResult)
        {
            if (ProcessId == 0 || string.IsNullOrEmpty(luaCode)) return null;
            if (WindowHandle == IntPtr.Zero)
                WindowHandle = FindWindow(KL3D_WINDOW_CLASS, null);
            if (WindowHandle == IntPtr.Zero) return null;

            if (_wmDoString == 0)
                _wmDoString = RegisterWindowMessage("WM_KL3D_DOSTRING");

            IntPtr hMap = OpenFileMapping(FILE_MAP_ALL_ACCESS, false, "KL3DAuto_Lua_" + ProcessId);
            if (hMap == IntPtr.Zero) return null;

            IntPtr pBuf = MapViewOfFile(hMap, FILE_MAP_ALL_ACCESS, 0, 0, 65536);
            if (pBuf == IntPtr.Zero)
            {
                CloseHandle(hMap);
                return null;
            }

            byte[] bytes = Encoding.Default.GetBytes(luaCode);
            int len = Math.Min(bytes.Length, 32760);
            Marshal.Copy(bytes, 0, pBuf, len);
            Marshal.WriteByte(pBuf, len, 0);
            if (readResult)
                Marshal.WriteByte(pBuf, 32768, 0);

            SendMessage(WindowHandle, _wmDoString, new IntPtr(readResult ? 1 : 0), IntPtr.Zero);

            string result = string.Empty;
            if (readResult)
            {
                IntPtr pOut = IntPtr.Add(pBuf, 32768);
                int outLen = 0;
                while (outLen < 32760 && Marshal.ReadByte(pOut, outLen) != 0)
                    outLen++;
                if (outLen > 0)
                {
                    byte[] outBytes = new byte[outLen];
                    Marshal.Copy(pOut, outBytes, 0, outLen);
                    result = Encoding.Default.GetString(outBytes);
                }
            }

            UnmapViewOfFile(pBuf);
            CloseHandle(hMap);
            return result;
        }

        /// <summary>
        /// Gửi phím trực tiếp vào cửa sổ Kiếm Long qua PostMessage (hoạt động cả khi chạy nền).
        /// </summary>
        public void SendKey(int virtualKey)
        {
            if (WindowHandle == IntPtr.Zero) return;
            uint scan = MapVirtualKey((uint)virtualKey, 0);
            uint lParamDown = 1 | (scan << 16);
            uint lParamUp = 1 | (scan << 16) | (1u << 30) | (1u << 31);
            PostMessage(WindowHandle, WM_KEYDOWN, new IntPtr(virtualKey), new IntPtr(unchecked((int)lParamDown)));
            PostMessage(WindowHandle, WM_KEYUP, new IntPtr(virtualKey), new IntPtr(unchecked((int)lParamUp)));
        }

        /// <summary>
        /// Tự động tìm cửa sổ game Kiếm Long (WuXiaShiJie WndClass) và gắn kết (Auto-Attach).
        /// </summary>
        public bool TryAutoAttach()
        {
            LastErrorMessage = string.Empty;
            IntPtr hwnd = FindWindow(KL3D_WINDOW_CLASS, null);
            uint pid = 0;

            if (hwnd != IntPtr.Zero)
            {
                GetWindowThreadProcessId(hwnd, out pid);
            }
            else
            {
                // Dự phòng: tìm trực tiếp theo tên tiến trình KL3DClient
                Process[] procs = Process.GetProcessesByName("KL3DClient");
                if (procs.Length > 0)
                {
                    pid = (uint)procs[0].Id;
                    hwnd = procs[0].MainWindowHandle;
                }
            }

            if (pid == 0)
            {
                LastErrorMessage = "Chưa tìm thấy cửa sổ KL3DClient.exe (WuXiaShiJie WndClass)";
                return false;
            }

            if (ProcessId == (int)pid && _processHandle != IntPtr.Zero)
                return true;

            Dispose();

            Process proc = Process.GetProcessById((int)pid);
            IntPtr handle = OpenProcess(PROCESS_INJECT_ACCESS, false, (int)pid);
            if (handle == IntPtr.Zero)
            {
                int err = Marshal.GetLastWin32Error();
                if (err == 5)
                    LastErrorMessage = string.Format("Tìm thấy KL3DClient.exe (PID={0}) nhưng thiếu quyền Admin (Error 5). Hãy chạy Auto bằng Run as Administrator!", pid);
                else
                    LastErrorMessage = string.Format("Không thể mở KL3DClient.exe (PID={0}, Win32 Error={1})", pid, err);
                return false;
            }

            _processHandle = handle;
            ProcessId = (int)pid;
            WindowHandle = hwnd;
            BaseAddress = proc.MainModule.BaseAddress;
            return true;
        }

        public int ReadInt32(IntPtr address)
        {
            if (_processHandle == IntPtr.Zero || address == IntPtr.Zero) return 0;
            byte[] buf = new byte[4];
            int read;
            if (ReadProcessMemory(_processHandle, address, buf, 4, out read) && read == 4)
                return BitConverter.ToInt32(buf, 0);
            return 0;
        }

        public float ReadFloat(IntPtr address)
        {
            if (_processHandle == IntPtr.Zero || address == IntPtr.Zero) return 0f;
            byte[] buf = new byte[4];
            int read;
            if (ReadProcessMemory(_processHandle, address, buf, 4, out read) && read == 4)
                return BitConverter.ToSingle(buf, 0);
            return 0f;
        }

        /// <summary>
        /// Đọc chuỗi std::string (MSVC SSO 16-byte buffer, dung lượng tại +0x14).
        /// </summary>
        public string ReadStdString(IntPtr strAddress)
        {
            if (_processHandle == IntPtr.Zero || strAddress == IntPtr.Zero) return string.Empty;
            int capacity = ReadInt32(IntPtr.Add(strAddress, 0x14));
            int length = ReadInt32(IntPtr.Add(strAddress, 0x10));
            if (length <= 0 || length > 256) return string.Empty;

            IntPtr textPtr = capacity >= 16
                ? new IntPtr(ReadInt32(strAddress))
                : strAddress;

            if (textPtr == IntPtr.Zero) return string.Empty;
            byte[] buf = new byte[length];
            int read;
            if (ReadProcessMemory(_processHandle, textPtr, buf, length, out read) && read > 0)
                return Encoding.Default.GetString(buf, 0, read).TrimEnd('\0');
            return string.Empty;
        }

        /// <summary>
        /// Đọc nhanh trạng thái nhân vật từ CObjectManager -> PlayerMySelf.
        /// </summary>
        public KL3DPlayerSnapshot ReadPlayerSnapshot()
        {
            var snap = new KL3DPlayerSnapshot
            {
                ProcessId = ProcessId,
                MainWindowHandle = WindowHandle,
                BaseAddress = BaseAddress,
                Name = string.Empty
            };

            if (_processHandle == IntPtr.Zero || BaseAddress == IntPtr.Zero)
                return snap;

            int objMgr = ReadInt32(IntPtr.Add(BaseAddress, RVA_OBJECT_MANAGER));
            snap.ObjectManagerPtr = new IntPtr(objMgr);
            if (objMgr == 0) return snap;

            int mySelf = ReadInt32(new IntPtr(objMgr + OFF_PLAYER_MYSELF));
            snap.PlayerMySelfPtr = new IntPtr(mySelf);
            if (mySelf == 0) return snap;

            int charWrap = ReadInt32(new IntPtr(mySelf + OFF_CHAR_DATA_WRAP));
            if (charWrap != 0)
            {
                int dataInner = ReadInt32(new IntPtr(charWrap + OFF_DATA_INNER));
                if (dataInner != 0)
                {
                    snap.TargetHPPercent = ReadFloat(new IntPtr(dataInner + OFF_HP_PERCENT));
                    snap.Name = ReadStdString(new IntPtr(dataInner + OFF_SSO_NAME));
                }
            }

            return snap;
        }

        public void Dispose()
        {
            if (_processHandle != IntPtr.Zero)
            {
                CloseHandle(_processHandle);
                _processHandle = IntPtr.Zero;
            }
            ProcessId = 0;
            WindowHandle = IntPtr.Zero;
            BaseAddress = IntPtr.Zero;
        }
    }
}
