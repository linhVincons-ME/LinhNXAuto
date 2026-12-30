using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Windows.Forms;
using KL3DAuto.Bridge;

namespace KL3DAuto.Gui
{
    // ===========================================================================
    // G-Login (06/12, Sandy): tự đăng nhập Kiếm Long theo profile.
    // Quyết định của Sandy (06/12):
    //   - chọn nhân vật theo TÊN, không thấy tên thì theo số thứ tự;
    //   - tự đăng nhập lại: tích riêng từng dòng, rớt 30 giây mới đăng nhập lại, tối đa 5 lần liền;
    //     sai mật khẩu / khoá tài khoản / cần xác minh / client cũ thì dừng hẳn;
    //   - dùng chung thư mục game (ô "Thư mục Kiếm Long" ở tab Tiện ích);
    //   - vào game xong KHÔNG tự bật auto (dòng nhân vật để Tạm dừng, chờ Sandy tích).
    // Cách làm: Core.dll chạy lệnh trên luồng game; lua\kl3d_glogin.lua gọi đúng hàm game tự gọi khi bấm nút
    // (GameProduceLogin:SelectLoginServer, LogOn_CheckAccount, SelectRole_EnterGame). Lý do dùng Lua: hàm đăng nhập
    // của game là hàm LuaPlus (nhận LuaState), script đăng nhập bị khoá nên chỉ gọi qua đúng đường nút bấm là chắc chắn.
    // Mật khẩu đi qua vùng nhớ riêng (KL3D_TakeSecret), không nằm trong chuỗi lệnh, không ghi log.
    // ===========================================================================

    internal enum GLPhase { Idle, WaitGame, Login, Playing, Stopped }

    internal sealed class GLRun
    {
        public LoginProfile Profile;
        public GLPhase Phase = GLPhase.Idle;
        public string Status = "";
        public int Pid;
        public int PhaseSince, LastAction, LastSubmit, LostSince, PlayingSince;
        public bool LostNotified;
        public int Submits, Relogs;
        public int AccSeenAt;
        public string LastMsg = "";
        public string LastScreen = "";
        public bool BackTried;
        // SAFE-02 (46d): chờ nạp hồ sơ + Core rồi thêm 10s mới tự tích lại dòng sau khi đăng nhập lại
        public bool PendingResume;
        public string PendingResumeChar = "";
        public int ResumeReadySince;
        // FIX-27 F2: chặn tự mở game khi Launcher.exe cùng thư mục đang cập nhật
        public bool IsAutoLaunch;
        public bool WaitingLauncher;
        public int LauncherWaitSince;
        public int LauncherGoneAt;
        public int LastLauncherCheck;
        public bool LauncherRunningCached;
        // OFF-01 (mục 6): Auto đóng game vì xong ngày -> thôi tự đăng nhập lại lần này
        public bool ClosedOnPurpose;
        public int ClosedOnPurposeAt;
    }

    internal sealed class GLoginManager
    {
        public readonly List<LoginProfile> Profiles;
        private readonly Dictionary<LoginProfile, GLRun> _runs = new Dictionary<LoginProfile, GLRun>();

        public Func<List<AccountContext>> GetAccounts;
        public Func<int> LaunchGame;               // mở client mới (thư mục game + tham số như "Mở thêm game"), trả PID
        public Func<string> GetGameDir;
        public Func<string> GetLuaDir;
        public Action<string> Log;
        public Action<int> PauseRow;               // để dòng nhân vật ở trạng thái Tạm dừng
        public Action<int> ResumeRow;              // SAFE-02 (46d): tích lại dòng nhân vật sau khi đăng nhập lại do rớt
        public Action<int, string, bool> OnDisconnected;   // SAFE-01: báo 1 lần khi đang chơi bị rớt / thoát game (pid, tên, gameCònMở)
        public Action<int, string, string> OnAlarm;        // FIX-27 F2.4: báo động khi chờ Launcher quá hạn
        public string CoreDll;

        public event Action Changed;               // form cập nhật cột Trạng thái

        private int _lastTick, _lastLaunch;
        private const int RELOG_WAIT_MS = 30000, RELOG_MAX = 5, LAUNCH_GAP_MS = 20000, RESUME_WAIT_MS = 10000, CLOSE_MARK_MS = 60000;
        private const int LAUNCHER_CHECK_MS = 2000, LAUNCHER_COOLDOWN_MS = 8000, LAUNCHER_MAX_WAIT_MS = 600000;
        // SAFE-02 (46d): nhớ trạng thái IsAutoEnabled gần nhất theo tên nhân vật trước khi rớt
        private readonly Dictionary<string, bool> _wasAutoByChar = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);

        public GLoginManager()
        {
            try { Profiles = LoginProfileStore.Load(); }
            catch (Exception ex) { Profiles = new List<LoginProfile>(); _loadError = ex.Message; }
        }
        private string _loadError;
        public string LoadError { get { return _loadError; } }

        public void Save() { LoginProfileStore.Save(Profiles); }

        public GLRun RunOf(LoginProfile p)
        {
            GLRun r;
            if (!_runs.TryGetValue(p, out r)) { r = new GLRun { Profile = p }; _runs[p] = r; }
            return r;
        }

        public bool IsActive(LoginProfile p)
        {
            GLRun r;
            return _runs.TryGetValue(p, out r) && (r.Phase == GLPhase.WaitGame || r.Phase == GLPhase.Login || r.Phase == GLPhase.Playing);
        }

        // Trạng thái ngắn cho cột T.Thái của dòng nhân vật đang ở màn đăng nhập.
        public string StatusForPid(int pid)
        {
            foreach (var r in _runs.Values)
                if (r.Pid == pid && (r.Phase == GLPhase.WaitGame || r.Phase == GLPhase.Login || r.Phase == GLPhase.Stopped))
                    return "GL: " + r.Status;
            return null;
        }

        // SAFE-01: kiểm tra PID này có đang chạy dưới 1 profile L-Login bật "Tự đăng nhập lại" hay không.
        public bool HasAutoRelogForPid(int pid)
        {
            if (pid <= 0) return false;
            foreach (var r in _runs.Values)
                if (r.Pid == pid && r.Phase == GLPhase.Playing && r.Profile != null && r.Profile.AutoRelog)
                    return true;
            return false;
        }

