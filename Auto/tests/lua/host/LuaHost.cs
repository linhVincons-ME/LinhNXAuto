// Chạy file Lua bằng đúng LuaPlus.dll (Lua 5.0.1) của Kiếm Long, không cần mở game.
// LuaHost.exe <thư mục có LuaPlus.dll> check|run <file>...
//   check: chỉ biên dịch; run: nạp lần lượt trong cùng một máy Lua. Mã thoát = số file lỗi.
// Tham số "@ds.txt" = đọc danh sách file từ ds.txt (mỗi dòng một đường dẫn).
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

class LuaHost
{
    const string D = "LuaPlus.dll";
    const CallingConvention C = CallingConvention.Cdecl;
    [DllImport("kernel32", CharSet = CharSet.Unicode)] static extern bool SetDllDirectory(string p);
    [DllImport("ucrtbase.dll", CallingConvention = C)] static extern IntPtr setlocale(int category, string locale);
    [DllImport(D, CallingConvention = C)] static extern IntPtr lua_open();
    [DllImport(D, CallingConvention = C)] static extern int luaL_loadbuffer(IntPtr l, byte[] b, IntPtr n, string name);
    [DllImport(D, CallingConvention = C)] static extern int lua_pcall(IntPtr l, int a, int r, int e);
    [DllImport(D, CallingConvention = C)] static extern IntPtr lua_tostring(IntPtr l, int i);
    [DllImport(D, CallingConvention = C)] static extern void lua_settop(IntPtr l, int i);
    [DllImport(D, CallingConvention = C)] static extern int luaopen_base(IntPtr l);
    [DllImport(D, CallingConvention = C)] static extern int luaopen_string(IntPtr l);
    [DllImport(D, CallingConvention = C)] static extern int luaopen_table(IntPtr l);
    [DllImport(D, CallingConvention = C)] static extern int luaopen_math(IntPtr l);
    [DllImport(D, CallingConvention = C)] static extern int luaopen_io(IntPtr l);

    [DllImport(D, CallingConvention = C)] static extern int luaopen_debug(IntPtr l);

    static string Top(IntPtr l)
    {
        IntPtr p = lua_tostring(l, -1);
        if (p == IntPtr.Zero) return "(nil)";
        int n = 0;
        while (Marshal.ReadByte(p, n) != 0) n++;
        var b = new byte[n];
        Marshal.Copy(p, b, 0, n);
        return Encoding.UTF8.GetString(b);
    }

    static int Main(string[] a)
    {
        if (a.Length < 3) { Console.WriteLine("LuaHost <thư mục LuaPlus.dll> check|run <file>..."); return 99; }
        SetDllDirectory(a[0]);
        Console.OutputEncoding = new UTF8Encoding(false);
        bool run = a[1] == "run";
        var files = new List<string>();
        for (int i = 2; i < a.Length; i++)
            if (a[i].StartsWith("@")) files.AddRange(File.ReadAllLines(a[i].Substring(1))); else files.Add(a[i]);
        string lc = Environment.GetEnvironmentVariable("KL_LOCALE");
        if (string.IsNullOrEmpty(lc)) lc = "English_United States.1252";
        if (setlocale(2, lc) == IntPtr.Zero) { Console.WriteLine("LOI_NAP locale: " + lc); return 98; }
        IntPtr l = lua_open();
        luaopen_base(l); luaopen_string(l); luaopen_table(l); luaopen_math(l); luaopen_io(l); lua_settop(l, 0);
        int bad = 0;
        // LUA_PHU=<file>: ghi các dòng Lua đã chạy qua (độ phủ). Lấy io/debug trước khi test thay chúng bằng bản giả.
        string phu = Environment.GetEnvironmentVariable("LUA_PHU");
        if (!string.IsNullOrEmpty(phu) && run)
        {
            luaopen_debug(l); lua_settop(l, 0);
            Chay(l, "local g,o,P=debug.getinfo,io.open,{} " +
                "debug.sethook(function(_,n) local s=g(2,'S').source local t=P[s] if not t then t={} P[s]=t end t[n]=true end,'l') " +
                "__GHI_PHU=function(f) debug.sethook() local h=o(f,'w') for s,t in pairs(P) do for n in pairs(t) do h:write(s,':',n,string.char(10)) end end h:close() end");
        }
        foreach (string f in files)
        {
            byte[] b = File.ReadAllBytes(f);
            if (b.Length > 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF) { var c = new byte[b.Length - 3]; Array.Copy(b, 3, c, 0, c.Length); b = c; }
            int r = luaL_loadbuffer(l, b, (IntPtr)b.Length, "@" + Path.GetFileName(f));
            if (r == 0 && run) r = lua_pcall(l, 0, 0, 0);
            if (r != 0) { bad++; Console.WriteLine("LOI_NAP " + f + ": " + Top(l)); }
            lua_settop(l, 0);
        }
        if (!string.IsNullOrEmpty(phu) && run) Chay(l, "__GHI_PHU('" + phu.Replace('\\', '/') + "')");
        return bad;
    }

    static void Chay(IntPtr l, string s)
    {
        byte[] b = Encoding.UTF8.GetBytes(s);
        if (luaL_loadbuffer(l, b, (IntPtr)b.Length, "=phu") != 0 || lua_pcall(l, 0, 0, 0) != 0) Console.WriteLine("LOI_PHU " + Top(l));
        lua_settop(l, 0);
    }
}
