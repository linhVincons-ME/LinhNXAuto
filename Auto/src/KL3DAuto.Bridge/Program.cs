using System;
using System.IO;
using System.Threading;

namespace KL3DAuto.Bridge
{
    internal static class Program
    {
        private static void Main(string[] args)
        {
            Console.Title = "KL3D-Auto Bridge (GAuto Specs -> Kiem Long 3D)";
            Console.WriteLine("=== KL3D-Auto Bridge (Che do tuong thich chuan Kiem Long) ===");
            Console.WriteLine("Dang cho cua so game Kiem Long (WuXiaShiJie WndClass)...");

            using (var mem = new KL3DMemory())
            {
                while (true)
                {
                    if (!mem.TryAutoAttach())
                    {
                        Console.Write("\r[CHO GAME] Chua tim thay KL3DClient.exe...               ");
                        Thread.Sleep(500);
                        continue;
                    }

                    KL3DPlayerSnapshot snap = mem.ReadPlayerSnapshot();
                    if (snap.PlayerMySelfPtr == IntPtr.Zero)
                    {
                        Console.Write(string.Format(
                            "\r[DA GAN KET] PID={0} Base=0x{1:X8} | Dang cho vao nhan vat...",
                            snap.ProcessId, snap.BaseAddress.ToInt32()));
                    }
                    else
                    {
                        Console.Write(string.Format(
                            "\r[ONLINE] PID={0} | NV: {1} | ObjMgr=0x{2:X8} | MySelf=0x{3:X8}   ",
                            snap.ProcessId,
                            string.IsNullOrEmpty(snap.Name) ? "(Chua doc ten)" : snap.Name,
                            snap.ObjectManagerPtr.ToInt32(),
                            snap.PlayerMySelfPtr.ToInt32()));
                    }

                    // Chu ky toi uu 180ms (150-200ms) tranh qua tai CPU va ngat ket noi
                    Thread.Sleep(180);
                }
            }
        }
    }
}