        // OFF-01: kiểm tra L-Login có phiên đang đăng nhập hoặc còn chờ tự đăng nhập lại không.
        public bool HasPendingLogin()
        {
            foreach (var r in _runs.Values)
            {
                if (r == null) continue;
                if (r.Phase == GLPhase.WaitGame || r.Phase == GLPhase.Login) return true;
                if (r.Phase == GLPhase.Playing && !r.ClosedOnPurpose && r.Profile != null && r.Profile.AutoRelog && r.Relogs < RELOG_MAX)
                    return true;
            }
            return false;
        }

        // OFF-01 (mục 6): đánh dấu game sắp bị Auto đóng vì đã xong ngày để không tự đăng nhập lại lần này.
        public bool MarkClosedOnPurpose(int pid)
        {
            if (pid <= 0) return false;
            int now = Now();
            bool marked = false;
            foreach (var r in _runs.Values)
            {
                if (r != null && r.Phase == GLPhase.Playing && r.Pid == pid)
                {
                    bool wasMarked = r.ClosedOnPurpose;
                    r.ClosedOnPurpose = true;
                    r.ClosedOnPurposeAt = now;
                    marked = true;
                    if (!wasMarked && r.Profile != null && r.Profile.AutoRelog)
                        Say("[" + r.Profile.Name + "] Auto đóng game vì đã xong ngày, sẽ không tự đăng nhập lại lần này.");
                }
            }
            return marked;
        }

        public void UnmarkClosedOnPurpose(int pid)
        {
            if (pid <= 0) return;
            foreach (var r in _runs.Values)
                if (r != null && r.Pid == pid)
                    ClearClosedOnPurpose(r);
        }

        private static void ClearClosedOnPurpose(GLRun r)
        {
            r.ClosedOnPurpose = false;
            r.ClosedOnPurposeAt = 0;
        }

        public void Start(LoginProfile p)
        {
            var r = RunOf(p);
            ClearClosedOnPurpose(r);
            if (r.Phase == GLPhase.WaitGame || r.Phase == GLPhase.Login) return;
            if (r.Phase == GLPhase.Playing && r.Pid != 0 && InGame(FindAcc(r.Pid))) { SetStatus(r, "Đang chơi"); return; }
            if (string.IsNullOrEmpty(p.PassEnc)) { Stop(r, "Chưa có mật khẩu"); return; }
            r.Relogs = 0;
            BeginLogin(r, r.Pid != 0 && FindAcc(r.Pid) != null, false);
            Say("[" + p.Name + "] Bắt đầu đăng nhập " + p.User + " (" + p.Area + " / " + p.Server + ").");
        }

        public void StopAll()
        {
            foreach (var r in _runs.Values)
            {
                if (r != null) ClearClosedOnPurpose(r);
                if (r != null && (r.Phase == GLPhase.WaitGame || r.Phase == GLPhase.Login || r.Phase == GLPhase.Playing))
                {
                    r.Phase = GLPhase.Idle;
                    r.PendingResume = false; r.PendingResumeChar = ""; r.ResumeReadySince = 0;
                    ClearLauncherWait(r);
                    SetStatus(r, "Đã dừng");
                }
            }
            Say("L-Login: đã dừng tất cả (game đang mở giữ nguyên).");
        }

        public void Forget(LoginProfile p) { _runs.Remove(p); }

        private static void ClearLauncherWait(GLRun r)
        {
            r.WaitingLauncher = false;
            r.LauncherWaitSince = 0;
            r.LauncherGoneAt = 0;
            r.LastLauncherCheck = 0;
            r.LauncherRunningCached = false;
        }

        private bool WaitForLauncherIfNeeded(GLRun r, int now)
        {
            if (r.LastLauncherCheck == 0 || unchecked(now - r.LastLauncherCheck) >= LAUNCHER_CHECK_MS)
            {
                r.LastLauncherCheck = now;
                string dir = GetGameDir != null ? GetGameDir() : "";
                r.LauncherRunningCached = GameFolder.IsLauncherRunning(dir);
            }

            if (r.LauncherRunningCached)
            {
                r.LauncherGoneAt = 0;
                if (!r.WaitingLauncher)
                {
                    r.WaitingLauncher = true;
                    r.LauncherWaitSince = now;
                    Say("[" + r.Profile.Name + "] Phát hiện Launcher.exe đang cập nhật game, tạm chờ trước khi mở game.");
                }
                r.PhaseSince = now;
                if (unchecked(now - r.LauncherWaitSince) >= LAUNCHER_MAX_WAIT_MS)
                {
                    ClearLauncherWait(r);
                    string why = "Launcher cập nhật quá 10 phút chưa tắt";
                    Stop(r, why);
                    if (OnAlarm != null)
                    {
                        try { OnAlarm(r.Pid, r.Profile.Name, "L-Login: " + why); } catch { }
                    }
                    return true;
                }
                SetStatus(r, "Chờ Launcher cập nhật xong");
                return true;
            }

            if (r.WaitingLauncher)
            {
                r.PhaseSince = now;
                if (r.LauncherGoneAt == 0) r.LauncherGoneAt = now;
                int leftMs = LAUNCHER_COOLDOWN_MS - unchecked(now - r.LauncherGoneAt);
                if (leftMs > 0)
                {
                    if (unchecked(now - r.LauncherWaitSince) >= LAUNCHER_MAX_WAIT_MS)
                    {
                        ClearLauncherWait(r);
                        string why = "Launcher cập nhật quá 10 phút chưa tắt";
                        Stop(r, why);
                        if (OnAlarm != null)
                        {
                            try { OnAlarm(r.Pid, r.Profile.Name, "L-Login: " + why); } catch { }
                        }
                        return true;
                    }
                    SetStatus(r, "Launcher đã tắt, chờ thêm " + (leftMs / 1000 + 1) + "s");
                    return true;
                }
                ClearLauncherWait(r);
                Say("[" + r.Profile.Name + "] Launcher đã tắt và qua 8 giây chờ, tiếp tục mở game.");
            }
            return false;
        }

        private void BeginLogin(GLRun r, bool keepPid, bool isAutoLaunch)
        {
            if (!keepPid) r.Pid = 0;
            ClearClosedOnPurpose(r);
            r.IsAutoLaunch = isAutoLaunch;
            ClearLauncherWait(r);
            r.Phase = GLPhase.WaitGame;
            r.PhaseSince = Now();
            r.Submits = 0; r.LastSubmit = 0; r.LastAction = 0; r.BackTried = false; r.AccSeenAt = 0;
            r.LostSince = 0; r.LostNotified = false;
            r.LastMsg = ""; r.LastScreen = "";
            r.PendingResume = false; r.PendingResumeChar = ""; r.ResumeReadySince = 0;
            SetStatus(r, "Chờ game");
        }

