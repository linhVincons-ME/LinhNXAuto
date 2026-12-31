// Test đơn vị phần C# (Gui + Bridge), không mở cửa sổ, không đụng game, chỉ ghi file trong thư mục tạm.
// Biên dịch chung với mã nguồn Gui, /main:KiemThu.GuiTests. Tham số: <thư mục tạm> <thư mục lua> [thư mục game]
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.Serialization;
using System.Text;
using System.Windows.Forms;
using KL3DAuto.Bridge;
using KL3DAuto.Gui;

namespace KiemThu
{
    static class GuiTests
    {
        const BindingFlags BF = BindingFlags.Static | BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic;
        static int _ok, _bad, _kd;
        static string _tmp;

        static void EQ(string id, object got, object want)
        {
            if (Equals(got, want)) { _ok++; Console.WriteLine("DAT   " + id); }
            else { _bad++; Console.WriteLine("HONG  " + id + ": co [" + got + "] can [" + want + "]"); }
        }

        // Lỗi đã biết: chưa sửa thì đếm riêng; sửa xong phải đổi thành EQ.
        static void KD(string id, object got, object want)
        {
            if (Equals(got, want)) { _bad++; Console.WriteLine("HONG  " + id + ": loi da biet nay da het, doi KD thanh EQ"); }
            else { _kd++; Console.WriteLine("DA_BIET " + id + ": co [" + got + "] can [" + want + "]"); }
        }

        // Gọi hàm riêng của MainForm (static, hoặc trên đối tượng chưa chạy hàm dựng).
        static readonly MainForm Form = (MainForm)FormatterServices.GetUninitializedObject(typeof(MainForm));
        static object Call(string name, params object[] a)
        {
            foreach (MethodInfo m in typeof(MainForm).GetMethods(BF))
                if (m.Name == name && m.GetParameters().Length == a.Length)
                    return m.Invoke(m.IsStatic ? null : Form, a);
            throw new MissingMethodException(name);
        }

        static void TestViscii()
        {
            var e = new VisciiEncoding();
            var all = new byte[256];
            for (int i = 0; i < 256; i++) all[i] = (byte)i;
            EQ("GUI-ENC-01 256 byte di ve khong mat", Convert.ToBase64String(e.GetBytes(e.GetString(all))), Convert.ToBase64String(all));
            const string vn = "ạảãàáâậầấẩẫăắằặẳẵóòọõỏôộổỗồốơờớợởỡéèẻẹẽêếềệểễúùụủũưựữửừứíìịỉĩýỳỷỵỹđẠẢÃÀÁÂẬẦẤẨẪĂẮẰẶẲẴÓÒỌÕỎÔỘỔỖỒỐƠỜỚỢỞỠÉÈẺẸẼÊẾỀỆỂỄÚÙỤỦŨƯỰỮỬỪỨÍÌỊỈĨÝỲỶỴỸĐ";
            EQ("GUI-ENC-02 du 134 chu Viet", e.GetString(e.GetBytes(vn)), vn);
            EQ("GUI-ENC-03 mot chu mot byte", e.GetByteCount(vn), vn.Length);
            EQ("GUI-ENC-04 ky tu la thanh ?", e.GetString(e.GetBytes("字")), "?");
        }

        static void TestText()
        {
            EQ("GUI-LUA-01 thoat nhay kep", Call("LuaStr", "a\"b"), "\"a\\\"b\"");
            EQ("GUI-LUA-02 thoat gach cheo", Call("LuaStr", "a\\b"), "\"a\\\\b\"");
            EQ("GUI-LUA-03 xuong dong thanh dau phay", Call("LuaStr", "a\r\nb"), "\"a,b\"");
            EQ("GUI-LUA-04 null", Call("LuaStr", new object[] { null }), "\"\"");
            string[] vals = { "", "abc", "a\nb", "cuoi\\" };
            for (int i = 0; i < vals.Length; i++)
                EQ("GUI-INI-0" + (i + 1) + " ghi roi doc lai", Call("Unescape", Call("Escape", vals[i])), vals[i]);
            const string dir = "D:\\nhanvat\\Kiem";
            string loai, noi;
            EQ("GUI-LOG2-01 tach loai loi", KL3DAuto.Gui.MainForm.TachLoi("[LOI:TN_MUA_HUT] a [b]", out loai, out noi) + loai + noi, "TrueTN_MUA_HUTa [b]");
            EQ("GUI-LOG2-02 loai sai dang", KL3DAuto.Gui.MainForm.TachLoi("[LOI:sai] a", out loai, out noi) + (loai ?? "-") + noi, "False-[LOI:sai] a");
            EQ("GUI-INI-R12 (L14) duong dan co \\n ghi roi doc lai", Call("Unescape", Call("Escape", dir)), dir);
            EQ("GUI-MOB-01 gop dong, bo dau |", Call("NormalizeMobList", " Sói \r\n\r\nH|ổ"), "Sói|Hổ");
            EQ("GUI-MOB-02 dem", Call("CountPipeItems", "a||b| "), 2);
            EQ("GUI-MAP-01 ma map", Call("ParseMapComboId", "18 - Nhạn Nam", -1), 18);
            EQ("GUI-MAP-02 chu la", Call("ParseMapComboId", "abc", -1), -1);
            EQ("GUI-MAP-03 rong", Call("ParseMapComboId", "", 7), 7);
            EQ("GUI-CROP-01 bo cap", Call("CropName", "Gạo (Cấp 2)"), "Gạo");
            EQ("GUI-CROP-02 ten cu", Call("CropName", "Lúa mì"), "Lúa mì");
            EQ("GUI-ARG-01 tham so co nhay", Call("SplitArgs", "\"C:\\a b\\KL3DClient.exe\" -fl"), "-fl");
            EQ("GUI-ARG-02 khong tham so", Call("SplitArgs", "C:\\KL3DClient.exe"), "");
            EQ("GUI-NUM-01 rut gon", Call("ShortNum", 1500000.0), (1.5).ToString("0.##") + "M");
            EQ("GUI-SKILL-01 ky nang ghi roi doc", Call("SerializeSkillEntries", Call("ParseSkillEntries", "1~F:1~0~A|0~S:12~30~B")), "1~F:1~0~A|0~S:12~30~B");
            EQ("GUI-SKILL-02 dong hong bi bo", Call("SerializeSkillEntries", Call("ParseSkillEntries", "x|1~F:1~-5~A")), "1~F:1~0~A");
            var ord = (List<string>)Call("QBOrderList", "khong_co,");
            EQ("GUI-QB-01 thu tu Q bang du, khong trung", new HashSet<string>(ord).Count == ord.Count && ord.Count >= 4, true);
            EQ("GUI-IDLE-01 cho hop le", Call("IsIdleWhitelisted", "QB_CHO_MON_5"), true);
            EQ("GUI-IDLE-02 trong cho kem viec khac", Call("IsIdleWhitelisted", "TT_DOI_30s+KNS_DI"), false);
            EQ("GUI-IDLE-03 dang danh", Call("IsIdleWhitelisted", "SM_DANH"), false);
            EQ("GUI-STOP-01 xong viec khong bao loi", Call("ShouldReportModuleStop", "QB_XONG"), false);
            EQ("GUI-STOP-02 dung vi loi thi bao", Call("ShouldReportModuleStop", "QB_DUNG_CHET"), true);
            string today = DateTime.Now.ToString("yyyy-MM-dd");
            object[] q = { new Dictionary<string, string> { { "Q12Dem", today + "|3|-1|x" } }, 0, 0, 0 };
            typeof(MainForm).GetMethod("ParseQ12Dem", BF).Invoke(null, q);
            EQ("GUI-Q12-01 dem hom nay, so am ve 0", q[1] + "," + q[2] + "," + q[3], "3,0,0");
            q = new object[] { new Dictionary<string, string> { { "Q12Dem", "2020-01-01|3|3|3" } }, 0, 0, 0 };
            typeof(MainForm).GetMethod("ParseQ12Dem", BF).Invoke(null, q);
            EQ("GUI-Q12-02 sang ngay moi ve 0", q[1] + "," + q[2] + "," + q[3], "0,0,0");
        }

        static void TestTables()
        {
            string[][] cap = { new[] { "AcBaPhaiItems", "AcBaPhaiMap" }, new[] { "AcTacMapItems", "AcTacMapIds" } };
            foreach (string[] c in cap)
            {
                var a = (string[])typeof(MainForm).GetField(c[0], BF).GetValue(null);
                var b = (int[])typeof(MainForm).GetField(c[1], BF).GetValue(null);
                EQ("GUI-TAB-01 " + c[0] + " khop so dong", a.Length, b.Length);
            }
        }

        static void TestErrorLog()
        {
            string dir = Path.Combine(_tmp, "logs");
            DateTime t = new DateTime(2026, 12, 27, 10, 0, 0);
            ErrorLog.LogDir = dir;
            ErrorLog.NhanFile = Path.Combine(_tmp, "nhan.txt");
            ErrorLog.Clock = () => t;
            string f = Path.Combine(dir, "Loi_2026-12-27.log");
            Func<string> read = () => File.Exists(f) ? File.ReadAllText(f) : "";
            Func<string, string, int> dem = (s, k) => (s.Length - s.Replace(k, "").Length) / k.Length;
            Action<string> bao = ct => ErrorLog.Report(new ErrorInfo { Loai = "THU", NhanVat = "A", ChiTiet = ct });
            bao("loi 1 tai C:\\Users\\nguoi_thu\\x");
            bao("loi 2 tai C:\\Users\\nguoi_thu\\x");
            EQ("GUI-ERR-01 gop loi giong nhau (khac so)", dem(read(), "=== LOI"), 1);
            EQ("GUI-ERR-02 che ten Windows", read().Contains("nguoi_thu"), false);
            t = t.AddMinutes(4.99); bao("loi 3 tai C:\\Users\\nguoi_thu\\x");
            EQ("GUI-ERR-03 truoc 5 phut van gop", dem(read(), "=== LOI"), 1);
            t = t.AddMinutes(0.02); bao("loi 4 tai C:\\Users\\nguoi_thu\\x");
            EQ("GUI-ERR-04 qua 5 phut ghi lai", dem(read(), "=== LOI"), 2);
            EQ("GUI-ERR-05 ghi so lan lap", read().Contains("(lặp 2 lần)"), true);
            string n = ErrorLog.NhanMay();
            EQ("GUI-ERR-06 nhan may giu nguyen", n.Length == 8 && File.ReadAllText(ErrorLog.NhanFile) == n, true);
            string cu = Path.Combine(dir, "Auto_2026-12-01.log"), la = Path.Combine(dir, "khac.txt");
            File.WriteAllText(cu, "x"); File.SetLastWriteTime(cu, t.AddDays(-8));
            File.WriteAllText(la, "x"); File.SetLastWriteTime(la, t.AddDays(-80));
            ErrorLog.Clean();
            EQ("GUI-ERR-07 xoa log cu hon 7 ngay", File.Exists(cu), false);
            EQ("GUI-ERR-08 khong dong toi file khac", File.Exists(la) && File.Exists(f), true);
            ErrorLog.Clock = null;

            File.WriteAllText(Path.Combine(dir, "Auto_2026-12-27.log"), "Bắt đầu đăng nhập taikhoan99 (cụm 1). TAIKHOAN99 vào. xtaikhoan99x\r\nC:\\Users\\nguoi_thu\\a nguoi_thu");
            File.WriteAllText(Path.Combine(dir, "Auto_2026-12-20.log"), "cu");
            string zip = LogPacker.Pack(dir, Path.Combine(_tmp, "zip"), "Máy Đỏ", 1, "tt matkhau_khong_co", new[] { "nick_bi_mat" }, new DateTime(2026, 12, 27, 11, 0, 0), "nguoi_thu");
            string noi = ""; int so = 0;
            using (var z = new ZipArchive(File.OpenRead(zip)))
                foreach (var en in z.Entries) { so++; using (var r = new StreamReader(en.Open(), Encoding.UTF8)) noi += r.ReadToEnd() + "\n"; }
            EQ("GUI-PACK-01 ten file bo dau", Path.GetFileName(zip), "LOG_May_Do_20261227-110000.zip");
            EQ("GUI-PACK-02 chi lay log trong han", so, 3);
            EQ("GUI-PACK-03 che tai khoan (hoa/thuong)", noi.Contains("đăng nhập taikhoan99") || noi.Contains("TAIKHOAN99"), false);
            EQ("GUI-PACK-04 che ten Windows", noi.Contains("nguoi_thu"), false);
        }

        static void TestLogin(string gameDir)
        {
            string enc = LoginProfileStore.Protect("mk-thu-1");
            EQ("GUI-ACC-01 ma hoa DPAPI", enc.Contains("mk-thu-1"), false);
            EQ("GUI-ACC-02 giai lai", LoginProfileStore.Unprotect(enc), "mk-thu-1");
            EQ("GUI-ACC-03 du lieu hong tra null", LoginProfileStore.Unprotect("abcd"), null);
            LoginProfileStore.Save(new List<LoginProfile> { new LoginProfile { Name = "Đội 1\r\n[x]", User = "u", PassEnc = enc, RoleIndex = 2, AutoRelog = true } });
            var l = LoginProfileStore.Load();
            EQ("GUI-ACC-04 luu roi doc, khong bi chen dong", l.Count == 1 && l[0].RoleIndex == 2 && l[0].AutoRelog && l[0].User == "u" && l[0].PassEnc == enc, true);
            EQ("GUI-ACC-05 file khong co mat khau tho", File.ReadAllText(LoginProfileStore.FilePath).Contains("mk-thu-1"), false);
            EQ("GUI-DIR-01 bo BinRelease", GameFolder.Root("D:\\Game\\BinRelease\\"), "D:\\Game");
            var fatal = typeof(GLoginManager).GetMethod("IsFatalMessage", BF);
            EQ("GUI-ACC-06 sai mat khau thi dung han", fatal.Invoke(null, new object[] { "Sai mật khẩu" }), true);
            EQ("GUI-ACC-07 may chu day thi thu lai", fatal.Invoke(null, new object[] { "Máy chủ đầy" }), false);
            string g = Path.Combine(_tmp, "game"), p = Path.Combine(g, "_Patch_");
            Directory.CreateDirectory(p);
            File.WriteAllBytes(Path.Combine(p, "LoginServer.txt"), new VisciiEncoding().GetBytes("[REGION1]\r\nNAME=Cụm Một\r\n[Login0]\r\nNAME=Sói\r\nBELONG=1\r\n[Login1]\r\nNAME=La\r\nBELONG=9\r\n"));
            var a = GameFolder.ReadServers(g);
            EQ("GUI-SRV-01 doc cum va may chu", a.Count == 1 && a[0].Name == "Cụm Một" && a[0].Servers.Count == 1 && a[0].Servers[0] == "Sói", true);
            if (gameDir != null) EQ("GUI-SRV-02 file that cua game co may chu", GameFolder.ReadServers(gameDir).Exists(x => x.Servers.Count > 0), true);
        }

