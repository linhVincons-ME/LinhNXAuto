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

        // Các RVA tĩnh (ImageBase mặc định 0x400000):
        // Chỉ dùng làm RVA dự phòng khi dò RTTI thất bại. Bản v100077 (15/12/2026) đã dời +0x3000 từ 0x0026F7C0 sang 0x002727C0.
        public const int RVA_OBJECT_MANAGER = 0x002727C0; // DAT_006727c0 (CObjectManager*, v100077)

        // Các Offset bên trong đối tượng CObjectManager / CObject_Character:
        public const int OFF_PLAYER_MYSELF  = 0x3C;       // *(CObjectManager + 0x3C)
        public const int OFF_CHAR_DATA_WRAP = 0x11C;      // obj[0x47]
        public const int OFF_DATA_INNER     = 0x08;       // *(obj[0x47] + 0x08)
        public const int OFF_HP_PERCENT     = 0x3C;       // float HPPercent
        public const int OFF_SSO_NAME       = 0x08;       // std::string Name trong DataInner

        private IntPtr _processHandle = IntPtr.Zero;
        private IntPtr _hMapRead = IntPtr.Zero;
        private readonly object _mapReadLock = new object();
        public int ProcessId { get; private set; }
        public IntPtr WindowHandle { get; private set; }
        public IntPtr BaseAddress { get; private set; }
        public string LastErrorMessage { get; private set; }
        public uint? LastExitCode { get; private set; }
        public string LastPendingCmd { get; private set; }

        [DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
        private static extern IntPtr FindWindowEx(IntPtr hwndParent, IntPtr hwndChildAfter, string lpszClass, string lpszWindow);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr OpenProcess(uint dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool ReadProcessMemory(IntPtr hProcess, IntPtr lpBaseAddress, byte[] lpBuffer, int dwSize, out int lpNumberOfBytesRead);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool CloseHandle(IntPtr hObject);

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
        private static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam, uint fuFlags, uint uTimeout, out IntPtr lpdwResult);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool VirtualFreeEx(IntPtr hProcess, IntPtr lpAddress, uint dwSize, uint dwFreeType);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool GetExitCodeProcess(IntPtr hProcess, out uint lpExitCode);

        [DllImport("user32.dll")]
        private static extern bool IsWindow(IntPtr hWnd);

        private const uint SMTO_ABORTIFHUNG = 0x0002;
        private const uint MEM_RELEASE = 0x8000;
        private const uint STILL_ACTIVE = 259;

        // Bố cục vùng nhớ chia sẻ với KL3DAuto.Core.dll (phải khớp dllmain.cpp)
        public const int SHARED_SIZE   = 65536;
        public const int RESULT_OFFSET = 32768;
        public const int SECRET_OFFSET = 65536 - 256; // 256 byte cuối: mật khẩu G-Login (Core xoá sau khi đọc)
        public const int MAX_CODE_LEN  = 32760;

        /// <summary>Thời gian tối đa chờ game xử lý 1 lệnh Lua (ms). Quá hạn => bỏ qua, không treo GUI.</summary>
        public uint LuaTimeoutMs = 3000;

        /// <summary>
        /// Bảng mã dùng để chuyển chuỗi C# <-> byte Lua trong game.
        /// Mặc định = VISCII: bảng mã chữ thật của Kiếm Long (xác định từ tên vật phẩm trong game).
        /// </summary>
        public Encoding LuaEncoding = new VisciiEncoding();

        private int _lastInjectTick = 0;
        private bool _injectTried = false;
        private int _busySince = 0;

        private const uint PROCESS_VM_READ = 0x0010;
        private const uint PROCESS_VM_WRITE = 0x0020;
        private const uint PROCESS_VM_OPERATION = 0x0008;
        private const uint PROCESS_CREATE_THREAD = 0x0002;
        private const uint PROCESS_QUERY_INFORMATION = 0x0400;
        private const uint PROCESS_INJECT_ACCESS = PROCESS_CREATE_THREAD | PROCESS_QUERY_INFORMATION | PROCESS_VM_OPERATION | PROCESS_VM_WRITE | PROCESS_VM_READ;
        private const uint FILE_MAP_READ = 0x0004;
        private const uint FILE_MAP_ALL_ACCESS = 0xF001F;

        private uint _wmDoString = 0;

        /// <summary>
        /// Kiểm tra xem KL3DAuto.Core.dll đã được tiêm vào tiến trình game chưa.
        /// </summary>
        public bool IsCoreInjected()
        {
            int pid = ProcessId;
            if (pid == 0) return false;
            IntPtr hMap = OpenFileMapping(FILE_MAP_ALL_ACCESS, false, "KL3DAuto_Lua_" + pid);
            if (hMap != IntPtr.Zero)
            {
                CloseHandle(hMap);
                if (_hMapRead == IntPtr.Zero)
                {
                    lock (_mapReadLock)
                    {
                        if (_hMapRead == IntPtr.Zero && ProcessId == pid && _processHandle != IntPtr.Zero)
                            _hMapRead = OpenFileMapping(FILE_MAP_READ, false, "KL3DAuto_Lua_" + pid);
                    }
                }
                return true;
            }
            return false;
        }

        internal static bool TryReadExitCode(IntPtr hProcess, out uint code)
        {
            code = 0;
            if (hProcess == IntPtr.Zero) return false;
            uint c;
            if (GetExitCodeProcess(hProcess, out c) && c != STILL_ACTIVE)
            {
                code = c;
                return true;
            }
            return false;
        }

        internal static void SafeCloseHandle(ref IntPtr handle)
        {
            if (handle != IntPtr.Zero)
            {
                CloseHandle(handle);
                handle = IntPtr.Zero;
            }
        }

        private static readonly byte[] LoginMarkerBytes = Encoding.ASCII.GetBytes("KL3DLogin");

        internal static string ReadLastCommandFromMapping(IntPtr hMapRead, Encoding enc)
        {
            if (hMapRead == IntPtr.Zero) return string.Empty;
            IntPtr pBuf = MapViewOfFile(hMapRead, FILE_MAP_READ, 0, 0, 4096);
            if (pBuf == IntPtr.Zero) return string.Empty;
            try
            {
                if (Marshal.ReadByte(pBuf, 0) == 0) return string.Empty;
                byte[] raw = new byte[4096];
                Marshal.Copy(pBuf, raw, 0, 4096);
                int len = 0;
                while (len < 4096 && raw[len] != 0) len++;
                if (len == 0) return string.Empty;

                // Kiểm tra "KL3DLogin" trong 4096 byte (tới byte 0) để không lộ dữ liệu đăng nhập
                int mLen = LoginMarkerBytes.Length;
                for (int i = 0; i <= len - mLen; i++)
                {
                    if (raw[i] != LoginMarkerBytes[0]) continue;
                    int j = 1;
                    while (j < mLen && raw[i + j] == LoginMarkerBytes[j]) j++;
                    if (j == mLen) return "đang đăng nhập";
                }

                int take = Math.Min(len, 300);
                Encoding useEnc = enc ?? Encoding.Default;
                string decoded = useEnc.GetString(raw, 0, take);
                var sb = new StringBuilder(decoded.Length);
                for (int i = 0; i < decoded.Length; i++)
                {
                    char ch = decoded[i];
                    sb.Append(char.IsControl(ch) ? ' ' : ch);
                }
                return sb.ToString();
            }
            catch
            {
                return string.Empty;
            }
            finally
            {
                UnmapViewOfFile(pBuf);
            }
        }

        /// <summary>
        /// Chuyển quyền sở hữu handle tiến trình và mapping chỉ đọc sang DyingProcess để theo dõi mã thoát.
        /// Dispose của KL3DMemory sẽ không đóng lại 2 handle đã chuyển.
        /// </summary>
        public DyingProcess TakeDying()
        {
            IntPtr hMap;
            lock (_mapReadLock)
            {
                hMap = _hMapRead;
                _hMapRead = IntPtr.Zero;
            }
            IntPtr hProc = _processHandle;
            _processHandle = IntPtr.Zero;
            return new DyingProcess(ProcessId, hProc, hMap, LastExitCode, LastPendingCmd, LuaEncoding);
        }

        /// <summary>
        /// Tiêm KL3DAuto.Core.dll vào KL3DClient.exe (tương tự cơ chế tinydll.dll của GAuto).
        /// </summary>
        public bool EnsureCoreInjected(string dllPath)
        {
            if (_processHandle == IntPtr.Zero || ProcessId == 0) return false;
            if (IsCoreInjected()) return true;
            if (!File.Exists(dllPath))
            {
                LastErrorMessage = "Không tìm thấy " + dllPath;
                return false;
            }

            // Sửa lỗi: trước đây gọi CreateRemoteThread mỗi 180ms khi Core chưa sẵn sàng
            // (Core cần vài giây để móc WndProc). Giờ chỉ thử lại sau mỗi 5 giây.
            int now = Environment.TickCount;
            if (_injectTried && unchecked(now - _lastInjectTick) < 5000) return false;
            _injectTried = true;
            _lastInjectTick = now;

            byte[] pathBytes = Encoding.Default.GetBytes(dllPath + "\0");
            IntPtr remoteMem = VirtualAllocEx(_processHandle, IntPtr.Zero, (uint)pathBytes.Length, 0x3000, 0x04);
            if (remoteMem == IntPtr.Zero) return false;

            bool freeRemote = true;
            try
            {
                int written;
                if (!WriteProcessMemory(_processHandle, remoteMem, pathBytes, (uint)pathBytes.Length, out written))
                    return false;

                IntPtr loadLib = GetProcAddress(GetModuleHandle("kernel32.dll"), "LoadLibraryA");
                if (loadLib == IntPtr.Zero) return false;

                IntPtr hThread = CreateRemoteThread(_processHandle, IntPtr.Zero, 0, loadLib, remoteMem, 0, IntPtr.Zero);
                if (hThread == IntPtr.Zero) return false;

                uint waitRes = WaitForSingleObject(hThread, 3000);
                CloseHandle(hThread);
                freeRemote = (waitRes == 0);
            }
            finally
            {
                // Chỉ giải phóng vùng nhớ đường dẫn DLL khi luồng nạp đã xong (WaitForSingleObject == 0).
                if (freeRemote)
                    VirtualFreeEx(_processHandle, remoteMem, 0, MEM_RELEASE);
            }
            return IsCoreInjected();
        }

        /// <summary>
        /// Thực thi chuỗi Lua trực tiếp trên Main Thread của KL3DClient.exe.
        /// </summary>
        public bool ExecuteLua(string luaCode)
        {
            if (string.IsNullOrEmpty(luaCode)) return false;
            return SendLuaBytes(LuaEncoding.GetBytes(luaCode), false) != null;
        }

        /// <summary>
        /// Gửi nguyên văn byte của một file Lua (không chuyển mã) — giống hệt khi game tự dofile().
        /// File lớn hơn giới hạn 32KB của vùng nhớ chia sẻ được chia nhỏ, ghép lại trong game rồi loadstring
        /// (sửa lỗi: bản cũ cắt cụt file > 32KB gây lỗi cú pháp).
        /// </summary>
        public bool ExecuteLuaFile(string path)
        {
            if (!File.Exists(path)) return false;
            byte[] raw = File.ReadAllBytes(path);
            int start = (raw.Length >= 3 && raw[0] == 0xEF && raw[1] == 0xBB && raw[2] == 0xBF) ? 3 : 0; // bỏ BOM UTF-8

            const int CHUNK = 7000; // sau khi escape tối đa ~4 lần => < 32760
            if (SendLuaBytes(Encoding.ASCII.GetBytes("__KL3D_SRC = {}"), false) == null) return false;
            for (int off = start; off < raw.Length; off += CHUNK)
            {
                int n = Math.Min(CHUNK, raw.Length - off);
                var ms = new MemoryStream(n * 2 + 64);
                byte[] head = Encoding.ASCII.GetBytes("table.insert(__KL3D_SRC, \"");
                ms.Write(head, 0, head.Length);
                for (int i = 0; i < n; i++)
                {
                    byte b = raw[off + i];
                    if (b == (byte)'\\' || b == (byte)'"' || b < 32 || b == 127)
                    {
                        byte[] esc = Encoding.ASCII.GetBytes("\\" + ((int)b).ToString("000"));
                        ms.Write(esc, 0, esc.Length);
                    }
                    else ms.WriteByte(b);
                }
                byte[] tail = Encoding.ASCII.GetBytes("\")");
                ms.Write(tail, 0, tail.Length);
                if (SendLuaBytes(ms.ToArray(), false) == null) return false;
            }
            // Ghi lỗi biên dịch/chạy vào __KL3D_LOADERR và đọc lại qua __KL3D_OUT để báo lỗi chính xác.
            string fin = "__KL3D_LOADERR = nil; __KL3D_OUT = nil; local f, e = loadstring(table.concat(__KL3D_SRC)); __KL3D_SRC = nil; " +
                         "if f then local ok, e2 = pcall(f); if not ok then __KL3D_LOADERR = tostring(e2) end else __KL3D_LOADERR = tostring(e) end; " +
                         "__KL3D_OUT = __KL3D_LOADERR or ''";
            byte[] res = SendLuaBytes(Encoding.ASCII.GetBytes(fin), true);
            if (res == null) return false;
            if (res.Length > 0)
            {
                LastLuaError = LuaEncoding.GetString(res);
                return false;
            }
            return true;
        }

        /// <summary>
        /// Thực thi chuỗi Lua và đọc lại giá trị biến toàn cục __KL3D_OUT trả về từ game.
        /// Sửa lỗi: luôn xóa __KL3D_OUT trước khi chạy, tránh đọc lại kết quả cũ của lệnh trước
        /// (trước đây log "Tự hồi phục" bị lặp lại dù không dùng thuốc).
        /// </summary>
        public string QueryLua(string luaCode)
        {
            if (string.IsNullOrEmpty(luaCode)) return string.Empty;
            byte[] res = SendLuaBytes(LuaEncoding.GetBytes("__KL3D_OUT=nil; " + luaCode), true);
            return res == null ? string.Empty : LuaEncoding.GetString(res);
        }

        /// <summary>
        /// G-Login (06/12): như QueryLua nhưng kèm 1 chuỗi bí mật (mật khẩu) đặt ở vùng riêng của bộ nhớ chung,
        /// KHÔNG nằm trong mã Lua. Lua lấy bằng KL3D_TakeSecret() (Core xoá ngay khi đọc và sau mỗi lệnh).
        /// Mảng secret do người gọi xoá sau khi dùng.
        /// </summary>
        public string QueryLuaWithSecret(string luaCode, byte[] secret)
        {
            if (string.IsNullOrEmpty(luaCode)) return string.Empty;
            if (secret == null || secret.Length > 255) { LastLuaError = "Mật khẩu quá dài"; return string.Empty; }
            byte[] res = SendLuaBytes(LuaEncoding.GetBytes("__KL3D_OUT=nil; " + luaCode), true, secret);
            return res == null ? string.Empty : LuaEncoding.GetString(res);
        }

        /// <summary>Lỗi cuối cùng khi gửi lệnh Lua (rỗng nếu thành công).</summary>
        public string LastLuaError { get; private set; }

        // 17/12 (review Thời trang): GUI có luồng nền (chụp 3D hàng loạt) gọi QueryLua song song với timer chính.
        // Hai luồng cùng ghi vùng nhớ chung => lệnh đè nhau / đọc nhầm kết quả của nhau. Khoá để chỉ 1 lệnh chạy 1 lúc.
        private readonly object _luaLock = new object();

        private byte[] SendLuaBytes(byte[] bytes, bool readResult, byte[] secret = null)
        {
            lock (_luaLock) return SendLuaBytesCore(bytes, readResult, secret);
        }

        private byte[] SendLuaBytesCore(byte[] bytes, bool readResult, byte[] secret)
        {
            LastLuaError = string.Empty;
            if (ProcessId == 0 || bytes == null || bytes.Length == 0) return null;
            if (WindowHandle == IntPtr.Zero || !IsWindow(WindowHandle))
                WindowHandle = FindMainWindowOfProcess(ProcessId);
            if (WindowHandle == IntPtr.Zero) { LastLuaError = "Không tìm thấy cửa sổ game"; return null; }

            // Sửa lỗi: trước đây lệnh dài hơn 32760 byte bị cắt cụt âm thầm => lỗi cú pháp Lua trong game.
            if (bytes.Length > MAX_CODE_LEN)
            {
                LastLuaError = string.Format("Lệnh Lua quá dài ({0} byte > {1}), không gửi.", bytes.Length, MAX_CODE_LEN);
                return null;
            }

            if (_wmDoString == 0)
                _wmDoString = RegisterWindowMessage("WM_KL3D_DOSTRING");

            IntPtr hMap = OpenFileMapping(FILE_MAP_ALL_ACCESS, false, "KL3DAuto_Lua_" + ProcessId);
            if (hMap == IntPtr.Zero) { LastLuaError = "Core chưa sẵn sàng"; return null; }

            IntPtr pBuf = MapViewOfFile(hMap, FILE_MAP_ALL_ACCESS, 0, 0, SHARED_SIZE);
            if (pBuf == IntPtr.Zero)
            {
                CloseHandle(hMap);
                return null;
            }

            byte[] result = null;
            try
            {
                // Lệnh trước còn đang chờ game xử lý (do timeout) => không ghi đè buffer.
                if (Marshal.ReadByte(pBuf, 0) != 0)
                {
                    // 06/12: lệnh gửi lúc game đang tải (cửa sổ đơ) có thể bị bỏ, buffer kẹt mãi => mọi lệnh sau đều "bận".
                    // Bận liên tục quá 15 giây thì coi lệnh cũ đã mất, xoá buffer để gửi tiếp.
                    int nowB = Environment.TickCount;
                    if (_busySince == 0) _busySince = nowB;
                    if (unchecked(nowB - _busySince) < 15000)
                    {
                        LastLuaError = "Game đang bận xử lý lệnh trước";
                        return null;
                    }
                    Marshal.WriteByte(pBuf, 0, 0);
                }
                _busySince = 0;

                Marshal.Copy(bytes, 0, pBuf, bytes.Length);
                Marshal.WriteByte(pBuf, bytes.Length, 0);
                if (secret != null)
                {
                    IntPtr pSec = IntPtr.Add(pBuf, SECRET_OFFSET);
                    Marshal.Copy(secret, 0, pSec, secret.Length);
                    for (int z = secret.Length; z < 256; z++) Marshal.WriteByte(pSec, z, 0);
                }
                if (readResult)
                    Marshal.WriteByte(pBuf, RESULT_OFFSET, 0);

                // Sửa lỗi: SendMessage đồng bộ làm treo GUI vĩnh viễn nếu game bị đơ / đang load map.
                IntPtr dummy;
                IntPtr ok = SendMessageTimeout(WindowHandle, _wmDoString, new IntPtr(readResult ? 1 : 0), IntPtr.Zero,
                    SMTO_ABORTIFHUNG, LuaTimeoutMs, out dummy);
                if (ok == IntPtr.Zero)
                {
                    LastLuaError = "Game không phản hồi (timeout)";
                    return null;
                }

                result = new byte[0];
                if (readResult)
                {
                    IntPtr pOut = IntPtr.Add(pBuf, RESULT_OFFSET);
                    int outLen = 0;
                    while (outLen < MAX_CODE_LEN && Marshal.ReadByte(pOut, outLen) != 0)
                        outLen++;
                    result = new byte[outLen];
                    if (outLen > 0)
                        Marshal.Copy(pOut, result, 0, outLen);
                }
            }
            finally
            {
                if (secret != null)
                {
                    IntPtr pSec = IntPtr.Add(pBuf, SECRET_OFFSET);
                    for (int z = 0; z < 256; z++) Marshal.WriteByte(pSec, z, 0);
                }
                UnmapViewOfFile(pBuf);
                CloseHandle(hMap);
            }
            return result;
        }

        private static IntPtr FindMainWindowOfProcess(int pid)
        {
            IntPtr hwnd = IntPtr.Zero;
            while (true)
            {
                hwnd = FindWindowEx(IntPtr.Zero, hwnd, KL3D_WINDOW_CLASS, null);
                if (hwnd == IntPtr.Zero) return IntPtr.Zero;
                uint wpid;
                GetWindowThreadProcessId(hwnd, out wpid);
                if (wpid == (uint)pid) return hwnd;
            }
        }

        /// <summary>
        /// Liệt kê toàn bộ tiến trình KL3DClient đang mở (hỗ trợ nhiều cửa sổ game như GAuto).
        /// </summary>
        public static int[] EnumerateGameProcessIds()
        {
            var list = new System.Collections.Generic.List<int>();
            IntPtr hwnd = IntPtr.Zero;
            while (true)
            {
                hwnd = FindWindowEx(IntPtr.Zero, hwnd, KL3D_WINDOW_CLASS, null);
                if (hwnd == IntPtr.Zero) break;
                uint wpid;
                GetWindowThreadProcessId(hwnd, out wpid);
                if (wpid != 0 && !list.Contains((int)wpid)) list.Add((int)wpid);
            }
            if (list.Count == 0)
            {
                foreach (Process p in Process.GetProcessesByName("KL3DClient"))
                {
                    using (p) { if (!list.Contains(p.Id)) list.Add(p.Id); }
                }
            }
            return list.ToArray();
        }

        /// <summary>
        /// Tự động tìm cửa sổ game Kiếm Long (WuXiaShiJie WndClass) và gắn kết (Auto-Attach).
        /// preferPid > 0: gắn đúng tiến trình đó (dùng khi chọn nhân vật trong danh sách nhiều game).
        /// </summary>
        public bool TryAutoAttach(int preferPid = 0)
        {
            LastErrorMessage = string.Empty;

            // Đang gắn kết: kiểm tra tiến trình còn sống không (sửa lỗi giữ handle chết khi game tắt)
            if (_processHandle != IntPtr.Zero)
            {
                uint code;
                bool okCode = GetExitCodeProcess(_processHandle, out code);
                bool alive = okCode && code == STILL_ACTIVE;
                if (alive && (preferPid <= 0 || preferPid == ProcessId))
                {
                    if (WindowHandle == IntPtr.Zero || !IsWindow(WindowHandle))
                        WindowHandle = FindMainWindowOfProcess(ProcessId);
                    return true;
                }
                if (!alive)
                {
                    LastExitCode = (okCode && code != STILL_ACTIVE) ? (uint?)code : null;
                    IntPtr hMapSnap;
                    lock (_mapReadLock) hMapSnap = _hMapRead;
                    LastPendingCmd = ReadLastCommandFromMapping(hMapSnap, LuaEncoding);
                }
                Dispose();
            }

            int pid = preferPid;
            if (pid <= 0)
            {
                int[] all = EnumerateGameProcessIds();
                if (all.Length > 0) pid = all[0];
            }

            if (pid <= 0)
            {
                LastErrorMessage = "Chưa tìm thấy cửa sổ KL3DClient.exe (WuXiaShiJie WndClass)";
                return false;
            }

            IntPtr handle = OpenProcess(PROCESS_INJECT_ACCESS, false, pid);
            if (handle == IntPtr.Zero)
            {
                int err = Marshal.GetLastWin32Error();
                if (err == 5)
                    LastErrorMessage = string.Format("Tìm thấy KL3DClient.exe (PID={0}) nhưng thiếu quyền Admin (Error 5). Hãy chạy Auto bằng Run as Administrator!", pid);
                else
                    LastErrorMessage = string.Format("Không thể mở KL3DClient.exe (PID={0}, Win32 Error={1})", pid, err);
                return false;
            }

            IntPtr baseAddr;
            try
            {
                // Sửa lỗi: Process.MainModule ném ngoại lệ nếu game vừa thoát / đang khởi tạo => crash Auto.
                using (Process proc = Process.GetProcessById(pid))
                    baseAddr = proc.MainModule.BaseAddress;
            }
            catch (Exception ex)
            {
                CloseHandle(handle);
                LastErrorMessage = string.Format("KL3DClient.exe (PID={0}) chưa sẵn sàng: {1}", pid, ex.Message);
                return false;
            }

            _processHandle = handle;
            ProcessId = pid;
            WindowHandle = FindMainWindowOfProcess(pid);
            BaseAddress = baseAddr;
            _injectTried = false;
            LastExitCode = null;
            LastPendingCmd = null;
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
                return LuaEncoding.GetString(buf, 0, read).TrimEnd('\0');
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

            int objMgrVar = ResolveObjectManagerVar();
            if (objMgrVar == 0) return snap;
            int objMgr = ReadInt32(new IntPtr(objMgrVar));
            snap.ObjectManagerPtr = new IntPtr(objMgr);
            if (objMgr == 0) return snap;

            int mySelf = ReadInt32(new IntPtr(objMgr + OFF_PLAYER_MYSELF));
            // Kiểm tra trước khi dùng: đối tượng phải đúng là CObject_PlayerMySelf (so vtable RTTI) nếu đã dò được vtable.
            if (mySelf != 0 && _vtPlayerMySelf != 0 && ReadInt32(new IntPtr(mySelf)) != _vtPlayerMySelf) mySelf = 0;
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

        // ---------------------------------------------------------------------------------------------
        // Dò biến toàn cục CObjectManager* bằng RTTI (05/12): game tự cập nhật đã dời biến từ 0x66F7C0 sang 0x6707C0
        // khiến Auto đọc sai => mọi nhân vật hiện "(Chọn NV)" / "Login" và Core không được tiêm.
        //   1. Tìm TypeDescriptor ".?AVCObjectManager@@" trong ảnh exe -> CompleteObjectLocator -> vtable.
        //   2. Quét vùng dữ liệu của exe tìm DWORD trỏ ra heap tới đối tượng có vtable đó => biến toàn cục.
        //   3. Không thấy (game còn đang nạp) thì thử lại sau 3 s; lỗi hẳn thì dùng RVA cũ.
        // ---------------------------------------------------------------------------------------------
        private int _objMgrVar;
        private int _vtObjMgr, _vtPlayerMySelf;
        private int _objMgrNextTry;
        private byte[] _image;
        public string ObjectManagerSource { get; private set; }

        private int ResolveObjectManagerVar()
        {
            if (_objMgrVar != 0)
            {
                // vẫn đúng? (đối tượng còn mang vtable CObjectManager)
                int o = ReadInt32(new IntPtr(_objMgrVar));
                if (_vtObjMgr == 0 || o == 0 || ReadInt32(new IntPtr(o)) == _vtObjMgr) return _objMgrVar;
                _objMgrVar = 0;
            }
            int now = Environment.TickCount;
            if (_objMgrNextTry != 0 && unchecked(now - _objMgrNextTry) < 0) return 0;
            _objMgrNextTry = unchecked(now + 3000);
            try
            {
                if (_image == null) _image = ReadImage();
                if (_image == null) return 0;
                if (_vtObjMgr == 0) _vtObjMgr = FindVtableByRtti(".?AVCObjectManager@@");
                if (_vtPlayerMySelf == 0) _vtPlayerMySelf = FindVtableByRtti(".?AVCObject_PlayerMySelf@@");
                if (_vtObjMgr != 0)
                {
                    int b = BaseAddress.ToInt32();
                    // Ưu tiên biến nằm gần RVA cũ nhất (cùng khu .data), rồi tới biến địa chỉ thấp nhất.
                    int best = 0, bestScore = int.MaxValue;
                    // Chỉ quét section ghi được (.data), đọc LẠI từ game mỗi lần thử vì biến đổi giá trị lúc chạy.
                    int lf = BitConverter.ToInt32(_image, 0x3C);
                    int nSec = BitConverter.ToUInt16(_image, lf + 6);
                    int secTab = lf + 24 + BitConverter.ToUInt16(_image, lf + 20);
                    for (int si = 0; si < nSec; si++)
                    {
                        int e = secTab + si * 40;
                        int vsz = BitConverter.ToInt32(_image, e + 8), va = BitConverter.ToInt32(_image, e + 12);
                        uint ch = BitConverter.ToUInt32(_image, e + 36);
                        if ((ch & 0x80000000u) == 0 || vsz <= 0 || va <= 0 || va + vsz > _image.Length) continue;
                        var data = new byte[vsz];
                        int rd;
                        if (!ReadProcessMemory(_processHandle, new IntPtr(b + va), data, vsz, out rd) || rd < 4) continue;
                        uint ub = unchecked((uint)b);
                        uint uEnd = ub + (uint)_image.Length;
                        for (int off = 0; off + 4 <= rd; off += 4)
                        {
                            uint v = BitConverter.ToUInt32(data, off);
                            if (v < 0x10000u || (v & 3u) != 0u || (v >= ub && v < uEnd)) continue;
                            if (ReadInt32(new IntPtr(unchecked((int)v))) != _vtObjMgr) continue;
                            int score = Math.Abs(va + off - RVA_OBJECT_MANAGER);
                            if (score < bestScore) { bestScore = score; best = b + va + off; }
                        }
                    }
                    if (best != 0)
                    {
                        _objMgrVar = best;
                        ObjectManagerSource = string.Format("RTTI 0x{0:X}", best);
                        return best;
                    }
                    return 0; // vtable có nhưng đối tượng chưa tạo => thử lại sau
                }
            }
            catch { }
            // Không dò được RTTI: dùng RVA cũ (bản v100059)
            ObjectManagerSource = "RVA cũ 0x" + (BaseAddress.ToInt32() + RVA_OBJECT_MANAGER).ToString("X");
            return BaseAddress.ToInt32() + RVA_OBJECT_MANAGER;
        }

        private byte[] ReadImage()
        {
            int b = BaseAddress.ToInt32();
            int lfanew = ReadInt32(new IntPtr(b + 0x3C));
            if (lfanew <= 0 || lfanew > 0x1000) return null;
            int size = ReadInt32(new IntPtr(b + lfanew + 0x50)); // SizeOfImage
            if (size <= 0 || size > 0x4000000) return null;
            var img = new byte[size];
            var page = new byte[0x1000];
            for (int off = 0; off < size; off += 0x1000)
            {
                int n = Math.Min(0x1000, size - off), read;
                if (ReadProcessMemory(_processHandle, new IntPtr(b + off), page, n, out read) && read > 0)
                    Buffer.BlockCopy(page, 0, img, off, read);
            }
            return img;
        }

        private static int IndexOf(byte[] hay, byte[] needle, int start)
        {
            for (int i = start; i <= hay.Length - needle.Length; i++)
            {
                if (hay[i] != needle[0]) continue;
                int j = 1;
                while (j < needle.Length && hay[i + j] == needle[j]) j++;
                if (j == needle.Length) return i;
            }
            return -1;
        }

        /// <summary>vtable của lớp theo tên RTTI (MSVC x86): TypeDescriptor -> CompleteObjectLocator (offset 0) -> vtable.</summary>
        private int FindVtableByRtti(string mangled)
        {
            int b = BaseAddress.ToInt32();
            int nameAt = IndexOf(_image, Encoding.ASCII.GetBytes(mangled + "\0"), 0);
            if (nameAt < 8) return 0;
            byte[] td = BitConverter.GetBytes(b + nameAt - 8);
            for (int i = IndexOf(_image, td, 0); i >= 0; i = IndexOf(_image, td, i + 1))
            {
                if (i < 12 || (i & 3) != 0) continue;
                if (BitConverter.ToInt32(_image, i - 12) != 0 || BitConverter.ToInt32(_image, i - 8) != 0) continue; // signature 0, offset 0
                byte[] col = BitConverter.GetBytes(b + i - 12);
                for (int k = IndexOf(_image, col, 0); k >= 0; k = IndexOf(_image, col, k + 1))
                    if ((k & 3) == 0 && k + 8 <= _image.Length) return b + k + 4;
            }
            return 0;
        }

        public void Dispose()
        {
            _objMgrVar = 0; _vtObjMgr = 0; _vtPlayerMySelf = 0; _objMgrNextTry = 0; _image = null;
            lock (_mapReadLock)
            {
                SafeCloseHandle(ref _hMapRead);
            }
            SafeCloseHandle(ref _processHandle);
            ProcessId = 0;
            WindowHandle = IntPtr.Zero;
            BaseAddress = IntPtr.Zero;
        }
    }

    /// <summary>
    /// Giữ handle tiến trình và mapping chỉ đọc của game vừa tắt để đọc mã thoát và lệnh cuối chưa xong.
    /// Luôn đóng mapping handle TRƯỚC process handle để tránh Windows tái dùng PID khi mapping còn mở.
    /// </summary>
    public sealed class DyingProcess : IDisposable
    {
        private IntPtr _processHandle;
        private IntPtr _hMapRead;
        private readonly Encoding _luaEncoding;

        public int Pid { get; private set; }
        public uint? ExitCode { get; private set; }
        public string LastCommand { get; private set; }

        internal DyingProcess(int pid, IntPtr processHandle, IntPtr hMapRead, uint? exitCode, string lastCommand, Encoding luaEncoding)
        {
            Pid = pid;
            _processHandle = processHandle;
            _hMapRead = hMapRead;
            ExitCode = exitCode;
            LastCommand = lastCommand;
            _luaEncoding = luaEncoding;
        }

        public bool TryGetExitCode(out uint code)
        {
            if (ExitCode.HasValue)
            {
                code = ExitCode.Value;
                return true;
            }
            if (KL3DMemory.TryReadExitCode(_processHandle, out code))
            {
                ExitCode = code;
                return true;
            }
            code = 0;
            return false;
        }

        public string ReadLastCommand()
        {
            if (LastCommand != null) return LastCommand;
            LastCommand = KL3DMemory.ReadLastCommandFromMapping(_hMapRead, _luaEncoding);
            return LastCommand;
        }

        public void Dispose()
        {
            KL3DMemory.SafeCloseHandle(ref _hMapRead);
            KL3DMemory.SafeCloseHandle(ref _processHandle);
        }
    }

    /// <summary>
    /// Bảng mã VISCII 8-bit (chữ tiếng Việt trong Kiếm Long). Byte 0x00-0xFF &lt;-&gt; Unicode.
    /// </summary>
    public sealed class VisciiEncoding : Encoding
    {
        private static readonly char[] ToUni =
        {
            (char)0x0000, (char)0x0001, (char)0x1EB2, (char)0x0003, (char)0x0004, (char)0x1EB4, (char)0x1EAA, (char)0x0007, (char)0x0008, (char)0x0009, (char)0x000A, (char)0x000B, (char)0x000C, (char)0x000D, (char)0x000E, (char)0x000F,
            (char)0x0010, (char)0x0011, (char)0x0012, (char)0x0013, (char)0x1EF6, (char)0x0015, (char)0x0016, (char)0x0017, (char)0x0018, (char)0x1EF8, (char)0x001A, (char)0x001B, (char)0x001C, (char)0x001D, (char)0x1EF4, (char)0x001F,
            (char)0x0020, (char)0x0021, (char)0x0022, (char)0x0023, (char)0x0024, (char)0x0025, (char)0x0026, (char)0x0027, (char)0x0028, (char)0x0029, (char)0x002A, (char)0x002B, (char)0x002C, (char)0x002D, (char)0x002E, (char)0x002F,
            (char)0x0030, (char)0x0031, (char)0x0032, (char)0x0033, (char)0x0034, (char)0x0035, (char)0x0036, (char)0x0037, (char)0x0038, (char)0x0039, (char)0x003A, (char)0x003B, (char)0x003C, (char)0x003D, (char)0x003E, (char)0x003F,
            (char)0x0040, (char)0x0041, (char)0x0042, (char)0x0043, (char)0x0044, (char)0x0045, (char)0x0046, (char)0x0047, (char)0x0048, (char)0x0049, (char)0x004A, (char)0x004B, (char)0x004C, (char)0x004D, (char)0x004E, (char)0x004F,
            (char)0x0050, (char)0x0051, (char)0x0052, (char)0x0053, (char)0x0054, (char)0x0055, (char)0x0056, (char)0x0057, (char)0x0058, (char)0x0059, (char)0x005A, (char)0x005B, (char)0x005C, (char)0x005D, (char)0x005E, (char)0x005F,
            (char)0x0060, (char)0x0061, (char)0x0062, (char)0x0063, (char)0x0064, (char)0x0065, (char)0x0066, (char)0x0067, (char)0x0068, (char)0x0069, (char)0x006A, (char)0x006B, (char)0x006C, (char)0x006D, (char)0x006E, (char)0x006F,
            (char)0x0070, (char)0x0071, (char)0x0072, (char)0x0073, (char)0x0074, (char)0x0075, (char)0x0076, (char)0x0077, (char)0x0078, (char)0x0079, (char)0x007A, (char)0x007B, (char)0x007C, (char)0x007D, (char)0x007E, (char)0x007F,
            (char)0x1EA0, (char)0x1EAE, (char)0x1EB0, (char)0x1EB6, (char)0x1EA4, (char)0x1EA6, (char)0x1EA8, (char)0x1EAC, (char)0x1EBC, (char)0x1EB8, (char)0x1EBE, (char)0x1EC0, (char)0x1EC2, (char)0x1EC4, (char)0x1EC6, (char)0x1ED0,
            (char)0x1ED2, (char)0x1ED4, (char)0x1ED6, (char)0x1ED8, (char)0x1EE2, (char)0x1EDA, (char)0x1EDC, (char)0x1EDE, (char)0x1ECA, (char)0x1ECE, (char)0x1ECC, (char)0x1EC8, (char)0x1EE6, (char)0x0168, (char)0x1EE4, (char)0x1EF2,
            (char)0x00D5, (char)0x1EAF, (char)0x1EB1, (char)0x1EB7, (char)0x1EA5, (char)0x1EA7, (char)0x1EA9, (char)0x1EAD, (char)0x1EBD, (char)0x1EB9, (char)0x1EBF, (char)0x1EC1, (char)0x1EC3, (char)0x1EC5, (char)0x1EC7, (char)0x1ED1,
            (char)0x1ED3, (char)0x1ED5, (char)0x1ED7, (char)0x1EE0, (char)0x01A0, (char)0x1ED9, (char)0x1EDD, (char)0x1EDF, (char)0x1ECB, (char)0x1EF0, (char)0x1EE8, (char)0x1EEA, (char)0x1EEC, (char)0x01A1, (char)0x1EDB, (char)0x01AF,
            (char)0x00C0, (char)0x00C1, (char)0x00C2, (char)0x00C3, (char)0x1EA2, (char)0x0102, (char)0x1EB3, (char)0x1EB5, (char)0x00C8, (char)0x00C9, (char)0x00CA, (char)0x1EBA, (char)0x00CC, (char)0x00CD, (char)0x0128, (char)0x1EF3,
            (char)0x0110, (char)0x1EE9, (char)0x00D2, (char)0x00D3, (char)0x00D4, (char)0x1EA1, (char)0x1EF7, (char)0x1EEB, (char)0x1EED, (char)0x00D9, (char)0x00DA, (char)0x1EF9, (char)0x1EF5, (char)0x00DD, (char)0x1EE1, (char)0x01B0,
            (char)0x00E0, (char)0x00E1, (char)0x00E2, (char)0x00E3, (char)0x1EA3, (char)0x0103, (char)0x1EEF, (char)0x1EAB, (char)0x00E8, (char)0x00E9, (char)0x00EA, (char)0x1EBB, (char)0x00EC, (char)0x00ED, (char)0x0129, (char)0x1EC9,
            (char)0x0111, (char)0x1EF1, (char)0x00F2, (char)0x00F3, (char)0x00F4, (char)0x00F5, (char)0x1ECF, (char)0x1ECD, (char)0x1EE5, (char)0x00F9, (char)0x00FA, (char)0x0169, (char)0x1EE7, (char)0x00FD, (char)0x1EE3, (char)0x1EEE,
        };
        private static readonly System.Collections.Generic.Dictionary<char, byte> FromUni = BuildRev();

        private static System.Collections.Generic.Dictionary<char, byte> BuildRev()
        {
            var d = new System.Collections.Generic.Dictionary<char, byte>(256);
            for (int i = 0; i < 256; i++)
                if (!d.ContainsKey(ToUni[i])) d[ToUni[i]] = (byte)i;
            return d;
        }

        public override string EncodingName { get { return "VISCII"; } }
        public override int GetByteCount(char[] chars, int index, int count) { return count; }
        public override int GetCharCount(byte[] bytes, int index, int count) { return count; }
        public override int GetMaxByteCount(int charCount) { return charCount; }
        public override int GetMaxCharCount(int byteCount) { return byteCount; }

        public override int GetBytes(char[] chars, int charIndex, int charCount, byte[] bytes, int byteIndex)
        {
            for (int i = 0; i < charCount; i++)
            {
                char c = chars[charIndex + i];
                byte b;
                if (!FromUni.TryGetValue(c, out b))
                {
                    // Chữ tổ hợp / ký tự lạ: bỏ dấu về chữ gốc nếu được, không thì '?'
                    string baseCh = c.ToString().Normalize(NormalizationForm.FormD);
                    b = (baseCh.Length > 0 && baseCh[0] < 128) ? (byte)baseCh[0] : (byte)'?';
                }
                bytes[byteIndex + i] = b;
            }
            return charCount;
        }

        public override int GetChars(byte[] bytes, int byteIndex, int byteCount, char[] chars, int charIndex)
        {
            for (int i = 0; i < byteCount; i++)
                chars[charIndex + i] = ToUni[bytes[byteIndex + i]];
            return byteCount;
        }
    }
}