        // ------------------------------------------------------------------
        public void Tick()
        {
            int now = Now();
            if (unchecked(now - _lastTick) < 1000) return;
            _lastTick = now;
            foreach (var r in new List<GLRun>(_runs.Values))
            {
                try
                {
                    switch (r.Phase)
                    {
                        case GLPhase.WaitGame: TickWaitGame(r, now); break;
                        case GLPhase.Login: TickLogin(r, now); break;
                        case GLPhase.Playing: TickPlaying(r, now); break;
                    }
                }
                catch (Exception ex) { SetStatus(r, "Lỗi: " + ex.Message); }
            }
        }

        private void TickWaitGame(GLRun r, int now)
        {
            if (r.Pid == 0)
            {
                // Ưu tiên cửa sổ game đang ở màn đăng nhập mà chưa profile nào dùng.
                foreach (var a in GetAccounts())
                {
                    if (InGame(a) || PidTaken(a.Pid, r)) continue;
                    r.Pid = a.Pid;
                    break;
                }
                if (r.Pid == 0)
                {
                    if (r.IsAutoLaunch && WaitForLauncherIfNeeded(r, now)) return;
                    if (unchecked(now - _lastLaunch) < LAUNCH_GAP_MS) { SetStatus(r, "Chờ lượt mở game"); return; }
                    _lastLaunch = now;
                    int pid = LaunchGame();
                    if (pid <= 0) { Stop(r, "Không mở được game (xem log)"); return; }
                    r.Pid = pid;
                    r.PhaseSince = now;
                    SetStatus(r, "Đang mở game");
                    return;
                }
            }

            var acc = FindAcc(r.Pid);
            if (acc == null)
            {
                if (!ProcessAlive(r.Pid)) { r.Pid = 0; r.IsAutoLaunch = true; r.PhaseSince = now; ClearLauncherWait(r); SetStatus(r, "Game đã tắt, mở lại"); return; }
                if (unchecked(now - r.PhaseSince) > 120000) { Fail(r, "Game mở quá lâu không thấy cửa sổ"); return; }
                SetStatus(r, "Chờ cửa sổ game");
                return;
            }
            if (InGame(acc)) { EnterPlaying(r, acc, now); return; }
            if (r.AccSeenAt == 0) r.AccSeenAt = now;
            if (unchecked(now - r.AccSeenAt) < 10000) { SetStatus(r, "Chờ game tải xong"); return; }   // game đang tải: cửa sổ đơ, lệnh dễ mất

            if (!acc.Mem.EnsureCoreInjected(CoreDll))
            {
                if (unchecked(now - r.PhaseSince) > 120000) { Fail(r, "Không gắn được Core.dll vào game"); return; }
                SetStatus(r, "Gắn Core.dll");
                return;
            }
            string dir = GetLuaDir();
            string path = dir != null ? Path.Combine(dir, "kl3d_glogin.lua") : null;
            if (path == null || !File.Exists(path)) { Stop(r, "Thiếu lua\\kl3d_glogin.lua"); return; }
            acc.Mem.ExecuteLuaFile(path);
            string ver = acc.Mem.QueryLua("__KL3D_OUT = (KL3DLogin and KL3DLogin.Version) or ''");
            if (string.IsNullOrEmpty(ver)) { SetStatus(r, "Nạp kl3d_glogin.lua"); return; }
            string sec = acc.Mem.QueryLua("__KL3D_OUT = type(KL3D_TakeSecret)");
            if (sec != "function")
            {
                Stop(r, "Game này đang dùng Core.dll cũ. Tắt game này, mở lại rồi bấm Đăng nhập");
                return;
            }
            PauseRow(r.Pid);   // Sandy: vào game xong chờ Sandy bấm, không tự chạy auto
            r.Phase = GLPhase.Login;
            r.PhaseSince = now;
            SetStatus(r, "Đăng nhập");
        }

