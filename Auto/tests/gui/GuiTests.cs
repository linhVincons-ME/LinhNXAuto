// Test đơn vị phần C# (Gui + Bridge), không mở cửa sổ, không đụng game, chỉ ghi file trong thư mục tạm.
// Biên dịch chung với mã nguồn Gui, /main:KiemThu.GuiTests. Tham số: <thư mục tạm> <thư mục lua> [thư mục game]
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.Serialization;
using System.Text;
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

        [STAThread]
        static int Main(string[] a)
        {
            Console.OutputEncoding = new UTF8Encoding(false);
            _tmp = a[0];
            Directory.CreateDirectory(_tmp);
            Action[] ts = { TestViscii, TestText, TestTables, TestErrorLog, () => TestLogin(a.Length > 2 ? a[2] : null), () => TestConfig(a[1]), TestBuff01, TestKeep01 };
            foreach (Action t in ts)
                try { t(); }
                catch (Exception ex) { _bad++; Console.WriteLine("HONG  vang loi: " + (ex.InnerException ?? ex)); }
            Console.WriteLine("TONG dat " + _ok + " hong " + _bad + " da_biet " + _kd);
            return _bad == 0 ? 0 : 1;
        }
    }
}