        // Cấu hình GUI -> lệnh Lua: ghi ra file để LuaHost chạy và so từng giá trị.
        static void TestConfig(string luaDir)
        {
            Type tc = typeof(MainForm).GetNestedType("AccountRuntimeConfig", BF);
            object cfg = Activator.CreateInstance(tc, true);
            foreach (FieldInfo f in tc.GetFields(BF))
            {
                if (f.FieldType == typeof(bool)) f.SetValue(cfg, true);
                else if (f.FieldType == typeof(string)) f.SetValue(cfg, "Q\"\\ấ");
            }
            tc.GetField("QBOrder", BF).SetValue(cfg, "");
            tc.GetField("CDPrescr", BF).SetValue(cfg, 0);
            var rec = typeof(MainForm).GetField("_cdRecipes", BF);
            rec.SetValue(Form, Activator.CreateInstance(rec.FieldType));
            string on = (string)Call("BuildModuleConfigLua", cfg);
            foreach (FieldInfo f in tc.GetFields(BF)) if (f.FieldType == typeof(bool)) f.SetValue(cfg, false);
            string off = (string)Call("BuildModuleConfigLua", cfg);
            var game = new VisciiEncoding();
            File.WriteAllBytes(Path.Combine(_tmp, "cfg_bat.lua"), game.GetBytes(on));
            File.WriteAllBytes(Path.Combine(_tmp, "cfg_tat.lua"), game.GetBytes(off));
            EQ("GUI-CFG-01 lenh cau hinh vua vung nho chung (32760 byte)", on.Length < 32760 && off.Length < 32760, true);
        }