        private void TickLogin(GLRun r, int now)
        {
            var acc = FindAcc(r.Pid);
            if (acc == null)
            {
                if (!ProcessAlive(r.Pid)) { Fail(r, "Game bị tắt khi đang đăng nhập"); return; }
                return;
            }
            if (InGame(acc)) { EnterPlaying(r, acc, now); return; }
            if (unchecked(now - r.PhaseSince) > 180000) { Fail(r, "Quá 3 phút chưa vào được game"); return; }

            string st = acc.Mem.QueryLua("__KL3D_OUT = KL3DLogin.State()");
            if (string.IsNullOrEmpty(st)) { SetStatus(r, "Chờ game phản hồi"); return; }
            int bar = st.IndexOf('|');
            string screen = bar >= 0 ? st.Substring(0, bar) : st;
            string msg = bar >= 0 ? st.Substring(bar + 1).Trim().TrimEnd('/', ' ') : "";

            if (msg.Length > 0 && msg != r.LastMsg)
            {
                r.LastMsg = msg;
                Say("[" + r.Profile.Name + "] Game báo: " + msg);
                if (IsFatalMessage(msg)) { Stop(r, "Game báo: " + msg); return; }
            }
            if (screen != r.LastScreen) { r.LastScreen = screen; r.LastAction = 0; }

            switch (screen)
            {
                case "SERVER":
                    if (r.LastAction != 0 && unchecked(now - r.LastAction) < 5000) return;
                    r.LastAction = now;
                    {
                        int ai, si;
                        ServerIndex(r.Profile, out ai, out si);
                        string res = acc.Mem.QueryLua(string.Format("__KL3D_OUT = KL3DLogin.SelectServer({0}, {1}, {2}, {3})",
                            ai, si, LuaBytes(r.Profile.Area, acc), LuaBytes(r.Profile.Server, acc)));
                        if (res.StartsWith("LOI")) { Stop(r, "Chọn server: " + res.Substring(4)); return; }
                        SetStatus(r, "Chọn server");
                    }
                    return;

                case "LOGON":
                    if (r.LastSubmit != 0 && unchecked(now - r.LastSubmit) < 12000) { SetStatus(r, "Chờ kiểm tra tài khoản"); return; }
                    if (r.Submits >= 2) { Stop(r, "Đăng nhập 2 lần không vào được (sai mật khẩu hoặc tài khoản bị khoá?)"); return; }
                    if (r.LastAction != 0 && unchecked(now - r.LastAction) < 2000) return;   // màn vừa hiện, chờ ô nhập sẵn sàng
                    if (r.LastAction == 0) { r.LastAction = now; return; }
                    {
                        string pass = LoginProfileStore.Unprotect(r.Profile.PassEnc);
                        if (pass == null) { Stop(r, "Không giải mã được mật khẩu (file chép từ máy khác?) - Sửa profile, nhập lại"); return; }
                        byte[] secret = acc.Mem.LuaEncoding.GetBytes(pass);
                        pass = null;
                        string res;
                        try
                        {
                            res = acc.Mem.QueryLuaWithSecret("__KL3D_OUT = KL3DLogin.Login(" + LuaBytes(r.Profile.User, acc) + ")", secret);
                        }
                        finally { Array.Clear(secret, 0, secret.Length); }
                        r.Submits++;
                        r.LastSubmit = now;
                        if (res.StartsWith("LOI")) { Stop(r, "Nhập tài khoản: " + res.Substring(4)); return; }
                        SetStatus(r, "Gửi tài khoản (lần " + r.Submits + ")");
                    }
                    return;

                case "ROLE":
                    if (r.LastAction != 0 && unchecked(now - r.LastAction) < 10000) { SetStatus(r, "Chờ vào game"); return; }
                    if (r.LastAction == 0) { r.LastAction = now - 8000; return; }   // chờ 2 giây cho danh sách nhân vật
                    r.LastAction = now;
                    {
                        string roles = acc.Mem.QueryLua("__KL3D_OUT = KL3DLogin.Roles()");
                        int b2 = roles.IndexOf('|');
                        int n = 0;
                        if (b2 > 0) int.TryParse(roles.Substring(0, b2), out n);
                        string[] names = b2 >= 0 && b2 + 1 < roles.Length ? roles.Substring(b2 + 1).Split(';') : new string[0];
                        if (n <= 0) { SetStatus(r, "Chờ danh sách nhân vật"); return; }
                        int idx = -1;
                        string want = (r.Profile.RoleName ?? "").Trim();
                        if (want.Length > 0)
                            for (int i = 0; i < names.Length && i < n; i++)
                                if (string.Equals(names[i].Trim(), want, StringComparison.OrdinalIgnoreCase)) { idx = i; break; }
                        if (idx < 0)
                        {
                            if (r.Profile.RoleIndex <= 0)
                            {
                                r.Phase = GLPhase.Idle;
                                SetStatus(r, want.Length > 0 ? "Không thấy NV \"" + want + "\", dừng ở màn chọn NV" : "Dừng ở màn chọn nhân vật");
                                Say("[" + r.Profile.Name + "] " + r.Status + ".");
                                return;
                            }
                            idx = r.Profile.RoleIndex - 1;
                            if (idx >= n) { Stop(r, "Tài khoản chỉ có " + n + " nhân vật, không có số " + r.Profile.RoleIndex); return; }
                            if (want.Length > 0) Say("[" + r.Profile.Name + "] Không thấy nhân vật \"" + want + "\", vào nhân vật số " + r.Profile.RoleIndex + ".");
                        }
                        string res = acc.Mem.QueryLua("__KL3D_OUT = KL3DLogin.Enter(" + idx + ")");
                        if (res.StartsWith("LOI")) { Stop(r, "Vào game: " + res.Substring(4)); return; }
                        SetStatus(r, "Vào game: " + (idx < names.Length ? names[idx] : "#" + (idx + 1)));
                    }
                    return;

                case "CREATE":
                    Stop(r, "Tài khoản chưa có nhân vật (đang ở màn tạo nhân vật)");
                    return;

                case "QUEST":
                    SetStatus(r, "Game đang hỏi, xem cửa sổ game");
                    return;

                default:
                    // Đang tải / ngoài các màn đăng nhập (vd rớt mạng còn kẹt trong cảnh game): quay về chọn server 1 lần.
                    if (!r.BackTried && unchecked(now - r.PhaseSince) > 45000)
                    {
                        r.BackTried = true;
                        acc.Mem.QueryLua("__KL3D_OUT = KL3DLogin.BackToServer()");
                        SetStatus(r, "Quay về chọn server");
                        return;
                    }
                    SetStatus(r, "Chờ màn đăng nhập");
                    return;
            }
        }

