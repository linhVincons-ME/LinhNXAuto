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
        public bool PetWasOut = false;
        public string LastDeathState = string.Empty;
        public string LastLootState = string.Empty;
        public int SkillCursor = 0;

        public readonly Dictionary<string, string> Settings = new Dictionary<string, string>();
        public bool HasLoadedSavedProfile = false;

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
        }

        public void Dispose()
        {
            Mem.Dispose();
        }
    }
}
