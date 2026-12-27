using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;

namespace KL3DAuto.Gui
{
    /// <summary>
    /// Hỗ trợ bản đóng gói 1 file .exe duy nhất (LinhNXAuto.exe):
    /// Tự giải nén KL3DAuto.Core.dll và thư mục lua/ từ resource nhúng "LinhNXAuto.payload.gz"
    /// ra %LOCALAPPDATA%\LinhNXAuto\runtime\<hash>\ để chạy độc lập ở bất kỳ thư mục nào.
    /// Bản dev (bin\KL3DAuto.Gui.exe) không nhúng resource này nên hàm tự bỏ qua.
    /// </summary>
    internal static class EmbeddedRuntime
    {
        public static string RuntimeDir { get; private set; }
        public static string CoreDllPath { get; private set; }
        public static string LuaDir { get; private set; }

        private const string PayloadResourceName = "LinhNXAuto.payload.gz";

        public static void EnsureExtracted()
        {
            try
            {
                Assembly asm = typeof(EmbeddedRuntime).Assembly;
                using (Stream res = asm.GetManifestResourceStream(PayloadResourceName))
                {
                    if (res == null) return;

                    byte[] raw;
                    using (var ms = new MemoryStream())
                    {
                        res.CopyTo(ms);
                        raw = ms.ToArray();
                    }

                    string tag;
                    using (var sha = SHA256.Create())
                    {
                        byte[] h = sha.ComputeHash(raw);
                        tag = BitConverter.ToString(h, 0, 6).Replace("-", "").ToLowerInvariant();
                    }

                    string root = Path.Combine(
                        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                        "LinhNXAuto", "runtime", tag);
                    Directory.CreateDirectory(root);

                    using (var ms = new MemoryStream(raw))
                    using (var gz = new GZipStream(ms, CompressionMode.Decompress))
                    using (var br = new BinaryReader(gz, System.Text.Encoding.UTF8))
                    {
                        int count = br.ReadInt32();
                        for (int i = 0; i < count; i++)
                        {
                            string rel = br.ReadString().Replace('/', Path.DirectorySeparatorChar);
                            int len = br.ReadInt32();
                            byte[] data = br.ReadBytes(len);
                            string dest = Path.Combine(root, rel);
                            string dir = Path.GetDirectoryName(dest);
                            if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
                            bool needWrite = true;
                            if (File.Exists(dest))
                            {
                                try
                                {
                                    byte[] existing = File.ReadAllBytes(dest);
                                    if (existing.Length == data.Length)
                                    {
                                        needWrite = false;
                                        for (int j = 0; j < data.Length; j++)
                                        {
                                            if (existing[j] != data[j]) { needWrite = true; break; }
                                        }
                                    }
                                }
                                catch { needWrite = true; }
                            }
                            if (needWrite)
                            {
                                try { File.WriteAllBytes(dest, data); }
                                catch { }
                            }
                        }
                    }

                    RuntimeDir = root;
                    string dll = Path.Combine(root, "KL3DAuto.Core.dll");
                    if (File.Exists(dll)) CoreDllPath = dll;
                    string lua = Path.Combine(root, "lua");
                    if (Directory.Exists(lua)) LuaDir = lua;
                }
            }
            catch { }
        }
    }
}