        private void TickPlaying(GLRun r, int now)
        {
            var acc = FindAcc(r.Pid);
            bool alive = acc != null || ProcessAlive(r.Pid);
            if (r.ClosedOnPurpose)
            {
                if (!alive)
                {
                    ClearClosedOnPurpose(r);
                    r.Phase = GLPhase.Idle;
                    r.LostSince = 0;
                    r.LostNotified = false;
                    r.PendingResume = false;
                    r.PendingResumeChar = "";
                    r.ResumeReadySince = 0;
                    SetStatus(r, "Đã đóng vì xong ngày");
                    return;
                }
                if (unchecked(now - r.ClosedOnPurposeAt) >= CLOSE_MARK_MS)
                {
                    ClearClosedOnPurpose(r);
                    r.LostSince = 0;
                    if (r.Profile != null)
                        Say("[" + r.Profile.Name + "] Game vẫn còn sau khi đóng, bật lại tự đăng nhập lại.");
                }
                else if (acc == null || !InGame(acc))
                {
                    return;
                }
            }
            if (acc != null && InGame(acc))
            {
                if (r.LostSince != 0 && !r.PendingResume)
                    SetStatus(r, "Đang chơi: " + acc.CharName);
                r.LostSince = 0;
                r.LostNotified = false;
                if (r.PendingResume)
                {
                    if (!string.Equals(acc.CharName, r.PendingResumeChar, StringComparison.OrdinalIgnoreCase))
                    {
                        r.PendingResume = false;
                        r.PendingResumeChar = "";
                        r.ResumeReadySince = 0;
                        _wasAutoByChar[acc.CharName] = acc.IsAutoEnabled;
                        SetStatus(r, "Đang chơi: " + acc.CharName);
                    }
                    else if (acc.IsAutoEnabled)
                    {
                        r.PendingResume = false;
                        r.PendingResumeChar = "";
                        r.ResumeReadySince = 0;
                        _wasAutoByChar[acc.CharName] = true;
                        SetStatus(r, "Đang chơi: " + acc.CharName);
                    }
                    else if (acc.HasLoadedSavedProfile && acc.Mem != null && acc.Mem.IsCoreInjected())
                    {
                        if (r.ResumeReadySince == 0) r.ResumeReadySince = now;
                        if (unchecked(now - r.ResumeReadySince) >= RESUME_WAIT_MS)
                        {
                            r.PendingResume = false;
                            r.PendingResumeChar = "";
                            r.ResumeReadySince = 0;
                            if (ResumeRow != null) ResumeRow(acc.Pid);
                            _wasAutoByChar[acc.CharName] = acc.IsAutoEnabled;
                            SetStatus(r, "Đang chơi: " + acc.CharName);
                            Say("[" + r.Profile.Name + "] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).");
                        }
                    }
                    else
                    {
                        r.ResumeReadySince = 0;
                    }
                }
                else
                {
                    _wasAutoByChar[acc.CharName] = acc.IsAutoEnabled;
                }
                if (r.Relogs > 0 && unchecked(now - r.PlayingSince) > 600000) r.Relogs = 0;   // chơi ổn 10 phút: xoá đếm
                return;
            }
            if (acc == null && alive) return;   // game đang đổi cửa sổ / chưa gắn lại
            if (r.LostSince == 0) r.LostSince = now;
            if (alive && unchecked(now - r.LostSince) < 20000)
            {
                SetStatus(r, "Mất nhân vật, chờ xác nhận...");
                return;
            }
            if (!r.LostNotified)
            {
                r.LostNotified = true;
                Say("[" + r.Profile.Name + "] " + (alive ? "Nhân vật thoát khỏi game (rớt mạng?)." : "Game đã tắt."));
                if (OnDisconnected != null)
                {
                    string who = (acc != null && !string.IsNullOrEmpty(acc.ProfileCharName)) ? acc.ProfileCharName : r.Profile.Name;
                    try { OnDisconnected(r.Pid, who, alive); } catch { }
                }
            }
            if (!r.Profile.AutoRelog)
            {
                r.Phase = GLPhase.Idle;
                SetStatus(r, alive ? "Đã thoát nhân vật" : "Game đã tắt");
                return;
            }
            int left = RELOG_WAIT_MS - unchecked(now - r.LostSince);
            if (left > 0) { SetStatus(r, "Rớt, đăng nhập lại sau " + (left / 1000 + 1) + "s"); return; }
            if (r.Relogs >= RELOG_MAX) { Stop(r, "Đã đăng nhập lại " + RELOG_MAX + " lần liền, dừng"); return; }
            if (!alive && WaitForLauncherIfNeeded(r, now)) return;
            r.Relogs++;
            Say("[" + r.Profile.Name + "] Đăng nhập lại lần " + r.Relogs + "/" + RELOG_MAX + ".");
            BeginLogin(r, alive, !alive);
        }

        private void EnterPlaying(GLRun r, AccountContext acc, int now)
        {
            ClearClosedOnPurpose(r);
            r.Phase = GLPhase.Playing;
            r.PlayingSince = now;
            r.LostSince = 0;
            r.LostNotified = false;
            r.PendingResume = false;
            r.PendingResumeChar = "";
            r.ResumeReadySince = 0;

            bool wasRunning = false;
            if (r.Relogs > 0 && r.Profile != null && r.Profile.ResumeAutoOnRelog && !string.IsNullOrEmpty(acc.CharName))
                _wasAutoByChar.TryGetValue(acc.CharName, out wasRunning);

            if (wasRunning)
            {
                r.PendingResume = true;
                r.PendingResumeChar = acc.CharName;
                r.ResumeReadySince = (acc.HasLoadedSavedProfile && acc.Mem != null && acc.Mem.IsCoreInjected()) ? now : 0;
                SetStatus(r, "Đang chơi: " + acc.CharName + " (chờ chạy tiếp)");
                Say("[" + r.Profile.Name + "] Đã vào game: " + acc.CharName + " (PID " + acc.Pid + "). Sẽ tự chạy tiếp auto sau 10 giây.");
            }
            else
            {
                if (!string.IsNullOrEmpty(acc.CharName))
                    _wasAutoByChar[acc.CharName] = acc.IsAutoEnabled;
                SetStatus(r, "Đang chơi: " + acc.CharName);
                Say("[" + r.Profile.Name + "] Đã vào game: " + acc.CharName + " (PID " + acc.Pid + "). Auto để Tạm dừng, tích ô để chạy.");
            }
        }

        private void Fail(GLRun r, string why)
        {
            Say("[" + r.Profile.Name + "] " + why + ".");
            if (r.Profile.AutoRelog && r.Relogs < RELOG_MAX)
            {
                r.Relogs++;
                bool alive = r.Pid != 0 && ProcessAlive(r.Pid);
                Say("[" + r.Profile.Name + "] Thử lại lần " + r.Relogs + "/" + RELOG_MAX + ".");
                BeginLogin(r, alive, !alive);
                return;
            }
            Stop(r, why);
        }

        private void Stop(GLRun r, string why)
        {
            ClearClosedOnPurpose(r);
            r.Phase = GLPhase.Stopped;
            r.PendingResume = false; r.PendingResumeChar = ""; r.ResumeReadySince = 0;
            ClearLauncherWait(r);
            SetStatus(r, "Dừng: " + why);
            Say("[" + r.Profile.Name + "] DỪNG: " + why + ".");
        }

        private void SetStatus(GLRun r, string s)
        {
            if (r.Status == s) return;
            r.Status = s;
            var h = Changed;
            if (h != null) h();
        }

        private void Say(string s)
        {
            if (Log == null) return;
            Log(LogMask.MaskNames("L-Login " + s, AllKnownUsers()));
        }

        internal List<string> AllKnownUsers()
        {
            var users = new List<string>();
            if (Profiles != null)
            {
                for (int i = 0; i < Profiles.Count; i++)
                {
                    if (Profiles[i] != null && !string.IsNullOrEmpty(Profiles[i].User))
                        users.Add(Profiles[i].User);
                }
            }
            foreach (var r in _runs.Values)
            {
                if (r != null && r.Profile != null && !string.IsNullOrEmpty(r.Profile.User))
                    users.Add(r.Profile.User);
            }
            return users;
        }

        // Sai mật khẩu / khoá / xác minh / client cũ: dừng hẳn, không thử lại (tránh bị khoá tài khoản).
        private static bool IsFatalMessage(string m)
        {
            string t = m.ToLowerInvariant();
            string[] keys = { "mật khẩu", "mat khau", "khóa", "khoá", "khoa tai khoan", "xác minh", "xác thực", "điện thoại", "phiên bản", "cập nhật", "bị xóa", "bị xoá", "đã bị cấm" };
            foreach (string k in keys) if (t.Contains(k)) return true;
            return false;
        }

