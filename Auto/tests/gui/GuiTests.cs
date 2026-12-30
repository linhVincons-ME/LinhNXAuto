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

        [STAThread]
        static int Main(string[] a)
        {
            Console.OutputEncoding = new UTF8Encoding(false);
            _tmp = a[0];
            Directory.CreateDirectory(_tmp);
            Action[] ts = { TestViscii, TestText, TestTables, TestErrorLog, () => TestLogin(a.Length > 2 ? a[2] : null), () => TestConfig(a[1]), TestBuff01, TestKeep01, TestHotkey01, TestHotkeyMainForm };
            foreach (Action t in ts)
                try { t(); }
                catch (Exception ex) { _bad++; Console.WriteLine("HONG  vang loi: " + (ex.InnerException ?? ex)); }
            Console.WriteLine("TONG dat " + _ok + " hong " + _bad + " da_biet " + _kd);
            return _bad == 0 ? 0 : 1;
        }
    }
}
