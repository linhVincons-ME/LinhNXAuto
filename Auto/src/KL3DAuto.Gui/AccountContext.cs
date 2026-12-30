using System;
using System.Collections.Generic;
using KL3DAuto.Bridge;

namespace KL3DAuto.Gui
{
    /// <summary>
    /// Trạng thái và cấu hình độc lập cho mỗi cửa sổ game KL3DClient.exe (hỗ trợ nhiều tài khoản).
    /// </summary>
    internal sealed class AccountContext : IDisposable
    {
        public int Pid { get; private set; }
        public KL3DMemory Mem { get; private set; }

        public bool IsAutoEnabled = true;
        public string CharName = "(Chọn NV)";
        public float HpPct = 100f;
        public int MpPct = 100;
        public string PetHpText = "--";
        public string LastPetSignature = string.Empty;
        public int LastSceneId = -1;
        public string LastSceneName = string.Empty;
        public int LastPosX = 0;
        public int LastPosY = 0;
        public int BagUsed = 0;
        public int BagMax = 0;
        public bool IsDead = false;
        public bool AutoTrainOn = false;
        public bool GameHidden = false;
        // Ẩn game kiểu không thu nhỏ (SPEC_AN_GAME_Q_BANG C3) & đo ngủ khi ẩn (C2)
        public bool HiddenOffscreenMode = false;
        public bool HasSavedWinPos = false;
        public int SavedWinX = 0, SavedWinY = 0;
        public int SavedExStyle = 0;
        public int HiddenLastRealTick = 0;
        public long HiddenLastGameTick = 0;
        public double HiddenLastPosX = 0, HiddenLastPosY = 0;
        public int HiddenAct2StuckCount = 0;
        public bool ResetTamOnFirstLoadDone = false;
        // Tab Tiện ích (06/12): giờ online, tốc độ train, số lần rao chat, tự lên cấp
        public DateTime OnlineSince = DateTime.Now, TrainResetAt = DateTime.Now;
        public long ExpGainReset, ExpGainTotal, NeedExp, CurExp;
        public int ChatCount, Level, LevelUpAt;

        public bool UiHelperBootstrapped = false;
        public bool LuaBootstrapped = false;
        public int HelperRetryAt = 0;
        public int AutoLuaRetryAt = 0;
        public int LuaStampCheckAt = 0;
        public DateTime LuaStamp = DateTime.MinValue;

        public bool FightWasOn = false;
        public bool LootFilterPending = false;
        public int PauseFightUntil = 0;
        public bool BagFullLogged = false;
        public int LastChatTick = 0;
        public string LastModuleCfg = string.Empty;
        public string ObjMgrSourceLogged;
        public string ModuleStatus = string.Empty;
        public string VeThanhStatus = string.Empty;
        public bool PetWasOut = false;
        public string LastDeathState = string.Empty;
        public string LastLootState = string.Empty;
        public int SkillCursor = 0;
        public readonly Dictionary<string, int> SkillLastCast = new Dictionary<string, int>();
        public readonly Dictionary<string, int> BuffLastCast = new Dictionary<string, int>();
        public readonly Dictionary<string, int> TimedItemLastUse = new Dictionary<string, int>();
        public int LastBuffTick = 0;
        public bool SkillsAutoLoaded = false;
        public int LastSkillCount = -1;
        public int LastSkillCountCheckTick = 0;
        public bool BuffInAtkWarned = false;
        public bool KmnhMocDonWarned = false;
        public readonly Dictionary<int, string> FSlotNames = new Dictionary<int, string>();

        // Dự đoán tốc độ train (Tiện ích, 06/12)
        public int ExpNextAt, ExpBaseTick;
        public long ExpBase, ExpLast;
        public double ExpPerHour;
        public string TrainSpeedText = string.Empty;

        // SAFE-01 (46c): Báo động đứng im / tử vong / mất kết nối
        public DateTime IdleSince = DateTime.MinValue;
        public string IdleSig = string.Empty;
        public bool IdleAlarmed = false;
        public bool WasInGame = false;
        public bool DisconnectAlarmed = false;
        public DateTime NotInGameSince = DateTime.MinValue;
        public DateTime InGameSince = DateTime.MinValue;
        // FIX-27 F3.3: thời điểm gần nhất thấy kết nối TCP ESTABLISHED của PID này
        public DateTime LastTcpEstablishedAt = DateTime.MinValue;
        public bool DeathAlarmed = false;
        public DateTime LastAlarmSoundAt = DateTime.MinValue;
        public DateTime IdleExitRequestedAt = DateTime.MinValue;
        // MENU-01 (46k): thời điểm TickCount lúc chọn "Thoát + đăng nhập lại" từ menu chuột phải
        public int ManualExitAt = 0;

        // TEAM (46m): tự đồng ý lời mời đội từ acc trong Auto
        public DateTime TeamAcceptAt = DateTime.MinValue;
        public string TeamStrangerLogged = string.Empty;
        public DateTime TeamAcceptErrAt = DateTime.MinValue;

        // GO-01 (46h): Menu Go tự đi tới điểm đến khi đang Tạm dừng
        public string GoName = string.Empty;
        public int GoMap = -1;
        public int GoX = 0;
        public int GoY = 0;
        public DateTime GoSince = DateTime.MinValue;