        private void ServerIndex(LoginProfile p, out int ai, out int si)
        {
            ai = -1; si = -1;
            var areas = GameFolder.ReadServers(GetGameDir());
            for (int i = 0; i < areas.Count; i++)
            {
                if (areas[i].Name != p.Area) continue;
                ai = i;
                si = areas[i].Servers.IndexOf(p.Server);
                return;
            }
        }

        // Chuỗi -> string.char(...) theo bảng mã game: không cần thoát ký tự, không lỗi bảng mã.
        private static string LuaBytes(string s, AccountContext acc)
        {
            byte[] b = acc.Mem.LuaEncoding.GetBytes(s ?? "");
            if (b.Length == 0) return "\"\"";
            var sb = new StringBuilder("string.char(");
            for (int i = 0; i < b.Length; i++) { if (i > 0) sb.Append(','); sb.Append(b[i]); }
            return sb.Append(')').ToString();
        }

        private AccountContext FindAcc(int pid)
        {
            if (pid == 0) return null;
            foreach (var a in GetAccounts()) if (a.Pid == pid) return a;
            return null;
        }

        private bool PidTaken(int pid, GLRun self)
        {
            foreach (var r in _runs.Values)
                if (r != self && r.Pid == pid && r.Phase != GLPhase.Idle && r.Phase != GLPhase.Stopped) return true;
            return false;
        }

        private static bool InGame(AccountContext a)
        {
            return a != null && !string.IsNullOrEmpty(a.CharName) && !a.CharName.StartsWith("(");
        }

        private static bool ProcessAlive(int pid)
        {
            if (pid <= 0) return false;
            try { using (var p = Process.GetProcessById(pid)) return !p.HasExited; }
            catch { return false; }
        }