        static void TestBuff01()
        {
            var info = MainForm.ParseSkillInfo("422~BUFF~1620~~|241~BUFF~300~~|412~THE~0~~Diệt Kiếm Thức|416~THE~0~~Tuyệt Kiếm Thức|442~THE~0~~Thuỷ Độn|446~THE~0~~Mộc Độn|401~DANH~0~~|410~BIDONG~0~~|407~HOI~0~~|447~LA~0~~");
            EQ("GUI-BF-01 parse skillInfo du 10 chieu", info.Count, 10);
            EQ("GUI-BF-02 format 27 phut", MainForm.FormatBuffDuration(new MainForm.SkillEntry { Key = "S:422", DelaySec = 0 }, info["S:422"]), "27 phút");
            EQ("GUI-BF-03 format 5 phut", MainForm.FormatBuffDuration(new MainForm.SkillEntry { Key = "S:241", DelaySec = 0 }, info["S:241"]), "5 phút");
            EQ("GUI-BF-04 format Khong han", MainForm.FormatBuffDuration(new MainForm.SkillEntry { Key = "S:412", DelaySec = 0 }, info["S:412"]), "Không hạn");
            EQ("GUI-BF-05 format tu dat", MainForm.FormatBuffDuration(new MainForm.SkillEntry { Key = "S:422", DelaySec = 120 }, info["S:422"]), "120 s (tự đặt)");

            // Chon hien/an trong khung danh
            EQ("GUI-BF-06 khung danh hien DANH", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:401", Enabled = false }, info, false), true);
            EQ("GUI-BF-07 khung danh an BUFF chua tich", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:422", Enabled = false }, info, false), false);
            EQ("GUI-BF-08 khung danh van hien BUFF dang tich", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:422", Enabled = true }, info, false), true);
            EQ("GUI-BF-09 khung danh an BIDONG", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:410", Enabled = false }, info, false), false);
            EQ("GUI-BF-10 hien tat ca hien BIDONG", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:410", Enabled = false }, info, true), true);
            EQ("GUI-BF-11 chua co skillInfo hien het", MainForm.ShouldShowInAttackList(new MainForm.SkillEntry { Key = "S:410", Enabled = false }, new Dictionary<string, MainForm.SkillMeta>(), false), true);
            EQ("GUI-BF-12 buff picker chi lay BUFF/THE/LA/F", MainForm.ShouldShowInBuffPicker(new MainForm.SkillEntry { Key = "S:401" }, info) == false && MainForm.ShouldShowInBuffPicker(new MainForm.SkillEntry { Key = "S:422" }, info) && MainForm.ShouldShowInBuffPicker(new MainForm.SkillEntry { Key = "F:1" }, info), true);

            // Giu muc an khi luu / doi thu tu muc hien
            var all = new List<MainForm.SkillEntry>
            {
                new MainForm.SkillEntry { Enabled = true, Key = "S:401", DelaySec = 0, Name = "A" },
                new MainForm.SkillEntry { Enabled = false, Key = "S:422", DelaySec = 45, Name = "BuffAn" },
                new MainForm.SkillEntry { Enabled = false, Key = "S:447", DelaySec = 5, Name = "B" },
            };
            var visReordered = new List<MainForm.SkillEntry>
            {
                new MainForm.SkillEntry { Enabled = true, Key = "S:447", DelaySec = 5, Name = "B" },
                new MainForm.SkillEntry { Enabled = true, Key = "S:401", DelaySec = 0, Name = "A" },
            };
            var merged = MainForm.MergeAttackSkillsWithHidden(all, visReordered);
            EQ("GUI-BF-13 giu nguyen muc an khi luu va doi thu tu", merged.Count == 3 && merged[0].Key == "S:447" && merged[1].Key == "S:422" && merged[1].DelaySec == 45 && merged[2].Key == "S:401", true);

            // Loai tru the (chuan hoa Thuy/Thuỷ)
            var buffs = new List<MainForm.SkillEntry>
            {
                new MainForm.SkillEntry { Enabled = true, Key = "S:442", DelaySec = 0, Name = "Mộc Độn" },
                new MainForm.SkillEntry { Enabled = true, Key = "S:446", DelaySec = 0, Name = "Thủy Độn" },
            };
            var cuaMinh = MainForm.MergeBuffTicks(
                new List<MainForm.SkillEntry> { new MainForm.SkillEntry { Key = "S:241" }, new MainForm.SkillEntry { Key = "S:446", Enabled = true } },
                new List<MainForm.SkillEntry> { new MainForm.SkillEntry { Key = "S:241", Enabled = true, DelaySec = 9 }, new MainForm.SkillEntry { Key = "S:412", Enabled = true } });
            EQ("GUI-BUFF-20 chon nhieu nhan vat khong chep chieu phai khac", cuaMinh.Count, 2);
            EQ("GUI-BUFF-21 chi chep dau tich chieu cung co", cuaMinh[0].Enabled && cuaMinh[0].DelaySec == 9 && cuaMinh[1].Enabled, true);
            MainForm.ApplyTheExclusion(buffs, "S:442", info);
            EQ("GUI-BF-14 tich Moc Don tu bo tich Thuy Don", buffs[0].Enabled && !buffs[1].Enabled, true);
        }

        static void TestKeep01()
        {
            // Muc 1: whitelist dung im + doc n tu trang thai cho thu lai + bao dong 1 lan/dot khi n>=3
            EQ("GUI-K01-01 whitelist QB_CHO_THU_LAI_", Call("IsIdleWhitelisted", "QB_CHO_THU_LAI_1_59s"), true);
            EQ("GUI-K01-02 whitelist SM_CHO_THU_LAI_", Call("IsIdleWhitelisted", "SM_CHO_THU_LAI_3_299s"), true);

            string mod;
            int n;
            EQ("GUI-K01-03 parse QB retry", MainForm.TryParseRetryWaitStatus("QB_CHO_THU_LAI_3_59s", out mod, out n) && mod == "QB" && n == 3, true);
            EQ("GUI-K01-04 parse SM retry", MainForm.TryParseRetryWaitStatus("SM_CHO_THU_LAI_12_300s", out mod, out n) && mod == "SM" && n == 12, true);
            EQ("GUI-K01-05 khong nhan trang thai khac", MainForm.TryParseRetryWaitStatus("QB_CHO_NHAN_LAI_30s", out mod, out n), false);
            EQ("GUI-K01-06 khong nhan n<=0", MainForm.TryParseRetryWaitStatus("QB_CHO_THU_LAI_0_60s", out mod, out n), false);
            EQ("GUI-K01-07 DEAD_CHO_XAC_NHAN khong la retry", MainForm.TryParseRetryWaitStatus("DEAD_CHO_XAC_NHAN", out mod, out n), false);

            int lastN = 0;
            bool alarmed = false;
            EQ("GUI-K01-08 n=1 chua bao", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_1_59s", "QB", ref lastN, ref alarmed), false);
            EQ("GUI-K01-09 n=2 chua bao", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_2_119s", "QB", ref lastN, ref alarmed), false);
            EQ("GUI-K01-10 n=3 bao 1 lan", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed), true);
            EQ("GUI-K01-11 n=3 dem lui khong bao lap", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_3_298s", "QB", ref lastN, ref alarmed), false);
            EQ("GUI-K01-12 n=4 cung dot khong bao lap", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_4_299s", "QB", ref lastN, ref alarmed), false);
            EQ("GUI-K01-13 n nho lai reset dot", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_1_59s", "QB", ref lastN, ref alarmed) == false && !alarmed && lastN == 1, true);
            EQ("GUI-K01-14 dot sau n=3 bao lai", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed), true);
            EQ("GUI-K01-15 trang thai thuong khong xoa dot", MainForm.UpdateRetryWaitAlarmState("QB_XayDung_DI", "QB", ref lastN, ref alarmed) == false && alarmed && lastN == 3, true);
            EQ("GUI-K01-16 sau trang thai thuong n=4 khong bao", MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_4_299s", "QB", ref lastN, ref alarmed) == false && alarmed && lastN == 4, true);
            EQ("GUI-K01-16b trang thai thuong -> n=5 khong bao", MainForm.UpdateRetryWaitAlarmState("QB_DI_TRA", "QB", ref lastN, ref alarmed) == false && MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_5_299s", "QB", ref lastN, ref alarmed) == false && alarmed && lastN == 5, true);
            EQ("GUI-K01-16c sau 5 -> 1 -> 2 -> 3 bao lai",
                MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_1_59s", "QB", ref lastN, ref alarmed) == false && !alarmed && lastN == 1
                && MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_2_119s", "QB", ref lastN, ref alarmed) == false && !alarmed && lastN == 2
                && MainForm.UpdateRetryWaitAlarmState("QB_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed) == true && alarmed && lastN == 3, true);
            EQ("GUI-K01-17 module khac khong bao nham va khong xoa QB", MainForm.UpdateRetryWaitAlarmState("SM_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed) == false && lastN == 3 && alarmed, true);
            EQ("GUI-K01-17b bo tick xoa trang thai, tick lai n=3 bao lai",
                MainForm.UpdateRetryWaitAlarmState(false, "QB_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed) == false && lastN == 0 && !alarmed
                && MainForm.UpdateRetryWaitAlarmState(true, "QB_CHO_THU_LAI_3_299s", "QB", ref lastN, ref alarmed) == true && lastN == 3 && alarmed, true);
            int smLastN = 0;
            bool smAlarmed = false;
            EQ("GUI-K01-17c SM 3 -> thuong -> 4 khong bao -> bo tick -> tick lai -> 3 bao",
                MainForm.UpdateRetryWaitAlarmState(true, "SM_CHO_THU_LAI_3_299s", "SM", ref smLastN, ref smAlarmed) == true
                && MainForm.UpdateRetryWaitAlarmState(true, "SM_NHAN_Q", "SM", ref smLastN, ref smAlarmed) == false && smLastN == 3 && smAlarmed
                && MainForm.UpdateRetryWaitAlarmState(true, "SM_CHO_THU_LAI_4_299s", "SM", ref smLastN, ref smAlarmed) == false && smLastN == 4 && smAlarmed
                && MainForm.UpdateRetryWaitAlarmState(false, "SM_NHAN_Q", "SM", ref smLastN, ref smAlarmed) == false && smLastN == 0 && !smAlarmed
                && MainForm.UpdateRetryWaitAlarmState(true, "SM_CHO_THU_LAI_3_299s", "SM", ref smLastN, ref smAlarmed) == true && smLastN == 3 && smAlarmed, true);

            // Muc 6: chet lien tuc >= 3s
            DateTime t0 = new DateTime(2026, 12, 30, 8, 0, 0);
            DateTime deadSince = DateTime.MinValue;
            EQ("GUI-K01-18 moi chet 0s chua xac nhan", MainForm.IsDeadConfirmed(true, t0, ref deadSince, 3.0), false);
            EQ("GUI-K01-19 chet 1s chua xac nhan", MainForm.IsDeadConfirmed(true, t0.AddSeconds(1.0), ref deadSince, 3.0), false);
            EQ("GUI-K01-20 chet 2.9s chua xac nhan", MainForm.IsDeadConfirmed(true, t0.AddSeconds(2.9), ref deadSince, 3.0), false);
            EQ("GUI-K01-21 chet 3.0s xac nhan", MainForm.IsDeadConfirmed(true, t0.AddSeconds(3.0), ref deadSince, 3.0), true);
            EQ("GUI-K01-22 song lai xoa moc chet", MainForm.IsDeadConfirmed(false, t0.AddSeconds(3.5), ref deadSince, 3.0) == false && deadSince == DateTime.MinValue, true);
            MainForm.IsDeadConfirmed(true, t0.AddSeconds(10.0), ref deadSince, 3.0);
            EQ("GUI-K01-23 dong ho quay lui khong xac nhan nham", MainForm.IsDeadConfirmed(true, t0.AddSeconds(9.0), ref deadSince, 3.0) == false && deadSince == t0.AddSeconds(9.0), true);

            // Muc 12: huy hen dong game xong ngay khi con module bat, khong huy ly do khac
            EQ("GUI-K01-24 xong ngay + con module bat -> huy", MainForm.ShouldCancelSoftExit("XONG_NGAY", true), true);
            EQ("GUI-K01-25 xong ngay + khong con module -> khong huy", MainForm.ShouldCancelSoftExit("XONG_NGAY", false), false);
            EQ("GUI-K01-26 ly do khac + con module -> khong huy", MainForm.ShouldCancelSoftExit("HET_GIO", true), false);
            EQ("GUI-K01-27 ly do rong -> khong huy", MainForm.ShouldCancelSoftExit("", true), false);

            // Muc 13: dinh dang log doi o module
            EQ("GUI-K01-28 log nguoi dung bat", MainForm.FormatModuleToggleLog("NV1", "Q bang hội", true, "người dùng", null), "[NV1] Ô module Q bang hội: BẬT (nguồn: người dùng).");
            EQ("GUI-K01-29 log Auto tat co ly do", MainForm.FormatModuleToggleLog("NV1", "Quest Sư Môn", false, "Auto", "SM_DUNG_HET_LUOT_NGAY"), "[NV1] Ô module Quest Sư Môn: TẮT (nguồn: Auto - SM_DUNG_HET_LUOT_NGAY).");
            EQ("GUI-K01-30 log chep cau hinh", MainForm.FormatModuleToggleLog("NV2", "Q bang hội", true, "người dùng", "chép cấu hình từ NV1"), "[NV2] Ô module Q bang hội: BẬT (nguồn: người dùng - chép cấu hình từ NV1).");
        }

        static void TestHotkey01()
        {
            // Format / Parse di ve cho ca 14 phim mac dinh
            bool allRoundTrip = true;
            var ids = new HashSet<int>();
            var combos = new HashSet<int>();
            var gameKeys = Hotkeys.PhimGameCoDinh();
            bool anyGameHit = false;
            for (int i = 0; i < Hotkeys.Defs.Length; i++)
            {
                var d = Hotkeys.Defs[i];
                ids.Add(d.Id);
                combos.Add(d.PhimMacDinh);
                if (gameKeys.Contains(d.PhimMacDinh)) anyGameHit = true;
                string txt = Hotkeys.FormatCombo(d.PhimMacDinh);
                if (Hotkeys.ParseCombo(txt) != d.PhimMacDinh) allRoundTrip = false;
            }
            EQ("GUI-HK-01 format/parse di ve du 14 phim", allRoundTrip, true);
            EQ("GUI-HK-02 parse sai tra 0 va FromWinFormsKeys",
                Hotkeys.ParseCombo("") == 0 && Hotkeys.ParseCombo("Ctrl+") == 0 && Hotkeys.ParseCombo("X+Y") == 0
                && Hotkeys.FromWinFormsKeys(Keys.Control | Keys.Shift | Keys.Z) == (Hotkeys.MOD_CTRL | Hotkeys.MOD_SHIFT | 'Z'), true);
            EQ("GUI-HK-03 bang mac dinh 14 dong khong trung va khong trung phim game",
                Hotkeys.Defs.Length == 14 && ids.Count == 14 && combos.Count == 14 && !anyGameHit, true);

            var tbl = new HotkeyTable();
            EQ("GUI-HK-04 tu choi chi co phim phu",
                Hotkeys.KiemTraPhim(Hotkeys.MOD_CTRL | 0x11, Hotkeys.ID_SKILL, tbl, gameKeys) != null, true);
            EQ("GUI-HK-05 tu choi khong Ctrl/Alt ngoai danh sach rieng",
                Hotkeys.KiemTraPhim('A', Hotkeys.ID_SKILL, tbl, gameKeys) != null
                && Hotkeys.KiemTraPhim(Hotkeys.MOD_SHIFT | 'A', Hotkeys.ID_SKILL, tbl, gameKeys) != null
                && Hotkeys.KiemTraPhim(0x70, Hotkeys.ID_SKILL, tbl, gameKeys) != null, true);
            EQ("GUI-HK-06 cho phep Home va Shift+End",
                Hotkeys.KiemTraPhim(0x24, Hotkeys.ID_SKILL, tbl, gameKeys) == null
                && Hotkeys.KiemTraPhim(Hotkeys.MOD_SHIFT | 0x23, Hotkeys.ID_SKILL, tbl, gameKeys) == null, true);

            tbl.GetRow(Hotkeys.ID_NHAT_DO).Bat = false;
            string dupErr = Hotkeys.KiemTraPhim(Hotkeys.MOD_CTRL | 'G', Hotkeys.ID_SKILL, tbl, gameKeys);
            EQ("GUI-HK-07 tu choi trung dong khac ke ca bo tich va neu ten",
                dupErr != null && dupErr.Contains("nhặt đồ"), true);

            var acce = Hotkeys.DocAcceCustom("key1=131121\r\nkey2=0\r\nkey1=abc\r\nkey2=65601\r\nother=999\r\n");
            var mergedGame = new HashSet<int>(gameKeys);
            foreach (int k in acce) mergedGame.Add(k);
            EQ("GUI-HK-08 tu choi trung phim game co dinh va Acce_Custom",
                Hotkeys.KiemTraPhim(Hotkeys.MOD_ALT | 'A', Hotkeys.ID_SKILL, tbl, mergedGame) != null
                && Hotkeys.KiemTraPhim(Hotkeys.MOD_CTRL | '1', Hotkeys.ID_SKILL, tbl, mergedGame) != null
                && Hotkeys.KiemTraPhim(Hotkeys.MOD_CTRL | 'A', Hotkeys.ID_SKILL, tbl, mergedGame) != null, true);

            int[] sysKeys =
            {
                Hotkeys.MOD_ALT | 0x73,                 // Alt+F4
                Hotkeys.MOD_ALT | 0x09,                 // Alt+Tab
                Hotkeys.MOD_ALT | 0x1B,                 // Alt+Esc
                Hotkeys.MOD_ALT | 0x20,                 // Alt+Space
                Hotkeys.MOD_CTRL | 0x1B,                // Ctrl+Esc
                Hotkeys.MOD_CTRL | Hotkeys.MOD_ALT | 0x2E // Ctrl+Alt+Delete
            };
            bool allSysBlocked = true;
            for (int i = 0; i < sysKeys.Length; i++)
                if (Hotkeys.KiemTraPhim(sysKeys[i], Hotkeys.ID_SKILL, tbl, gameKeys) == null) allSysBlocked = false;
            EQ("GUI-HK-09 tu choi 6 phim he thong Windows", allSysBlocked, true);
            EQ("GUI-HK-10 DocAcceCustom doc 131121=Alt+1 va bo 0/hong",
                acce.Count == 2 && acce.Contains(Hotkeys.MOD_ALT | '1') && acce.Contains(Hotkeys.MOD_CTRL | 'A'), true);

            // Ini: trong / hop le / hong / trung
            var t1 = new HotkeyTable();
            t1.LoadIni(null);
            EQ("GUI-HK-11 ini trong dung mac dinh",
                t1.BatChung && t1.HienCot && !t1.DoPhim && t1.GetRow(Hotkeys.ID_SKILL).Combo == (Hotkeys.MOD_CTRL | 'K'), true);
            t1.LoadIni(new Dictionary<string, string>
            {
                { "hk.on", "0" }, { "hk.cot", "0" }, { "hk.do", "1" },
                { "hk.skill", "0|Ctrl+J" }
            });
            EQ("GUI-HK-12 ini hop le giu co va phim doi",
                !t1.BatChung && !t1.HienCot && t1.DoPhim
                && !t1.GetRow(Hotkeys.ID_SKILL).Bat && t1.GetRow(Hotkeys.ID_SKILL).Combo == (Hotkeys.MOD_CTRL | 'J'), true);
            t1.LoadIni(new Dictionary<string, string> { { "hk.skill", "1|PHIM_HONG" } });
            EQ("GUI-HK-13 ini hong quay ve mac dinh dong do",
                t1.GetRow(Hotkeys.ID_SKILL).Bat && t1.GetRow(Hotkeys.ID_SKILL).Combo == (Hotkeys.MOD_CTRL | 'K'), true);
            t1.LoadIni(new Dictionary<string, string>
            {
                { "hk.skill", "1|Ctrl+J" },
                { "hk.nhat_do", "1|Ctrl+J" }
            });
            EQ("GUI-HK-14 ini trung phim giu dong truoc bo tich dong sau",
                t1.GetRow(Hotkeys.ID_SKILL).Bat && !t1.GetRow(Hotkeys.ID_NHAT_DO).Bat, true);

            // ChongLap
            var cl = new ChongLap(250);
            EQ("GUI-HK-15 ChongLap chan trong 249ms", cl.Nhan(3, 100, 1000) && !cl.Nhan(3, 100, 1249), true);
            EQ("GUI-HK-16 ChongLap nhan lai tai 250ms", cl.Nhan(3, 100, 1250), true);
            EQ("GUI-HK-17 ChongLap khac id hoac khac pid khong chan",
                cl.Nhan(4, 100, 1260) && cl.Nhan(3, 200, 1260), true);
            int wrapBase = int.MaxValue - 100;
            int wrap249 = unchecked(wrapBase + 249);
            int wrap250 = unchecked(wrapBase + 250);
            EQ("GUI-HK-18 ChongLap TickCount quay vong",
                cl.Nhan(5, 300, wrapBase) && !cl.Nhan(5, 300, wrap249) && cl.Nhan(5, 300, wrap250), true);

            // PauseAll
            var p1 = Hotkeys.PauseAll(new[]
            {
                new KeyValuePair<int, bool>(1, true),
                new KeyValuePair<int, bool>(2, false),
                new KeyValuePair<int, bool>(3, true)
            }, new List<int>());
            EQ("GUI-HK-19 PauseAll dung acc dang chay va nho dung danh sach",
                p1.ToStop.Count == 2 && p1.ToStop[0] == 1 && p1.ToStop[1] == 3
                && p1.NewRemembered.Count == 2 && p1.ToStart.Count == 0, true);
            var p2 = Hotkeys.PauseAll(new[]
            {
                new KeyValuePair<int, bool>(1, false),
                new KeyValuePair<int, bool>(2, false)
            }, p1.NewRemembered);
            EQ("GUI-HK-20 PauseAll bat lai acc nho con ton tai va xoa nho",
                p2.ToStart.Count == 1 && p2.ToStart[0] == 1 && p2.NewRemembered.Count == 0, true);
            var p3 = Hotkeys.PauseAll(new[] { new KeyValuePair<int, bool>(1, false) }, p2.NewRemembered);
            EQ("GUI-HK-21 PauseAll khong nho gi thi khong lam gi",
                p3.ToStart.Count == 0 && p3.ToStop.Count == 0, true);

            // TheoKey
            var tk1 = Hotkeys.TheoKey(false, new[]
            {
                new TheoKeyAccState { Pid = 1, CurrentMode = "gom", SavedPrevMode = "" },
                new TheoKeyAccState { Pid = 2, CurrentMode = "key", SavedPrevMode = "ten" }
            });
            EQ("GUI-HK-22 TheoKey bat sang Key, giu gia tri nho cua acc da o Key",
                tk1.TurningOnKey && tk1.Updates.Count == 2
                && tk1.Updates[0].NewMode == "key" && tk1.Updates[0].NewSavedPrevMode == "gom"
                && tk1.Updates[1].NewMode == "key" && tk1.Updates[1].NewSavedPrevMode == "ten", true);
            var tk2 = Hotkeys.TheoKey(true, new[]
            {
                new TheoKeyAccState { Pid = 1, CurrentMode = "key", SavedPrevMode = "gom" },
                new TheoKeyAccState { Pid = 2, CurrentMode = "key", SavedPrevMode = "" }
            });
            EQ("GUI-HK-23 TheoKey tat ve che do cu hoac 11",
                !tk2.TurningOnKey && tk2.Updates.Count == 2
                && tk2.Updates[0].NewMode == "gom" && tk2.Updates[0].NewSavedPrevMode == ""
                && tk2.Updates[1].NewMode == "11" && tk2.Updates[1].NewSavedPrevMode == "", true);
            var tk3 = Hotkeys.TheoKey(true, new[]
            {
                new TheoKeyAccState { Pid = 1, CurrentMode = "key", SavedPrevMode = "ten" },
                new TheoKeyAccState { Pid = 2, CurrentMode = "gom", SavedPrevMode = "11" }
            });
            EQ("GUI-HK-23b TheoKey tat Key giu nguyen acc khong o Key",
                !tk3.TurningOnKey && tk3.Updates.Count == 1
                && tk3.Updates[0].Pid == 1 && tk3.Updates[0].NewMode == "ten" && tk3.Updates[0].NewSavedPrevMode == "", true);

            // ChonDuong
            EQ("GUI-HK-24 ChonDuong CORE khi coreMoi va keySeen>0",
                Hotkeys.ChonDuong(true, 1) == "CORE"
                && Hotkeys.ChonDuong(true, 0) == "DU_PHONG"
                && Hotkeys.ChonDuong(false, 5) == "DU_PHONG", true);
        }

        static void TestHotkeyMainForm()
        {
            ErrorLog.LogDir = Path.Combine(_tmp, "logs_hk");
            string iniPath = Path.Combine(_tmp, "hk_test.ini");
            if (File.Exists(iniPath)) File.Delete(iniPath);

            using (var f = new MainForm(iniPath))
            {
                var accounts = (List<AccountContext>)typeof(MainForm).GetField("_accounts", BF).GetValue(f);
                var lvChars = (ListView)typeof(MainForm).GetField("_lvChars", BF).GetValue(f);
                var controlKeys = (Dictionary<Control, string>)typeof(MainForm).GetField("_controlKeys", BF).GetValue(f);
                var cboxSkill = (CheckBox)typeof(MainForm).GetField("_cboxSkillOnOff", BF).GetValue(f);
                var cboxTheoSau = (CheckBox)typeof(MainForm).GetField("_cboxTheoSau", BF).GetValue(f);
                var chkTuTheo = (CheckBox)typeof(MainForm).GetField("_chkTuTheo", BF).GetValue(f);
                var numGroup = (NumericUpDown)typeof(MainForm).GetField("_numGroup", BF).GetValue(f);
                var rdio11 = (RadioButton)typeof(MainForm).GetField("_rdio11", BF).GetValue(f);
                var rdioGom = (RadioButton)typeof(MainForm).GetField("_rdioGom", BF).GetValue(f);
                var rdioKey = (RadioButton)typeof(MainForm).GetField("_rdioKey", BF).GetValue(f);
                var rdioTen = (RadioButton)typeof(MainForm).GetField("_rdioTen", BF).GetValue(f);
                var resetDef = typeof(MainForm).GetMethod("ResetToDefaults", BF);
                var applyUi = typeof(MainForm).GetMethod("ApplyAccountToUi", BF);

                Func<int, string, int, AccountContext> makeAcc = (pid, name, grp) =>
                {
                    var a = new AccountContext(pid) { CharName = name, ProfileCharName = name, HasLoadedSavedProfile = true, IsAutoEnabled = true };
                    resetDef.Invoke(f, new object[] { a, true });
                    a.Settings[controlKeys[numGroup]] = grp.ToString();
                    accounts.Add(a);
                    var it = new ListViewItem(name) { Checked = true, Tag = pid };
                    lvChars.Items.Add(it);
                    return a;
                };

                var a1 = makeAcc(101, "NV1", 1);
                var a2 = makeAcc(102, "NV2", 1);
                var a3 = makeAcc(103, "NV3", 2);
                typeof(MainForm).GetField("_selectedPid", BF).SetValue(f, 101);
                applyUi.Invoke(f, new object[] { a1 });

                // Bam Ctrl+K cho NV2 khi ActiveAccount la NV1 -> chi NV2 doi, NV1 va o man hinh giu nguyen
                f.ExecuteHotkeyAction(Hotkeys.ID_SKILL, 102);
                string kSkill = controlKeys[cboxSkill];
                EQ("GUI-HK-25 bam phim cho acc khac ActiveAccount khong doi man hinh",
                    a2.Settings[kSkill] == "0" && a1.Settings[kSkill] == "1" && cboxSkill.Checked, true);

                // Bam Ctrl+K cho NV1 (ActiveAccount) -> o man hinh doi theo
                f.ExecuteHotkeyAction(Hotkeys.ID_SKILL, 101);
                EQ("GUI-HK-26 bam phim cho ActiveAccount doi ca o man hinh",
                    a1.Settings[kSkill] == "0" && !cboxSkill.Checked, true);

                // Bam Ctrl+Shift+F (theo_sau) cho NV2 (nhom 1) -> ca NV1 va NV2 bat, NV3 nhom 2 giu nguyen
                f.ExecuteHotkeyAction(Hotkeys.ID_THEO_SAU, 102);
                string kTheo = controlKeys[cboxTheoSau];
                EQ("GUI-HK-27 phim nhom chi ap dung dung nhom va cap nhat chkTuTheo",
                    a1.Settings[kTheo] == "1" && a2.Settings[kTheo] == "1" && a3.Settings[kTheo] == "0"
                    && cboxTheoSau.Checked && chkTuTheo.Checked, true);

                // PauseAll tren MainForm: a2 tam dung san, a1 va a3 dang chay -> dung 2 acc, bam lai bat dung 2 acc do
                a2.IsAutoEnabled = false;
                f.ExecuteHotkeyAction(Hotkeys.ID_DUNG_HET, 101);
                bool pausedOk = !a1.IsAutoEnabled && !a2.IsAutoEnabled && !a3.IsAutoEnabled;
                f.ExecuteHotkeyAction(Hotkeys.ID_DUNG_HET, 101);
                bool resumedOk = a1.IsAutoEnabled && !a2.IsAutoEnabled && a3.IsAutoEnabled;
                EQ("GUI-HK-28 Pause nho dung danh sach dang chay", pausedOk && resumedOk, true);

                // Ctrl+Q (theo_key): NV1 o Gom, NV2 o Ten, NV3 nhom 2 o 1:1
                string k11 = controlKeys[rdio11], kGom = controlKeys[rdioGom], kKey = controlKeys[rdioKey], kTen = controlKeys[rdioTen];
                a1.Settings[k11] = "0"; a1.Settings[kGom] = "1"; a1.Settings[kKey] = "0"; a1.Settings[kTen] = "0";
                a2.Settings[k11] = "0"; a2.Settings[kGom] = "0"; a2.Settings[kKey] = "0"; a2.Settings[kTen] = "1";
                a3.Settings[k11] = "1"; a3.Settings[kGom] = "0"; a3.Settings[kKey] = "0"; a3.Settings[kTen] = "0";
                f.ExecuteHotkeyAction(Hotkeys.ID_THEO_KEY, 102);
                bool toKeyOk = a1.Settings[kKey] == "1" && a1.Settings[kGom] == "0"
                    && a2.Settings[kKey] == "1" && a2.Settings[kTen] == "0"
                    && a3.Settings[k11] == "1" && a3.Settings[kKey] == "0";
                f.ExecuteHotkeyAction(Hotkeys.ID_THEO_KEY, 101);
                bool backOk = a1.Settings[kGom] == "1" && a1.Settings[kKey] == "0"
                    && a2.Settings[kTen] == "1" && a2.Settings[kKey] == "0";
                EQ("GUI-HK-29 Ctrl+Q bat Key ca nhom roi tra che do cu", toKeyOk && backOk, true);

                // Luu/doc ini giu phim doi va khoa cu
                var hkTbl = (HotkeyTable)typeof(MainForm).GetField("_hotkeyTable", BF).GetValue(f);
                hkTbl.GetRow(Hotkeys.ID_SKILL).Combo = Hotkeys.MOD_CTRL | 'J';
                hkTbl.GetRow(Hotkeys.ID_SKILL).Bat = false;
                var groupKeys = (Dictionary<int, string>)typeof(MainForm).GetField("_groupKeys", BF).GetValue(f);
                groupKeys[1] = "NV1";
                typeof(MainForm).GetMethod("SaveSettings", BF).Invoke(f, null);

                // Kiem tra chieu rong khi dong / mo cot, ca luc thu gon
                hkTbl.HienCot = false;
                var relayout = typeof(MainForm).GetMethod("RelayoutForm", BF);
                var toggleCompact = typeof(MainForm).GetMethod("ToggleCompactMode", BF);
                relayout.Invoke(f, null);
                int wClosed = f.ClientSize.Width;
                hkTbl.HienCot = true;
                relayout.Invoke(f, null);
                int wOpen = f.ClientSize.Width;
                toggleCompact.Invoke(f, null);
                int wOpenCompact = f.ClientSize.Width;
                hkTbl.HienCot = false;
                relayout.Invoke(f, null);
                int wClosedCompact = f.ClientSize.Width;
                EQ("GUI-HK-32 rong 442 khi dong cot va rong hon khi mo ca luc thu gon",
                    wClosed == 442 && wClosedCompact == 442 && wOpen > 442 && wOpenCompact == wOpen, true);

                // O cua cot phim tat khong nam trong _controlKeys
                var pnlHk = (Panel)typeof(MainForm).GetField("_pnlHotkey", BF).GetValue(f);
                bool anyInKeys = controlKeys.ContainsKey(pnlHk);
                foreach (Control c in pnlHk.Controls)
                    if (controlKeys.ContainsKey(c)) anyInKeys = true;
                EQ("GUI-HK-33 o cua cot phim tat khong lot vao _controlKeys", !anyInKeys, true);

                // Doi phim qua ProcessCmdKey
                var fCapturing = typeof(MainForm).GetField("_hkCapturing", BF);
                var fCaptureId = typeof(MainForm).GetField("_hkCaptureId", BF);
                var fCaptureGame = typeof(MainForm).GetField("_hkCaptureGameKeys", BF);
                var mProcCmd = typeof(MainForm).GetMethod("ProcessCmdKey", BF | BindingFlags.DeclaredOnly);
                var gameKeys = Hotkeys.PhimGameCoDinh();
                Func<Keys, bool> sendCmd = keyData =>
                {
                    object[] args = new object[] { new Message(), keyData };
                    return (bool)mProcCmd.Invoke(f, args);
                };

                fCapturing.SetValue(f, true);
                fCaptureId.SetValue(f, Hotkeys.ID_NHAT_DO);
                fCaptureGame.SetValue(f, gameKeys);
                bool okValid = sendCmd(Keys.Control | Keys.L);
                EQ("GUI-HK-34 ProcessCmdKey phim hop le duoc luu vao bang",
                    okValid && hkTbl.GetRow(Hotkeys.ID_NHAT_DO).Combo == (Hotkeys.MOD_CTRL | 'L')
                    && !(bool)fCapturing.GetValue(f), true);

                fCapturing.SetValue(f, true);
                fCaptureId.SetValue(f, Hotkeys.ID_NHAT_DO);
                fCaptureGame.SetValue(f, gameKeys);
                bool okDup = sendCmd(Keys.Control | Keys.Q);
                EQ("GUI-HK-35 ProcessCmdKey phim trung dong khac khong doi bang",
                    okDup && hkTbl.GetRow(Hotkeys.ID_NHAT_DO).Combo == (Hotkeys.MOD_CTRL | 'L')
                    && (bool)fCapturing.GetValue(f), true);

                bool okGame = sendCmd(Keys.Alt | Keys.A);
                EQ("GUI-HK-36 ProcessCmdKey phim game khong doi bang",
                    okGame && hkTbl.GetRow(Hotkeys.ID_NHAT_DO).Combo == (Hotkeys.MOD_CTRL | 'L')
                    && (bool)fCapturing.GetValue(f), true);

                bool okEsc = sendCmd(Keys.Escape);
                EQ("GUI-HK-37 ProcessCmdKey Esc khong doi bang va thoat che do bat phim",
                    okEsc && hkTbl.GetRow(Hotkeys.ID_NHAT_DO).Combo == (Hotkeys.MOD_CTRL | 'L')
                    && !(bool)fCapturing.GetValue(f), true);

                // Dong [Hotkey] dung truoc moi [Char: trong file ini SaveSettings ghi ra
                string iniText = File.ReadAllText(iniPath, Encoding.UTF8);
                int idxHk = iniText.IndexOf("[Hotkey]", StringComparison.Ordinal);
                int idxChar = iniText.IndexOf("[Char:", StringComparison.Ordinal);
                EQ("GUI-HK-38 ini dong [Hotkey] dung truoc moi [Char:", idxHk >= 0 && idxChar > idxHk, true);
            }

            // Mo form moi doc lai ini vua luu
            using (var f2 = new MainForm(iniPath))
            {
                var hkTbl2 = (HotkeyTable)typeof(MainForm).GetField("_hotkeyTable", BF).GetValue(f2);
                var groupKeys2 = (Dictionary<int, string>)typeof(MainForm).GetField("_groupKeys", BF).GetValue(f2);
                var savedProfs = (Dictionary<string, Dictionary<string, string>>)typeof(MainForm).GetField("_savedCharProfiles", BF).GetValue(f2);
                EQ("GUI-HK-30 SaveSettings roi LoadSettings giu phim doi va khoa cu",
                    hkTbl2.GetRow(Hotkeys.ID_SKILL).Combo == (Hotkeys.MOD_CTRL | 'J')
                    && !hkTbl2.GetRow(Hotkeys.ID_SKILL).Bat
                    && groupKeys2.ContainsKey(1) && groupKeys2[1] == "NV1"
                    && savedProfs.ContainsKey("NV1"), true);
            }

            // Ini cu khong co [Hotkey]
            string oldIni = Path.Combine(_tmp, "hk_old.ini");
            File.WriteAllText(oldIni, "ini.version=2\r\ngroup.key.1=OldKey\r\n[Char:NV9]\r\nui.cboxSkillOnOff=0\r\n", Encoding.UTF8);
            using (var f3 = new MainForm(oldIni))
            {
                var hkTbl3 = (HotkeyTable)typeof(MainForm).GetField("_hotkeyTable", BF).GetValue(f3);
                var groupKeys3 = (Dictionary<int, string>)typeof(MainForm).GetField("_groupKeys", BF).GetValue(f3);
                EQ("GUI-HK-31 ini khong co [Hotkey] dung mac dinh va giu khoa cu",
                    hkTbl3.GetRow(Hotkeys.ID_SKILL).Combo == (Hotkeys.MOD_CTRL | 'K')
                    && hkTbl3.GetRow(Hotkeys.ID_SKILL).Bat
                    && groupKeys3.ContainsKey(1) && groupKeys3[1] == "OldKey", true);
            }
        }

        static void TestSeq01()
        {
            // B3: chuan hoa va chuyen vi tri order, viec nen khong vuot len
            var defOrd = MainForm.SeqOrderList(null);
            EQ("GUI-SEQ-01 SeqOrderList null tra du 12 viec dung thu tu mac dinh",
                defOrd.Count == 12 && defOrd[0] == "ATAB" && defOrd[9] == "CD" && defOrd[10] == "KNS" && defOrd[11] == "CP", true);

            var normOrd = MainForm.SeqOrderList("KNS, MA_LA, SM, CP, SM, QB");
            EQ("GUI-SEQ-02 SeqOrderList bo ma la, bo trung, day viec nen xuong cuoi",
                normOrd.Count == 12 && normOrd[0] == "SM" && normOrd[1] == "QB"
                && normOrd[10] == "KNS" && normOrd[11] == "CP"
                && new HashSet<string>(normOrd).Count == 12, true);

            string moved1 = MainForm.SeqMove("ATAB,KC,TC,QB,TN,SM,Q12,LT,BTD,CD,KNS,CP", "KC", -1);
            string moved2 = MainForm.SeqMove(moved1, "CP", -1);
            EQ("GUI-SEQ-03 SeqMove doi vi tri trong cung nhom thuong va nhom nen",
                moved1.StartsWith("KC,ATAB,", StringComparison.Ordinal)
                && moved2.EndsWith(",CP,KNS", StringComparison.Ordinal), true);

            string baseOrd = "ATAB,KC,TC,QB,TN,SM,Q12,LT,BTD,CD,KNS,CP";
            EQ("GUI-SEQ-04 SeqMove khong cho viec nen vuot len viec thuong hoac vuot bien",
                MainForm.SeqMove(baseOrd, "KNS", -1) == baseOrd
                && MainForm.SeqMove(baseOrd, "CD", +1) == baseOrd
                && MainForm.SeqMove(baseOrd, "ATAB", -1) == baseOrd
                && MainForm.SeqMove(baseOrd, "CP", +1) == baseOrd, true);

            // B4: BuildModuleConfigLua gui dung on/order, khong ghi de cur
            Type tc = typeof(MainForm).GetNestedType("AccountRuntimeConfig", BF);
            object cfg = Activator.CreateInstance(tc, true);
            tc.GetField("SeqOn", BF).SetValue(cfg, true);
            tc.GetField("SeqOrder", BF).SetValue(cfg, "SM,QB");
            var rec = typeof(MainForm).GetField("_cdRecipes", BF);
            rec.SetValue(Form, Activator.CreateInstance(rec.FieldType));
            string luaOn = (string)Call("BuildModuleConfigLua", cfg);
            EQ("GUI-SEQ-05 BuildModuleConfigLua gui Seq.on=true, Seq.order dung va khong ghi cur",
                luaOn.Contains("KL3DAuto.Seq.on = true")
                && luaOn.Contains("KL3DAuto.Seq.order = { \"SM\", \"QB\",")
                && !luaOn.Contains("KL3DAuto.Seq.cur"), true);

            tc.GetField("SeqOn", BF).SetValue(cfg, false);
            string luaOff = (string)Call("BuildModuleConfigLua", cfg);
            EQ("GUI-SEQ-06 BuildModuleConfigLua khi tat gui Seq.on=false",
                luaOff.Contains("KL3DAuto.Seq.on = false"), true);

            // B5: Xong / Loi / Cho / Dang lam / Khong tich (ca viec nhieu o)
            var reasons = new Dictionary<string, string>();
            EQ("GUI-SEQ-09 trang thai don o: Khong tich, Cho, Dang lam, Xong, Loi",
                MainForm.GetSeqJobStatus("SM", false, null, reasons) == "Không tích"
                && MainForm.GetSeqJobStatus("SM", true, "QB", reasons) == "Chờ"
                && MainForm.GetSeqJobStatus("SM", true, "SM", reasons) == "Đang làm"
                && MainForm.GetSeqJobStatus("SM", false, null, new Dictionary<string, string> { { "SM", "SM_DUNG_HET_LUOT_NGAY" } }) == "Xong"
                && MainForm.GetSeqJobStatus("SM", false, null, new Dictionary<string, string> { { "SM", "SM_DUNG_DU_VONG" } }) == "Xong"
                && MainForm.GetSeqJobStatus("CD", false, null, new Dictionary<string, string> { { "CD", "CD_XONG" } }) == "Xong"
                && MainForm.GetSeqJobStatus("TN", false, null, new Dictionary<string, string> { { "TN", "TN_XONG" } }) == "Xong"
                && MainForm.GetSeqJobStatus("QB", false, null, new Dictionary<string, string> { { "QB", "QB_DUNG_CHET" } }) == "Lỗi: QB_DUNG_CHET", true);

            var multiReasons = new Dictionary<string, string> { { "Q1", "đủ số vòng" }, { "Q3", "Q12_Q3_KHONG_RA_DUOC" } };
            bool multiWaitWhileChecked = MainForm.GetSeqJobStatus("Q12", true, null, multiReasons) == "Chờ";
            bool multiErrWhenAllOff = MainForm.GetSeqJobStatus("Q12", false, null, multiReasons) == "Lỗi: Q12_Q3_KHONG_RA_DUOC";
            multiReasons.Remove("Q3");
            bool multiDoneAfterClearErr = MainForm.GetSeqJobStatus("Q12", false, null, multiReasons) == "Xong";
            EQ("GUI-SEQ-10 viec nhieu o: con o tich van Cho, tat het co o Loi -> Loi, xoa Loi -> Xong",
                multiWaitWhileChecked && multiErrWhenAllOff && multiDoneAfterClearErr, true);

            // B6: TN_THIEU_ID 30 giay (ket qua rong khong mat moc, trang thai khac dem lai)
            DateTime t0 = new DateTime(2026, 12, 30, 10, 0, 0);
            DateTime tnSince = DateTime.MinValue;
            bool tn0 = MainForm.UpdateSeqTnThieuIdState(true, true, "TN_THIEU_ID", t0, ref tnSince, 30.0);
            bool tn15 = MainForm.UpdateSeqTnThieuIdState(true, true, "", t0.AddSeconds(15), ref tnSince, 30.0);
            bool tnKeepSince = (tnSince == t0);
            bool tn29 = MainForm.UpdateSeqTnThieuIdState(true, true, "TN_THIEU_ID", t0.AddSeconds(29.5), ref tnSince, 30.0);
            bool tn30 = MainForm.UpdateSeqTnThieuIdState(true, true, "TN_THIEU_ID", t0.AddSeconds(30.0), ref tnSince, 30.0);
            MainForm.UpdateSeqTnThieuIdState(true, true, "TN_THIEU_ID", t0.AddSeconds(40.0), ref tnSince, 30.0);
            MainForm.UpdateSeqTnThieuIdState(true, true, "TN_DI_BAN", t0.AddSeconds(50.0), ref tnSince, 30.0);
            bool tnResetOther = (tnSince == DateTime.MinValue);
            DateTime tnOffSince = DateTime.MinValue;
            MainForm.UpdateSeqTnThieuIdState(false, true, "TN_THIEU_ID", t0, ref tnOffSince, 30.0);
            bool tnOff = MainForm.UpdateSeqTnThieuIdState(false, true, "TN_THIEU_ID", t0.AddSeconds(40.0), ref tnOffSince, 30.0);
            EQ("GUI-SEQ-12 TN_THIEU_ID 30 giay chi kich khi seqOn, rong giu moc, trang thai khac dem lai",
                !tn0 && !tn15 && tnKeepSince && !tn29 && tn30 && tnResetOther && !tnOff, true);

            // B6: chet khi chay tuan tu -> tam dung 1 lan/lan chet; o tat -> khong tam dung
            bool pausedDead = false;
            bool dOff = MainForm.UpdateSeqDeathPauseState(false, true, true, ref pausedDead);
            bool dNotConf = MainForm.UpdateSeqDeathPauseState(true, false, true, ref pausedDead);
            bool dFirst = MainForm.UpdateSeqDeathPauseState(true, true, true, ref pausedDead);
            bool dSecond = MainForm.UpdateSeqDeathPauseState(true, true, true, ref pausedDead);
            bool dRevive = MainForm.UpdateSeqDeathPauseState(true, false, false, ref pausedDead);
            bool dNextDeath = MainForm.UpdateSeqDeathPauseState(true, true, true, ref pausedDead);
            EQ("GUI-SEQ-13 chet khi chay tuan tu tam dung 1 lan moi lan chet, o tat khong tam dung",
                !dOff && !dNotConf && dFirst && !dSecond && !dRevive && dNextDeath, true);

            // B6: bao dong 60 giay 1 lan moi dot cho SEQ_CHO_RA_PHO_BAN / SEQ_CHO_NAP_MAP
            DateTime wSince = DateTime.MinValue;
            string wSt = "";
            bool wAlm = false;
            bool w0 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_RA_PHO_BAN", t0, ref wSince, ref wSt, ref wAlm, 60.0);
            bool wEmpty = MainForm.UpdateSeqWaitAlarmState(true, "", t0.AddSeconds(30), ref wSince, ref wSt, ref wAlm, 60.0);
            bool w59 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_RA_PHO_BAN", t0.AddSeconds(59.5), ref wSince, ref wSt, ref wAlm, 60.0);
            bool w60 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_RA_PHO_BAN", t0.AddSeconds(60.0), ref wSince, ref wSt, ref wAlm, 60.0);
            bool w65 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_RA_PHO_BAN", t0.AddSeconds(65.0), ref wSince, ref wSt, ref wAlm, 60.0);
            MainForm.UpdateSeqWaitAlarmState(true, "SM_DI", t0.AddSeconds(70.0), ref wSince, ref wSt, ref wAlm, 60.0);
            bool wNap0 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_NAP_MAP", t0.AddSeconds(80.0), ref wSince, ref wSt, ref wAlm, 60.0);
            bool wNap60 = MainForm.UpdateSeqWaitAlarmState(true, "SEQ_CHO_NAP_MAP", t0.AddSeconds(140.0), ref wSince, ref wSt, ref wAlm, 60.0);
            bool wOff = MainForm.UpdateSeqWaitAlarmState(false, "SEQ_CHO_NAP_MAP", t0.AddSeconds(210.0), ref wSince, ref wSt, ref wAlm, 60.0);
            EQ("GUI-SEQ-15 bao dong 60 giay 1 lan moi dot cho SEQ_CHO_*",
                !w0 && !wEmpty && !w59 && w60 && !w65 && !wNap0 && wNap60 && !wOff, true);

            // B7: mien dung im
            EQ("GUI-SEQ-16 SEQ_CHO_* va SEQ_HET_VIEC duoc mien dung im",
                (bool)Call("IsIdleWhitelisted", "SEQ_CHO_RA_PHO_BAN")
                && (bool)Call("IsIdleWhitelisted", "SEQ_CHO_NAP_MAP")
                && (bool)Call("IsIdleWhitelisted", "SEQ_HET_VIEC")
                && !(bool)Call("IsIdleWhitelisted", "SM_DANH"), true);

            // B9: kich SeqHetViec dung 1 lan khi AnyModuleOn chuyen tu co sang khong
            bool hadAny = false;
            bool h1 = MainForm.UpdateSeqHetViecTrigger(true, false, ref hadAny);
            bool h2 = MainForm.UpdateSeqHetViecTrigger(true, true, ref hadAny);
            bool h3 = MainForm.UpdateSeqHetViecTrigger(true, true, ref hadAny);
            bool h4 = MainForm.UpdateSeqHetViecTrigger(true, false, ref hadAny);
            bool h5 = MainForm.UpdateSeqHetViecTrigger(true, false, ref hadAny);
            bool hadOff = true;
            bool hOff = MainForm.UpdateSeqHetViecTrigger(false, false, ref hadOff);
            EQ("GUI-SEQ-17 SeqHetViec chi kich 1 lan khi chuyen tu co viec sang het viec",
                !h1 && !h2 && !h3 && h4 && !h5 && !hOff, true);

            // Kiem thu tren MainForm that: 2 nhan vat khong anh huong nhau, tich lai xoa ly do, tam dung khi chet giu o con lai
            ErrorLog.LogDir = Path.Combine(_tmp, "logs_seq");
            string iniPath = Path.Combine(_tmp, "seq_test.ini");
            if (File.Exists(iniPath)) File.Delete(iniPath);
            using (var f = new MainForm(iniPath))
            {
                var accounts = (List<AccountContext>)typeof(MainForm).GetField("_accounts", BF).GetValue(f);
                var lvChars = (ListView)typeof(MainForm).GetField("_lvChars", BF).GetValue(f);
                var controlKeys = (Dictionary<Control, string>)typeof(MainForm).GetField("_controlKeys", BF).GetValue(f);
                var globalControls = (HashSet<Control>)typeof(MainForm).GetField("_globalControls", BF).GetValue(f);
                var cboxSeqOn = (CheckBox)typeof(MainForm).GetField("_cboxSeqOn", BF).GetValue(f);
                var txtSeqOrder = (TextBox)typeof(MainForm).GetField("_txtSeqOrder", BF).GetValue(f);
                var cboxQSM = (CheckBox)typeof(MainForm).GetField("_cboxQSM", BF).GetValue(f);
                var cboxTN = (CheckBox)typeof(MainForm).GetField("_cboxTNFullAuto", BF).GetValue(f);
                var resetDef = typeof(MainForm).GetMethod("ResetToDefaults", BF);
                var switchAcc = typeof(MainForm).GetMethod("SwitchSelectedAccount", BF);
                var readCfg = typeof(MainForm).GetMethod("ReadConfigForAccount", BF);
                var pauseDeath = typeof(MainForm).GetMethod("PauseAccountForSeqDeath", BF);

                EQ("GUI-SEQ-08 _cboxSeqOn va _txtSeqOrder nam trong _controlKeys rieng tung nhan vat",
                    controlKeys.ContainsKey(cboxSeqOn) && controlKeys.ContainsKey(txtSeqOrder)
                    && !globalControls.Contains(cboxSeqOn) && !globalControls.Contains(txtSeqOrder)
                    && !cboxSeqOn.Checked, true);

                var a1 = new AccountContext(201) { CharName = "NV_A", ProfileCharName = "NV_A", HasLoadedSavedProfile = true, IsAutoEnabled = true };
                var a2 = new AccountContext(202) { CharName = "NV_B", ProfileCharName = "NV_B", HasLoadedSavedProfile = true, IsAutoEnabled = true };
                resetDef.Invoke(f, new object[] { a1, true });
                resetDef.Invoke(f, new object[] { a2, true });
                string kSeqOn = controlKeys[cboxSeqOn];
                string kSeqOrd = controlKeys[txtSeqOrder];
                a1.Settings[kSeqOn] = "1";
                a1.Settings[kSeqOrd] = "SM,QB";
                a2.Settings[kSeqOn] = "0";
                a2.Settings[kSeqOrd] = "TN,BTD";
                accounts.Add(a1);
                accounts.Add(a2);
                lvChars.Items.Add(new ListViewItem("NV_A") { Checked = true, Tag = 201 });
                lvChars.Items.Add(new ListViewItem("NV_B") { Checked = true, Tag = 202 });

                switchAcc.Invoke(f, new object[] { 201 });
                switchAcc.Invoke(f, new object[] { 202 });
                switchAcc.Invoke(f, new object[] { 201 });
                object cfg2 = readCfg.Invoke(f, new object[] { a2 });
                bool cfg2SeqOn = (bool)tc.GetField("SeqOn", BF).GetValue(cfg2);
                string cfg2SeqOrd = (string)tc.GetField("SeqOrder", BF).GetValue(cfg2);
                EQ("GUI-SEQ-07 hai nhan vat thu tu khac nhau, doi qua lai khong ghi de nhau",
                    a1.Settings[kSeqOn] == "1" && a1.Settings[kSeqOrd] == "SM,QB"
                    && a2.Settings[kSeqOn] == "0" && a2.Settings[kSeqOrd] == "TN,BTD"
                    && !cfg2SeqOn && cfg2SeqOrd == "TN,BTD", true);

                // Tich lai o SM -> xoa ly do dung cua SM tren NV_A
                a1.SeqStopReasons["SM"] = "SM_DUNG_LOI";
                cboxQSM.Checked = true;
                EQ("GUI-SEQ-11 tich lai o module xoa ly do dung cua o do",
                    !a1.SeqStopReasons.ContainsKey("SM"), true);

                // Tam dung vi chet: IsAutoEnabled=false, dong bo tich, cac o nhiem vu con lai van tich
                string kQsm = controlKeys[cboxQSM];
                string kTn = controlKeys[cboxTN];
                a1.Settings[kQsm] = "1";
                a1.Settings[kTn] = "1";
                pauseDeath.Invoke(f, new object[] { a1 });
                EQ("GUI-SEQ-14 PauseAccountForSeqDeath tam dung auto va giu tich cac viec con lai",
                    !a1.IsAutoEnabled && !lvChars.Items[0].Checked
                    && a1.Settings[kQsm] == "1" && a1.Settings[kTn] == "1", true);
            }
        }

        static void TestShutdown01()
        {
            // 1. Dong het game: du 20s -> StartCountdown, 60 lan CountdownSecond -> RunShutdown dung 1 lan
            var g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            ShutdownAction act = ShutdownAction.None;
            for (long t = 1000; t <= 21000; t += 1000)
            {
                act = g.Tick(t, true, false, false, false);
                if (act != ShutdownAction.None) break;
            }
            int runCount = 0;
            bool first59None = true;
            for (int i = 0; i < 61; i++)
            {
                ShutdownAction ca = g.CountdownSecond(false, false);
                if (i < 59 && ca != ShutdownAction.None) first59None = false;
                if (ca == ShutdownAction.RunShutdown) runCount++;
            }
            EQ("GUI-OFF-01 dong het game du 20s va dem 60s -> RunShutdown dung 1 lan",
                act == ShutdownAction.StartCountdown && first59None && runCount == 1 && !g.Counting, true);

            // 2. loginPending -> khong dem; vao lai (gameAlive) -> khong dem
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            bool startedWithLogin = false;
            for (long t = 1000; t <= 30000; t += 1000)
                if (g.Tick(t, true, false, false, true) != ShutdownAction.None) startedWithLogin = true;
            bool startedAfterRejoin = false;
            for (long t = 31000; t <= 60000; t += 1000)
                if (g.Tick(t, true, true, false, false) != ShutdownAction.None) startedAfterRejoin = true;
            EQ("GUI-OFF-02 loginPending va vao lai game khong dem", !startedWithLogin && !startedAfterRejoin && !g.Counting, true);

            // 3. Het lan thu (loginPending ve false), khong con game -> dem
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            for (long t = 1000; t <= 25000; t += 1000) g.Tick(t, true, false, false, true);
            ShutdownAction afterStop = ShutdownAction.None;
            for (long t = 26000; t <= 46000; t += 1000)
            {
                afterStop = g.Tick(t, true, false, false, false);
                if (afterStop != ShutdownAction.None) break;
            }
            EQ("GUI-OFF-03 het lan thu L-Login, khong con game -> dem", afterStop == ShutdownAction.StartCountdown, true);

            // 4. Vang khong bat tu dang nhap lai -> dem
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            ShutdownAction noRelog = ShutdownAction.None;
            for (long t = 1000; t <= 21000; t += 1000)
            {
                noRelog = g.Tick(t, true, false, false, false);
                if (noRelog != ShutdownAction.None) break;
            }
            EQ("GUI-OFF-04 vang khong bat tu dang nhap lai -> dem", noRelog == ShutdownAction.StartCountdown, true);

            // 5. Co tien trinh game nhung chua gan duoc (gameAlive=true) -> khong dem
            g = new ShutdownGuard();
            bool aliveStarted = false;
            for (long t = 0; t <= 30000; t += 1000)
                if (g.Tick(t, true, true, false, false) != ShutdownAction.None) aliveStarted = true;
            EQ("GUI-OFF-05 con tien trinh game (gameAlive) -> khong dem", !aliveStarted && g.HadGame, true);

            // 6. Trong 19.9s -> chua dem; co game chen giua -> tinh lai tu dau
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            g.Tick(1000, true, false, false, false);
            g.Tick(5000, true, false, false, false);
            g.Tick(10000, true, false, false, false);
            g.Tick(15000, true, false, false, false);
            g.Tick(20000, true, false, false, false);
            bool at199 = g.Tick(20900, true, false, false, false) == ShutdownAction.None;
            g.Tick(21000, true, true, false, false); // game chen giua
            bool resetAfterMid = g.Tick(22000, true, false, false, false) == ShutdownAction.None
                && g.Tick(26000, true, false, false, false) == ShutdownAction.None
                && g.Tick(30000, true, false, false, false) == ShutdownAction.None
                && g.Tick(35000, true, false, false, false) == ShutdownAction.None
                && g.Tick(40000, true, false, false, false) == ShutdownAction.None
                && g.Tick(41900, true, false, false, false) == ShutdownAction.None;
            bool hit20AfterReset = g.Tick(42000, true, false, false, false) == ShutdownAction.StartCountdown;
            EQ("GUI-OFF-06 trong 19.9s chua dem va game chen giua tinh lai tu dau", at199 && resetAfterMid && hit20AfterReset, true);

            // 7. exitPending -> chua dem
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            bool startedExitPend = false;
            for (long t = 1000; t <= 25000; t += 1000)
                if (g.Tick(t, true, false, true, false) != ShutdownAction.None) startedExitPend = true;
            EQ("GUI-OFF-07 exitPending -> chua dem", !startedExitPend && !g.Counting, true);

            // 8. Game mo lai o giay 30 -> CancelCountdown, HadGame=true, thoat lai -> dem lai; giay cuoi cung huy; L-Login mo lai cung huy
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            for (long t = 1000; t <= 21000; t += 1000) g.Tick(t, true, false, false, false);
            for (int i = 0; i < 30; i++) g.CountdownSecond(false, false);
            bool cancelMid = g.CountdownSecond(true, false) == ShutdownAction.CancelCountdown && !g.Counting && g.HadGame;
            ShutdownAction reStart = ShutdownAction.None;
            for (long t = 22000; t <= 42000; t += 1000)
            {
                reStart = g.Tick(t, true, false, false, false);
                if (reStart != ShutdownAction.None) break;
            }
            for (int i = 0; i < 59; i++) g.CountdownSecond(false, false);
            bool cancelLast = g.Left == 1 && g.CountdownSecond(true, false) == ShutdownAction.CancelCountdown && !g.Counting && g.HadGame;
            for (long t = 43000; t <= 63000; t += 1000) g.Tick(t, true, false, false, false);
            bool cancelLogin = g.Counting && g.CountdownSecond(false, true) == ShutdownAction.CancelCountdown && !g.Counting && g.HadGame;
            EQ("GUI-OFF-08 mo lai game giay 30, giay cuoi, hoac L-Login deu tu huy va dem lai duoc",
                cancelMid && reStart == ShutdownAction.StartCountdown && cancelLast && cancelLogin, true);

            // 9. Chua tung co game -> khong bao gio dem; chua tich -> khong dem; tich sau khi trong lau -> van cho du 20s
            g = new ShutdownGuard();
            bool neverHad = false;
            for (long t = 0; t <= 30000; t += 1000)
                if (g.Tick(t, true, false, false, false) != ShutdownAction.None) neverHad = true;
            g.Tick(31000, false, true, false, false);
            bool unarmedStarted = false;
            for (long t = 32000; t <= 60000; t += 1000)
                if (g.Tick(t, false, false, false, false) != ShutdownAction.None) unarmedStarted = true;
            bool armedEarly = false;
            for (long t = 61000; t <= 80000; t += 1000)
                if (g.Tick(t, true, false, false, false) != ShutdownAction.None) armedEarly = true;
            bool armedAt20 = g.Tick(81000, true, false, false, false) == ShutdownAction.StartCountdown;
            EQ("GUI-OFF-09 chua tung co game / chua tich khong dem; tich sau khi trong lau van cho du 20s",
                !neverHad && !unarmedStarted && !armedEarly && armedAt20, true);

            // 10. Hen gio chay toi RunShutdown khi con game & loginPending; dang dem het game ma toi gio hen -> giu Left, khong tu huy
            g = new ShutdownGuard();
            g.Tick(0, false, true, false, false);
            bool openSched = g.StartSchedule();
            bool schedIgnore = true;
            ShutdownAction schedEnd = ShutdownAction.None;
            for (int i = 0; i < 60; i++)
            {
                schedEnd = g.CountdownSecond(true, true);
                if (i < 59 && schedEnd != ShutdownAction.None) schedIgnore = false;
            }
            var g2 = new ShutdownGuard();
            g2.Tick(0, true, true, false, false);
            for (long t = 1000; t <= 21000; t += 1000) g2.Tick(t, true, false, false, false);
            for (int i = 0; i < 20; i++) g2.CountdownSecond(false, false); // Left = 40
            bool upgradeOpenNew = g2.StartSchedule();
            bool keepLeft = g2.BySchedule && g2.Left == 40;
            bool noCancelAfterUpgrade = g2.CountdownSecond(true, true) == ShutdownAction.None && g2.Left == 39;
            EQ("GUI-OFF-10 hen gio bo qua game/L-Login; nang cap tu dem het game giu Left va khong tu huy",
                openSched && schedIgnore && schedEnd == ShutdownAction.RunShutdown && !upgradeOpenNew && keepLeft && noCancelAfterUpgrade, true);

            // 11. Hai nhip cach nhau qua 5s -> tinh lai; dong ho lui -> tinh lai; ResetEmpty -> tinh lai
            g = new ShutdownGuard();
            g.Tick(0, true, true, false, false);
            g.Tick(1000, true, false, false, false);
            g.Tick(5000, true, false, false, false);
            g.Tick(10000, true, false, false, false);
            g.Tick(16000, true, false, false, false); // gap 6000ms > 5000ms -> reset moc ve 16000
            bool gapReset = g.Tick(21000, true, false, false, false) == ShutdownAction.None
                && g.Tick(26000, true, false, false, false) == ShutdownAction.None
                && g.Tick(31000, true, false, false, false) == ShutdownAction.None
                && g.Tick(35900, true, false, false, false) == ShutdownAction.None;
            g.ResetEmpty();
            bool resetEmptyWorks = g.Tick(36000, true, false, false, false) == ShutdownAction.None
                && g.Tick(41000, true, false, false, false) == ShutdownAction.None;
            g.Tick(40000, true, false, false, false); // dong ho lui -> reset ve 40000
            bool backClock = g.Tick(45000, true, false, false, false) == ShutdownAction.None
                && g.Tick(50000, true, false, false, false) == ShutdownAction.None
                && g.Tick(55000, true, false, false, false) == ShutdownAction.None
                && g.Tick(59900, true, false, false, false) == ShutdownAction.None
                && g.Tick(60000, true, false, false, false) == ShutdownAction.StartCountdown;
            EQ("GUI-OFF-11 gap > 5s, ResetEmpty va dong ho lui deu tinh lai moc trong", gapReset && resetEmptyWorks && backClock, true);

            // 12. UserCancel -> khong RunShutdown
            g = new ShutdownGuard();
            g.StartSchedule();
            g.UserCancel();
            EQ("GUI-OFF-12 UserCancel dung dem va khong RunShutdown",
                !g.Counting && !g.BySchedule && g.CountdownSecond(false, false) == ShutdownAction.None, true);

            // GLoginManager.HasPendingLogin (dung _runs bang reflection)
            var glm = (GLoginManager)FormatterServices.GetUninitializedObject(typeof(GLoginManager));
            var runsField = typeof(GLoginManager).GetField("_runs", BF);
            var runs = new Dictionary<LoginProfile, GLRun>();
            runsField.SetValue(glm, runs);
            bool emptyPend = glm.HasPendingLogin();
            var pIdle = new LoginProfile { Name = "P1", AutoRelog = true };
            runs[pIdle] = new GLRun { Profile = pIdle, Phase = GLPhase.Idle };
            bool idlePend = glm.HasPendingLogin();
            var pStop = new LoginProfile { Name = "P2", AutoRelog = true };
            runs[pStop] = new GLRun { Profile = pStop, Phase = GLPhase.Stopped };
            bool stopPend = glm.HasPendingLogin();
            EQ("GUI-OFF-13 HasPendingLogin false voi rong, Idle, Stopped", !emptyPend && !idlePend && !stopPend, true);

            runs.Clear();
            var pWait = new LoginProfile { Name = "P3", AutoRelog = false };
            runs[pWait] = new GLRun { Profile = pWait, Phase = GLPhase.WaitGame };
            bool waitPend = glm.HasPendingLogin();
            runs.Clear();
            var pLog = new LoginProfile { Name = "P4", AutoRelog = false };
            runs[pLog] = new GLRun { Profile = pLog, Phase = GLPhase.Login };
            bool loginPend = glm.HasPendingLogin();
            EQ("GUI-OFF-14 HasPendingLogin true voi WaitGame va Login", waitPend && loginPend, true);

            runs.Clear();
            var pPlayOn = new LoginProfile { Name = "P5", AutoRelog = true };
            runs[pPlayOn] = new GLRun { Profile = pPlayOn, Phase = GLPhase.Playing, Relogs = 0 };
            bool play0 = glm.HasPendingLogin();
            runs[pPlayOn].Relogs = 4;
            bool play4 = glm.HasPendingLogin();
            runs[pPlayOn].Relogs = 5;
            bool play5 = glm.HasPendingLogin();
            runs.Clear();
            var pPlayOff = new LoginProfile { Name = "P6", AutoRelog = false };
            runs[pPlayOff] = new GLRun { Profile = pPlayOff, Phase = GLPhase.Playing, Relogs = 0 };
            bool playOff = glm.HasPendingLogin();
            EQ("GUI-OFF-15 HasPendingLogin Playing theo AutoRelog va Relogs < 5", play0 && play4 && !play5 && !playOff, true);

            // MainForm dung kieu test, ham gia, goi ShutdownCountdownStep truc tiep
            ErrorLog.LogDir = Path.Combine(_tmp, "logs_off");
            string iniPath = Path.Combine(_tmp, "off_test.ini");
            if (File.Exists(iniPath)) File.Delete(iniPath);
            using (var f = new MainForm(iniPath))
            {
                EQ("GUI-OFF-16 _runShutdownCommand mac dinh la null tren form test va GetUninitializedObject",
                    f._runShutdownCommand == null && Form._runShutdownCommand == null, true);

                int fakeCalls = 0;
                f._runShutdownCommand = () => fakeCalls++;

                var guard = (ShutdownGuard)typeof(MainForm).GetField("_shutdownGuard", BF).GetValue(f);
                var mOff = (ToolStripMenuItem)typeof(MainForm).GetField("_mShutdownWhenNoGame", BF).GetValue(f);
                var fFormField = typeof(MainForm).GetField("_shutdownForm", BF);
                var txtLog = (TextBox)typeof(MainForm).GetField("_txtLog", BF).GetValue(f);

                // Mo bang cho ca het game
                mOff.Checked = true;
                guard.Tick(0, true, true, false, false);
                for (long t = 1000; t <= 21000; t += 1000) guard.Tick(t, true, false, false, false);
                f.ShowShutdownCountdown();
                var sf1 = (Form)fFormField.GetValue(f);
                f.ShowShutdownCountdown(); // goi lan 2 khong mo 2 bang
                var sf2 = (Form)fFormField.GetValue(f);
                EQ("GUI-OFF-17 bang dem khong Owner, TopMost, ShowInTaskbar, khong hien trong test, giu tich, khong mo 2 bang",
                    sf1 != null && sf1 == sf2 && sf1.Owner == null && sf1.TopMost && sf1.ShowInTaskbar && !sf1.Visible && mOff.Checked, true);

                // Tu huy giu tich, khong goi ham gia
                f.ShutdownCountdownStep(true, false);
                EQ("GUI-OFF-18 tu huy dong bang, giu tich, khong goi ham gia",
                    fFormField.GetValue(f) == null && mOff.Checked && fakeCalls == 0 && !guard.Counting, true);

                // Bam nut Huy -> bo tich, khong goi ham gia, log 1 lan
                for (long t = 22000; t <= 42000; t += 1000) guard.Tick(t, true, false, false, false);
                f.ShowShutdownCountdown();
                var sfCancel = (Form)fFormField.GetValue(f);
                Button btnCancel = null;
                foreach (Control c in sfCancel.Controls) { if (c is Button) { btnCancel = (Button)c; break; } }
                int beforeCancelLogs = (txtLog.Text.Length - txtLog.Text.Replace("Đã huỷ tắt máy.", "").Length) / "Đã huỷ tắt máy.".Length;
                typeof(Button).GetMethod("OnClick", BindingFlags.Instance | BindingFlags.NonPublic).Invoke(btnCancel, new object[] { EventArgs.Empty });
                int afterCancelLogs = (txtLog.Text.Length - txtLog.Text.Replace("Đã huỷ tắt máy.", "").Length) / "Đã huỷ tắt máy.".Length;
                EQ("GUI-OFF-19 bam nut Huy dong bang, bo tich, khong goi ham gia, log 1 lan",
                    fFormField.GetValue(f) == null && !mOff.Checked && fakeCalls == 0 && !guard.Counting && (afterCancelLogs - beforeCancelLogs) == 1, true);

                // Dong bang (X / Alt+F4) ca khi dang dem hen gio -> bo tich, khong goi ham gia
                mOff.Checked = true;
                guard.StartSchedule();
                f.ShowShutdownCountdown();
                var sfClose = (Form)fFormField.GetValue(f);
                sfClose.Close();
                EQ("GUI-OFF-20 dong bang truc tiep bo tich, dung dem, khong goi ham gia",
                    fFormField.GetValue(f) == null && !mOff.Checked && fakeCalls == 0 && !guard.Counting, true);

                // Het gio -> goi ham gia dung 1 lan va bo tich
                mOff.Checked = true;
                guard.Tick(50000, true, true, false, false);
                for (long t = 51000; t <= 71000; t += 1000) guard.Tick(t, true, false, false, false);
                f.ShowShutdownCountdown();
                for (int i = 0; i < 61; i++) f.ShutdownCountdownStep(false, false);
                EQ("GUI-OFF-21 het gio goi ham gia dung 1 lan, bo tich, dong bang",
                    fakeCalls == 1 && !mOff.Checked && fFormField.GetValue(f) == null && !guard.Counting, true);

                // SaveSettings loi van goi ham gia
                typeof(MainForm).GetField("_settingsPath", BF).SetValue(f, Path.Combine(_tmp, "khong_ton_tai_off01", "sub", "bad.ini"));
                mOff.Checked = true;
                guard.StartSchedule();
                f.ShowShutdownCountdown();
                for (int i = 0; i < 60; i++) f.ShutdownCountdownStep(false, false);
                EQ("GUI-OFF-22 SaveSettings loi van goi ham gia va bo tich",
                    fakeCalls == 2 && !mOff.Checked && fFormField.GetValue(f) == null, true);
            }
        }

        static void TestShutdown02()
        {
            var runsField = typeof(GLoginManager).GetField("_runs", BF);
            var lastTickField = typeof(GLoginManager).GetField("_lastTick", BF);
            var tickPlaying = typeof(GLoginManager).GetMethod("TickPlaying", BF);
            int alivePid = System.Diagnostics.Process.GetCurrentProcess().Id;
            const int deadPid = 1999999999;
            const int deadPid2 = 1999999997;

            Func<List<string>, Dictionary<LoginProfile, GLRun>, GLoginManager> makeMgr = (logs, runs) =>
            {
                var m = (GLoginManager)FormatterServices.GetUninitializedObject(typeof(GLoginManager));
                runsField.SetValue(m, runs);
                m.GetAccounts = () => new List<AccountContext>();
                m.LaunchGame = () => 0;
                m.GetGameDir = () => "";
                m.Log = s => logs.Add(s);
                return m;
            };

            // 1. Dong thuong: co dau, game mat -> Idle, HasPendingLogin false ngay tu luc danh dau, Relogs khong tang, sau >30s van khong sang WaitGame
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p = new LoginProfile { Name = "P_Done1", AutoRelog = true };
                var r = new GLRun { Profile = p, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0, LostSince = 123, LostNotified = true, PendingResume = true, PendingResumeChar = "NV1", ResumeReadySince = 456 };
                runs[p] = r;
                bool pendBefore = glm.HasPendingLogin();
                bool marked = glm.MarkClosedOnPurpose(deadPid);
                bool pendAfterMark = glm.HasPendingLogin();
                int now = Environment.TickCount;
                tickPlaying.Invoke(glm, new object[] { r, now });
                bool afterFirstTick = r.Phase == GLPhase.Idle && !r.ClosedOnPurpose && r.Relogs == 0
                    && r.LostSince == 0 && !r.LostNotified && !r.PendingResume && r.PendingResumeChar == "" && r.ResumeReadySince == 0
                    && r.Status == "Đã đóng vì xong ngày" && !glm.HasPendingLogin();
                r.LostSince = unchecked(now - 35000);
                lastTickField.SetValue(glm, unchecked(now - 2000));
                glm.Tick();
                EQ("GUI-OFF-23 dong thuong co dau: HasPendingLogin false ngay, game mat -> Idle, sau >30s van khong sang WaitGame",
                    pendBefore && marked && !pendAfterMark && afterFirstTick && r.Phase == GLPhase.Idle && r.Relogs == 0 && !glm.HasPendingLogin(), true);
            }

            // 2. Kill: danh dau lai lan hai roi game mat -> nhu tren, log chi 1 dong
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p = new LoginProfile { Name = "P_Kill", AutoRelog = true };
                var r = new GLRun { Profile = p, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0 };
                runs[p] = r;
                bool m1 = glm.MarkClosedOnPurpose(deadPid);
                bool m2 = glm.MarkClosedOnPurpose(deadPid);
                int now = Environment.TickCount;
                tickPlaying.Invoke(glm, new object[] { r, now });
                int markLogCount = 0;
                for (int i = 0; i < logs.Count; i++)
                    if (logs[i].Contains("Auto đóng game vì đã xong ngày, sẽ không tự đăng nhập lại lần này.")) markLogCount++;
                EQ("GUI-OFF-24 danh dau lai lan hai truoc Kill -> game mat ve Idle, log chi 1 dong",
                    m1 && m2 && r.Phase == GLPhase.Idle && r.Relogs == 0 && !glm.HasPendingLogin() && markLogCount == 1, true);
            }

            // 3. Vang (khong dau) -> van cho va sang WaitGame sau 30 giay
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p = new LoginProfile { Name = "P_Crash", AutoRelog = true };
                var r = new GLRun { Profile = p, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0 };
                runs[p] = r;
                int now = Environment.TickCount;
                tickPlaying.Invoke(glm, new object[] { r, now });
                bool waiting = r.Phase == GLPhase.Playing && r.LostSince == now && glm.HasPendingLogin();
                r.LostSince = unchecked(now - 31000);
                tickPlaying.Invoke(glm, new object[] { r, now });
                EQ("GUI-OFF-25 vang khong dau -> van cho va sang WaitGame sau 30 giay",
                    waiting && r.Phase == GLPhase.WaitGame && r.Relogs == 1 && glm.HasPendingLogin(), true);
            }

            // 4. Hai profile, chi profile dung PID bi bo, profile kia van cho dang nhap lai
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p1 = new LoginProfile { Name = "P_One", AutoRelog = true };
                var p2 = new LoginProfile { Name = "P_Two", AutoRelog = true };
                var r1 = new GLRun { Profile = p1, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0 };
                var r2 = new GLRun { Profile = p2, Phase = GLPhase.Playing, Pid = deadPid2, Relogs = 0 };
                runs[p1] = r1;
                runs[p2] = r2;
                glm.MarkClosedOnPurpose(deadPid);
                bool pendWhileP2Playing = glm.HasPendingLogin();
                int now = Environment.TickCount;
                tickPlaying.Invoke(glm, new object[] { r1, now });
                tickPlaying.Invoke(glm, new object[] { r2, now });
                r2.LostSince = unchecked(now - 31000);
                tickPlaying.Invoke(glm, new object[] { r2, now });
                EQ("GUI-OFF-26 hai profile: chi profile dung PID ve Idle, profile kia van relog",
                    pendWhileP2Playing && r1.Phase == GLPhase.Idle && r1.Relogs == 0
                    && r2.Phase == GLPhase.WaitGame && r2.Relogs == 1 && glm.HasPendingLogin(), true);
            }

            // 5. Start xoa dau; AutoRelog cua profile khong doi
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p = new LoginProfile { Name = "P_Start", User = "u1", Area = "A", Server = "S", PassEnc = "enc", AutoRelog = true };
                var r = new GLRun { Profile = p, Phase = GLPhase.Playing, Pid = deadPid };
                runs[p] = r;
                glm.MarkClosedOnPurpose(deadPid);
                bool markedBefore = r.ClosedOnPurpose && !glm.HasPendingLogin();
                glm.Start(p);
                EQ("GUI-OFF-27 Start xoa dau va giu nguyen AutoRelog cua profile",
                    markedBefore && !r.ClosedOnPurpose && r.ClosedOnPurposeAt == 0 && r.Phase == GLPhase.WaitGame && p.AutoRelog && glm.HasPendingLogin(), true);
            }

            // 6. Dong khong thanh cong: con song qua 60 giay -> bo dau, HasPendingLogin lai true; UnmarkClosedOnPurpose cung vay
            {
                var logs = new List<string>();
                var runs = new Dictionary<LoginProfile, GLRun>();
                var glm = makeMgr(logs, runs);
                var p = new LoginProfile { Name = "P_Alive", AutoRelog = true };
                var r = new GLRun { Profile = p, Phase = GLPhase.Playing, Pid = alivePid, Relogs = 0 };
                runs[p] = r;
                glm.MarkClosedOnPurpose(alivePid);
                int now = Environment.TickCount;
                r.ClosedOnPurposeAt = unchecked(now - 30000);
                tickPlaying.Invoke(glm, new object[] { r, now });
                bool stillMarkedBefore60 = r.ClosedOnPurpose && !glm.HasPendingLogin();
                r.ClosedOnPurposeAt = unchecked(now - 61000);
                tickPlaying.Invoke(glm, new object[] { r, now });
                bool unmarkedAfter60 = !r.ClosedOnPurpose && r.ClosedOnPurposeAt == 0 && r.LostSince == 0 && glm.HasPendingLogin();
                bool hasTimeoutLog = false;
                for (int i = 0; i < logs.Count; i++)
                    if (logs[i].Contains("Game vẫn còn sau khi đóng, bật lại tự đăng nhập lại.")) hasTimeoutLog = true;
                glm.MarkClosedOnPurpose(alivePid);
                bool markedAgain = r.ClosedOnPurpose && !glm.HasPendingLogin();
                glm.UnmarkClosedOnPurpose(alivePid);
                bool unmarkedManual = !r.ClosedOnPurpose && r.ClosedOnPurposeAt == 0 && glm.HasPendingLogin();
                EQ("GUI-OFF-28 con song qua 60s va UnmarkClosedOnPurpose deu bo dau, HasPendingLogin lai true",
                    stillMarkedBefore60 && unmarkedAfter60 && hasTimeoutLog && markedAgain && unmarkedManual, true);
            }

            // 7. Nhan vat cuoi xong ngay: HasPendingLogin() dua vao ShutdownGuard.Tick -> du 20s thi StartCountdown; cung kich ban nhung vang -> khong dem
            {
                var logs1 = new List<string>();
                var runs1 = new Dictionary<LoginProfile, GLRun>();
                var glmDone = makeMgr(logs1, runs1);
                var pDone = new LoginProfile { Name = "P_LastDone", AutoRelog = true };
                var rDone = new GLRun { Profile = pDone, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0 };
                runs1[pDone] = rDone;
                glmDone.MarkClosedOnPurpose(deadPid);
                tickPlaying.Invoke(glmDone, new object[] { rDone, Environment.TickCount });

                var gDone = new ShutdownGuard();
                gDone.Tick(0, true, true, false, false);
                ShutdownAction actDone = ShutdownAction.None;
                for (long t = 1000; t <= 21000; t += 1000)
                {
                    actDone = gDone.Tick(t, true, false, false, glmDone.HasPendingLogin());
                    if (actDone != ShutdownAction.None) break;
                }

                var logs2 = new List<string>();
                var runs2 = new Dictionary<LoginProfile, GLRun>();
                var glmCrash = makeMgr(logs2, runs2);
                var pCrash = new LoginProfile { Name = "P_LastCrash", AutoRelog = true };
                var rCrash = new GLRun { Profile = pCrash, Phase = GLPhase.Playing, Pid = deadPid, Relogs = 0 };
                runs2[pCrash] = rCrash;
                tickPlaying.Invoke(glmCrash, new object[] { rCrash, Environment.TickCount });

                var gCrash = new ShutdownGuard();
                gCrash.Tick(0, true, true, false, false);
                bool crashStarted = false;
                for (long t = 1000; t <= 25000; t += 1000)
                    if (gCrash.Tick(t, true, false, false, glmCrash.HasPendingLogin()) != ShutdownAction.None) crashStarted = true;

                EQ("GUI-OFF-29 nhan vat cuoi xong ngay du 20s -> StartCountdown; vang -> khong dem",
                    actDone == ShutdownAction.StartCountdown && !crashStarted && !gCrash.Counting, true);
            }
        }

        static void TestQB21()
        {
            DateTime t0 = new DateTime(2026, 12, 31, 10, 0, 0);

            // 1. Du 3 lan tu go (FirstOfEpisode chi true o lan 1) roi Act dung 1 lan
            {
                var g = new IdleGuard();
                IdleStep s0 = g.Update(t0, 0, 100, 100, "QB_DI", false, 10);
                IdleStep s1 = g.Update(t0.AddMinutes(10), 0, 100, 100, "QB_DI", false, 10);
                bool f1 = g.FirstOfEpisode;
                int c1 = g.Count;
                IdleStep s2 = g.Update(t0.AddMinutes(20), 0, 100, 100, "QB_DI", false, 10);
                bool f2 = g.FirstOfEpisode;
                int c2 = g.Count;
                IdleStep s3 = g.Update(t0.AddMinutes(30), 0, 100, 100, "QB_DI", false, 10);
                bool f3 = g.FirstOfEpisode;
                int c3 = g.Count;
                IdleStep s4 = g.Update(t0.AddMinutes(40), 0, 100, 100, "QB_DI", false, 10);
                IdleStep s5 = g.Update(t0.AddMinutes(50), 0, 100, 100, "QB_DI", false, 10);
                EQ("GUI-QB21-01 IdleGuard 3 lan Unstick roi Act dung 1 lan",
                    s0 == IdleStep.None
                    && s1 == IdleStep.Unstick && f1 && c1 == 1
                    && s2 == IdleStep.Unstick && !f2 && c2 == 2
                    && s3 == IdleStep.Unstick && !f3 && c3 == 3
                    && s4 == IdleStep.Act && s5 == IdleStep.None, true);
            }

            // 2. MOVING / DI_VONG / LEN_NGUA / KET_HAN / KET_CUNG xen ke van tinh dung im
            {
                var g = new IdleGuard();
                g.Update(t0, 0, 233, 218, "QB_GATE_DI_MOVING", false, 10);
                g.Update(t0.AddMinutes(3), 0, 233, 218, "QB_GATE_DI_DI_VONG", false, 10);
                g.Update(t0.AddMinutes(6), 0, 233, 218, "QB_GATE_DI_LEN_NGUA", false, 10);
                g.Update(t0.AddMinutes(8), 0, 233, 218, "QB_GATE_DI_KET_HAN", false, 10);
                IdleStep s = g.Update(t0.AddMinutes(10), 0, 233, 218, "QB_GATE_DI_KET_CUNG", false, 10);
                EQ("GUI-QB21-02 MOVING/DI_VONG/LEN_NGUA/KET_HAN/KET_CUNG xen ke van tinh dung im",
                    s == IdleStep.Unstick && g.Count == 1, true);
            }

            // 3. Nhich <= 2 o van tinh dung im; nhich > 2 o dat neo moi
            {
                var g = new IdleGuard();
                g.Update(t0, 0, 100, 100, "SM_DI", false, 10);
                IdleStep sNear = g.Update(t0.AddMinutes(10), 0, 102, 100, "SM_DI", false, 10);
                IdleStep sFar = g.Update(t0.AddMinutes(15), 0, 105, 100, "SM_DI", false, 10);
                IdleStep sWait = g.Update(t0.AddMinutes(24), 0, 105, 100, "SM_DI", false, 10);
                EQ("GUI-QB21-03 nhich <= 2 o van dung im, > 2 o dat neo moi",
                    sNear == IdleStep.Unstick && sFar == IdleStep.None && sWait == IdleStep.None && g.Count == 1, true);
            }

            // 4. Di > 5 o khoi diem tu go hoac doi map -> Count ve 0
            {
                var g1 = new IdleGuard();
                g1.Update(t0, 0, 100, 100, "SM_DI", false, 10);
                g1.Update(t0.AddMinutes(10), 0, 100, 100, "SM_DI", false, 10);
                int beforeMove = g1.Count;
                g1.Update(t0.AddMinutes(11), 0, 106, 100, "SM_DI", false, 10);
                int afterMove = g1.Count;

                var g2 = new IdleGuard();
                g2.Update(t0, 0, 100, 100, "SM_DI", false, 10);
                g2.Update(t0.AddMinutes(10), 0, 100, 100, "SM_DI", false, 10);
                g2.Update(t0.AddMinutes(11), 1, 100, 100, "SM_DI", false, 10);
                EQ("GUI-QB21-04 di > 5 o hoac doi map dua Count ve 0",
                    beforeMove == 1 && afterMove == 0 && g2.Count == 0, true);
            }

            // 5. Chua Act va qua 2*idleMin khong dung im -> Count ve 0; da Act va doi trang thai -> ve 0
            {
                var g1 = new IdleGuard();
                g1.Update(t0, 0, 100, 100, "SM_A", false, 10);
                g1.Update(t0.AddMinutes(10), 0, 100, 100, "SM_A", false, 10);
                g1.Update(t0.AddMinutes(18), 0, 100, 100, "SM_B", false, 10);
                g1.Update(t0.AddMinutes(25), 0, 100, 100, "SM_A", false, 10);
                g1.Update(t0.AddMinutes(30), 0, 100, 100, "SM_B", false, 10);

                var g2 = new IdleGuard();
                g2.Update(t0, 0, 100, 100, "SM_A", false, 10);
                g2.Update(t0.AddMinutes(10), 0, 100, 100, "SM_A", false, 10);
                g2.Update(t0.AddMinutes(20), 0, 100, 100, "SM_A", false, 10);
                g2.Update(t0.AddMinutes(30), 0, 100, 100, "SM_A", false, 10);
                IdleStep act = g2.Update(t0.AddMinutes(40), 0, 100, 100, "SM_A", false, 10);
                g2.Update(t0.AddMinutes(41), 0, 100, 100, "SM_B", false, 10);
                EQ("GUI-QB21-05 qua 2*idleMin chua Act hoac da Act doi trang thai -> ve 0",
                    g1.Count == 0 && act == IdleStep.Act && g2.Count == 0, true);
            }

            // 6. waiting == true: dem gio lai tu dau, giu Count, tra None
            {
                var g = new IdleGuard();
                g.Update(t0, 0, 100, 100, "QB_DI", false, 10);
                g.Update(t0.AddMinutes(10), 0, 100, 100, "QB_DI", false, 10);
                IdleStep sw = g.Update(t0.AddMinutes(15), 0, 100, 100, "QB_CHO_MON_1", true, 10);
                IdleStep sAfter = g.Update(t0.AddMinutes(20), 0, 100, 100, "QB_DI", false, 10);
                EQ("GUI-QB21-06 waiting giu Count, dem gio lai va tra None",
                    sw == IdleStep.None && sAfter == IdleStep.None && g.Count == 1, true);
            }

            // 7. Hai doi tuong IdleGuard khong anh huong nhau
            {
                var ga = new IdleGuard();
                var gb = new IdleGuard();
                ga.Update(t0, 0, 10, 10, "QB_A", false, 10);
                gb.Update(t0, 1, 20, 20, "SM_B", false, 10);
                IdleStep sa = ga.Update(t0.AddMinutes(10), 0, 10, 10, "QB_A", false, 10);
                IdleStep sb = gb.Update(t0.AddMinutes(5), 1, 20, 20, "SM_B", false, 10);
                EQ("GUI-QB21-07 hai doi tuong IdleGuard doc lap",
                    sa == IdleStep.Unstick && ga.Count == 1 && sb == IdleStep.None && gb.Count == 0, true);
            }

            // 8. Dong ho lui -> Reset()
            {
                var g = new IdleGuard();
                g.Update(t0, 0, 10, 10, "QB_A", false, 10);
                g.Update(t0.AddMinutes(10), 0, 10, 10, "QB_A", false, 10);
                IdleStep back = g.Update(t0.AddMinutes(9), 0, 10, 10, "QB_A", false, 10);
                EQ("GUI-QB21-08 dong ho lui goi Reset", back == IdleStep.None && g.Count == 0, true);
            }

            // 9. Danh tai cho nhung trang thai doi that -> khong tinh dung im
            {
                var g = new IdleGuard();
                g.Update(t0, 0, 50, 50, "QB_DANH_TRAIN_QuaiA", false, 10);
                IdleStep s1 = g.Update(t0.AddMinutes(6), 0, 50, 50, "QB_DANH_TRAIN_QuaiB", false, 10);
                IdleStep s2 = g.Update(t0.AddMinutes(12), 0, 50, 50, "QB_DANH_TRAIN_QuaiA", false, 10);
                EQ("GUI-QB21-09 danh tai cho co trang thai doi that khong tinh dung im",
                    s1 == IdleStep.None && s2 == IdleStep.None && g.Count == 0, true);
            }

            // 10. IdleStopKeys: ma Lua uu tien hon trang thai
            {
                var k = MainForm.IdleStopKeys("SM", "QB_DI_MOVING");
                EQ("GUI-QB21-10 IdleStopKeys ma Lua uu tien hon trang thai",
                    string.Join(",", k.ToArray()), "SM");
            }

            // 11. IdleStopKeys: tung tien to don
            {
                string[][] pairs = {
                    new[] { "QB_DI", "QB" }, new[] { "TN_DI", "TN" }, new[] { "SM_DI", "SM" },
                    new[] { "KC_DI", "KC" }, new[] { "TC_DI", "TC" }, new[] { "LT_DI", "LT" },
                    new[] { "CP_DI", "CP" }, new[] { "CD_DI", "CD" }
                };
                bool allOk = true;
                for (int i = 0; i < pairs.Length; i++)
                {
                    var k = MainForm.IdleStopKeys("", pairs[i][0]);
                    if (string.Join(",", k.ToArray()) != pairs[i][1]) allOk = false;
                }
                EQ("GUI-QB21-11 IdleStopKeys tung tien to don", allOk, true);
            }

            // 12. IdleStopKeys: nhom ATAB
            {
                var kAt = MainForm.IdleStopKeys("ATAB", "ATAB_AT_DI", true, true);
                var kAb = MainForm.IdleStopKeys("", "ATAB_AB_DI", true, true);
                var kOnlyAb = MainForm.IdleStopKeys("ATAB", "ATAB_TIM", false, true);
                EQ("GUI-QB21-12 IdleStopKeys nhom ATAB dung loai",
                    string.Join(",", kAt.ToArray()) == "AT"
                    && string.Join(",", kAb.ToArray()) == "AB"
                    && string.Join(",", kOnlyAb.ToArray()) == "AB", true);
            }

            // 13. IdleStopKeys: nhom Q12
            {
                var k1 = MainForm.IdleStopKeys("Q12", "Q12_Q1_NHAN", true, true, true, true, true);
                var k2 = MainForm.IdleStopKeys("", "Q12_Q2_TRA", true, true, true, true, true);
                var k3 = MainForm.IdleStopKeys("", "Q12_Q3_PB_RA", true, true, true, true, true);
                var kGen = MainForm.IdleStopKeys("Q12", "Q12_KHONG_O_TO_CHAU_CHO", true, true, false, true, true);
                EQ("GUI-QB21-13 IdleStopKeys nhom Q12 dung loai",
                    string.Join(",", k1.ToArray()) == "Q1"
                    && string.Join(",", k2.ToArray()) == "Q2"
                    && string.Join(",", k3.ToArray()) == "Q3"
                    && string.Join(",", kGen.ToArray()) == "Q2,Q3", true);
            }

            // 14. IdleStopKeys: BTD_/SORT_, TT_, KNS_
            {
                var kBtd = MainForm.IdleStopKeys("", "BTD_DI", true, true, true, true, true, true, false);
                var kSort = MainForm.IdleStopKeys("", "SORT_CHAY", true, true, true, true, true, false, true);
                var kTt = MainForm.IdleStopKeys("", "TT_GIEO", true, true, true, true, true, true, true, true, true, true, true);
                var kKns = MainForm.IdleStopKeys("", "KNS_DAO", true, true, true, true, true, true, true, true, false, true, true);
                EQ("GUI-QB21-14 IdleStopKeys BTD/SORT/TT/KNS",
                    string.Join(",", kBtd.ToArray()) == "BTD"
                    && string.Join(",", kSort.ToArray()) == "MOBTD"
                    && string.Join(",", kTt.ToArray()) == "KNS_TT"
                    && string.Join(",", kKns.ToArray()) == "KNS_KD,KNS_HD", true);
            }

            // 15. IdleStopKeys: khong ro -> rong
            {
                var k1 = MainForm.IdleStopKeys("", "");
                var k2 = MainForm.IdleStopKeys("", "IDLE");
                var k3 = MainForm.IdleStopKeys("UNKNOWN", "LA_GI");
                EQ("GUI-QB21-15 IdleStopKeys khong ro tra rong",
                    k1.Count == 0 && k2.Count == 0 && k3.Count == 0, true);
            }

            // 16. Whitelist moi
            {
                bool ok = (bool)Call("IsIdleWhitelisted", "KC_CHO_THU_LAI")
                    && (bool)Call("IsIdleWhitelisted", "TC_CHO_THU_LAI")
                    && (bool)Call("IsIdleWhitelisted", "BTD_CHO_THU_LAI")
                    && (bool)Call("IsIdleWhitelisted", "TT_CHO_LUOT_120s")
                    && (bool)Call("IsIdleWhitelisted", "Q12_CHO_CHU_NHOM");
                EQ("GUI-QB21-16 whitelist moi gom 5 trang thai cho co chu y", ok, true);
            }

            // 17. Q12_Q1_THAT_BAI_CHO_TAY KHONG duoc whitelist
            EQ("GUI-QB21-17 Q12_Q1_THAT_BAI_CHO_TAY khong whitelist",
                Call("IsIdleWhitelisted", "Q12_Q1_THAT_BAI_CHO_TAY"), false);

            // 18. NormalizeStatus
            EQ("GUI-QB21-18 NormalizeStatus chuan hoa 5 hau to di chuyen",
                IdleGuard.NormalizeStatus("QB_MOVING") == "DI_CHUYEN"
                && IdleGuard.NormalizeStatus("TN_DI_VONG") == "DI_CHUYEN"
                && IdleGuard.NormalizeStatus("SM_LEN_NGUA") == "DI_CHUYEN"
                && IdleGuard.NormalizeStatus("QB_KET_HAN") == "DI_CHUYEN"
                && IdleGuard.NormalizeStatus("QB_KET_CUNG") == "DI_CHUYEN"
                && IdleGuard.NormalizeStatus("QB_DANH_TRAIN") == "QB_DANH_TRAIN", true);

            // 19..23 (R4): StopActiveModulesForIdle qua MainForm that
            ErrorLog.LogDir = Path.Combine(_tmp, "logs_qb21");
            string iniPath = Path.Combine(_tmp, "qb21_test.ini");
            if (File.Exists(iniPath)) File.Delete(iniPath);
            using (var f = new MainForm(iniPath))
            {
                var accounts = (List<AccountContext>)typeof(MainForm).GetField("_accounts", BF).GetValue(f);
                var lvChars = (ListView)typeof(MainForm).GetField("_lvChars", BF).GetValue(f);
                var controlKeys = (Dictionary<Control, string>)typeof(MainForm).GetField("_controlKeys", BF).GetValue(f);
                var cboxQB = (CheckBox)typeof(MainForm).GetField("_cboxQBang", BF).GetValue(f);
                var cboxSM = (CheckBox)typeof(MainForm).GetField("_cboxQSM", BF).GetValue(f);
                var cboxQ1 = (CheckBox)typeof(MainForm).GetField("_cboxQ1", BF).GetValue(f);
                var cboxQ2 = (CheckBox)typeof(MainForm).GetField("_cboxQ2", BF).GetValue(f);
                var cboxQ3 = (CheckBox)typeof(MainForm).GetField("_cboxQ3", BF).GetValue(f);
                var resetDef = typeof(MainForm).GetMethod("ResetToDefaults", BF);
                var readCfg = typeof(MainForm).GetMethod("ReadConfigForAccount", BF);
                var stopIdle = typeof(MainForm).GetMethod("StopActiveModulesForIdle", BF);

                string kQB = controlKeys[cboxQB];
                string kSM = controlKeys[cboxSM];
                string kQ1 = controlKeys[cboxQ1];
                string kQ2 = controlKeys[cboxQ2];
                string kQ3 = controlKeys[cboxQ3];

                Func<int, string, AccountContext> makeAcc = (pid, name) =>
                {
                    var a = new AccountContext(pid) { CharName = name, ProfileCharName = name, HasLoadedSavedProfile = true, IsAutoEnabled = true };
                    resetDef.Invoke(f, new object[] { a, true });
                    accounts.Add(a);
                    lvChars.Items.Add(new ListViewItem(name) { Checked = true, Tag = pid });
                    return a;
                };

                // 19. Q bang + Su Mon dang bat, khoa QB: chi QB ve "0", SM van "1", IsAutoEnabled van true, SeqStopReasons["QB"] co ly do
                var a19 = makeAcc(301, "NV_QB21_19");
                a19.Settings[kQB] = "1";
                a19.Settings[kSM] = "1";
                a19.Idle.Update(t0, 0, 100, 100, "QB_DI", false, 10);
                a19.Idle.Update(t0.AddMinutes(10), 0, 100, 100, "QB_DI", false, 10);
                stopIdle.Invoke(f, new object[] { a19, readCfg.Invoke(f, new object[] { a19 }), "SAFE_DUNG_IM", new List<string> { "QB" } });
                EQ("GUI-QB21-19 QB+SM bat, khoa QB: chi QB ve 0, SM giu 1, IsAutoEnabled true, co ly do",
                    a19.Settings[kQB] == "0" && a19.Settings[kSM] == "1"
                    && a19.IsAutoEnabled && lvChars.Items[0].Checked
                    && a19.Idle.Count == 0
                    && a19.SeqStopReasons.ContainsKey("QB") && a19.SeqStopReasons["QB"] == "SAFE_DUNG_IM", true);

                // 20. Goi tiep khoa SM: het viec thi IsAutoEnabled false
                stopIdle.Invoke(f, new object[] { a19, readCfg.Invoke(f, new object[] { a19 }), "SAFE_DUNG_IM", new List<string> { "SM" } });
                EQ("GUI-QB21-20 goi tiep khoa SM: het viec -> IsAutoEnabled false",
                    a19.Settings[kSM] == "0" && !a19.IsAutoEnabled && !lvChars.Items[0].Checked
                    && a19.SeqStopReasons.ContainsKey("SM") && a19.SeqStopReasons["SM"] == "SAFE_DUNG_IM", true);

                // 21. keys = null: tat het nhu cu
                var a21 = makeAcc(302, "NV_QB21_21");
                a21.Settings[kQB] = "1";
                a21.Settings[kSM] = "1";
                stopIdle.Invoke(f, new object[] { a21, readCfg.Invoke(f, new object[] { a21 }), "SAFE_DUNG_IM", null });
                EQ("GUI-QB21-21 keys=null tat het va tam dung",
                    a21.Settings[kQB] == "0" && a21.Settings[kSM] == "0"
                    && !a21.IsAutoEnabled && !lvChars.Items[1].Checked, true);

                // 22. Khoa khong khop o nao dang bat: tat het
                var a22 = makeAcc(303, "NV_QB21_22");
                a22.Settings[kQB] = "1";
                a22.Settings[kSM] = "1";
                stopIdle.Invoke(f, new object[] { a22, readCfg.Invoke(f, new object[] { a22 }), "SAFE_DUNG_IM", new List<string> { "KC" } });
                EQ("GUI-QB21-22 khoa khong khop o nao dang bat -> tat het",
                    a22.Settings[kQB] == "0" && a22.Settings[kSM] == "0"
                    && !a22.IsAutoEnabled && !lvChars.Items[2].Checked, true);

                // 23. Q1 + Q2 + Q3, khoa Q1: chi Q1 ve "0"
                var a23 = makeAcc(304, "NV_QB21_23");
                a23.Settings[kQ1] = "1";
                a23.Settings[kQ2] = "1";
                a23.Settings[kQ3] = "1";
                stopIdle.Invoke(f, new object[] { a23, readCfg.Invoke(f, new object[] { a23 }), "SAFE_DUNG_IM", new List<string> { "Q1" } });
                EQ("GUI-QB21-23 Q1+Q2+Q3 bat, khoa Q1: chi Q1 ve 0, con Q2+Q3 van chay",
                    a23.Settings[kQ1] == "0" && a23.Settings[kQ2] == "1" && a23.Settings[kQ3] == "1"
                    && a23.IsAutoEnabled && lvChars.Items[3].Checked, true);

                a19.Dispose();
                a21.Dispose();
                a22.Dispose();
                a23.Dispose();
            }
        }

        [STAThread]
        static int Main(string[] a)
        {
            Console.OutputEncoding = new UTF8Encoding(false);
            _tmp = a[0];
            Directory.CreateDirectory(_tmp);
            Action[] ts = { TestViscii, TestText, TestTables, TestErrorLog, () => TestLogin(a.Length > 2 ? a[2] : null), () => TestConfig(a[1]), TestBuff01, TestKeep01, TestHotkey01, TestHotkeyMainForm, TestSeq01, TestShutdown01, TestShutdown02, TestQB21 };
            foreach (Action t in ts)
                try { t(); }
                catch (Exception ex) { _bad++; Console.WriteLine("HONG  vang loi: " + (ex.InnerException ?? ex)); }
            Console.WriteLine("TONG dat " + _ok + " hong " + _bad + " da_biet " + _kd);
            return _bad == 0 ? 0 : 1;
        }
    }
}