        public readonly Dictionary<string, string> Settings = new Dictionary<string, string>();
        public bool HasLoadedSavedProfile = false;
        /// <summary>Tên nhân vật mà Settings hiện thuộc về (05/12): đổi nhân vật trong cùng cửa sổ game thì lưu hồ sơ cũ, nạp hồ sơ mới.</summary>
        public string ProfileCharName;

        // GHOST-01 (46w): nhận diện nhân vật "hiện thành quái" (giữ cấu hình + tự đổi cảnh)
        public bool MySelfGapSinceName = false;
        public string GhostName = string.Empty;
        public DateTime GhostSince = DateTime.MinValue;
        public bool GhostAlarmed = false;
        public int GhostCountToday = 0;
        public string GhostCountDate = string.Empty;
        public bool GhostLuaSynced = false;

        // GĐ 1: Sắp xếp tay nải định kỳ & Tự chạy lại sau 00:05 (Reset ngày)
        public int LastPackUpTick = 0;
        public bool AutoResetMidnightSM = false;
        public bool AutoResetMidnightTN = false;
        public string LastMidnightResetDate = string.Empty;

        // FIX-21c: Tự thoát mềm (A4), Triệu tập theo nhóm (B2), log chưa đặt Key (A3)
        public DateTime SoftExitRequestedAt = DateTime.MinValue;
        // KEEP-01: lý do hẹn thoát mềm & cờ trước khi đặt hẹn để hoàn tác nếu huỷ (mục 12),
        // mốc chết liên tục >=3s (mục 6), theo dõi chờ thử lại QB/SM để báo động 1 lần/đợt khi n>=3 (mục 1)
        public string SoftExitReason = string.Empty;
        public bool SoftExitPrevDisconnectAlarmed = false;
        public int SoftExitPrevAutoClosedAt = 0;
        public DateTime DeadSince = DateTime.MinValue;
        public int RetryWaitLastQB = 0;
        public bool RetryWaitAlarmedQB = false;
        public int RetryWaitLastSM = 0;
        public bool RetryWaitAlarmedSM = false;
        public int SummonMap = -1;
        public int SummonX = 0;
        public int SummonY = 0;
        public DateTime SummonUntil = DateTime.MinValue;
        public bool NoGroupKeyLogged = false;
        // KEY-01: trạng thái Đánh theo Key (đội trưởng)
        public string KeyStatus = string.Empty;
        public string KeyTargetName = string.Empty;

        // FIX-21b: Danh sách ID công thức Chế Dược đã đọc từ game của nhân vật này
        public readonly HashSet<int> LearnedCraftIds = new HashSet<int>();

        // LOG-01 (Đợt A): bộ đệm 40 dòng log gần nhất, theo dõi đứng im/Core bận/CoreVer/tự đóng
        public readonly Queue<string> RecentLog = new Queue<string>();
        public DateTime IdleLogSince = DateTime.MinValue;
        public string IdleLogSig = string.Empty;
        public bool IdleLogged = false;
        public DateTime CoreBanSince = DateTime.MinValue;
        public bool CoreBanLogged = false;
        public bool CoreVerAsked = false;
        public bool CoreCoLastSeh = false;
        public int AutoClosedAt = 0;

        // GHOST-02 (26/12): giả lập "hiện thành quái" từ menu chuột phải
        public bool GhostTest = false;
        public DateTime GhostTestStart = DateTime.MinValue;
        public DateTime GhostTestSceneAt = DateTime.MinValue;
        public int GhostTestPollAt = 0;
        public bool GhostTestEnding = false;

        // HK-01: phím tắt (chế độ đánh cũ cho Ctrl+Q, cảnh báo Core cũ, đường phím, số phím dò đã log)
        public string HotkeyPrevFightMode = string.Empty;
        public bool HotkeyOldCoreLogged = false;
        public string HotkeyRoute = "DU_PHONG";
        public int HotkeyProbeLogged = 0;

        // SEQ-01: trạng thái chạy tuần tự nhiều nhiệm vụ theo từng nhân vật
        public readonly Dictionary<string, string> SeqStopReasons = new Dictionary<string, string>();
        public DateTime SeqTnThieuIdSince = DateTime.MinValue;
        public DateTime SeqWaitSince = DateTime.MinValue;
        public string SeqWaitStatus = string.Empty;
        public bool SeqWaitAlarmed = false;
        public bool SeqDeathPaused = false;
        public bool SeqHadAnyModule = false;

        public AccountContext(int pid)
        {
            Pid = pid;
            Mem = new KL3DMemory();
        }

        public void ResetLuaState()
        {
            LuaBootstrapped = false;
            UiHelperBootstrapped = false;
            HelperRetryAt = 0;
            AutoLuaRetryAt = 0;
            LastModuleCfg = string.Empty;
            LastPetSignature = string.Empty;
            FightWasOn = false;
            LootFilterPending = false;
            VeThanhStatus = string.Empty;
            KeyStatus = string.Empty;
            KeyTargetName = string.Empty;
            SeqTnThieuIdSince = DateTime.MinValue;
            SeqWaitSince = DateTime.MinValue;
            SeqWaitStatus = string.Empty;
            SeqWaitAlarmed = false;
            SeqHadAnyModule = false;
        }

        public void Dispose()
        {
            Mem.Dispose();
        }
    }
}