        private static int Now() { return Environment.TickCount; }

    }

    // ---------------------------------------------------------------------------
    // Form danh sách profile (không chặn: để mở trong khi đăng nhập, cột Trạng thái tự cập nhật)
    // ---------------------------------------------------------------------------
    internal sealed class LoginProfileManagerForm : Form
    {
        private readonly GLoginManager _mgr;
        private readonly Func<string> _getGameDir;
        private readonly Action<string> _log;
        private readonly ListView _lv;
        private readonly Timer _refresh = new Timer { Interval = 1000 };
        private bool _loading;

        public LoginProfileManagerForm(GLoginManager mgr, Func<string> getGameDir, Action<string> log)
        {
            _mgr = mgr;
            _getGameDir = getGameDir;
            _log = log;

            Text = "L-Login - Quản lý profile đăng nhập";
            Font = new Font("Tahoma", 8.25f);
            StartPosition = FormStartPosition.CenterParent;
            ClientSize = new Size(720, 330);
            MinimumSize = new Size(640, 280);
            ShowInTaskbar = false;

            _lv = new ListView
            {
                View = View.Details, FullRowSelect = true, CheckBoxes = true, HideSelection = false, MultiSelect = false,
                Location = new Point(8, 8), Size = new Size(704, 220),
                Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right | AnchorStyles.Bottom
            };
            _lv.Columns.Add("Tên gợi nhớ", 110);
            _lv.Columns.Add("Tài khoản", 90);
            _lv.Columns.Add("Server", 110);
            _lv.Columns.Add("Nhân vật", 110);
            _lv.Columns.Add("Login lại", 58);
            _lv.Columns.Add("Trạng thái", 210);
            _lv.DoubleClick += (s, e) => EditSelected();
            _lv.ItemChecked += (s, e) =>
            {
                if (_loading) return;
                var p = e.Item.Tag as LoginProfile;
                if (p != null) { p.Enabled = e.Item.Checked; SaveAll(); }
            };
            Controls.Add(_lv);

            int y = 236;
            var bAdd = MakeButton("Thêm", 8, y, 60, (s, e) => AddProfile());
            var bEdit = MakeButton("Sửa", 72, y, 60, (s, e) => EditSelected());
            var bDel = MakeButton("Xoá", 136, y, 60, (s, e) => DeleteSelected());
            var bUp = MakeButton("▲", 200, y, 26, (s, e) => MoveSelected(-1));
            var bDown = MakeButton("▼", 230, y, 26, (s, e) => MoveSelected(1));
            var bLogin = MakeButton("Đăng nhập", 266, y, 84, (s, e) => LoginSelected());
            var bLoginAll = MakeButton("Đăng nhập tất cả", 354, y, 116, (s, e) => LoginAll());
            var bStop = MakeButton("Dừng", 474, y, 60, (s, e) => _mgr.StopAll());
            bLogin.BackColor = bLoginAll.BackColor = Color.FromArgb(200, 230, 201);
            bStop.BackColor = Color.FromArgb(255, 205, 210);
            var tip = new ToolTip();
            tip.SetToolTip(bLogin, "Đăng nhập dòng đang chọn: dùng game đang ở màn đăng nhập, không có thì mở game mới.");
            tip.SetToolTip(bLoginAll, "Đăng nhập lần lượt các dòng được tích (mở game cách nhau 20 giây).");
            tip.SetToolTip(bStop, "Dừng mọi việc đăng nhập / đăng nhập lại. Game đang mở giữ nguyên.");

            var bUpdate = MakeButton("Mở Update client (Launcher.exe)", 8, y + 30, 220,
                (s, e) => GameFolder.OpenUpdateClient(this, _getGameDir(), _log));
            bUpdate.BackColor = Color.FromArgb(255, 224, 178);
            var lblFile = new Label
            {
                AutoSize = false, Location = new Point(236, y + 30), Size = new Size(476, 30),
                ForeColor = Color.DimGray,
                Text = "Lưu ở bin\\KL3DAuto.accounts, mật khẩu mã hoá (chỉ user Windows này đọc được).\nThư mục game: ô \"Thư mục Kiếm Long\" ở tab Tiện ích.",
                Anchor = AnchorStyles.Bottom | AnchorStyles.Left | AnchorStyles.Right
            };
            foreach (Control c in new Control[] { bAdd, bEdit, bDel, bUp, bDown, bLogin, bLoginAll, bStop, bUpdate })
                c.Anchor = AnchorStyles.Bottom | AnchorStyles.Left;
            Controls.AddRange(new Control[] { bAdd, bEdit, bDel, bUp, bDown, bLogin, bLoginAll, bStop, bUpdate, lblFile });

            if (_mgr.LoadError != null)
                MessageBox.Show("Không đọc được " + LoginProfileStore.FilePath + ":\n" + _mgr.LoadError, "L-Login");

            _refresh.Tick += (s, e) => RefreshStatus();
            _refresh.Start();
            FormClosed += (s, e) => _refresh.Dispose();
            RefreshList();
        }

        private Button MakeButton(string text, int x, int y, int w, EventHandler click)
        {
            var b = new Button { Text = text, Location = new Point(x, y), Size = new Size(w, 24), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(215, 232, 248) };
            if (click != null) b.Click += click;
            return b;
        }

        private static string RoleText(LoginProfile p)
        {
            string n = p.RoleIndex <= 0 ? "dừng ở chọn NV" : ("#" + p.RoleIndex);
            return p.RoleName.Length > 0 ? p.RoleName + " (" + n + ")" : n;
        }

        private void RefreshList(LoginProfile select = null)
        {
            _loading = true;
            _lv.BeginUpdate();
            _lv.Items.Clear();
            foreach (var p in _mgr.Profiles)
            {
                var it = new ListViewItem(new[]
                {
                    p.Name, p.User, p.Server.Length > 0 ? p.Server : p.Area, RoleText(p), p.AutoRelog ? "Có" : "",
                    p.PassEnc.Length > 0 ? _mgr.RunOf(p).Status : "Chưa có mật khẩu"
                }) { Tag = p, Checked = p.Enabled };
                _lv.Items.Add(it);
                if (p == select) it.Selected = true;
            }
            _lv.EndUpdate();
            _loading = false;
        }

        private void RefreshStatus()
        {
            foreach (ListViewItem it in _lv.Items)
            {
                var p = it.Tag as LoginProfile;
                if (p == null || p.PassEnc.Length == 0) continue;
                string s = _mgr.RunOf(p).Status;
                if (it.SubItems[5].Text != s) it.SubItems[5].Text = s;
            }
        }

        private LoginProfile Selected
        {
            get { return _lv.SelectedItems.Count > 0 ? _lv.SelectedItems[0].Tag as LoginProfile : null; }
        }

        private void SaveAll()
        {
            try { _mgr.Save(); }
            catch (Exception ex) { MessageBox.Show(this, "Không lưu được profile: " + ex.Message, "L-Login"); }
        }

        private void LoginSelected()
        {
            var p = Selected;
            if (p == null) { MessageBox.Show(this, "Chọn 1 dòng trước.", "L-Login"); return; }
            _mgr.Start(p);
        }

        private void LoginAll()
        {
            int n = 0;
            foreach (var p in _mgr.Profiles) if (p.Enabled) { _mgr.Start(p); n++; }
            if (n == 0) MessageBox.Show(this, "Chưa tích dòng nào.", "L-Login");
        }

        private void LogMasked(string s, params string[] them)
        {
            if (_log == null) return;
            var names = _mgr != null ? _mgr.AllKnownUsers() : new List<string>();
            if (them != null)
            {
                for (int i = 0; i < them.Length; i++)
                    if (!string.IsNullOrEmpty(them[i])) names.Add(them[i]);
            }
            _log(LogMask.MaskNames(s, names));
        }

        private void AddProfile()
        {
            using (var dlg = new LoginProfileEditForm(null, _getGameDir()))
            {
                if (dlg.ShowDialog(this) != DialogResult.OK) return;
                _mgr.Profiles.Add(dlg.Result);
                SaveAll();
                RefreshList(dlg.Result);
                LogMasked("L-Login: thêm profile \"" + dlg.Result.Name + "\" (" + dlg.Result.User + ").", dlg.Result.User);
            }
        }

        private void EditSelected()
        {
            var p = Selected;
            if (p == null) return;
            if (_mgr.IsActive(p)) { MessageBox.Show(this, "Profile đang đăng nhập / đang chơi. Bấm Dừng trước khi sửa.", "L-Login"); return; }
            using (var dlg = new LoginProfileEditForm(p, _getGameDir()))
            {
                if (dlg.ShowDialog(this) != DialogResult.OK) return;
                int i = _mgr.Profiles.IndexOf(p);
                _mgr.Forget(p);
                _mgr.Profiles[i] = dlg.Result;
                SaveAll();
                RefreshList(dlg.Result);
                LogMasked("L-Login: sửa profile \"" + dlg.Result.Name + "\".", p.User, dlg.Result.User);
            }
        }

        private void DeleteSelected()
        {
            var p = Selected;
            if (p == null) return;
            if (_mgr.IsActive(p)) { MessageBox.Show(this, "Profile đang đăng nhập / đang chơi. Bấm Dừng trước khi xoá.", "L-Login"); return; }
            if (MessageBox.Show(this, "Xoá profile \"" + p.Name + "\" (" + p.User + ")?", "L-Login",
                    MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            _mgr.Forget(p);
            _mgr.Profiles.Remove(p);
            SaveAll();
            RefreshList();
            LogMasked("L-Login: xoá profile \"" + p.Name + "\".", p.User);
        }

        private void MoveSelected(int dir)
        {
            var p = Selected;
            if (p == null) return;
            var list = _mgr.Profiles;
            int i = list.IndexOf(p), j = i + dir;
            if (j < 0 || j >= list.Count) return;
            list[i] = list[j]; list[j] = p;
            SaveAll();
            RefreshList(p);
        }
    }

    // ---------------------------------------------------------------------------
    // Hộp Thêm / Sửa profile
    // ---------------------------------------------------------------------------
    internal sealed class LoginProfileEditForm : Form
    {
        public LoginProfile Result { get; private set; }

        private readonly LoginProfile _orig;
        private readonly TextBox _txtName, _txtUser, _txtPass, _txtRoleName;
        private readonly ComboBox _cboArea, _cboServer;
        private readonly NumericUpDown _numRole;
        private readonly CheckBox _chkRelog, _chkResumeAuto, _chkShow;
        private List<LoginArea> _areas = new List<LoginArea>();
        private readonly string _gameDir;

        public LoginProfileEditForm(LoginProfile p, string gameDir)
        {
            _orig = p;
            _gameDir = gameDir ?? "";
            Text = p == null ? "Thêm profile" : "Sửa profile";
            Font = new Font("Tahoma", 8.25f);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = MinimizeBox = false;
            StartPosition = FormStartPosition.CenterParent;
            ShowInTaskbar = false;

            int y = 10;
            _txtName = AddText("Tên gợi nhớ", ref y);
            _txtUser = AddText("Tài khoản", ref y);
            _txtPass = AddText("Mật khẩu", ref y);
            _txtPass.UseSystemPasswordChar = true;
            _txtPass.Width = 210;
            _chkShow = new CheckBox { Text = "Hiện", Location = new Point(330, y - 27), AutoSize = true };
            _chkShow.CheckedChanged += (s, e) => _txtPass.UseSystemPasswordChar = !_chkShow.Checked;
            Controls.Add(_chkShow);
            if (p != null)
            {
                Controls.Add(new Label { Text = "(để trống = giữ mật khẩu cũ)", Location = new Point(110, y - 4), AutoSize = true, ForeColor = Color.DimGray });
                y += 14;
            }

            _cboArea = AddCombo("Cụm", ref y);
            _cboServer = AddCombo("Server", ref y);
            _cboArea.SelectedIndexChanged += (s, e) => FillServers(null);

            _txtRoleName = AddText("Tên nhân vật", ref y);
            Controls.Add(new Label { Text = "Số thứ tự NV", Location = new Point(10, y + 3), AutoSize = true });
            _numRole = new NumericUpDown { Location = new Point(110, y), Width = 45, Minimum = 0, Maximum = 9, Value = 1 };
            Controls.Add(_numRole);
            Controls.Add(new Label { Text = "dùng khi không thấy tên; 0 = dừng ở màn chọn NV", Location = new Point(160, y + 3), AutoSize = true, ForeColor = Color.DimGray });
            y += 27;

            _chkRelog = new CheckBox { Text = "Tự đăng nhập lại khi rớt mạng (đợi 30 giây, tối đa 5 lần)", Location = new Point(110, y), AutoSize = true };
            Controls.Add(_chkRelog);
            y += 24;

            _chkResumeAuto = new CheckBox { Text = "Đăng nhập lại do rớt thì tự chạy tiếp auto", Location = new Point(110, y), AutoSize = true };
            Controls.Add(_chkResumeAuto);
            y += 30;

            var bOk = new Button { Text = "Lưu", Location = new Point(250, y), Size = new Size(76, 24) };
            var bCancel = new Button { Text = "Huỷ", Location = new Point(334, y), Size = new Size(76, 24), DialogResult = DialogResult.Cancel };
            bOk.Click += (s, e) => OnSave();
            Controls.Add(bOk); Controls.Add(bCancel);
            AcceptButton = bOk; CancelButton = bCancel;
            ClientSize = new Size(420, y + 34);

            if (p != null)
            {
                _txtName.Text = p.Name; _txtUser.Text = p.User;
                _numRole.Value = Math.Max(0, Math.Min(9, p.RoleIndex));
                _txtRoleName.Text = p.RoleName; _chkRelog.Checked = p.AutoRelog;
                _chkResumeAuto.Checked = p.ResumeAutoOnRelog;
            }
            LoadServers();
        }

        private TextBox AddText(string label, ref int y)
        {
            Controls.Add(new Label { Text = label, Location = new Point(10, y + 3), AutoSize = true });
            var t = new TextBox { Location = new Point(110, y), Width = 300 };
            Controls.Add(t);
            y += 27;
            return t;
        }

        private ComboBox AddCombo(string label, ref int y)
        {
            Controls.Add(new Label { Text = label, Location = new Point(10, y + 3), AutoSize = true });
            var c = new ComboBox { Location = new Point(110, y), Width = 300, DropDownStyle = ComboBoxStyle.DropDown };
            Controls.Add(c);
            y += 27;
            return c;
        }

        // Cụm/server đọc từ _Patch_\LoginServer.txt của game. Không đọc được thì vẫn cho gõ tay.
        private void LoadServers()
        {
            string keepArea = _orig != null ? _orig.Area : "";
            string keepServer = _orig != null ? _orig.Server : "";
            try { _areas = GameFolder.ReadServers(_gameDir); }
            catch { _areas = new List<LoginArea>(); }
            _cboArea.Items.Clear();
            foreach (var a in _areas) _cboArea.Items.Add(a);
            int idx = -1;
            for (int i = 0; i < _areas.Count; i++) if (_areas[i].Name == keepArea) idx = i;
            if (idx >= 0) _cboArea.SelectedIndex = idx;
            else if (keepArea.Length > 0) _cboArea.Text = keepArea;
            else if (_areas.Count > 0) _cboArea.SelectedIndex = 0;
            FillServers(keepServer);
        }

        private void FillServers(string keep)
        {
            if (keep == null) keep = "";
            _cboServer.Items.Clear();
            var a = _cboArea.SelectedItem as LoginArea;
            if (a != null) foreach (var s in a.Servers) _cboServer.Items.Add(s);
            int idx = keep.Length > 0 ? _cboServer.Items.IndexOf(keep) : -1;
            if (idx >= 0) _cboServer.SelectedIndex = idx;
            else if (keep.Length > 0) _cboServer.Text = keep;
            else if (_cboServer.Items.Count > 0) _cboServer.SelectedIndex = 0;
        }

        private void OnSave()
        {
            string user = _txtUser.Text.Trim();
            if (user.Length == 0) { MessageBox.Show(this, "Chưa nhập tài khoản.", Text); _txtUser.Focus(); return; }
            bool needPass = _orig == null || string.IsNullOrEmpty(_orig.PassEnc);
            if (needPass && _txtPass.Text.Length == 0) { MessageBox.Show(this, "Chưa nhập mật khẩu.", Text); _txtPass.Focus(); return; }
            if (_cboServer.Text.Trim().Length == 0) { MessageBox.Show(this, "Chưa chọn server.", Text); _cboServer.Focus(); return; }

            var p = _orig != null ? _orig.Clone() : new LoginProfile();
            p.Name = _txtName.Text.Trim().Length > 0 ? _txtName.Text.Trim() : user;
            p.User = user;
            if (_txtPass.Text.Length > 0)
            {
                try { p.PassEnc = LoginProfileStore.Protect(_txtPass.Text); }
                catch (Exception ex) { MessageBox.Show(this, "Không mã hoá được mật khẩu: " + ex.Message, Text); return; }
            }
            _txtPass.Text = "";
            p.Area = _cboArea.Text.Trim();
            p.Server = _cboServer.Text.Trim();
            p.RoleIndex = (int)_numRole.Value;
            p.RoleName = _txtRoleName.Text.Trim();
            p.GameDir = "";
            p.AutoRelog = _chkRelog.Checked;
            p.ResumeAutoOnRelog = _chkResumeAuto.Checked;
            Result = p;
            DialogResult = DialogResult.OK;
            Close();
        }
    }
}
