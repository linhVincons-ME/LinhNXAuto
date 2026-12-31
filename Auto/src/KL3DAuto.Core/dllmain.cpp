// ============================================================================
// Tệp: src/KL3DAuto.Core/dllmain.cpp
// Mục đích: DLL tiêm vào KL3DClient.exe (tương tự tinydll.dll của GAuto).
// Sửa lỗi crash LuaPlus.dll + 0x1abf3:
//   - Lưu & khôi phục Lua stack (lua_gettop / lua_settop) sau mỗi lần gọi.
//   - Bọc __try / __except (SEH) chống crash game khi Lua có lỗi.
// ============================================================================

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <stdarg.h>
#include <string.h>
#include <math.h>
#include <intrin.h>

typedef int(__cdecl* fn_lua_dostring)(void* L, const char* str);
typedef int(__cdecl* fn_lua_gettop)(void* L);
typedef void(__cdecl* fn_lua_settop)(void* L, int idx);
typedef void(__cdecl* fn_lua_pushstring)(void* L, const char* s);
typedef void(__cdecl* fn_lua_gettable)(void* L, int idx);
typedef int(__cdecl* fn_lua_isstring)(void* L, int idx);
typedef const char*(__cdecl* fn_lua_tostring)(void* L, int idx);
typedef void*(__thiscall* fn_get_luastate)(void* pScriptSystem);

static const DWORD RVA_SCRIPT_SYSTEM = 0x002850E0; // DAT_006850e0 (v100077, dự phòng cho g_gsScript RTTI)
static const DWORD RVA_MAIN_HWND     = 0x00272620; // DAT_00672620 (v100077)
static const int   LUA_GLOBALS_50    = -10001;     // Lua 5.0.1 LUA_GLOBALSINDEX
static const int   RESULT_OFFSET     = 32768;      // Nửa sau buffer 64KB dùng trả kết quả
static const int   SECRET_OFFSET     = 65536 - 256; // 256 byte cuối: dữ liệu bí mật (mật khẩu G-Login), đọc 1 lần rồi xoá

static WNDPROC g_origWndProc = NULL;
static HWND    g_gameHwnd    = NULL;
static UINT    g_wmDoString  = 0;
static HANDLE  g_hMapFile    = NULL;
static char*   g_pSharedBuf  = NULL;

static fn_lua_dostring   g_luaDoString   = NULL;
static fn_lua_gettop     g_luaGetTop     = NULL;
static fn_lua_settop     g_luaSetTop     = NULL;
static fn_lua_pushstring g_luaPushString = NULL;
static fn_lua_gettable   g_luaGetTable   = NULL;
static fn_lua_isstring   g_luaIsString   = NULL;
static fn_lua_tostring   g_luaToString   = NULL;

// ============================================================================
// Bọc (tripper) khoáng / dược / nông sản — đọc thẳng bộ nhớ game, chạy trên luồng game.
// Hành vi tương đương "thọc bọc" của GAutoFree nhưng tự viết cho KL3DClient.exe:
//   - Tìm vtable CTripperObject_Resource / CTripperObject_ItemBox qua RTTI trong exe
//     (không ghi cứng địa chỉ vtable). Kiểm tra ô vtable[22] (Tripper_GetType) đúng
//     "mov eax,3/2; ret" trước khi dùng ô vtable[25] (Tripper_Active). Sai => tắt tính năng.
//   - Danh sách đối tượng: CObjectManager (DAT_0066f7c0) + 0x58 = std::map<serverId, CObject*>.
//   - Mọi truy cập bộ nhớ nằm trong __try/__except.
// Đăng ký 3 hàm Lua: KL3D_ListTrippers(), KL3D_TripperActive(id), KL3D_ActionState().
// ============================================================================
typedef void(__cdecl* fn_lua_pushcclosure)(void* L, int(__cdecl* f)(void*), int n);
typedef void(__cdecl* fn_lua_settable)(void* L, int idx);
typedef int(__cdecl* fn_lua_type)(void* L, int idx);
typedef void(__thiscall* fn_tripper_active)(void* self);

static const DWORD RVA_OBJECT_MANAGER   = 0x002727C0; // DAT_006727c0 (CObjectManager*, v100077)
static const int   OFF_OM_MYSELF        = 0x3C;       // CObjectManager -> PlayerMySelf
static const int   OFF_OM_SERVER_MAP    = 0x58;       // std::map<int, CObject*> theo server ID (_Myhead)
static const int   OFF_OBJ_POS_X        = 0x44;       // fvPosition.x (world)
static const int   OFF_OBJ_POS_Z        = 0x4C;       // fvPosition.z (world)
static const int   OFF_TRIPPER_DEF      = 0x100;      // con trỏ bản ghi GrowPoint của bọc tài nguyên
static const int   OFF_DEF_ABILITY      = 0x0C;       // mã kỹ năng sống trong bản ghi
static const int   OFF_MYSELF_ACTION    = 0x148;      // 8 = đang dùng kỹ năng sống (thu thập)
static const int   VT_SLOT_GETTYPE      = 22;
static const int   VT_SLOT_ACTIVE       = 25;
// Tọa độ thô +0x44/+0x4C đã trùng tọa độ bản đồ (đo trên game: Người Rơm 148.4,272.5 = (149,272)), KHÔNG chia 1.6.

static fn_lua_pushcclosure g_luaPushCClosure = NULL;
static fn_lua_settable     g_luaSetTable     = NULL;
static fn_lua_type         g_luaType         = NULL;

static int    g_trInit      = 0;     // 0 = chưa dò, 1 = dùng được, -1 = tắt
static void** g_vtResource  = NULL;
static void** g_vtItemBox   = NULL;
static char   g_trStatus[128] = "CHUA_DO";
static char   g_trOut[16384];

static void** FindVtableByRtti(DWORD base, DWORD size, const char* mangled)
{
    size_t len = strlen(mangled);
    const BYTE* img = (const BYTE*)base;
    DWORD td = 0;
    for (DWORD i = 8; i + len + 1 < size; i++)
    {
        if (img[i] == mangled[0] && memcmp(img + i, mangled, len + 1) == 0) { td = base + i - 8; break; }
    }
    if (!td) return NULL;
    for (DWORD i = 0; i + 16 <= size; i += 4)
    {
        // RTTICompleteObjectLocator: signature 0, offset 0, cdOffset, pTypeDescriptor
        const DWORD* col = (const DWORD*)(img + i);
        if (col[3] != td || col[0] != 0 || col[1] != 0) continue;
        DWORD colVa = base + i;
        for (DWORD j = 0; j + 8 <= size; j += 4)
        {
            if (*(const DWORD*)(img + j) == colVa) return (void**)(base + j + 4);
        }
    }
    return NULL;
}

static int CodeReturnsConst(void* fn, DWORD value)
{
    const BYTE* p = (const BYTE*)fn;
    if (!p) return 0;
    if (p[0] == 0xB8 && *(const DWORD*)(p + 1) == value && p[5] == 0xC3) return 1;
    if (value <= 0x7F && p[0] == 0x6A && p[1] == (BYTE)value && p[2] == 0x58 && p[3] == 0xC3) return 1;
    return 0;
}

static void TripperInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtResource = FindVtableByRtti(base, size, ".?AVCTripperObject_Resource@@");
    g_vtItemBox  = FindVtableByRtti(base, size, ".?AVCTripperObject_ItemBox@@");
    if (!g_vtResource) { g_trInit = -1; strcpy_s(g_trStatus, "TAT: khong tim thay vtable CTripperObject_Resource"); return; }
    if (!CodeReturnsConst(g_vtResource[VT_SLOT_GETTYPE], 3)) { g_trInit = -1; strcpy_s(g_trStatus, "TAT: vtable Resource khong dung ban (GetType)"); return; }
    if (g_vtItemBox && !CodeReturnsConst(g_vtItemBox[VT_SLOT_GETTYPE], 2)) g_vtItemBox = NULL;
    // Ô Tripper_Active phải là hàm dựng gói CGUseAbility (có vtable gói trong thân hàm) - an toàn khi game cập nhật.
    void** vtUse = FindVtableByRtti(base, size, ".?AVCGUseAbility@Packets@@");
    const BYTE* act = (const BYTE*)g_vtResource[VT_SLOT_ACTIVE];
    int hasUse = 0;
    if (vtUse) for (int k = 0; k + 4 <= 0x200 && !hasUse; k++) hasUse = (*(const DWORD*)(act + k) == (DWORD)vtUse);
    if (!hasUse) { g_trInit = -1; strcpy_s(g_trStatus, "TAT: o Tripper_Active khong phai ham CGUseAbility"); return; }
    g_trInit = 1;
    sprintf_s(g_trStatus, "OK vtR=%p vtI=%p", g_vtResource, g_vtItemBox);
}

static void TripperInit()
{
    if (g_trInit != 0) return;
    __try { TripperInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_trInit = -1; strcpy_s(g_trStatus, "TAT: loi khi do RTTI"); }
}

// ----------------------------------------------------------------------------
// Biến toàn cục CObjectManager* / CScriptSystem* dò bằng RTTI (05/12).
// Bản game tự cập nhật 05/12 dời các biến này +0x1000 (0x66F7C0 -> 0x6707C0, 0x6820E0 -> 0x6830E0)
// nên RVA ghi cứng đọc sai => Core không chạy Lua được. Cách dò:
//   vtable lớp (RTTI) -> quét section ghi được của exe tìm DWORD trỏ ra heap tới đối tượng mang vtable đó.
//   Nhiều kết quả thì lấy biến gần RVA cũ nhất. Mỗi lần dùng kiểm tra lại vtable; sai thì dò lại.
//   Không có RTTI (bản lạ) thì dùng RVA cũ.
// ----------------------------------------------------------------------------
static DWORD SafeReadDword(DWORD a)
{
    __try { return *(DWORD*)a; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
}

static DWORD FindGlobalByVtable(DWORD base, DWORD vt, DWORD preferRva)
{
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    DWORD best = 0, bestScore = 0xFFFFFFFF;
    for (WORD i = 0; i < nt->FileHeader.NumberOfSections; i++)
    {
        if (!(sec[i].Characteristics & IMAGE_SCN_MEM_WRITE)) continue;
        DWORD va = sec[i].VirtualAddress, vs = sec[i].Misc.VirtualSize;
        if (!va || !vs || va + vs > size) continue;
        for (DWORD off = va; off + 4 <= va + vs; off += 4)
        {
            DWORD v = *(DWORD*)(base + off);
            if (v < 0x10000 || (v & 3) || (v >= base && v < base + size)) continue;
            if (SafeReadDword(v) != vt) continue;
            DWORD score = off > preferRva ? off - preferRva : preferRva - off;
            if (score < bestScore) { bestScore = score; best = base + off; }
        }
    }
    return best;
}

struct GlobalSlot
{
    const char* rtti1; const char* rtti2; DWORD oldRva;
    DWORD vt1, vt2, var, nextTry; int rttiDone;
};
static GlobalSlot g_gsObjMgr = { ".?AVCObjectManager@@", NULL, RVA_OBJECT_MANAGER, 0, 0, 0, 0, 0 };
static GlobalSlot g_gsScript = { ".?AVCScriptSystem@@", ".?AVtScriptSystem@@", RVA_SCRIPT_SYSTEM, 0, 0, 0, 0, 0 };

static DWORD ResolveGlobalSafe(GlobalSlot* g)
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    if (g->var)
    {
        DWORD o = *(DWORD*)g->var;
        DWORD vt = o ? SafeReadDword(o) : 0;
        if (!g->vt1 || !o || vt == g->vt1 || (g->vt2 && vt == g->vt2)) return g->var;
        g->var = 0;
    }
    DWORD now = GetTickCount();
    if (g->nextTry && (int)(now - g->nextTry) < 0) return 0;
    g->nextTry = now + 2000;
    if (!g->rttiDone)
    {
        IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
        IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
        DWORD size = nt->OptionalHeader.SizeOfImage;
        g->vt1 = (DWORD)FindVtableByRtti(base, size, g->rtti1);
        if (g->rtti2) g->vt2 = (DWORD)FindVtableByRtti(base, size, g->rtti2);
        g->rttiDone = 1;
    }
    if (!g->vt1 && !g->vt2) { g->var = g->oldRva ? (base + g->oldRva) : 0; return g->var; } // không có RTTI: RVA cũ (nếu có)
    DWORD v = g->vt1 ? FindGlobalByVtable(base, g->vt1, g->oldRva) : 0;
    if (!v && g->vt2) v = FindGlobalByVtable(base, g->vt2, g->oldRva);
    g->var = v;
    return v; // 0 = đối tượng chưa tạo, thử lại sau 2 s
}

static DWORD ResolveGlobal(GlobalSlot* g)
{
    __try { return ResolveGlobalSafe(g); }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
}

static DWORD ObjMgr()
{
    DWORD var = ResolveGlobal(&g_gsObjMgr);
    return var ? SafeReadDword(var) : 0;
}

// Duyệt cây std::map (MSVC): node +0 left, +4 parent, +8 right, +0xD isnil, +0x10 key, +0x14 value.
// cb trả về 0 để dừng sớm.
typedef int (*fn_visit)(int key, DWORD obj, void* ctx);
static void WalkMap(int mapOff, fn_visit cb, void* ctx)
{
    DWORD om = ObjMgr();
    if (!om) return;
    DWORD head = *(DWORD*)(om + mapOff);
    if (!head || *(BYTE*)(head + 0xD) == 0) return;      // head phải là nút "nil"
    DWORD stack[512];
    int sp = 0, visited = 0;
    DWORD root = *(DWORD*)(head + 4);
    if (root && root != head) stack[sp++] = root;
    while (sp > 0 && visited < 8192)
    {
        DWORD n = stack[--sp];
        if (!n || n == head || *(BYTE*)(n + 0xD) != 0) continue;
        visited++;
        if (!cb(*(int*)(n + 0x10), *(DWORD*)(n + 0x14), ctx)) return;
        DWORD l = *(DWORD*)n, r = *(DWORD*)(n + 8);
        if (l && l != head && sp < 511) stack[sp++] = l;
        if (r && r != head && sp < 511) stack[sp++] = r;
    }
}
static void WalkServerMap(fn_visit cb, void* ctx) { WalkMap(OFF_OM_SERVER_MAP, cb, ctx); }

struct ListCtx { char* buf; size_t cap; size_t len; int count; };
static int VisitList(int key, DWORD obj, void* p)
{
    ListCtx* c = (ListCtx*)p;
    if (!obj) return 1;
    void** vt = *(void***)obj;
    char kind;
    if (vt == g_vtResource) kind = 'R';
    else if (g_vtItemBox && vt == g_vtItemBox) kind = 'I';
    else return 1;
    float x = *(float*)(obj + OFF_OBJ_POS_X);
    float y = *(float*)(obj + OFF_OBJ_POS_Z);
    int d[8] = { -1, -1, -1, -1, -1, -1, -1, -1 };
    int abil = -1;
    if (kind == 'R')
    {
        DWORD def = *(DWORD*)(obj + OFF_TRIPPER_DEF);
        if (def)
        {
            for (int i = 0; i < 8; i++) d[i] = *(int*)(def + i * 4);
            abil = *(int*)(def + OFF_DEF_ABILITY);
        }
    }
    char line[256];
    int n = sprintf_s(line, "%d,%c,%.1f,%.1f,%d,%d,%d,%d,%d,%d,%d,%d,%d;",
                      key, kind, x, y, abil, d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7]);
    if (n <= 0 || c->len + n + 1 >= c->cap) return 0;
    memcpy(c->buf + c->len, line, n);
    c->len += n;
    c->buf[c->len] = '\0';
    c->count++;
    return 1;
}

struct FindCtx { int key; DWORD obj; };
static int VisitFind(int key, DWORD obj, void* p)
{
    FindCtx* c = (FindCtx*)p;
    if (key == c->key) { c->obj = obj; return 0; }
    return 1;
}

static int __cdecl Lua_KL3D_ListTrippers(void* L)
{
    TripperInit();
    g_trOut[0] = '\0';
    if (g_trInit == 1)
    {
        ListCtx c = { g_trOut, sizeof(g_trOut), 0, 0 };
        __try { WalkServerMap(VisitList, &c); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_trOut[0] = '\0'; }
    }
    g_luaPushString(L, g_trOut);
    g_luaPushString(L, g_trStatus);
    return 2;
}

// Trả "OK" | "BUSY" | "NOTFOUND" | "BADTYPE" | "OFF" | "ERR"
static const char* TripperActiveSafe(int sid)
{
    FindCtx f = { sid, 0 };
    WalkServerMap(VisitFind, &f);
    if (!f.obj) return "NOTFOUND";
    void** vt = *(void***)f.obj;
    if (vt != g_vtResource && !(g_vtItemBox && vt == g_vtItemBox)) return "BADTYPE";
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) return "NOTFOUND";
    if (*(int*)(me + OFF_MYSELF_ACTION) == 8) return "BUSY";
    ((fn_tripper_active)vt[VT_SLOT_ACTIVE])((void*)f.obj);
    return "OK";
}

static int __cdecl Lua_KL3D_TripperActive(void* L)
{
    TripperInit();
    const char* res = "OFF";
    const char* arg = (g_luaIsString && g_luaIsString(L, 1)) ? g_luaToString(L, 1) : NULL;
    if (g_trInit == 1 && arg)
    {
        int sid = atoi(arg);
        __try { res = TripperActiveSafe(sid); }
        __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
    }
    g_luaPushString(L, res);
    return 1;
}

static int __cdecl Lua_KL3D_ActionState(void* L)
{
    char buf[32];
    int st = -1;
    __try
    {
        DWORD om = ObjMgr();
        DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
        if (me) st = *(int*)(me + OFF_MYSELF_ACTION);
    }
    __except (EXCEPTION_EXECUTE_HANDLER) { st = -1; }
    sprintf_s(buf, "%d", st);
    g_luaPushString(L, buf);
    return 1;
}

// ---------------------------------------------------------------------------
// Người Rơm / NPC: tìm NPC trong danh sách đối tượng và tự mở hội thoại.
// Dùng đúng hàm của game gửi gói CGCharDefaultEvent(serverId) (1 tham số, ret 4, không dùng ECX) -
// chính là hàm AI của game gọi khi nhân vật đã đến cạnh NPC.
// KHÔNG ghi cứng địa chỉ hàm (bản cập nhật 04/12 đã dời hàm từ 0x43E6C0 sang 0x43E4A0): dò theo mẫu byte
// (bỏ qua các ô địa chỉ), vtable gói lấy qua RTTI, kiểm tra "push 'CGCharDefaultEvent'" + "ret 4".
// Phải ra đúng 1 hàm; không thấy / nhiều hơn 1 => tắt riêng phần mở hội thoại (vẫn tìm NPC được).
// ---------------------------------------------------------------------------
typedef void(__stdcall* fn_send_default_event)(int serverId);
static const int   OFF_OM_CLIENT_MAP      = 0x60;       // std::map<int, CObject*> theo client ID
static const int   OFF_OBJ_CHARDATA       = 0x11C;
static const int   OFF_CHARDATA_INNER     = 0x08;
static const int   OFF_INNER_NAME         = 0x08;       // std::string tên
// -1 = bỏ qua (địa chỉ thay đổi theo bản build), -2 = 4 byte vtable CGCharDefaultEvent
static const short SEND_EVT_PAT[55] = {
    0x55,0x8B,0xEC,0x6A,0xFF,0x68,-1,-1,-1,-1,0x64,0xA1,0x00,0x00,0x00,0x00,0x50,0x83,0xEC,0x0C,
    0xA1,-1,-1,-1,-1,0x33,0xC5,0x50,0x8D,0x45,0xF4,0x64,0xA3,0x00,0x00,0x00,0x00,0x8D,0x4D,0xE8,
    0xE8,-1,-1,-1,-1,0xC7,0x45,0xE8,-2,-2,-2,-2,0x8B,0x45,0x08 };
static const int SEND_EVT_RET = 0x83;                   // C2 04 00

static int    g_npcInit = 0;
static void** g_vtNpc   = NULL;
static fn_send_default_event g_sendDefEvt = NULL;
static char   g_npcStatus[160] = "CHUA_DO";
static char   g_npcOut[512];

static DWORD FindCString(DWORD base, DWORD size, const char* str)
{
    size_t len = strlen(str) + 1;
    const BYTE* img = (const BYTE*)base;
    for (DWORD i = 1; i + len < size; i++)
        if (img[i] == (BYTE)str[0] && img[i - 1] == 0 && memcmp(img + i, str, len) == 0) return base + i;
    return 0;
}

static const BYTE* FindSendDefaultEvent(DWORD base, IMAGE_NT_HEADERS* nt, DWORD size, const char** why)
{
    void** vtPkt = FindVtableByRtti(base, size, ".?AVCGCharDefaultEvent@Packets@@");
    DWORD str = FindCString(base, size, "CGCharDefaultEvent");
    if (!vtPkt) { *why = "khong thay vtable CGCharDefaultEvent"; return NULL; }
    if (!str) { *why = "khong thay chuoi CGCharDefaultEvent"; return NULL; }
    DWORD vt = (DWORD)vtPkt;
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    const BYTE* found = NULL;
    int count = 0;
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        const BYTE* p = (const BYTE*)(base + sec->VirtualAddress);
        DWORD n = sec->Misc.VirtualSize;
        for (DWORD i = 0; i + 0x90 < n; i++)
        {
            if (p[i] != 0x55 || p[i + 1] != 0x8B) continue;
            const BYTE* f = p + i;
            int ok = 1;
            for (int k = 0; k < 55 && ok; k++)
            {
                short c = SEND_EVT_PAT[k];
                if (c == -1) continue;
                if (c == -2) { ok = (f[k] == ((BYTE*)&vt)[k - 48]); continue; }
                ok = (f[k] == (BYTE)c);
            }
            if (!ok) continue;
            if (f[SEND_EVT_RET] != 0xC2 || f[SEND_EVT_RET + 1] != 0x04 || f[SEND_EVT_RET + 2] != 0x00) continue;
            int pushStr = 0;
            for (int k = 55; k + 5 <= SEND_EVT_RET; k++)
                if (f[k] == 0x68 && *(const DWORD*)(f + k + 1) == str) { pushStr = 1; break; }
            if (!pushStr) continue;
            found = f;
            count++;
        }
    }
    if (count != 1) { *why = count == 0 ? "khong thay ham gui CGCharDefaultEvent" : "thay nhieu ham CGCharDefaultEvent"; return NULL; }
    return found;
}

static void NpcInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtNpc = FindVtableByRtti(base, size, ".?AVCObject_PlayerNPC@@");
    if (!g_vtNpc) { g_npcInit = -1; strcpy_s(g_npcStatus, "TAT: khong tim thay vtable CObject_PlayerNPC"); return; }
    g_npcInit = 1;   // tìm NPC dùng được; mở hội thoại chỉ khi tìm đúng hàm của game
    const char* why = "";
    const BYTE* fn = FindSendDefaultEvent(base, nt, size, &why);
    if (fn)
    {
        g_sendDefEvt = (fn_send_default_event)fn;
        sprintf_s(g_npcStatus, "OK vtN=%p talk=%p", g_vtNpc, fn);
    }
    else
        sprintf_s(g_npcStatus, "OK vtN=%p; TAT mo hoi thoai: %s", g_vtNpc, why);
}

static void NpcInit()
{
    if (g_npcInit != 0) return;
    TripperInit();
    __try { NpcInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_npcInit = -1; strcpy_s(g_npcStatus, "TAT: loi khi do NPC"); }
}

// Đọc tên đối tượng (std::string MSVC: buf/ptr +0, size +0x10, cap +0x14). Trả độ dài, -1 nếu lỗi.
static int ReadObjName(DWORD obj, char* out, int cap)
{
    out[0] = '\0';
    DWORD wrap = *(DWORD*)(obj + OFF_OBJ_CHARDATA);
    if (!wrap) return -1;
    DWORD inner = *(DWORD*)(wrap + OFF_CHARDATA_INNER);
    if (!inner) return -1;
    DWORD str = inner + OFF_INNER_NAME;
    DWORD len = *(DWORD*)(str + 0x10), scap = *(DWORD*)(str + 0x14);
    if (len >= (DWORD)cap) return -1;
    const char* p = scap >= 16 ? *(const char**)str : (const char*)str;
    memcpy(out, p, len);
    out[len] = '\0';
    return (int)len;
}

struct NpcFindCtx { const char* name; float x, y, radius; int bestKey; DWORD bestObj; float bestD; int wantKey; DWORD wantObj; };
static int VisitNpc(int key, DWORD obj, void* p)
{
    NpcFindCtx* c = (NpcFindCtx*)p;
    if (!obj || *(void***)obj != g_vtNpc) return 1;
    if (c->wantObj) { if (obj == c->wantObj) { c->bestKey = key; c->bestObj = obj; return 0; } return 1; }
    if (c->wantKey >= 0) { if (key == c->wantKey) { c->bestKey = key; c->bestObj = obj; return 0; } return 1; }
    float dx = *(float*)(obj + OFF_OBJ_POS_X) - c->x, dy = *(float*)(obj + OFF_OBJ_POS_Z) - c->y;
    float d = (float)sqrt(dx * dx + dy * dy);
    if (d > c->radius || d >= c->bestD) return 1;
    if (c->name && c->name[0])
    {
        char nm[128];
        if (ReadObjName(obj, nm, sizeof(nm)) < 0 || strcmp(nm, c->name) != 0) return 1;
    }
    c->bestD = d; c->bestKey = key; c->bestObj = obj;
    return 1;
}

static void FormatNpc(int key, DWORD obj)
{
    char nm[128];
    if (ReadObjName(obj, nm, sizeof(nm)) < 0) nm[0] = '\0';
    for (char* q = nm; *q; q++) if (*q == '|') *q = ' ';
    sprintf_s(g_npcOut, "%d|%.1f|%.1f|%s", key, *(float*)(obj + OFF_OBJ_POS_X), *(float*)(obj + OFF_OBJ_POS_Z), nm);
}

static const char* ArgStr(void* L, int i)
{
    return (g_luaIsString && g_luaIsString(L, i)) ? g_luaToString(L, i) : NULL;
}

// KL3D_FindNpc(tên, x, y, bán_kính) -> "sid|x|y|tên" ("" nếu không có), trạng thái.
// Tên rỗng = lấy NPC gần (x, y) nhất trong bán kính.
static int __cdecl Lua_KL3D_FindNpc(void* L)
{
    NpcInit();
    g_npcOut[0] = '\0';
    const char* name = ArgStr(L, 1);
    const char* sx = ArgStr(L, 2); const char* sy = ArgStr(L, 3); const char* sr = ArgStr(L, 4);
    if (g_npcInit == 1 && sx && sy)
    {
        NpcFindCtx c = { name, (float)atof(sx), (float)atof(sy), sr ? (float)atof(sr) : 4.0f, -1, 0, 1e9f, -1, 0 };
        __try { WalkServerMap(VisitNpc, &c); if (c.bestObj) FormatNpc(c.bestKey, c.bestObj); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_npcOut[0] = '\0'; }
    }
    g_luaPushString(L, g_npcOut);
    g_luaPushString(L, g_npcStatus);
    return 2;
}

// ---------------------------------------------------------------------------
// FIX-21a: Tìm NGƯỜI CHƠI khác (CObject_PlayerOther) theo tên hoặc gần nhất.
// vtable lấy qua RTTI ".?AVCObject_PlayerOther@@"; không thấy => trả "" và trạng thái TAT.
// ---------------------------------------------------------------------------
static int    g_playerInit = 0;
static void** g_vtPlayer   = NULL;
static char   g_playerStatus[160] = "CHUA_DO";
static char   g_playerOut[512];

static void PlayerInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtPlayer = FindVtableByRtti(base, size, ".?AVCObject_PlayerOther@@");
    if (!g_vtPlayer) { g_playerInit = -1; strcpy_s(g_playerStatus, "TAT: khong tim thay vtable CObject_PlayerOther"); return; }
    g_playerInit = 1;
    sprintf_s(g_playerStatus, "OK vtP=%p", g_vtPlayer);
}

static void PlayerInit()
{
    if (g_playerInit != 0) return;
    __try { PlayerInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_playerInit = -1; strcpy_s(g_playerStatus, "TAT: loi khi do PlayerOther"); }
}

static int ReadObjNameSafe(DWORD obj, char* out, int cap)
{
    __try { return ReadObjName(obj, out, cap); }
    __except (EXCEPTION_EXECUTE_HANDLER) { out[0] = '\0'; return -1; }
}

struct PlayerFindCtx { const char* name; float x, y, radius; int bestKey; DWORD bestObj; float bestD; };
static int VisitPlayer(int key, DWORD obj, void* p)
{
    PlayerFindCtx* c = (PlayerFindCtx*)p;
    if (!obj || *(void***)obj != g_vtPlayer) return 1;
    float dx = *(float*)(obj + OFF_OBJ_POS_X) - c->x, dy = *(float*)(obj + OFF_OBJ_POS_Z) - c->y;
    float d = (float)sqrt(dx * dx + dy * dy);
    if (d > c->radius || d >= c->bestD) return 1;
    if (c->name && c->name[0])
    {
        char nm[128];
        if (ReadObjNameSafe(obj, nm, sizeof(nm)) < 0 || strcmp(nm, c->name) != 0) return 1;
    }
    c->bestD = d; c->bestKey = key; c->bestObj = obj;
    return 1;
}

static void FormatPlayer(int key, DWORD obj)
{
    char nm[128];
    if (ReadObjNameSafe(obj, nm, sizeof(nm)) < 0) nm[0] = '\0';
    for (char* q = nm; *q; q++) if (*q == '|') *q = ' ';
    sprintf_s(g_playerOut, "%d|%.1f|%.1f|%s", key, *(float*)(obj + OFF_OBJ_POS_X), *(float*)(obj + OFF_OBJ_POS_Z), nm);
}

// KL3D_FindPlayer(tên, x, y, bán_kính) -> "key|x|z|tên" ("" nếu không có), trạng thái.
// Tên rỗng = lấy người chơi gần (x, y) nhất trong bán kính (mặc định 80).
static int __cdecl Lua_KL3D_FindPlayer(void* L)
{
    PlayerInit();
    g_playerOut[0] = '\0';
    const char* name = ArgStr(L, 1);
    const char* sx = ArgStr(L, 2); const char* sy = ArgStr(L, 3); const char* sr = ArgStr(L, 4);
    if (g_playerInit == 1 && sx && sy)
    {
        float rad = (sr && sr[0]) ? (float)atof(sr) : 80.0f;
        if (rad <= 0.0f) rad = 80.0f;
        PlayerFindCtx c = { name, (float)atof(sx), (float)atof(sy), rad, -1, 0, 1e9f };
        __try { WalkServerMap(VisitPlayer, &c); if (c.bestObj) FormatPlayer(c.bestKey, c.bestObj); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_playerOut[0] = '\0'; }
    }
    g_luaPushString(L, g_playerOut);
    g_luaPushString(L, g_playerStatus);
    return 2;
}

struct ObjByPtrCtx { DWORD obj; int clientKey; };
static int VisitClientKey(int key, DWORD obj, void* p)
{
    ObjByPtrCtx* c = (ObjByPtrCtx*)p;
    if (key == c->clientKey) { c->obj = obj; return 0; }
    return 1;
}

// KL3D_NpcByClientId(GetCurrentSelect()) -> "sid|x|y|tên" của NPC đang chọn ("" nếu không phải NPC).
static int __cdecl Lua_KL3D_NpcByClientId(void* L)
{
    NpcInit();
    g_npcOut[0] = '\0';
    const char* sc = ArgStr(L, 1);
    if (g_npcInit == 1 && sc)
    {
        __try
        {
            ObjByPtrCtx o = { 0, atoi(sc) };
            WalkMap(OFF_OM_CLIENT_MAP, VisitClientKey, &o);
            if (o.obj && *(void***)o.obj == g_vtNpc)
            {
                NpcFindCtx c = { NULL, 0, 0, 0, -1, 0, 0, -1, o.obj };
                WalkServerMap(VisitNpc, &c);
                if (c.bestObj) FormatNpc(c.bestKey, c.bestObj);
            }
        }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_npcOut[0] = '\0'; }
    }
    g_luaPushString(L, g_npcOut);
    return 1;
}

// KL3D_MainTargetNpc() -> "sid|x|y|tên" của NPC đang là mục tiêu chính (khung mục tiêu trên màn hình).
// CObjectManager vtable[21] = "mov eax,[ecx+0xA8]; ret" (GetMainTarget) - kiểm tra đúng byte rồi mới đọc +0xA8.
static const int OFF_OM_MAIN_TARGET = 0xA8;
static const BYTE GET_MAIN_TARGET_CODE[7] = { 0x8B, 0x81, 0xA8, 0x00, 0x00, 0x00, 0xC3 };
static int __cdecl Lua_KL3D_MainTargetNpc(void* L)
{
    NpcInit();
    g_npcOut[0] = '\0';
    if (g_npcInit == 1)
    {
        __try
        {
            DWORD om = ObjMgr();
            const BYTE* getter = om ? (const BYTE*)(*(void***)om)[21] : NULL;
            if (getter && memcmp(getter, GET_MAIN_TARGET_CODE, sizeof(GET_MAIN_TARGET_CODE)) == 0)
            {
                DWORD obj = *(DWORD*)(om + OFF_OM_MAIN_TARGET);
                if (obj)
                {
                    NpcFindCtx c = { NULL, 0, 0, 0, -1, 0, 0, -1, obj };
                    WalkServerMap(VisitNpc, &c);   // chỉ nhận khi đối tượng còn trong danh sách và đúng là NPC
                    if (c.bestObj) FormatNpc(c.bestKey, c.bestObj);
                }
            }
        }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_npcOut[0] = '\0'; }
    }
    g_luaPushString(L, g_npcOut);
    return 1;
}

struct SvrIdCtx { DWORD obj; int key; int found; };
static int VisitFindKeyByObj(int key, DWORD obj, void* p)
{
    SvrIdCtx* c = (SvrIdCtx*)p;
    if (obj == c->obj) { c->key = key; c->found = 1; return 0; }
    return 1;
}

// ---------------------------------------------------------------------------
// Thương nhân: bán hàng vào cửa hàng đang mở bằng gói CGShopSell (Sandy chọn 05/12, chấp nhận rủi ro tài khoản).
// Không ghi byte thô ra socket: dựng đúng đối tượng gói của game (vtable CGShopSell lấy qua RTTI, hàm dựng /
// hủy của game) rồi gửi qua CNetManager::SendPacket của game, trên luồng game (hàm Lua).
// Nội dung gói giống hệt hàm Booth_SellItem của game: +8 = ô túi (byte), +0xC = ID NPC cửa hàng (uint),
// +0x10 = số hiệu cửa hàng (byte). Chỉ bỏ qua các bước game tự chặn phía máy khách (loại tiền / hàng không bán).
// Mọi địa chỉ đều dò từ thân hàm Booth_SellItem theo mẫu byte (bỏ qua ô địa chỉ); không khớp đúng 1 chỗ,
// hoặc vtable / chuỗi / hàm Write của gói không đúng => tắt, trả lý do.
// ---------------------------------------------------------------------------
typedef void*(__thiscall* fn_this_v)(void* self);
typedef int(__thiscall* fn_this_i)(void* self);
typedef int(__thiscall* fn_send_packet)(void* net, void* pkt);
static const short SELL_PAT[247] = { 0x8B,0x0D,-1,-1,-1,-1,0x57,0x8B,0x01,0xFF,0x90,0x5C,0x01,0x00,0x00,0x85,0xC0,0x75,0x4F,0x8B,0x07,0x8B,0x4D,0xBC,0x8B,0x50,0x34,0x8B,0x70,0x54,0x8B,0x78,0x10,0x8B,0x01,0x8B,0x58,0x30,0xFF,0xD2,0x8B,0x4D,0xBC,0x50,0xFF,0xD6,0x8B,0x4D,0xBC,0x50,0xFF,0xD7,0x8B,0x4D,0xBC,0x50,0xFF,0xD3,0x50,0x68,-1,-1,-1,-1,0xE8,-1,-1,-1,-1,0x8B,0x0D,-1,-1,-1,-1,0x83,0xC4,0x14,0x8B,0x01,0x68,-1,-1,-1,-1,0x68,0x85,0x00,0x00,0x00,0xFF,0x50,0x48,0xE9,-1,-1,-1,-1,0x8D,0x4D,0xA8,0xE8,-1,-1,-1,-1,0xC7,0x45,0xA8,-1,-1,-1,-1,0xC6,0x45,0xB0,0x00,0xC7,0x45,0xB4,0x00,0x00,0x00,0x00,0xC6,0x45,0xB8,0x00,0x8B,0x06,0x8B,0xCE,0xC7,0x45,0xFC,0x02,0x00,0x00,0x00,0xFF,0x90,0x54,0x01,0x00,0x00,0x89,0x45,0xB4,0x8B,0xCF,0x8B,0x07,0xFF,0x50,0x34,0x88,0x45,0xB0,0x8B,0xCE,0x8B,0x06,0xFF,0x90,0x6C,0x01,0x00,0x00,0x8B,0x4D,0xBC,0x8B,0x5D,0xB4,0x88,0x45,0xB8,0x8B,0x07,0x8B,0x50,0x14,0x8B,0x70,0x54,0x8B,0x78,0x34,0xFF,0xD2,0x8B,0x4D,0xBC,0x50,0xFF,0xD6,0x8B,0x4D,0xBC,0x50,0xFF,0xD7,0x50,0x53,0x68,-1,-1,-1,-1,0xE8,-1,-1,-1,-1,0x8B,0x0D,-1,-1,-1,-1,0x8D,0x45,0xA8,0x83,0xC4,0x14,0x50,0xE8,-1,-1,-1,-1,0x8D,0x4D,0xA8,0xC7,0x45,0xA8,-1,-1,-1,-1,0xE8,-1,-1,-1,-1 };
static const int SELL_POOL_IMM = 0x02, SELL_CTOR_CALL = 0x65, SELL_VT1 = 0x6D, SELL_STR = 0xCD,
                 SELL_NET_IMM = 0xD8, SELL_SEND_CALL = 0xE3, SELL_VT2 = 0xEE, SELL_DTOR_CALL = 0xF2;
static const int VF_POOL_INVALID = 0xF4 / 4, VF_POOL_NPC = 0x154 / 4, VF_POOL_SERIAL = 0x16C / 4;
static const int VF_POOL_GETITEM = 0x84 / 4, VF_ITEM_IDTABLE = 0x54 / 4, VF_ITEM_EXTRA = 0xBC / 4;
typedef void*(__thiscall* fn_pool_getitem)(void* pool, int slot);
static const BYTE SELL_WRITE_CODE[] = { 0x6A, 0x01, 0x8D, 0x47, 0x08, 0x50, 0xE8 };   // push 1; lea eax,[edi+8]; push eax; call

static int    g_sellInit = 0;
static DWORD  g_sellPoolPtr = 0, g_sellNetPtr = 0;
static void** g_vtSell = NULL;
static fn_this_v      g_sellCtor = NULL, g_sellDtor = NULL;
static fn_send_packet g_sellSend = NULL;
static char   g_sellStatus[160] = "CHUA_DO";

static DWORD RelTarget(const BYTE* callIns) { return (DWORD)(callIns + 5) + *(const int*)(callIns + 1); }

static void SellInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtSell = FindVtableByRtti(base, size, ".?AVCGShopSell@Packets@@");
    if (!g_vtSell) { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: khong thay vtable CGShopSell"); return; }
    // Kiểm tra hình dạng gói: GetPacketSize (vt[6]) = 6 byte; Write (vt[3]) ghi byte +8 trước tiên.
    if (!CodeReturnsConst(g_vtSell[6], 6)) { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: CGShopSell khong con 6 byte"); return; }
    const BYTE* wr = (const BYTE*)g_vtSell[3];
    int wrOk = 0;
    for (int k = 0; k < 24 && !wrOk; k++) wrOk = memcmp(wr + k, SELL_WRITE_CODE, sizeof(SELL_WRITE_CODE)) == 0;
    if (!wrOk) { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: CGShopSell::Write khac ban da do"); return; }
    DWORD str = FindCString(base, size, "Booth_SellItem send unique=%u bag=%d table=%d name=%s");
    if (!str) { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: khong thay chuoi Booth_SellItem"); return; }
    const BYTE* found = NULL;
    int count = 0;
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        const BYTE* p = (const BYTE*)(base + sec->VirtualAddress);
        DWORD n = sec->Misc.VirtualSize;
        for (DWORD i = 0; i + 256 < n; i++)
        {
            if (p[i] != 0x8B || p[i + 1] != 0x0D) continue;
            const BYTE* f = p + i;
            int ok = 1;
            for (int k = 0; k < 247 && ok; k++) { short c = SELL_PAT[k]; if (c >= 0) ok = (f[k] == (BYTE)c); }
            if (!ok) continue;
            if (*(const DWORD*)(f + SELL_VT1) != (DWORD)g_vtSell || *(const DWORD*)(f + SELL_VT2) != (DWORD)g_vtSell) continue;
            if (*(const DWORD*)(f + SELL_STR) != str) continue;
            found = f;
            count++;
        }
    }
    if (count != 1) { g_sellInit = -1; strcpy_s(g_sellStatus, count == 0 ? "TAT: khong thay ham Booth_SellItem" : "TAT: thay nhieu ham Booth_SellItem"); return; }
    g_sellPoolPtr = *(const DWORD*)(found + SELL_POOL_IMM);
    g_sellNetPtr  = *(const DWORD*)(found + SELL_NET_IMM);
    g_sellCtor = (fn_this_v)RelTarget(found + SELL_CTOR_CALL);
    g_sellSend = (fn_send_packet)RelTarget(found + SELL_SEND_CALL);
    g_sellDtor = (fn_this_v)RelTarget(found + SELL_DTOR_CALL);
    DWORD lo = base, hi = base + size;
    if (g_sellPoolPtr < lo || g_sellPoolPtr >= hi || g_sellNetPtr < lo || g_sellNetPtr >= hi ||
        (DWORD)g_sellCtor < lo || (DWORD)g_sellCtor >= hi || (DWORD)g_sellSend < lo || (DWORD)g_sellSend >= hi ||
        (DWORD)g_sellDtor < lo || (DWORD)g_sellDtor >= hi)
    { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: dia chi ngoai exe"); return; }
    g_sellInit = 1;
    sprintf_s(g_sellStatus, "OK fn=%p vt=%p", found, g_vtSell);
}

static void SellInit()
{
    if (g_sellInit != 0) return;
    __try { SellInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_sellInit = -1; strcpy_s(g_sellStatus, "TAT: loi khi do CGShopSell"); }
}

// Trả "OK|npc|serial" | "NO_SHOP" | "ERR"
static const char* ShopSellSafe(int bag, char* out, size_t cap)
{
    void* pool = *(void**)g_sellPoolPtr;
    void* net  = *(void**)g_sellNetPtr;
    if (!pool || !net) return "NO_SHOP";
    void** vt = *(void***)pool;
    if (((fn_this_i)vt[VF_POOL_INVALID])(pool) != 0) return "NO_SHOP";
    UINT npc = (UINT)((fn_this_i)vt[VF_POOL_NPC])(pool);
    if (npc == 0) return "NO_SHOP";
    BYTE serial = (BYTE)((fn_this_i)vt[VF_POOL_SERIAL])(pool);
    DWORD pkt[16];
    memset(pkt, 0, sizeof(pkt));
    g_sellCtor(pkt);
    pkt[0] = (DWORD)g_vtSell;
    ((BYTE*)pkt)[0x08] = (BYTE)bag;
    *(UINT*)((BYTE*)pkt + 0x0C) = npc;
    ((BYTE*)pkt)[0x10] = serial;
    g_sellSend(net, pkt);
    pkt[0] = (DWORD)g_vtSell;
    g_sellDtor(pkt);
    sprintf_s(out, cap, "OK|%u|%d", npc, (int)serial);
    return out;
}

// KL3D_ShopSell(ô_túi 0..) -> "OK|npc|serial" | "NO_SHOP" | "BADARG" | "OFF" | "ERR", trạng thái dò.
static int __cdecl Lua_KL3D_ShopSell(void* L)
{
    SellInit();
    static char out[64];
    const char* res = "OFF";
    const char* arg = ArgStr(L, 1);
    if (g_sellInit == 1)
    {
        int bag = arg ? atoi(arg) : -1;
        if (!arg || bag < 0 || bag > 254) res = "BADARG";
        else
        {
            __try { res = ShopSellSafe(bag, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, g_sellStatus);
    return 2;
}

// Tách dò CDataPool* riêng (PoolInit) để KL3D_BagItemParam không phụ thuộc mẫu byte CGShopSell.
static GlobalSlot g_gsDataPool = { ".?AVCDataPool@@", ".?AVtDataPool@@", 0, 0, 0, 0, 0, 0 };
static DWORD g_poolPtr = 0;

static int PoolInit()
{
    if (g_poolPtr) return 1;
    DWORD var = ResolveGlobal(&g_gsDataPool);
    if (var) { g_poolPtr = var; return 1; }
    if (g_sellInit == 0) SellInit();
    if (g_sellPoolPtr) { g_poolPtr = g_sellPoolPtr; return 1; }
    return 0;
}

// KL3D_BagItemParam(ô_túi 0..254) -> "OK|defId|param0|param1" | "EMPTY" | "BADARG" | "OFF" | "ERR"
// Xác minh KL3DClient.exe (10/12): CDataPool::UserBag_GetItem = vt[33] (+0x84), tObject_Item::GetIdTable = vt[21] (+0x54),
// CObject_Item::GetItemParamValue(0x59EAA0) đọc int32 tại [item+0x4C] (param0) và [item+0x50] (param1):
//   - Ngân phiếu (40002000): param0 = tiền hiện có, param1 = mức cần trả.
//   - Hàng thương nhân: param0 = giá mua, param1 = giá bán hiện tại.
static const char* BagItemParamSafe(int bag, char* out, size_t cap)
{
    void* pool = *(void**)g_poolPtr;
    if (!pool) return "EMPTY";
    void** vt = *(void***)pool;
    void* item = ((fn_pool_getitem)vt[VF_POOL_GETITEM])(pool, bag);
    if (!item) return "EMPTY";
    void** ivt = *(void***)item;
    int defId = ((fn_this_i)ivt[VF_ITEM_IDTABLE])(item);
    void* extra = ((fn_this_v)ivt[VF_ITEM_EXTRA])(item);
    if (!extra) return "NO_EXTRA";
    int p0 = *(const int*)((const BYTE*)extra + 0x4C);
    int p1 = *(const int*)((const BYTE*)extra + 0x50);
    sprintf_s(out, cap, "OK|%d|%d|%d", defId, p0, p1);
    return out;
}

static int __cdecl Lua_KL3D_BagItemParam(void* L)
{
    static char out[96];
    const char* res = "OFF";
    const char* arg = ArgStr(L, 1);
    if (PoolInit() == 1)
    {
        int bag = arg ? atoi(arg) : -1;
        if (!arg || bag < 0 || bag > 254) res = "BADARG";
        else
        {
            __try { res = BagItemParamSafe(bag, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    return 1;
}

// PHU-01 45m: KL3D_BagItemRaw(ô_túi 0..254) -> "OK|defId|p0|map=...|a=...|b=...|u8=b4C,b4D,b4E,b4F|hex=<64B extra+0x30..0x6F>"
// Dùng cho Định Vị Phù (map@+0x50, a/X@+0x52, b/Y@+0x54, số lần@+0x4C..0x4F) và chẩn đoán bố cục extra.
static const char* BagItemRawSafe(int bag, char* out, size_t cap)
{
    void* pool = *(void**)g_poolPtr;
    if (!pool) return "EMPTY";
    void** vt = *(void***)pool;
    void* item = ((fn_pool_getitem)vt[VF_POOL_GETITEM])(pool, bag);
    if (!item) return "EMPTY";
    void** ivt = *(void***)item;
    int defId = ((fn_this_i)ivt[VF_ITEM_IDTABLE])(item);
    void* extra = ((fn_this_v)ivt[VF_ITEM_EXTRA])(item);
    if (!extra) return "NO_EXTRA";
    const BYTE* ex = (const BYTE*)extra;
    int p0 = *(const int*)(ex + 0x4C);
    unsigned short mapId = *(const unsigned short*)(ex + 0x50);
    unsigned short a = *(const unsigned short*)(ex + 0x52);
    unsigned short b = *(const unsigned short*)(ex + 0x54);
    unsigned int b4c = (unsigned int)ex[0x4C];
    unsigned int b4d = (unsigned int)ex[0x4D];
    unsigned int b4e = (unsigned int)ex[0x4E];
    unsigned int b4f = (unsigned int)ex[0x4F];
    int n = sprintf_s(out, cap, "OK|%d|%d|map=%u|a=%u|b=%u|u8=%u,%u,%u,%u|hex=",
        defId, p0, (unsigned int)mapId, (unsigned int)a, (unsigned int)b, b4c, b4d, b4e, b4f);
    if (n < 0 || (size_t)n + 129 > cap) return "ERR";
    static const char HEX[] = "0123456789ABCDEF";
    char* dst = out + n;
    for (int i = 0; i < 64; i++)
    {
        BYTE v = ex[0x30 + i];
        dst[i * 2]     = HEX[v >> 4];
        dst[i * 2 + 1] = HEX[v & 0x0F];
    }
    dst[128] = '\0';
    return out;
}

static int __cdecl Lua_KL3D_BagItemRaw(void* L)
{
    static char out[320];
    const char* res = "OFF";
    const char* arg = ArgStr(L, 1);
    if (PoolInit() == 1)
    {
        int bag = arg ? atoi(arg) : -1;
        if (!arg || bag < 0 || bag > 254) res = "BADARG";
        else
        {
            __try { res = BagItemRawSafe(bag, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    return 1;
}

// ---------------------------------------------------------------------------
// Mua đồ cửa hàng NPC bằng chính đối tượng gói CGShopBuy của game (09/12, Mục 3A).
// Bố cục gói (xác minh từ CGShopBuy::Write & Booth_BuyItem):
//   +0x00 = vtable CGShopBuy (RTTI), +0x08 = ô cửa hàng (byte), +0x09 = số hiệu cửa hàng (byte),
//   +0x0C = mã NPC cửa hàng (uint32), +0x10..+0x17 = _ITEM_GUID (0 khi mua thường), +0x18 = số lượng (uint32).
// Kích thước dây = 0x12 (18 byte), PacketID = 0x87. Dùng chung DataPool / NetManager / ctor / send / dtor đã kiểm ở SellInit.
// ---------------------------------------------------------------------------
static const BYTE BUY_WR_08[] = { 0x6A, 0x01, 0x8D, 0x47, 0x08, 0x50, 0xE8 }; // 1B +0x08 (slot)
static const BYTE BUY_WR_09[] = { 0x6A, 0x01, 0x8D, 0x47, 0x09 };             // 1B +0x09 (serial)
static const BYTE BUY_WR_0C[] = { 0x6A, 0x04, 0x8D, 0x47, 0x0C };             // 4B +0x0C (npcId)
static const BYTE BUY_WR_10[] = { 0x6A, 0x08, 0x8D, 0x47, 0x10 };             // 8B +0x10 (guid)
static const BYTE BUY_WR_18[] = { 0x6A, 0x04, 0x8D, 0x47, 0x18 };             // 4B +0x18 (count)

static int    g_buyInit = 0;
static void** g_vtBuy = NULL;
static char   g_buyStatus[160] = "CHUA_DO";

// ---------------------------------------------------------------------------
// Hoán đổi 2 ô tay nải bằng gói CGPackage_SwapItem@Packets@@ (26/12, BTD-6).
// Xác minh từ KL3DClient.exe: PacketID = 0x125, WireSize = 2 byte (+0x08 = ô A, +0x09 = ô B).
// ---------------------------------------------------------------------------
static const BYTE SWAP_WR_08[] = { 0x6A, 0x01, 0x8D, 0x47, 0x08, 0x50, 0xE8 };
static const BYTE SWAP_WR_09[] = { 0x8D, 0x47, 0x09, 0x6A, 0x01, 0x50, 0xE8 };
static int    g_swapInit = 0;
static void** g_vtSwap = NULL;
static char   g_swapStatus[160] = "CHUA_DO";

static int HasBytes(const BYTE* buf, int len, const BYTE* pat, int plen);

static void SwapBagInitSafe()
{
    SellInit();
    if (g_sellInit != 1)
    {
        g_swapInit = -1;
        sprintf_s(g_swapStatus, "TAT: SellInit chua san sang (%s)", g_sellStatus);
        return;
    }
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtSwap = FindVtableByRtti(base, size, ".?AVCGPackage_SwapItem@Packets@@");
    if (!g_vtSwap) { g_swapInit = -1; strcpy_s(g_swapStatus, "TAT: khong thay vtable CGPackage_SwapItem"); return; }
    if (!CodeReturnsConst(g_vtSwap[5], 0x125)) { g_swapInit = -1; strcpy_s(g_swapStatus, "TAT: CGPackage_SwapItem PacketID khac 0x125"); return; }
    if (!CodeReturnsConst(g_vtSwap[6], 0x02)) { g_swapInit = -1; strcpy_s(g_swapStatus, "TAT: CGPackage_SwapItem khong con 2 byte"); return; }
    const BYTE* wr = (const BYTE*)g_vtSwap[3];
    if (!HasBytes(wr, 48, SWAP_WR_08, sizeof(SWAP_WR_08)) ||
        !HasBytes(wr, 48, SWAP_WR_09, sizeof(SWAP_WR_09)))
    {
        g_swapInit = -1;
        strcpy_s(g_swapStatus, "TAT: CGPackage_SwapItem::Write khac bo cuc da do");
        return;
    }
    g_swapInit = 1;
    sprintf_s(g_swapStatus, "OK vt=%p", g_vtSwap);
}

static void SwapBagInit()
{
    if (g_swapInit != 0) return;
    __try { SwapBagInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_swapInit = -1; strcpy_s(g_swapStatus, "TAT: loi khi do CGPackage_SwapItem"); }
}

static const char* SwapBagSafe(int slotA, int slotB, char* out, size_t cap)
{
    void* net = *(void**)g_sellNetPtr;
    if (!net) return "NO_NET";
    DWORD pkt[8];
    memset(pkt, 0, sizeof(pkt));
    g_sellCtor(pkt);
    pkt[0] = (DWORD)g_vtSwap;
    ((BYTE*)pkt)[0x08] = (BYTE)slotA;
    ((BYTE*)pkt)[0x09] = (BYTE)slotB;
    g_sellSend(net, pkt);
    pkt[0] = (DWORD)g_vtSwap;
    g_sellDtor(pkt);
    sprintf_s(out, cap, "OK|%d|%d", slotA, slotB);
    return out;
}

// KL3D_SwapBagItem(ô_A 0..254, ô_B 0..254) -> "OK|A|B" | "BADARG" | "OFF" | "ERR", trạng thái dò.
static int __cdecl Lua_KL3D_SwapBagItem(void* L)
{
    SwapBagInit();
    static char out[48];
    const char* res = "OFF";
    const char* a1 = ArgStr(L, 1);
    const char* a2 = ArgStr(L, 2);
    if (g_swapInit == 1)
    {
        int sA = a1 ? atoi(a1) : -1;
        int sB = a2 ? atoi(a2) : -1;
        if (!a1 || !a2 || sA < 0 || sA > 254 || sB < 0 || sB > 254 || sA == sB) res = "BADARG";
        else
        {
            __try { res = SwapBagSafe(sA, sB, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, g_swapStatus);
    return 2;
}

static int HasBytes(const BYTE* buf, int len, const BYTE* pat, int plen)
{
    for (int i = 0; i + plen <= len; i++)
        if (memcmp(buf + i, pat, plen) == 0) return 1;
    return 0;
}

static void BuyInitSafe()
{
    SellInit();
    if (g_sellInit != 1)
    {
        g_buyInit = -1;
        sprintf_s(g_buyStatus, "TAT: SellInit chua san sang (%s)", g_sellStatus);
        return;
    }
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtBuy = FindVtableByRtti(base, size, ".?AVCGShopBuy@Packets@@");
    if (!g_vtBuy) { g_buyInit = -1; strcpy_s(g_buyStatus, "TAT: khong thay vtable CGShopBuy"); return; }
    if (!CodeReturnsConst(g_vtBuy[5], 0x87)) { g_buyInit = -1; strcpy_s(g_buyStatus, "TAT: CGShopBuy PacketID khac 0x87"); return; }
    if (!CodeReturnsConst(g_vtBuy[6], 0x12)) { g_buyInit = -1; strcpy_s(g_buyStatus, "TAT: CGShopBuy khong con 18 byte"); return; }
    const BYTE* wr = (const BYTE*)g_vtBuy[3];
    if (!HasBytes(wr, 96, BUY_WR_08, sizeof(BUY_WR_08)) ||
        !HasBytes(wr, 96, BUY_WR_09, sizeof(BUY_WR_09)) ||
        !HasBytes(wr, 96, BUY_WR_0C, sizeof(BUY_WR_0C)) ||
        !HasBytes(wr, 96, BUY_WR_10, sizeof(BUY_WR_10)) ||
        !HasBytes(wr, 96, BUY_WR_18, sizeof(BUY_WR_18)))
    {
        g_buyInit = -1;
        strcpy_s(g_buyStatus, "TAT: CGShopBuy::Write khac bo cuc da do");
        return;
    }
    g_buyInit = 1;
    sprintf_s(g_buyStatus, "OK vt=%p", g_vtBuy);
}

static void BuyInit()
{
    if (g_buyInit != 0) return;
    __try { BuyInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_buyInit = -1; strcpy_s(g_buyStatus, "TAT: loi khi do CGShopBuy"); }
}

// Trả "OK|npc|serial|slot|count" | "NO_SHOP" | "ERR"
static const char* ShopBuySafe(int slot, int count, char* out, size_t cap)
{
    void* pool = *(void**)g_sellPoolPtr;
    void* net  = *(void**)g_sellNetPtr;
    if (!pool || !net) return "NO_SHOP";
    void** vt = *(void***)pool;
    if (((fn_this_i)vt[VF_POOL_INVALID])(pool) != 0) return "NO_SHOP";
    UINT npc = (UINT)((fn_this_i)vt[VF_POOL_NPC])(pool);
    if (npc == 0) return "NO_SHOP";
    BYTE serial = (BYTE)((fn_this_i)vt[VF_POOL_SERIAL])(pool);
    DWORD pkt[16];
    memset(pkt, 0, sizeof(pkt));
    g_sellCtor(pkt);
    pkt[0] = (DWORD)g_vtBuy;
    ((BYTE*)pkt)[0x08] = (BYTE)slot;
    ((BYTE*)pkt)[0x09] = serial;
    *(UINT*)((BYTE*)pkt + 0x0C) = npc;
    *(UINT*)((BYTE*)pkt + 0x18) = (UINT)count;
    g_sellSend(net, pkt);
    pkt[0] = (DWORD)g_vtBuy;
    g_sellDtor(pkt);
    sprintf_s(out, cap, "OK|%u|%d|%d|%d", npc, (int)serial, slot, count);
    return out;
}

// KL3D_ShopBuy(ô_cửa_hàng 0..254 [, số_lượng 1..200]) -> "OK|npc|serial|slot|count" | "NO_SHOP" | "BADARG" | "OFF" | "ERR", trạng thái dò.
static int __cdecl Lua_KL3D_ShopBuy(void* L)
{
    BuyInit();
    static char out[64];
    const char* res = "OFF";
    const char* aSlot = ArgStr(L, 1);
    const char* aCnt  = ArgStr(L, 2);
    if (g_buyInit == 1)
    {
        int slot = aSlot ? atoi(aSlot) : -1;
        int cnt  = (aCnt && aCnt[0]) ? atoi(aCnt) : 1;
        if (!aSlot || slot < 0 || slot > 254 || cnt < 1 || cnt > 200) res = "BADARG";
        else
        {
            __try { res = ShopBuySafe(slot, cnt, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, g_buyStatus);
    return 2;
}

// ---------------------------------------------------------------------------
// Chọn dòng hội thoại NPC bằng gói CGEventRequest của chính game (TT-02, 30/12).
// Bố cục gói (xác minh từ CGEventRequest::Write & điểm gọi 0x00455D36):
//   +0x00 = vtable CGEventRequest (RTTI), +0x08 = script (int32), +0x0C = opt (int32, lựa chọn),
//   +0x10 = npcServerId (uint32, tra từ bảng +0x60), +0x14 = hidden (int32, số ẩn).
// Kích thước dây = 0x10 (16 byte), PacketID = 0x48. Dùng chung NetManager / ctor / send / dtor đã kiểm ở SellInit.
// ---------------------------------------------------------------------------
static const BYTE EVT_WR_08[] = { 0x6A, 0x04, 0x8D, 0x47, 0x08, 0x50, 0xE8 };
static const BYTE EVT_WR_0C[] = { 0x6A, 0x04, 0x8D, 0x47, 0x0C };
static const BYTE EVT_WR_10[] = { 0x6A, 0x04, 0x8D, 0x47, 0x10 };
static const BYTE EVT_WR_14[] = { 0x6A, 0x04, 0x8D, 0x47, 0x14 };

static int    g_evtReqInit = 0;
static void** g_vtEvtReq = NULL;
static char   g_evtReqStatus[160] = "CHUA_DO";

static void EvtReqInitSafe()
{
    SellInit();
    if (g_sellInit != 1)
    {
        g_evtReqInit = -1;
        sprintf_s(g_evtReqStatus, "TAT: SellInit chua san sang (%s)", g_sellStatus);
        return;
    }
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    g_vtEvtReq = FindVtableByRtti(base, size, ".?AVCGEventRequest@Packets@@");
    if (!g_vtEvtReq) { g_evtReqInit = -1; strcpy_s(g_evtReqStatus, "TAT: khong thay vtable CGEventRequest"); return; }
    if (!CodeReturnsConst(g_vtEvtReq[5], 0x48)) { g_evtReqInit = -1; strcpy_s(g_evtReqStatus, "TAT: CGEventRequest PacketID khac 0x48"); return; }
    if (!CodeReturnsConst(g_vtEvtReq[6], 0x10)) { g_evtReqInit = -1; strcpy_s(g_evtReqStatus, "TAT: CGEventRequest khong con 16 byte"); return; }
    const BYTE* wr = (const BYTE*)g_vtEvtReq[3];
    if (!HasBytes(wr, 80, EVT_WR_08, sizeof(EVT_WR_08)) ||
        !HasBytes(wr, 80, EVT_WR_0C, sizeof(EVT_WR_0C)) ||
        !HasBytes(wr, 80, EVT_WR_10, sizeof(EVT_WR_10)) ||
        !HasBytes(wr, 80, EVT_WR_14, sizeof(EVT_WR_14)))
    {
        g_evtReqInit = -1;
        strcpy_s(g_evtReqStatus, "TAT: CGEventRequest::Write khac bo cuc da do");
        return;
    }
    g_evtReqInit = 1;
    sprintf_s(g_evtReqStatus, "OK vt=%p", g_vtEvtReq);
}

static void EvtReqInit()
{
    if (g_evtReqInit != 0) return;
    __try { EvtReqInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_evtReqInit = -1; strcpy_s(g_evtReqStatus, "TAT: loi khi do CGEventRequest"); }
}

static int KeyScanExecPattern(DWORD base, IMAGE_NT_HEADERS* nt, const short* pat, int patLen, const BYTE** firstHit);

static int   g_dlgInit = 0;       // 0 = chưa dò, 1 = OK, -1 = tắt
static char  g_dlgStatus[128] = "CHUA_DO";
static DWORD g_dlgListVar = 0;    // địa chỉ biến chứa con trỏ đối tượng (mẫu A byte 1)
static DWORD g_dlgListOff = 0;    // offset tới con trỏ list (mẫu A byte 24, khớp mẫu B byte 107)
static DWORD g_dlgHitARva = 0;    // RVA chỗ khớp mẫu A (dùng cho test hỏng byte)
static DWORD g_dlgHitBRva = 0;    // RVA chỗ khớp mẫu B (dùng cho test hỏng byte)

static void DlgInitSafe()
{
    if (g_evtReqInit != 1 || !g_vtEvtReq)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, "TAT:EVT_CHUA_SAN_SANG");
        return;
    }
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    if (!base) { g_dlgInit = -1; strcpy_s(g_dlgStatus, "TAT:NO_BASE"); return; }
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    // Mẫu A (47 byte, GetNPCEventList_Item): var ở byte 1, off ở byte 24.
    static const short DLG_PAT_A[47] = {
        0xA1, -1, -1, -1, -1,
        0x83, 0xC4, 0x08,
        0xDD, 0x9D, -1, -1, -1, -1,
        0xF2, 0x0F, 0x2C, 0x8D, -1, -1, -1, -1,
        0x8B, 0x90, -1, -1, -1, -1,
        0x3A, 0x4A, 0x04,
        0x73, -1,
        0x0F, 0xB6, 0xC1,
        0x69, 0xD8, 0x18, 0x01, 0x00, 0x00,
        0x83, 0xC3, 0x08,
        0x03, 0xDA
    };
    // Mẫu B (126 byte, chỗ game dựng gói CGEventRequest): vtable ở byte 47, off ở byte 107.
    static const short DLG_PAT_B[126] = {
        0x8D, 0x70, 0x10,
        0x8D, 0xB8, 0x18, 0x01, 0x00, 0x00,
        0x03, 0xF2,
        0x8D, 0x98, 0x1C, 0x01, 0x00, 0x00,
        0x03, 0xFA,
        0x03, 0xDA,
        0xEB, 0x0D,
        0xBF, 0x10, 0x01, 0x00, 0x00,
        0xBE, 0x08, 0x00, 0x00, 0x00,
        0x8D, 0x5F, 0x04,
        0x8D, 0x4D, 0xD4,
        0xE8, -1, -1, -1, -1,
        0xC7, 0x45, 0xD4, -1, -1, -1, -1,
        0xC7, 0x45, 0xE4, 0xFF, 0xFF, 0xFF, 0xFF,
        0xC7, 0x45, 0xDC, 0xFF, 0xFF, 0xFF, 0xFF,
        0xC7, 0x45, 0xE0, 0xFF, 0xFF, 0xFF, 0xFF,
        0xC7, 0x45, 0xE8, 0xFF, 0xFF, 0xFF, 0xFF,
        0x8B, 0x06,
        0x8B, 0x0D, -1, -1, -1, -1,
        0x89, 0x45, 0xE0,
        0x8B, 0x07,
        0x89, 0x45, 0xDC,
        0x8B, 0x45, 0xF0,
        0xC7, 0x45, 0xFC, 0x00, 0x00, 0x00, 0x00,
        0x8B, 0x80, -1, -1, -1, -1,
        0x8B, 0x00,
        0x89, 0x45, 0xE4,
        0x8B, 0x03,
        0x89, 0x45, 0xE8,
        0x8D, 0x45, 0xD4,
        0x50,
        0xE8
    };

    const BYTE* hitA = NULL;
    int cA = KeyScanExecPattern(base, nt, DLG_PAT_A, 47, &hitA);
    if (cA != 1 || !hitA)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, cA == 0 ? "TAT:A_KHONG_THAY" : "TAT:A_NHIEU");
        return;
    }

    DWORD var = *(const DWORD*)(hitA + 1);
    DWORD offA = *(const DWORD*)(hitA + 24);
    if (size < 4 || var < base || (var - base) > size - 4)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, "TAT:A_VAR_NGOAI_EXE");
        return;
    }
    if ((offA & 3) != 0 || offA < 0x10 || offA > 0x2000)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, "TAT:A_OFF_SAI");
        return;
    }

    const BYTE* hitB = NULL;
    int cB = KeyScanExecPattern(base, nt, DLG_PAT_B, 126, &hitB);
    if (cB != 1 || !hitB)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, cB == 0 ? "TAT:B_KHONG_THAY" : "TAT:B_NHIEU");
        return;
    }

    DWORD vtB = *(const DWORD*)(hitB + 47);
    if (vtB != (DWORD)g_vtEvtReq)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, "TAT:B_VT_SAI");
        return;
    }
    DWORD offB = *(const DWORD*)(hitB + 107);
    if (offB != offA)
    {
        g_dlgInit = -1;
        strcpy_s(g_dlgStatus, "TAT:B_OFF_KHAC");
        return;
    }

    g_dlgListVar = var;
    g_dlgListOff = offA;
    g_dlgHitARva = (DWORD)((DWORD)hitA - base);
    g_dlgHitBRva = (DWORD)((DWORD)hitB - base);
    g_dlgInit = 1;
    sprintf_s(g_dlgStatus, "OK var=%06lX off=+0x%lX a=%06lX b=%06lX",
        (unsigned long)(var - base),
        (unsigned long)offA,
        (unsigned long)g_dlgHitARva,
        (unsigned long)g_dlgHitBRva);
}

static void DlgInit()
{
    if (g_dlgInit != 0) return;
    EvtReqInit();
    g_dlgListVar = 0;
    g_dlgListOff = 0;
    g_dlgHitARva = 0;
    g_dlgHitBRva = 0;
    __try { DlgInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        g_dlgInit = -1;
        g_dlgListVar = 0;
        g_dlgListOff = 0;
        g_dlgHitARva = 0;
        g_dlgHitBRva = 0;
        strcpy_s(g_dlgStatus, "TAT:SEH");
    }
}

static int ParseStrictInt(const char* s, int* out)
{
    if (!s || !s[0]) return 0;
    if (s[0] == ' ' || s[0] == '\t' || s[0] == '\r' || s[0] == '\n') return 0;
    char* end = NULL;
    errno = 0;
    long v = strtol(s, &end, 10);
    if (end == s || !end || *end != '\0' || errno == ERANGE) return 0;
    *out = (int)v;
    return 1;
}

// Tra mã NPC phía server từ npcCid (bảng +0x58 -> CObject_PlayerNPC* -> bảng +0x60).
// Trả 1 nếu thấy (*outSvrId), 0 nếu NOTFOUND, -1 nếu NO_SVRID.
static int ResolveNpcServerId(int npcCid, int* outSvrId)
{
    NpcFindCtx c = { NULL, 0, 0, 0, -1, 0, 0, npcCid, 0 };
    WalkServerMap(VisitNpc, &c);
    if (!c.bestObj) return 0;
    SvrIdCtx sv = { c.bestObj, 0, 0 };
    WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, &sv);
    if (!sv.found) return -1;
    *outSvrId = sv.key;
    return 1;
}

// Hàm thuần: tìm dòng hội thoại đầu tiên có kind==1 khớp cả script (+0x110) và opt (+0x08).
static int DlgFindOption(const BYTE* list, int script, int opt, int* npcSvr, int* hidden)
{
    if (!list) return 0;
    if (npcSvr) *npcSvr = *(const int*)(list + 0);
    int count = (int)list[4];
    for (int i = 0; i < count; i++)
    {
        const BYTE* rec = list + 8 + (size_t)i * 0x118;
        if (*(const int*)(rec + 0) != 1) continue;
        if (*(const int*)(rec + 0x110) == script && *(const int*)(rec + 0x08) == opt)
        {
            if (hidden) *hidden = *(const int*)(rec + 0x114);
            return 1;
        }
    }
    return 0;
}

// Hàm thuần: điền đúng 4 trường của gói CGEventRequest (+08 script, +0C opt, +10 svrId, +14 hidden).
static void EvtFillFields(DWORD* pkt, int svrId, int script, int opt, int hidden)
{
    *(int*)((BYTE*)pkt + 0x08) = script;
    *(int*)((BYTE*)pkt + 0x0C) = opt;
    *(int*)((BYTE*)pkt + 0x10) = svrId;
    *(int*)((BYTE*)pkt + 0x14) = hidden;
}

// Trả "OK|npcSvr|hidden" | "NO_DLG" | "NOTFOUND" | "NO_SVRID" | "NPC_KHAC" | "NO_OPT"
static const char* DlgOptionInfoSafe(int npcCid, int script, int opt, char* out, size_t cap)
{
    if (!g_dlgListVar) return "NO_DLG";
    DWORD obj = *(const DWORD*)g_dlgListVar;
    if (!obj) return "NO_DLG";
    DWORD listAddr = *(const DWORD*)(obj + g_dlgListOff);
    if (!listAddr) return "NO_DLG";
    int svrId = 0;
    int r = ResolveNpcServerId(npcCid, &svrId);
    if (r == 0) return "NOTFOUND";
    if (r < 0) return "NO_SVRID";
    int listNpcSvr = 0;
    int hidden = -1;
    int found = DlgFindOption((const BYTE*)listAddr, script, opt, &listNpcSvr, &hidden);
    if (listNpcSvr != svrId) return "NPC_KHAC";
    if (!found) return "NO_OPT";
    sprintf_s(out, cap, "OK|%d|%d", listNpcSvr, hidden);
    return out;
}

// KL3D_DlgOptionInfo(npcCid, script, opt) -> "OK|npcSvr|hidden" | lỗi, trạng thái dò.
static int __cdecl Lua_KL3D_DlgOptionInfo(void* L)
{
    NpcInit();
    DlgInit();
    static char out[64];
    const char* res = "OFF";
    const char* st = (g_dlgInit != 1) ? g_dlgStatus
                   : (g_npcInit != 1) ? g_npcStatus
                   : g_dlgStatus;
    if (g_dlgInit == 1 && g_npcInit == 1)
    {
        int cid = 0, scr = 0, opt = 0;
        if (!ParseStrictInt(ArgStr(L, 1), &cid) ||
            !ParseStrictInt(ArgStr(L, 2), &scr) ||
            !ParseStrictInt(ArgStr(L, 3), &opt))
        {
            res = "BADARG";
        }
        else
        {
            __try { res = DlgOptionInfoSafe(cid, scr, opt, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, st);
    return 2;
}

// Trả "OK|svrId|script|opt|hidden" | "NOTFOUND" | "NO_SVRID" | "NO_NET"
static const char* EventSendSafe(int npcCid, int script, int opt, int hidden, char* out, size_t cap)
{
    void* net = *(void**)g_sellNetPtr;
    if (!net) return "NO_NET";
    int svrId = 0;
    int r = ResolveNpcServerId(npcCid, &svrId);
    if (r == 0) return "NOTFOUND";
    if (r < 0) return "NO_SVRID";
    DWORD pkt[16];
    memset(pkt, 0, sizeof(pkt));
    g_sellCtor(pkt);
    pkt[0] = (DWORD)g_vtEvtReq;
    EvtFillFields(pkt, svrId, script, opt, hidden);
    g_sellSend(net, pkt);
    pkt[0] = (DWORD)g_vtEvtReq;
    g_sellDtor(pkt);
    sprintf_s(out, cap, "OK|%d|%d|%d|%d", svrId, script, opt, hidden);
    return out;
}

// KL3D_EventSend(npcCid, script, opt, hidden) -> "OK|svrId|script|opt|hidden" | "NOTFOUND" | "NO_SVRID" | "NO_NET" | "BADARG" | "OFF" | "ERR", trạng thái dò.
static int __cdecl Lua_KL3D_EventSend(void* L)
{
    NpcInit();
    EvtReqInit();
    DlgInit();
    static char out[64];
    const char* res = "OFF";
    const char* st = (g_evtReqInit != 1) ? g_evtReqStatus
                   : (g_dlgInit != 1)    ? g_dlgStatus
                   : (g_npcInit != 1)    ? g_npcStatus
                   : g_evtReqStatus;
    if (g_evtReqInit == 1 && g_dlgInit == 1 && g_npcInit == 1)
    {
        int cid = 0, scr = 0, opt = 0, hid = 0;
        if (!ParseStrictInt(ArgStr(L, 1), &cid) ||
            !ParseStrictInt(ArgStr(L, 2), &scr) ||
            !ParseStrictInt(ArgStr(L, 3), &opt) ||
            !ParseStrictInt(ArgStr(L, 4), &hid))
        {
            res = "BADARG";
        }
        else
        {
            __try { res = EventSendSafe(cid, scr, opt, hid, out, sizeof(out)); }
            __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, st);
    return 2;
}

// ---------------------------------------------------------------------------
// Bộ 4 gói nhiệm vụ native của chính game (09/12, Mục 3A-3):
//   - KL3D_MissionAbandon(scriptId)                   -> CGMissionAbandon  (ID 0xB3,  4B: +08 scriptId)
//   - KL3D_MissionAccept(npcCid, id1, id2)            -> CGMissionAccept   (ID 0x264, 12B: +08 svrId, +0C id1, +10 id2)
//   - KL3D_MissionContinue(npcCid, id1, id2)          -> CGMissionContinue (ID 0x35,  12B: +08 svrId, +0C id1, +10 id2)
//   - KL3D_MissionSubmit(npcCid, id1, id2 [, radio])  -> CGMissionSubmit   (ID 0x102, 16B: +08 svrId, +0C id1, +10 id2, +14 radio)
// Mỗi gói đều tự dò vtable qua RTTI, kiểm tra GetPacketID, GetPacketSize và mẫu byte Write; sai => tự tắt.
// ---------------------------------------------------------------------------
static const BYTE MIS_ABANDON_WR[] = { 0x8D, 0x41, 0x08, 0x8B, 0x4C, 0x24, 0x04, 0x6A, 0x04, 0x50, 0xE8 };

struct MisPktSlot
{
    const char* rtti;
    DWORD expectId;
    DWORD expectSize;
    int   nDwords;
    int   init;       // 0 = chưa dò, 1 = OK, -1 = tắt
    void** vt;
    char  status[128];
};

static MisPktSlot g_misSlots[4] = {
    { ".?AVCGMissionAbandon@Packets@@",  0xB3,  0x04, 1, 0, NULL, "CHUA_DO" },
    { ".?AVCGMissionAccept@Packets@@",   0x264, 0x0C, 3, 0, NULL, "CHUA_DO" },
    { ".?AVCGMissionContinue@Packets@@", 0x35,  0x0C, 3, 0, NULL, "CHUA_DO" },
    { ".?AVCGMissionSubmit@Packets@@",   0x102, 0x10, 4, 0, NULL, "CHUA_DO" },
};

static void MisInitOneSafe(MisPktSlot* s)
{
    SellInit();
    if (g_sellInit != 1)
    {
        s->init = -1;
        sprintf_s(s->status, "TAT: SellInit chua san sang (%s)", g_sellStatus);
        return;
    }
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;
    s->vt = FindVtableByRtti(base, size, s->rtti);
    if (!s->vt) { s->init = -1; strcpy_s(s->status, "TAT: khong thay vtable"); return; }
    if (!CodeReturnsConst(s->vt[5], s->expectId)) { s->init = -1; strcpy_s(s->status, "TAT: PacketID khong khop"); return; }
    if (!CodeReturnsConst(s->vt[6], s->expectSize)) { s->init = -1; strcpy_s(s->status, "TAT: PacketSize khong khop"); return; }
    const BYTE* wr = (const BYTE*)s->vt[3];
    int wrOk = 0;
    if (s->nDwords == 1)
    {
        wrOk = HasBytes(wr, 32, MIS_ABANDON_WR, sizeof(MIS_ABANDON_WR));
    }
    else if (s->nDwords == 3)
    {
        wrOk = HasBytes(wr, 64, EVT_WR_08, sizeof(EVT_WR_08)) &&
               HasBytes(wr, 64, EVT_WR_0C, sizeof(EVT_WR_0C)) &&
               HasBytes(wr, 64, EVT_WR_10, sizeof(EVT_WR_10));
    }
    else if (s->nDwords == 4)
    {
        wrOk = HasBytes(wr, 80, EVT_WR_08, sizeof(EVT_WR_08)) &&
               HasBytes(wr, 80, EVT_WR_0C, sizeof(EVT_WR_0C)) &&
               HasBytes(wr, 80, EVT_WR_10, sizeof(EVT_WR_10)) &&
               HasBytes(wr, 80, EVT_WR_14, sizeof(EVT_WR_14));
    }
    if (!wrOk) { s->init = -1; strcpy_s(s->status, "TAT: Write khac bo cuc da do"); return; }
    s->init = 1;
    sprintf_s(s->status, "OK vt=%p", s->vt);
}

static void MisInitOne(MisPktSlot* s)
{
    if (s->init != 0) return;
    __try { MisInitOneSafe(s); }
    __except (EXCEPTION_EXECUTE_HANDLER) { s->init = -1; strcpy_s(s->status, "TAT: loi khi do goi nhiem vu"); }
}

static const char* MisSendSafe(MisPktSlot* s, int d0, int d1, int d2, int d3, int resolveNpc, char* out, size_t cap)
{
    void* net = *(void**)g_sellNetPtr;
    if (!net) return "NO_NET";
    if (resolveNpc)
    {
        NpcFindCtx c = { NULL, 0, 0, 0, -1, 0, 0, d0, 0 };
        WalkServerMap(VisitNpc, &c);
        if (!c.bestObj) return "NOTFOUND";
        SvrIdCtx sv = { c.bestObj, 0, 0 };
        WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, &sv);
        if (!sv.found) return "NO_SVRID";
        d0 = sv.key;
    }
    DWORD pkt[16];
    memset(pkt, 0, sizeof(pkt));
    g_sellCtor(pkt);
    pkt[0] = (DWORD)s->vt;
    *(int*)((BYTE*)pkt + 0x08) = d0;
    if (s->nDwords >= 3) { *(int*)((BYTE*)pkt + 0x0C) = d1; *(int*)((BYTE*)pkt + 0x10) = d2; }
    if (s->nDwords >= 4) { *(int*)((BYTE*)pkt + 0x14) = d3; }
    g_sellSend(net, pkt);
    pkt[0] = (DWORD)s->vt;
    g_sellDtor(pkt);
    if (s->nDwords == 1) sprintf_s(out, cap, "OK|%d", d0);
    else if (s->nDwords == 3) sprintf_s(out, cap, "OK|%d|%d|%d", d0, d1, d2);
    else sprintf_s(out, cap, "OK|%d|%d|%d|%d", d0, d1, d2, d3);
    return out;
}

static int Lua_KL3D_MissionCommon(void* L, int idx)
{
    MisPktSlot* s = &g_misSlots[idx];
    if (idx > 0) NpcInit();
    MisInitOne(s);
    static char out[64];
    const char* res = "OFF";
    if (s->init == 1 && (idx == 0 || g_npcInit == 1))
    {
        const char* a1 = ArgStr(L, 1);
        const char* a2 = ArgStr(L, 2);
        const char* a3 = ArgStr(L, 3);
        const char* a4 = ArgStr(L, 4);
        if (idx == 0)
        {
            if (!a1 || !a1[0]) res = "BADARG";
            else
            {
                int scr = atoi(a1);
                __try { res = MisSendSafe(s, scr, 0, 0, 0, 0, out, sizeof(out)); }
                __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
            }
        }
        else
        {
            if (!a1 || !a2 || !a3 || !a1[0] || !a2[0] || !a3[0]) res = "BADARG";
            else
            {
                int cid = atoi(a1), id1 = atoi(a2), id2 = atoi(a3);
                int radio = (a4 && a4[0]) ? atoi(a4) : 0;
                __try { res = MisSendSafe(s, cid, id1, id2, radio, 1, out, sizeof(out)); }
                __except (EXCEPTION_EXECUTE_HANDLER) { res = "ERR"; }
            }
        }
    }
    g_luaPushString(L, res);
    g_luaPushString(L, s->status);
    return 2;
}

static int __cdecl Lua_KL3D_MissionAbandon(void* L)  { return Lua_KL3D_MissionCommon(L, 0); }
static int __cdecl Lua_KL3D_MissionAccept(void* L)   { return Lua_KL3D_MissionCommon(L, 1); }
static int __cdecl Lua_KL3D_MissionContinue(void* L) { return Lua_KL3D_MissionCommon(L, 2); }
static int __cdecl Lua_KL3D_MissionSubmit(void* L)   { return Lua_KL3D_MissionCommon(L, 3); }

static void RegisterOne(void* L, const char* name, int(__cdecl* f)(void*))
{
    g_luaPushString(L, name);
    g_luaGetTable(L, LUA_GLOBALS_50);
    int t = g_luaType(L, -1);
    g_luaSetTop(L, -2);
    if (t == 6) return; // LUA_TFUNCTION (Lua 5.0)
    g_luaPushString(L, name);
    g_luaPushCClosure(L, f, 0);
    g_luaSetTable(L, LUA_GLOBALS_50);
}

// ---------------------------------------------------------------------------
// Bản đồ (05/12, Sandy: tự làm hàm đi liên map bằng cổng + NPC dịch chuyển). Chỉ ĐỌC bảng đối tượng.
// KL3D_ListNpcs()       -> "sid,x,y,tên;..." mọi CObject_PlayerNPC trong map (NPC + quái), trạng thái.
// KL3D_ListTransports() -> "sid,x,y;..." mọi CTripperObject_Transport (cổng dịch chuyển) trong map, trạng thái.
// vtable dò bằng RTTI; không thấy thì trả "" + lý do, không đọc gì.
// ---------------------------------------------------------------------------
static void** g_vtTransport = NULL;
static void** g_vtPlatform  = NULL;
static int    g_tpInit = 0;
static char   g_mapOut[32768];
static char   g_mapStatus[96] = "CHUA_DO";
static char   g_platOut[4096];
static char   g_platStatus[128] = "CHUA_DO";

static void MapInit()
{
    if (g_tpInit != 0) return;
    NpcInit();
    __try
    {
        DWORD base = (DWORD)GetModuleHandleA(NULL);
        IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
        IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
        DWORD size = nt->OptionalHeader.SizeOfImage;
        g_vtTransport = FindVtableByRtti(base, size, ".?AVCTripperObject_Transport@@");
        g_vtPlatform  = FindVtableByRtti(base, size, ".?AVCTripperObject_Platform@@");
        g_tpInit = 1;
        sprintf_s(g_mapStatus, "OK vtT=%p vtN=%p", g_vtTransport, g_vtNpc);
        if (g_vtPlatform)
            sprintf_s(g_platStatus, "OK vtPl=%p off=+0x%X", g_vtPlatform, OFF_TRIPPER_DEF);
        else
            strcpy_s(g_platStatus, "TAT: khong tim thay vtable CTripperObject_Platform");
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        g_tpInit = -1;
        strcpy_s(g_mapStatus, "TAT: loi khi do vtable cong");
        strcpy_s(g_platStatus, "TAT: loi khi do vtable platform");
    }
}

struct MapListCtx { size_t len; int npc; };
static void MapAppend(MapListCtx* c, const char* line, int n)
{
    if (n <= 0 || c->len + n + 1 >= sizeof(g_mapOut)) return;
    memcpy(g_mapOut + c->len, line, n);
    c->len += n;
    g_mapOut[c->len] = '\0';
}
static int VisitMapObj(int key, DWORD obj, void* p)
{
    MapListCtx* c = (MapListCtx*)p;
    if (!obj) return 1;
    void** vt = *(void***)obj;
    char line[200];
    int n = 0;
    float x = *(float*)(obj + OFF_OBJ_POS_X), y = *(float*)(obj + OFF_OBJ_POS_Z);
    if (c->npc)
    {
        if (!g_vtNpc || vt != g_vtNpc) return 1;
        char nm[128];
        if (ReadObjName(obj, nm, sizeof(nm)) < 0) nm[0] = '\0';
        for (char* q = nm; *q; q++) if (*q == ';' || *q == ',') *q = ' ';
        n = sprintf_s(line, "%d,%.1f,%.1f,%s;", key, x, y, nm);
    }
    else
    {
        if (!g_vtTransport || vt != g_vtTransport) return 1;
        n = sprintf_s(line, "%d,%.1f,%.1f;", key, x, y);
    }
    MapAppend(c, line, n);
    return 1;
}
static int __cdecl Lua_KL3D_ListMapObjs(void* L, int npc)
{
    MapInit();
    g_mapOut[0] = '\0';
    if (g_tpInit == 1 && (npc ? g_npcInit == 1 : g_vtTransport != NULL))
    {
        MapListCtx c = { 0, npc };
        __try { WalkServerMap(VisitMapObj, &c); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_mapOut[0] = '\0'; }
    }
    g_luaPushString(L, g_mapOut);
    g_luaPushString(L, g_mapStatus);
    return 2;
}
static int __cdecl Lua_KL3D_ListNpcs(void* L) { return Lua_KL3D_ListMapObjs(L, 1); }
static int __cdecl Lua_KL3D_ListTransports(void* L) { return Lua_KL3D_ListMapObjs(L, 0); }

// ---------------------------------------------------------------------------
// FIX-21a: Liệt kê lò / bàn chế (CTripperObject_Platform) trong bán kính (mặc định 30),
// xếp theo khoảng cách tăng dần, tối đa 16.
// Đọc 8 DWORD (int) từ OFF_TRIPPER_DEF (+0x100..+0x11C, ngay sau phần đầu chung của tripper)
// để Lua tự học ID lò luyện đan khi người chơi đứng cạnh lò bấm "Lấy lò".
// ---------------------------------------------------------------------------
static int SafeReadInt(DWORD a, int fallback)
{
    __try { return *(const int*)a; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return fallback; }
}

struct PlatEntry
{
    int key;
    float x, y, dist;
    int d[8];
};
struct PlatListCtx
{
    float x, y, radius;
    PlatEntry items[16];
    int count;
};

static int VisitPlatform(int key, DWORD obj, void* p)
{
    PlatListCtx* c = (PlatListCtx*)p;
    if (!obj || !g_vtPlatform || *(void***)obj != g_vtPlatform) return 1;
    float ox = *(float*)(obj + OFF_OBJ_POS_X);
    float oy = *(float*)(obj + OFF_OBJ_POS_Z);
    float dx = ox - c->x, dy = oy - c->y;
    float dist = (float)sqrt(dx * dx + dy * dy);
    if (dist > c->radius) return 1;
    if (c->count >= 16 && dist >= c->items[15].dist) return 1;

    PlatEntry e;
    e.key = key;
    e.x = ox;
    e.y = oy;
    e.dist = dist;
    for (int i = 0; i < 8; i++)
        e.d[i] = SafeReadInt(obj + OFF_TRIPPER_DEF + i * 4, -1);

    int pos = c->count < 16 ? c->count : 15;
    while (pos > 0 && dist < c->items[pos - 1].dist)
    {
        c->items[pos] = c->items[pos - 1];
        pos--;
    }
    c->items[pos] = e;
    if (c->count < 16) c->count++;
    return 1;
}

// KL3D_ListPlatforms(x, y, bán_kính) -> "key|x|z|d0|d1|d2|d3|d4|d5|d6|d7;"..., trạng thái.
static int __cdecl Lua_KL3D_ListPlatforms(void* L)
{
    MapInit();
    g_platOut[0] = '\0';
    const char* sx = ArgStr(L, 1);
    const char* sy = ArgStr(L, 2);
    const char* sr = ArgStr(L, 3);
    if (g_tpInit == 1 && g_vtPlatform != NULL && sx && sy)
    {
        float rad = (sr && sr[0]) ? (float)atof(sr) : 30.0f;
        if (rad <= 0.0f) rad = 30.0f;
        PlatListCtx c;
        c.x = (float)atof(sx);
        c.y = (float)atof(sy);
        c.radius = rad;
        c.count = 0;
        __try
        {
            WalkServerMap(VisitPlatform, &c);
            size_t len = 0;
            for (int i = 0; i < c.count; i++)
            {
                const PlatEntry& e = c.items[i];
                char line[192];
                int n = sprintf_s(line, "%d|%.1f|%.1f|%d|%d|%d|%d|%d|%d|%d|%d;",
                    e.key, e.x, e.y, e.d[0], e.d[1], e.d[2], e.d[3], e.d[4], e.d[5], e.d[6], e.d[7]);
                if (n <= 0 || len + (size_t)n + 1 >= sizeof(g_platOut)) break;
                memcpy(g_platOut + len, line, n);
                len += n;
                g_platOut[len] = '\0';
            }
        }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_platOut[0] = '\0'; }
    }
    g_luaPushString(L, g_platOut);
    g_luaPushString(L, g_platStatus);
    return 2;
}

// ---------------------------------------------------------------------------
// QB-12 (13/12): KL3D_ListMobs() -> "sid,x,y,hp,flag,tên;...", trạng thái.
// Duyệt mọi CObject_PlayerNPC trong server map giống KL3D_ListNpcs, kèm phần trăm máu đọc từ CharacterData.
// Dò offset động 1 lần trong __try (không ghi cứng địa chỉ/offset):
//   1. Tìm chuỗi "GetHPPercent\0" (byte trước là 0) trong ảnh exe -> VA.
//   2. Quét vùng code tìm "68 <VA>" có 13 byte ngay trước là "C7 00 <fn> 6A 01 68 <thunk>" (fn trong ảnh exe).
//   3. Trong 0xA0 byte đầu của fn tìm mẫu:
//      "8B 86 <offCharData:4> 83 EC 08 8B 75 08 8B 40 <offInner:1> F3 0F 10 40 <offHp:1>"
//      (chấp nhận thêm biến thể "D9 40 <offHp:1>" thay cho "F3 0F 10 40 <offHp:1>").
//   4. Kiểm tra chéo offCharData == OFF_OBJ_CHARDATA và offInner == OFF_CHARDATA_INNER; sai/không thấy =>
//      tắt phần máu (hp = -1, flag = 0, trạng thái "HP_TAT: ..."), vẫn trả danh sách quái.
// ---------------------------------------------------------------------------
static int  g_mobHpInit      = 0;   // 0 = chưa dò, 1 = đã dò xong
static int  g_mobHpOk        = 0;   // 1 = đọc được HP, 0 = tắt phần máu
static int  g_offMobCharData = 0;
static int  g_offMobInner    = 0;
static int  g_offMobHp       = 0;
static char g_mobOut[32768];
static char g_mobStatus[128] = "CHUA_DO";

static void MobHpInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    DWORD strVa = FindCString(base, size, "GetHPPercent");
    if (!strVa)
    {
        strcpy_s(g_mobStatus, "HP_TAT: khong thay chuoi GetHPPercent");
        return;
    }

    DWORD foundFn = 0;
    int patFound = 0;
    DWORD offCd = 0;
    int offIn = -1, offHp = -1;

    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections && !patFound; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);
        for (DWORD i = 13; i + 5 <= n && !patFound; i++)
        {
            if (p[i] != 0x68 || *(const DWORD*)(p + i + 1) != strVa) continue;
            if (p[i - 13] != 0xC7 || p[i - 12] != 0x00) continue;
            if (p[i - 7] != 0x6A || p[i - 6] != 0x01 || p[i - 5] != 0x68) continue;
            DWORD fn = *(const DWORD*)(p + i - 11);
            if (fn < base || fn + 0xA0 > base + size) continue;
            foundFn = fn;

            const BYTE* f = (const BYTE*)fn;
            for (int k = 0; k + 18 <= 0xA0; k++)
            {
                if (f[k] != 0x8B || f[k + 1] != 0x86) continue;
                if (f[k + 6] != 0x83 || f[k + 7] != 0xEC || f[k + 8] != 0x08) continue;
                if (f[k + 9] != 0x8B || f[k + 10] != 0x75 || f[k + 11] != 0x08) continue;
                if (f[k + 12] != 0x8B || f[k + 13] != 0x40) continue;

                int hpOff = -1;
                if (k + 20 <= 0xA0 && f[k + 15] == 0xF3 && f[k + 16] == 0x0F && f[k + 17] == 0x10 && f[k + 18] == 0x40)
                    hpOff = (int)(signed char)f[k + 19];
                else if (f[k + 15] == 0xD9 && f[k + 16] == 0x40)
                    hpOff = (int)(signed char)f[k + 17];
                else
                    continue;

                offCd = *(const DWORD*)(f + k + 2);
                offIn = (int)(signed char)f[k + 14];
                offHp = hpOff;
                patFound = 1;
                break;
            }
        }
    }

    if (!foundFn)
    {
        strcpy_s(g_mobStatus, "HP_TAT: khong thay dang ky GetHPPercent");
        return;
    }
    if (!patFound)
    {
        strcpy_s(g_mobStatus, "HP_TAT: khong thay mau doc HP trong GetHPPercent");
        return;
    }
    if ((int)offCd != OFF_OBJ_CHARDATA || offIn != OFF_CHARDATA_INNER || offHp < 0)
    {
        sprintf_s(g_mobStatus, "HP_TAT: lech offset cd=0x%X in=0x%X hp=0x%X", (unsigned)offCd, (unsigned)offIn, (unsigned)offHp);
        return;
    }

    g_offMobCharData = (int)offCd;
    g_offMobInner = offIn;
    g_offMobHp = offHp;
    g_mobHpOk = 1;
    sprintf_s(g_mobStatus, "OK hp=+0x%X/+0x%02X/+0x%02X", g_offMobCharData, g_offMobInner, g_offMobHp);
}

static void MobHpInit()
{
    NpcInit();
    if (g_mobHpInit != 0) return;
    g_mobHpInit = 1;
    g_mobHpOk = 0;
    __try { MobHpInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_mobHpOk = 0; strcpy_s(g_mobStatus, "HP_TAT: loi khi do GetHPPercent"); }
}

static int ReadMobHp(DWORD obj)
{
    if (!g_mobHpOk || !obj) return -1;
    __try
    {
        DWORD wrap = *(DWORD*)(obj + g_offMobCharData);
        if (!wrap) return -1;
        DWORD inner = *(DWORD*)(wrap + g_offMobInner);
        if (!inner) return -1;
        float f = *(float*)(inner + g_offMobHp);
        if (f != f) return -1; // NaN
        if (f >= 0.0f && f <= 1.001f)
        {
            int v = (int)(f * 100.0f + 0.5f);
            return v > 100 ? 100 : v;
        }
        if (f > 1.001f && f <= 100.5f)
        {
            int v = (int)(f + 0.5f);
            return v > 100 ? 100 : v;
        }
        return -1;
    }
    __except (EXCEPTION_EXECUTE_HANDLER) { return -1; }
}

struct MobListCtx { size_t len; };
static int VisitMobObj(int key, DWORD obj, void* p)
{
    MobListCtx* c = (MobListCtx*)p;
    if (!obj || !g_vtNpc || *(void***)obj != g_vtNpc) return 1;
    float x = *(float*)(obj + OFF_OBJ_POS_X), y = *(float*)(obj + OFF_OBJ_POS_Z);
    char nm[128];
    if (ReadObjName(obj, nm, sizeof(nm)) < 0) nm[0] = '\0';
    for (char* q = nm; *q; q++) if (*q == ';' || *q == ',') *q = ' ';
    int hp = ReadMobHp(obj);
    int flag = (hp == 0) ? 1 : 0;
    char line[224];
    int n = sprintf_s(line, "%d,%.1f,%.1f,%d,%d,%s;", key, x, y, hp, flag, nm);
    if (n <= 0 || c->len + n + 1 >= sizeof(g_mobOut)) return 0;
    memcpy(g_mobOut + c->len, line, n);
    c->len += n;
    g_mobOut[c->len] = '\0';
    return 1;
}

static int __cdecl Lua_KL3D_ListMobs(void* L)
{
    MobHpInit();
    g_mobOut[0] = '\0';
    if (g_npcInit == 1 && g_vtNpc != NULL)
    {
        MobListCtx c = { 0 };
        __try { WalkServerMap(VisitMobObj, &c); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_mobOut[0] = '\0'; }
    }
    g_luaPushString(L, g_mobOut);
    g_luaPushString(L, g_npcInit == 1 ? g_mobStatus : g_npcStatus);
    return 2;
}

// Q3-01 (R3): KL3D_MobHpRaw(sid) -> hpRaw (float đủ chữ số), deadFlag ("1"/"0"/"-1"), trạng thái.
// Không làm tròn máu phần trăm (0.1% vẫn trả "0.001", deadFlag "0"); chỉ deadFlag="1" khi máu thô đúng 0.
struct FindMobKeyCtx { int targetKey; DWORD obj; };
static int VisitFindMobByKey(int key, DWORD obj, void* p)
{
    FindMobKeyCtx* c = (FindMobKeyCtx*)p;
    if (key != c->targetKey) return 1;
    if (!obj || !g_vtNpc || *(void***)obj != g_vtNpc) return 1;
    c->obj = obj;
    return 0;
}

static int ReadMobHpRawSafe(int sid, float* outHp)
{
    FindMobKeyCtx c = { sid, 0 };
    WalkServerMap(VisitFindMobByKey, &c);
    if (!c.obj) return -1;
    DWORD wrap = *(DWORD*)(c.obj + g_offMobCharData);
    if (!wrap) return -2;
    DWORD inner = *(DWORD*)(wrap + g_offMobInner);
    if (!inner) return -2;
    float f = *(float*)(inner + g_offMobHp);
    if (f != f) return -3; // NaN
    *outHp = f;
    return 1;
}

static int __cdecl Lua_KL3D_MobHpRaw(void* L)
{
    MobHpInit();
    const char* aSid = ArgStr(L, 1);
    char hpBuf[48];
    char deadBuf[8];
    const char* st = g_mobStatus;
    hpBuf[0] = '\0';
    strcpy_s(deadBuf, "-1");

    if (!aSid || !aSid[0])
    {
        st = "BADARG";
    }
    else if (g_npcInit != 1 || g_vtNpc == NULL)
    {
        st = g_npcStatus;
    }
    else if (g_mobHpOk)
    {
        int sid = atoi(aSid);
        float f = -1.0f;
        int rc = -9;
        __try { rc = ReadMobHpRawSafe(sid, &f); }
        __except (EXCEPTION_EXECUTE_HANDLER) { rc = -99; }

        if (rc == 1)
        {
            if (f >= 0.0f && f <= 100.5f)
            {
                sprintf_s(hpBuf, "%.9g", f);
                strcpy_s(deadBuf, (f == 0.0f) ? "1" : "0");
                st = "OK";
            }
            else
            {
                sprintf_s(hpBuf, "%.9g", f);
                st = "OUT_OF_RANGE";
            }
        }
        else if (rc == -1) st = "NO_MOB";
        else if (rc == -2) st = "NO_CHARDATA";
        else if (rc == -3) st = "NAN";
        else st = "SEH_ERR";
    }

    g_luaPushString(L, hpBuf);
    g_luaPushString(L, deadBuf);
    g_luaPushString(L, st);
    return 3;
}

// Q3-01 (R1): KL3D_ClientMapId() -> id (chuỗi, "-1" nếu lỗi), trạng thái.
// Dò động từ chuỗi "GetCurrentSceneName", kiểm tra đăng ký "6A 00 68 <fn> 68 <strVa>" và khớp
// đúng 27 byte thân hàm: 55 8B EC 8B 0D <mgr> 56 8B 01 FF 50 3C 8B C8 8B 10 FF 12 8B 75 08 FF 70 04.
// Không khớp thì tự tắt và trả lý do.
static int   g_clientMapInit   = 0;
static int   g_clientMapOk     = 0;
static DWORD g_sceneMgrVar     = 0;
static char  g_clientMapStatus[128] = "CHUA_DO";

static void ClientMapInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    if (!base)
    {
        strcpy_s(g_clientMapStatus, "TAT: khong lay duoc base exe");
        return;
    }
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    DWORD strVa = FindCString(base, size, "GetCurrentSceneName");
    if (!strVa)
    {
        strcpy_s(g_clientMapStatus, "TAT: khong thay chuoi GetCurrentSceneName");
        return;
    }

    DWORD foundFn = 0;
    DWORD foundMgr = 0;
    int patMatched = 0;

    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections && !patMatched; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);
        for (DWORD i = 7; i + 5 <= n && !patMatched; i++)
        {
            if (p[i] != 0x68 || *(const DWORD*)(p + i + 1) != strVa) continue;
            if (p[i - 7] != 0x6A || p[i - 6] != 0x00 || p[i - 5] != 0x68) continue;
            DWORD fn = *(const DWORD*)(p + i - 4);
            if (fn < base || fn + 27 > base + size) continue;
            foundFn = fn;

            const BYTE* f = (const BYTE*)fn;
            if (f[0] == 0x55 && f[1] == 0x8B && f[2] == 0xEC &&
                f[3] == 0x8B && f[4] == 0x0D &&
                f[9] == 0x56 && f[10] == 0x8B && f[11] == 0x01 &&
                f[12] == 0xFF && f[13] == 0x50 && f[14] == 0x3C &&
                f[15] == 0x8B && f[16] == 0xC8 &&
                f[17] == 0x8B && f[18] == 0x10 &&
                f[19] == 0xFF && f[20] == 0x12 &&
                f[21] == 0x8B && f[22] == 0x75 && f[23] == 0x08 &&
                f[24] == 0xFF && f[25] == 0x70 && f[26] == 0x04)
            {
                DWORD mgr = *(const DWORD*)(f + 5);
                if (mgr >= base && mgr + 4 <= base + size)
                {
                    foundMgr = mgr;
                    patMatched = 1;
                }
            }
        }
    }

    if (!foundFn)
    {
        strcpy_s(g_clientMapStatus, "TAT: khong thay dang ky GetCurrentSceneName");
        return;
    }
    if (!patMatched || !foundMgr)
    {
        strcpy_s(g_clientMapStatus, "TAT: mau byte GetCurrentSceneName khong khop");
        return;
    }

    g_sceneMgrVar = foundMgr;
    g_clientMapOk = 1;
    sprintf_s(g_clientMapStatus, "OK mgr=0x%08lX", (unsigned long)g_sceneMgrVar);
}

static void ClientMapInit()
{
    if (g_clientMapInit != 0) return;
    g_clientMapInit = 1;
    g_clientMapOk = 0;
    __try { ClientMapInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_clientMapOk = 0; strcpy_s(g_clientMapStatus, "TAT: SEH khi do GetCurrentSceneName"); }
}

typedef void* (__thiscall* fn_scene_get_cur)(void*);
typedef void* (__thiscall* fn_scene_get_def)(void*);

static int ReadClientMapIdSafe(int* outId)
{
    if (!g_sceneMgrVar) return -1;
    void* mgr = *(void**)g_sceneMgrVar;
    if (!mgr) return -2;
    void** mgrVt = *(void***)mgr;
    if (!mgrVt) return -3;
    fn_scene_get_cur getScene = (fn_scene_get_cur)mgrVt[0x3C / sizeof(void*)];
    if (!getScene) return -4;
    void* scene = getScene(mgr);
    if (!scene) return -5;
    void** sceneVt = *(void***)scene;
    if (!sceneVt) return -6;
    fn_scene_get_def getDef = (fn_scene_get_def)sceneVt[0];
    if (!getDef) return -7;
    void* def = getDef(scene);
    if (!def) return -8;
    *outId = *(int*)def;
    return 1;
}

static int __cdecl Lua_KL3D_ClientMapId(void* L)
{
    ClientMapInit();
    char idBuf[32];
    strcpy_s(idBuf, "-1");
    const char* st = g_clientMapStatus;

    if (g_clientMapOk)
    {
        int mapId = -1;
        int rc = -9;
        __try { rc = ReadClientMapIdSafe(&mapId); }
        __except (EXCEPTION_EXECUTE_HANDLER) { rc = -99; }

        if (rc == 1)
        {
            sprintf_s(idBuf, "%d", mapId);
            st = "OK";
        }
        else if (rc == -99) st = "SEH_ERR";
        else st = "NO_SCENE";
    }

    g_luaPushString(L, idBuf);
    g_luaPushString(L, st);
    return 2;
}

// ---------------------------------------------------------------------------
// PB-01a (26/12): KL3D_MobTitles() -> "sid,danh hiệu;...", trạng thái.
// Đọc danh hiệu của mọi CObject_PlayerNPC (chỉ trả con có danh hiệu khác rỗng).
// Dò offset động 1 lần từ GetCurTitle giống MobHpInitSafe, không ghi cứng địa chỉ:
//   1. FindCString("GetCurTitle"); tìm "68 <VA>" có 13 byte trước là "C7 00 <fn> 6A 01 68 <thunk>".
//   2. Trong 0x40 byte đầu của fn tìm mẫu:
//      8B 40 <offMyself:1> 8B 80 <offCd:4> 8B 40 <offInner:1> 80 78 <offKind:1> 1D 75 07 68 <4B> EB 0C 83 C0 <offTitle:1> 83 78 14 0F
//   3. Kiểm offMyself == OFF_OM_MYSELF, offCd == OFF_OBJ_CHARDATA, offInner == OFF_CHARDATA_INNER, offTitle > OFF_INNER_NAME.
//      Sai => tắt, trạng thái "TITLE_TAT: <lý do>", trả chuỗi rỗng.
// ---------------------------------------------------------------------------
static int  g_mobTitleInit     = 0;
static int  g_mobTitleOk       = 0;
static int  g_offTitleCharData = 0;
static int  g_offTitleInner    = 0;
static int  g_offTitleKind     = 0;
static int  g_offTitleStr      = 0;
static char g_mobTitleOut[32768];
static char g_mobTitleStatus[128] = "CHUA_DO";

static void MobTitleInitSafe()
{
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    DWORD strVa = FindCString(base, size, "GetCurTitle");
    if (!strVa)
    {
        strcpy_s(g_mobTitleStatus, "TITLE_TAT: khong thay chuoi GetCurTitle");
        return;
    }

    DWORD foundFn = 0;
    int patFound = 0;
    int offMyself = -1, offIn = -1, offKind = -1, offTitle = -1;
    DWORD offCd = 0;

    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections && !patFound; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);
        for (DWORD i = 13; i + 5 <= n && !patFound; i++)
        {
            if (p[i] != 0x68 || *(const DWORD*)(p + i + 1) != strVa) continue;
            if (p[i - 13] != 0xC7 || p[i - 12] != 0x00) continue;
            if (p[i - 7] != 0x6A || p[i - 6] != 0x01 || p[i - 5] != 0x68) continue;
            DWORD fn = *(const DWORD*)(p + i - 11);
            if (fn < base || fn + 0x40 > base + size) continue;
            foundFn = fn;

            const BYTE* f = (const BYTE*)fn;
            for (int k = 0; k + 32 <= 0x40; k++)
            {
                if (f[k] != 0x8B || f[k + 1] != 0x40) continue;
                if (f[k + 3] != 0x8B || f[k + 4] != 0x80) continue;
                if (f[k + 9] != 0x8B || f[k + 10] != 0x40) continue;
                if (f[k + 12] != 0x80 || f[k + 13] != 0x78 || f[k + 15] != 0x1D) continue;
                if (f[k + 16] != 0x75 || f[k + 17] != 0x07 || f[k + 18] != 0x68) continue;
                if (f[k + 23] != 0xEB || f[k + 24] != 0x0C) continue;
                if (f[k + 25] != 0x83 || f[k + 26] != 0xC0) continue;
                if (f[k + 28] != 0x83 || f[k + 29] != 0x78 || f[k + 30] != 0x14 || f[k + 31] != 0x0F) continue;

                offMyself = (int)(signed char)f[k + 2];
                offCd     = *(const DWORD*)(f + k + 5);
                offIn     = (int)(signed char)f[k + 11];
                offKind   = (int)(signed char)f[k + 14];
                offTitle  = (int)(signed char)f[k + 27];
                patFound = 1;
                break;
            }
        }
    }

    if (!foundFn)
    {
        strcpy_s(g_mobTitleStatus, "TITLE_TAT: khong thay dang ky GetCurTitle");
        return;
    }
    if (!patFound)
    {
        strcpy_s(g_mobTitleStatus, "TITLE_TAT: khong thay mau doc title trong GetCurTitle");
        return;
    }
    if (offMyself != OFF_OM_MYSELF || (int)offCd != OFF_OBJ_CHARDATA ||
        offIn != OFF_CHARDATA_INNER || offKind < 0 || offTitle <= OFF_INNER_NAME)
    {
        sprintf_s(g_mobTitleStatus, "TITLE_TAT: lech offset me=0x%X cd=0x%X in=0x%X k=0x%X t=0x%X",
            (unsigned)offMyself, (unsigned)offCd, (unsigned)offIn, (unsigned)offKind, (unsigned)offTitle);
        return;
    }

    g_offTitleCharData = (int)offCd;
    g_offTitleInner    = offIn;
    g_offTitleKind     = offKind;
    g_offTitleStr      = offTitle;
    g_mobTitleOk = 1;
    sprintf_s(g_mobTitleStatus, "OK title=+0x%X/+0x%02X/+0x%02X(k=+0x%02X)",
        g_offTitleCharData, g_offTitleInner, g_offTitleStr, g_offTitleKind);
}

static void MobTitleInit()
{
    NpcInit();
    if (g_mobTitleInit != 0) return;
    g_mobTitleInit = 1;
    g_mobTitleOk = 0;
    __try { MobTitleInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_mobTitleOk = 0; strcpy_s(g_mobTitleStatus, "TITLE_TAT: loi khi do GetCurTitle"); }
}

static int ReadMobTitleSafe(DWORD obj, char* out, int cap)
{
    out[0] = '\0';
    if (!g_mobTitleOk || !obj || cap <= 1) return -1;
    __try
    {
        DWORD wrap = *(DWORD*)(obj + g_offTitleCharData);
        if (!wrap) return -1;
        DWORD inner = *(DWORD*)(wrap + g_offTitleInner);
        if (!inner) return -1;
        if (*(const BYTE*)(inner + g_offTitleKind) == 0x1D) return 0;
        DWORD str = inner + g_offTitleStr;
        DWORD len = *(DWORD*)(str + 0x10);
        DWORD scap = *(DWORD*)(str + 0x14);
        if (len == 0) return 0;
        if (len >= 128 || len >= (DWORD)cap) return -1;
        const char* p = scap >= 16 ? *(const char**)str : (const char*)str;
        if (!p || (scap >= 16 && (DWORD)p < 0x10000)) return -1;
        memcpy(out, p, len);
        out[len] = '\0';
        return (int)len;
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        out[0] = '\0';
        return -1;
    }
}

struct MobTitleCtx { size_t len; };
static int VisitMobTitleObj(int key, DWORD obj, void* p)
{
    MobTitleCtx* c = (MobTitleCtx*)p;
    if (!obj || !g_vtNpc || *(void***)obj != g_vtNpc) return 1;
    char ttl[128];
    int tlen = ReadMobTitleSafe(obj, ttl, sizeof(ttl));
    if (tlen <= 0 || ttl[0] == '\0') return 1;
    for (char* q = ttl; *q; q++) if (*q == ';' || *q == ',') *q = ' ';
    char line[160];
    int n = sprintf_s(line, "%d,%s;", key, ttl);
    if (n <= 0 || c->len + (size_t)n + 1 >= sizeof(g_mobTitleOut)) return 0;
    memcpy(g_mobTitleOut + c->len, line, n);
    c->len += (size_t)n;
    g_mobTitleOut[c->len] = '\0';
    return 1;
}

static int __cdecl Lua_KL3D_MobTitles(void* L)
{
    MobTitleInit();
    g_mobTitleOut[0] = '\0';
    if (g_npcInit == 1 && g_vtNpc != NULL && g_mobTitleOk == 1)
    {
        MobTitleCtx c = { 0 };
        __try { WalkServerMap(VisitMobTitleObj, &c); }
        __except (EXCEPTION_EXECUTE_HANDLER) { g_mobTitleOut[0] = '\0'; }
    }
    g_luaPushString(L, g_mobTitleOut);
    g_luaPushString(L, g_npcInit == 1 ? g_mobTitleStatus : g_npcStatus);
    return 2;
}

// KL3D_SelfPos() -> "x|z" (vị trí thật của PlayerMySelf từ fvPosition, cùng hệ toạ độ với NPC/KL3D_FindNpc)
static void SelfPosSafe(char* out, size_t cap)
{
    out[0] = '\0';
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) return;
    float x = *(float*)(me + OFF_OBJ_POS_X);
    float z = *(float*)(me + OFF_OBJ_POS_Z);
    if (x != x || z != z) return;
    sprintf_s(out, cap, "%.2f|%.2f", x, z);
}
static int __cdecl Lua_KL3D_SelfPos(void* L)
{
    NpcInit();
    char buf[64];
    buf[0] = '\0';
    if (g_npcInit == 1)
    {
        __try { SelfPosSafe(buf, sizeof(buf)); }
        __except (EXCEPTION_EXECUTE_HANDLER) { buf[0] = '\0'; }
    }
    g_luaPushString(L, buf);
    return 1;
}

// ---------------------------------------------------------------------------
// G-Login (06/12, Sandy): mật khẩu KHÔNG nằm trong chuỗi lệnh Lua (chuỗi lệnh có thể hiện trong thông báo lỗi /
// Client.log). GUI ghi mật khẩu vào 256 byte cuối vùng nhớ chung ngay trước lệnh; Lua gọi KL3D_TakeSecret()
// lấy ra đúng 1 lần, Core xoá vùng đó ngay. Sau mỗi lệnh Core cũng xoá lại cho chắc.
// ---------------------------------------------------------------------------
static void WipeSecret()
{
    if (g_pSharedBuf) SecureZeroMemory(g_pSharedBuf + SECRET_OFFSET, 256);
}
static int __cdecl Lua_KL3D_TakeSecret(void* L)
{
    char tmp[256];
    tmp[0] = 0;
    if (g_pSharedBuf)
    {
        memcpy(tmp, g_pSharedBuf + SECRET_OFFSET, 255);
        tmp[255] = 0;
        WipeSecret();
    }
    g_luaPushString(L, tmp);
    SecureZeroMemory(tmp, sizeof(tmp));
    return 1;
}

// KL3D_PreviewOutfit(itemId, raceId[, visId]) -> "OK" | "NO_MYSELF" | "NO_EQUIPCHANGE" | "NO_CHARDATA" | "BADARG" | "SEH_ERR" | "SIG_SAI:*"
// raceId: 0 = Nu, 1 = Nam, -1 = giu nguyen gioi tinh nhan vat.
// CObject_PlayerOther::UpdateEquip vẽ thời trang ô 16 theo mảng VISUAL charData+0x17C[16] (SetEquipVisual),
// không chỉ theo mã vật phẩm +0x110 (SetEquip). Visual sai/0 thì game lấy bộ thật => phải đặt cả visId.
typedef void(__cdecl* fn_restore_fitting)();
typedef void(__thiscall* fn_set_race)(void* charData, int raceId);
typedef void(__thiscall* fn_set_equip)(void* charData, unsigned int point, int itemId);
typedef void(__thiscall* fn_set_equip_visual)(void* charData, unsigned int point, int visId);

// FIT-07 (28/12/2026): Dò hàm đồng bộ avatar, 3 setter, RestoreShopFitting và offset avatar bằng mẫu byte
// trong các section thực thi (không ghi cứng RVA). Bước nào không khớp thì tự tắt hẳn với "SIG_SAI:<bước>".
static int                 g_fitChk = 0;            // 0 = chưa dò, 1 = khớp, -1 = sai (tắt hẳn)
static char                g_fitWhy[64] = "";
static char                g_fitSig[260] = "";
static fn_restore_fitting  g_fitRestore = NULL;
static fn_set_race         g_fitSetRace = NULL;
static fn_set_equip        g_fitSetEquip = NULL;
static fn_set_equip_visual g_fitSetVisual = NULL;
static DWORD               g_fitOffAvatar = 0;

static bool FitInExec(DWORD base, IMAGE_NT_HEADERS* nt, DWORD size, DWORD addr, DWORD needLen)
{
    if (addr < base || addr >= base + size) return false;
    DWORD rva = addr - base;
    if (needLen > size - rva) return false;
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        if (rva >= va && rva - va <= n && needLen <= n - (rva - va)) return true;
    }
    return false;
}

static int FitFindBytes(const BYTE* buf, int start, int limit, const BYTE* pat, int patLen)
{
    if (!buf || start < 0 || patLen <= 0 || limit < start + patLen) return -1;
    for (int i = start; i + patLen <= limit; i++)
    {
        if (buf[i] == pat[0] && memcmp(buf + i, pat, (size_t)patLen) == 0) return i;
    }
    return -1;
}

static bool FitMatchSync(const BYTE* f)
{
    static const BYTE S00[12] = { 0x55,0x8B,0xEC,0x51,0x8B,0xC1,0x53,0x89,0x45,0xFC,0x8B,0x98 };
    static const BYTE S10[4]  = { 0x85,0xDB,0x0F,0x84 };
    static const BYTE S18[11] = { 0x57,0x8B,0xB8,0x1C,0x01,0x00,0x00,0x85,0xFF,0x0F,0x84 };
    static const BYTE S27[10] = { 0x8B,0x9B,0x1C,0x01,0x00,0x00,0x85,0xDB,0x0F,0x84 };
    static const BYTE S35[10] = { 0x8B,0x47,0x08,0x8B,0x00,0x83,0xF8,0xFF,0x0F,0x84 };
    static const BYTE S43[5]  = { 0x56,0x50,0x8B,0xCB,0xE8 };
    static const BYTE S93[6]  = { 0x33,0xF6,0x56,0x8B,0xCF,0xE8 };
    static const BYTE S9D[5]  = { 0x50,0x56,0x8B,0xCB,0xE8 };
    static const BYTE SA6[4]  = { 0x56,0x8B,0xCF,0xE8 };
    static const BYTE SC8[6]  = { 0x46,0x83,0xFE,0x1B,0x7C,0xC7 };

    return memcmp(f + 0x00, S00, sizeof(S00)) == 0
        && memcmp(f + 0x10, S10, sizeof(S10)) == 0
        && memcmp(f + 0x18, S18, sizeof(S18)) == 0
        && memcmp(f + 0x27, S27, sizeof(S27)) == 0
        && memcmp(f + 0x35, S35, sizeof(S35)) == 0
        && memcmp(f + 0x43, S43, sizeof(S43)) == 0
        && memcmp(f + 0x93, S93, sizeof(S93)) == 0
        && memcmp(f + 0x9D, S9D, sizeof(S9D)) == 0
        && memcmp(f + 0xA6, SA6, sizeof(SA6)) == 0
        && memcmp(f + 0xAE, S9D, sizeof(S9D)) == 0
        && memcmp(f + 0xB7, SA6, sizeof(SA6)) == 0
        && memcmp(f + 0xBF, S9D, sizeof(S9D)) == 0
        && memcmp(f + 0xC8, SC8, sizeof(SC8)) == 0;
}

static void FitInitSafe(DWORD base)
{
    if (!base) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:DONG_BO"); return; }
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    // 1. Tìm hàm đồng bộ avatar trong các section thực thi (đúng 1 hàm).
    const BYTE* syncFn = NULL;
    int syncCount = 0;
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);
        for (DWORD i = 0; i + 0xCE <= n; i++)
        {
            if (p[i] != 0x55 || p[i + 1] != 0x8B || p[i + 2] != 0xEC) continue;
            if (!FitMatchSync(p + i)) continue;
            syncFn = p + i;
            syncCount++;
        }
    }
    if (syncCount == 0) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:DONG_BO"); return; }
    if (syncCount > 1)  { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:NHIEU_DONG_BO"); return; }

    DWORD offAvatar = *(const DWORD*)(syncFn + 12);
    if (offAvatar < 0x100 || offAvatar > 0x2000 || (offAvatar & 3) != 0)
    {
        g_fitChk = -1;
        strcpy_s(g_fitWhy, "SIG_SAI:OFF_AVATAR");
        return;
    }

    // 2. Kiểm tra 3 setter từ rel32 trong hàm đồng bộ.
    static const BYTE SETTER_PROLOG[6] = { 0x55, 0x8B, 0xEC, 0x6A, 0xFF, 0x68 };
    static const BYTE RACE_P1[8]       = { 0x8B, 0x4E, 0x08, 0x8B, 0x45, 0x08, 0x8B, 0x11 };
    static const BYTE RACE_P2[2]       = { 0x89, 0x01 };
    static const BYTE EQUIP_P1[7]      = { 0x39, 0x8C, 0xB0, 0x10, 0x01, 0x00, 0x00 };
    static const BYTE EQUIP_P2[7]      = { 0x89, 0x8C, 0xB0, 0x10, 0x01, 0x00, 0x00 };
    static const BYTE VIS_P1[7]        = { 0x39, 0x8C, 0xB0, 0x7C, 0x01, 0x00, 0x00 };
    static const BYTE VIS_P2[7]        = { 0x89, 0x8C, 0xB0, 0x7C, 0x01, 0x00, 0x00 };

    DWORD vaRace = RelTarget(syncFn + 71);
    if (!FitInExec(base, nt, size, vaRace, 0x50)) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_RACE"); return; }
    const BYTE* fRace = (const BYTE*)vaRace;
    int r1 = (memcmp(fRace, SETTER_PROLOG, sizeof(SETTER_PROLOG)) == 0) ? FitFindBytes(fRace, 6, 0x50, RACE_P1, sizeof(RACE_P1)) : -1;
    int r2 = (r1 >= 0) ? FitFindBytes(fRace, r1 + (int)sizeof(RACE_P1), 0x50, RACE_P2, sizeof(RACE_P2)) : -1;
    if (r2 < 0) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_RACE"); return; }

    DWORD vaEquip = RelTarget(syncFn + 0xA1);
    if (!FitInExec(base, nt, size, vaEquip, 0xA0)) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_EQUIP"); return; }
    const BYTE* fEquip = (const BYTE*)vaEquip;
    int e1 = (memcmp(fEquip, SETTER_PROLOG, sizeof(SETTER_PROLOG)) == 0) ? FitFindBytes(fEquip, 6, 0xA0, EQUIP_P1, sizeof(EQUIP_P1)) : -1;
    int e2 = (e1 >= 0) ? FitFindBytes(fEquip, e1 + (int)sizeof(EQUIP_P1), 0xA0, EQUIP_P2, sizeof(EQUIP_P2)) : -1;
    if (e2 < 0) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_EQUIP"); return; }

    DWORD vaVisual = RelTarget(syncFn + 0xC3);
    if (!FitInExec(base, nt, size, vaVisual, 0xA0)) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_VISUAL"); return; }
    const BYTE* fVisual = (const BYTE*)vaVisual;
    int v1 = (memcmp(fVisual, SETTER_PROLOG, sizeof(SETTER_PROLOG)) == 0) ? FitFindBytes(fVisual, 6, 0xA0, VIS_P1, sizeof(VIS_P1)) : -1;
    int v2 = (v1 >= 0) ? FitFindBytes(fVisual, v1 + (int)sizeof(VIS_P1), 0xA0, VIS_P2, sizeof(VIS_P2)) : -1;
    if (v2 < 0) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SET_VISUAL"); return; }

    // 3. Tìm RestoreShopFitting (đúng 1 chỗ gọi hàm đồng bộ và đẩy cả hai chuỗi trước C3).
    DWORD strEq  = FindCString(base, size, "EquipChange_Player");
    DWORD strFit = FindCString(base, size, "Shop_Fitting_FakeObject");
    if (!strEq || !strFit) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:RESTORE"); return; }

    const BYTE* restoreFn = NULL;
    int restoreCount = 0;
    sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);
        for (DWORD i = 0; i + 0x50 <= n; i++)
        {
            const BYTE* f = p + i;
            if (f[0] != 0xA1 || f[5] != 0x8B || f[6] != 0x48 || f[7] != (BYTE)OFF_OM_MYSELF) continue;
            if (f[8] != 0x85 || f[9] != 0xC9 || f[10] != 0x74 || f[12] != 0xE8) continue;
            if (f[17] != 0x8B || f[18] != 0x0D) continue;
            if (RelTarget(f + 12) != (DWORD)syncFn) continue;
            int posEq = -1, posFit = -1;
            for (int k = 19; k + 5 <= 0x50; k++)
            {
                if (f[k] != 0x68) continue;
                DWORD imm = *(const DWORD*)(f + k + 1);
                if (posEq < 0 && imm == strEq) posEq = k;
                if (posFit < 0 && imm == strFit) posFit = k;
            }
            if (posEq < 0 || posFit < 0) continue;
            int after = (posEq > posFit ? posEq : posFit) + 5;
            int hasRet = 0;
            for (int k = after; k < 0x50; k++) { if (f[k] == 0xC3) { hasRet = 1; break; } }
            if (!hasRet) continue;
            restoreFn = f;
            restoreCount++;
        }
    }
    if (restoreCount != 1) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:RESTORE"); return; }

    g_fitRestore   = (fn_restore_fitting)restoreFn;
    g_fitSetRace   = (fn_set_race)vaRace;
    g_fitSetEquip  = (fn_set_equip)vaEquip;
    g_fitSetVisual = (fn_set_equip_visual)vaVisual;
    g_fitOffAvatar = offAvatar;
    sprintf_s(g_fitSig, "sync=%06lX restore=%06lX race=%06lX equip=%06lX vis=%06lX off=+0x%lX",
        (unsigned long)((DWORD)syncFn - base),
        (unsigned long)((DWORD)restoreFn - base),
        (unsigned long)(vaRace - base),
        (unsigned long)(vaEquip - base),
        (unsigned long)(vaVisual - base),
        (unsigned long)offAvatar);
    g_fitChk = 1;
}

static bool FitCheck(DWORD base)
{
    if (g_fitChk != 0) return g_fitChk == 1;
    g_fitWhy[0] = '\0';
    g_fitSig[0] = '\0';
    g_fitRestore = NULL;
    g_fitSetRace = NULL;
    g_fitSetEquip = NULL;
    g_fitSetVisual = NULL;
    g_fitOffAvatar = 0;
    __try
    {
        FitInitSafe(base);
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        g_fitChk = -1;
        g_fitRestore = NULL;
        g_fitSetRace = NULL;
        g_fitSetEquip = NULL;
        g_fitSetVisual = NULL;
        g_fitOffAvatar = 0;
        strcpy_s(g_fitWhy, "SIG_SAI:SEH");
    }
    return g_fitChk == 1;
}

static bool  g_fitSelfHas = false;
static DWORD g_fitSelfMe  = 0;
static int   g_fitSelfTry = 0;
static int   g_fitSelfOld = 0;

static void FitDbInit();
static int  FitDbHasDressSafe(int visId);

static void PreviewOutfitSafe(int itemId, int raceId, int visId, char* out, size_t cap)
{
    (void)itemId;
    DWORD exeBase = (DWORD)GetModuleHandleA(NULL);
    if (!exeBase) { strcpy_s(out, cap, "NO_EXE"); return; }
    if (!FitCheck(exeBase)) { strcpy_s(out, cap, g_fitWhy[0] ? g_fitWhy : "SIG_SAI"); return; }
    if (visId <= 0) { sprintf_s(out, cap, "VIS_KHONG_CO:%d", visId); return; }
    FitDbInit();
    if (FitDbHasDressSafe(visId) == 0) { sprintf_s(out, cap, "VIS_KHONG_CO:%d", visId); return; }
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) { strcpy_s(out, cap, "NO_MYSELF"); return; }
    DWORD equipChange = *(DWORD*)(me + g_fitOffAvatar);
    if (!equipChange)
    {
        g_fitRestore();
        equipChange = *(DWORD*)(me + g_fitOffAvatar);
    }
    if (!equipChange) { strcpy_s(out, cap, "NO_EQUIPCHANGE"); return; }
    void* charData = *(void**)(equipChange + 0x11C);
    if (!charData) { strcpy_s(out, cap, "NO_CHARDATA"); return; }
    int useRace = -1;
    if (raceId == 0 || raceId == 1) useRace = raceId;
    else if (raceId == -1)
    {
        void* myCd = *(void**)(me + 0x11C);
        DWORD myRaw = myCd ? *(DWORD*)((DWORD)myCd + 8) : 0;
        if (myRaw)
        {
            int r = *(int*)myRaw;
            if (r == 0 || r == 1) useRace = r;
        }
    }
    if (useRace == 0 || useRace == 1)
        g_fitSetRace(charData, useRace);
    g_fitSetVisual(charData, 16u, visId);
    strcpy_s(out, cap, "OK");
}

static int __cdecl Lua_KL3D_PreviewOutfit(void* L)
{
    NpcInit();
    if (!g_luaIsString(L, 1))
    {
        g_luaPushString(L, "BADARG");
        return 1;
    }
    int itemId = atoi(g_luaToString(L, 1));
    int raceId = g_luaIsString(L, 2) ? atoi(g_luaToString(L, 2)) : -1;
    int visId = g_luaIsString(L, 3) ? atoi(g_luaToString(L, 3)) : 0;
    char buf[96];
    strcpy_s(buf, "SEH_ERR");
    __try { PreviewOutfitSafe(itemId, raceId, visId, buf, sizeof(buf)); }
    __except (EXCEPTION_EXECUTE_HANDLER) { strcpy_s(buf, "SEH_ERR"); }
    g_luaPushString(L, buf);
    return 1;
}

// KL3D_PreviewOutfitSelf(visId) -> "OK:<visual cũ>" | "VIS_KHONG_CO:<v>" | lỗi.
// FIT-06 + FIT-07: Core tự nhớ (MySelf, visual đang thử, visual cũ) để đổi đồ/đổi NV không bị ghi đè.
// Cho phép visId = -1 để tương thích ngược khi trả lại visual cũ.
static void PreviewOutfitSelfSafe(int visId, char* out, size_t cap)
{
    DWORD exeBase = (DWORD)GetModuleHandleA(NULL);
    if (!exeBase) { strcpy_s(out, cap, "NO_EXE"); return; }
    if (!FitCheck(exeBase)) { strcpy_s(out, cap, g_fitWhy[0] ? g_fitWhy : "SIG_SAI"); return; }
    if (visId < -1) { strcpy_s(out, cap, "BADARG"); return; }
    if (visId > 0)
    {
        FitDbInit();
        if (FitDbHasDressSafe(visId) == 0) { sprintf_s(out, cap, "VIS_KHONG_CO:%d", visId); return; }
    }
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) { strcpy_s(out, cap, "NO_MYSELF"); return; }
    void* charData = *(void**)(me + 0x11C);
    if (!charData) { strcpy_s(out, cap, "NO_CHARDATA"); return; }
    DWORD raw = *(DWORD*)((DWORD)charData + 8);
    if (!raw) { strcpy_s(out, cap, "NO_CHARDATA"); return; }
    int curVis = *(int*)(raw + 0x17C + 16 * 4);
    if (visId > 0)
    {
        if (!g_fitSelfHas || g_fitSelfMe != me || curVis != g_fitSelfTry)
            g_fitSelfOld = curVis;
        g_fitSetVisual(charData, 16u, visId);
        g_fitSelfHas = true;
        g_fitSelfMe = me;
        g_fitSelfTry = visId;
        sprintf_s(out, cap, "OK:%d", g_fitSelfOld);
    }
    else
    {
        g_fitSetVisual(charData, 16u, visId);
        g_fitSelfHas = false; g_fitSelfMe = 0; g_fitSelfTry = 0; g_fitSelfOld = 0;
        sprintf_s(out, cap, "OK:%d", curVis);
    }
}

static int __cdecl Lua_KL3D_PreviewOutfitSelf(void* L)
{
    NpcInit();
    if (!g_luaIsString(L, 1)) { g_luaPushString(L, "BADARG"); return 1; }
    int visId = atoi(g_luaToString(L, 1));
    char buf[96];
    strcpy_s(buf, "SEH_ERR");
    __try { PreviewOutfitSelfSafe(visId, buf, sizeof(buf)); }
    __except (EXCEPTION_EXECUTE_HANDLER) { strcpy_s(buf, "SEH_ERR"); }
    g_luaPushString(L, buf);
    return 1;
}

// KL3D_PreviewOutfitSelfRestore() -> "OK:<visual cũ>" | "KHONG_CO" | "DA_DOI" | lỗi.
static void PreviewOutfitSelfRestoreSafe(char* out, size_t cap)
{
    if (!g_fitSelfHas) { strcpy_s(out, cap, "KHONG_CO"); return; }
    DWORD exeBase = (DWORD)GetModuleHandleA(NULL);
    if (!exeBase) { strcpy_s(out, cap, "NO_EXE"); return; }
    if (!FitCheck(exeBase)) { strcpy_s(out, cap, g_fitWhy[0] ? g_fitWhy : "SIG_SAI"); return; }
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me || me != g_fitSelfMe)
    {
        g_fitSelfHas = false; g_fitSelfMe = 0; g_fitSelfTry = 0; g_fitSelfOld = 0;
        strcpy_s(out, cap, "DA_DOI");
        return;
    }
    void* charData = *(void**)(me + 0x11C);
    DWORD raw = charData ? *(DWORD*)((DWORD)charData + 8) : 0;
    if (!charData || !raw) { strcpy_s(out, cap, "NO_CHARDATA"); return; }
    int curVis = *(int*)(raw + 0x17C + 16 * 4);
    if (curVis != g_fitSelfTry)
    {
        g_fitSelfHas = false; g_fitSelfMe = 0; g_fitSelfTry = 0; g_fitSelfOld = 0;
        strcpy_s(out, cap, "DA_DOI");
        return;
    }
    int oldVis = g_fitSelfOld;
    g_fitSetVisual(charData, 16u, oldVis);
    g_fitSelfHas = false; g_fitSelfMe = 0; g_fitSelfTry = 0; g_fitSelfOld = 0;
    sprintf_s(out, cap, "OK:%d", oldVis);
}

static int __cdecl Lua_KL3D_PreviewOutfitSelfRestore(void* L)
{
    NpcInit();
    char buf[96];
    strcpy_s(buf, "SEH_ERR");
    __try { PreviewOutfitSelfRestoreSafe(buf, sizeof(buf)); }
    __except (EXCEPTION_EXECUTE_HANDLER) { strcpy_s(buf, "SEH_ERR"); }
    g_luaPushString(L, buf);
    return 1;
}

// KL3D_PreviewOutfitSig() -> RVA 5 hàm Thử đồ và offset avatar đã dò, hoặc lý do tắt (SIG_SAI:*).
static int __cdecl Lua_KL3D_PreviewOutfitSig(void* L)
{
    DWORD exeBase = (DWORD)GetModuleHandleA(NULL);
    __try { if (exeBase) FitCheck(exeBase); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_fitChk = -1; strcpy_s(g_fitWhy, "SIG_SAI:SEH"); }
    g_luaPushString(L, g_fitChk == 1 ? g_fitSig : (g_fitWhy[0] ? g_fitWhy : "CHUA_KIEM"));
    return 1;
}

// ============================================================================
// FIT-08 (28/12/2026): Tra bảng 0x13D (EquipDress) và 0x12D (model theo giới tính)
// để biết bộ thời trang nào có hình 3D cho Nữ (0) / Nam (1). Dò 1 lần bằng mẫu byte,
// không ghi cứng địa chỉ; sai thì tự tắt với "TAT:<bước>".
// ============================================================================
typedef void*(__thiscall* fn_dbc_open)(void* mgr, int tableId);
typedef void*(__thiscall* fn_dbc_search)(void* tbl, int rowId);

static int   g_fitDbInit = 0;            // 0 = chưa dò, 1 = OK, -1 = tắt
static char  g_fitDbStatus[128] = "CHUA_DO";
static DWORD g_fitDbMgrVar = 0;
static DWORD g_fitDbHitBRva = 0;

static void FitDbInitSafe(DWORD base)
{
    if (!base) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:NO_BASE"); return; }
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);
    DWORD size = nt->OptionalHeader.SizeOfImage;

    // (a) 55 8B EC 83 7D 08 00 7F 04 33 C0 5D C3 8B 0D <4> 85 C9 75 ?? 8B 0D <mgrVar> 68 3D 01 00 00 8B 01 FF 50 40
    static const BYTE A_P1[15] = { 0x55,0x8B,0xEC,0x83,0x7D,0x08,0x00,0x7F,0x04,0x33,0xC0,0x5D,0xC3,0x8B,0x0D };
    static const BYTE A_P2[3]  = { 0x85,0xC9,0x75 };
    static const BYTE A_P3[2]  = { 0x8B,0x0D };
    static const BYTE A_P4[10] = { 0x68,0x3D,0x01,0x00,0x00,0x8B,0x01,0xFF,0x50,0x40 };

    // (b) 8B 01 83 F8 01 0F 87 <4> 03 C0 8B 4C 82 04 8B 44 82 08
    static const BYTE B_P1[7]  = { 0x8B,0x01,0x83,0xF8,0x01,0x0F,0x87 };
    static const BYTE B_P2[10] = { 0x03,0xC0,0x8B,0x4C,0x82,0x04,0x8B,0x44,0x82,0x08 };
    static const BYTE B_MGR[10]= { 0x68,0x2D,0x01,0x00,0x00,0x8B,0x01,0xFF,0x50,0x40 };

    // (c) 8B 47 08 85 C0 7E ?? 6A 00 50 6A 02  và trong 0x20 byte sau: 8B 47 0C 85 C0 7E ?? 6A 00 50 6A 03
    static const BYTE C_P1A[6] = { 0x8B,0x47,0x08,0x85,0xC0,0x7E };
    static const BYTE C_P1B[5] = { 0x6A,0x00,0x50,0x6A,0x02 };
    static const BYTE C_P2A[6] = { 0x8B,0x47,0x0C,0x85,0xC0,0x7E };
    static const BYTE C_P2B[5] = { 0x6A,0x00,0x50,0x6A,0x03 };

    int countA = 0, countB = 0, countC = 0;
    DWORD mgrVar = 0;
    const BYTE* hitB = NULL;
    const BYTE* hitBSecStart = NULL;
    const BYTE* hitC = NULL;

    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        DWORD va = sec->VirtualAddress;
        DWORD n = sec->Misc.VirtualSize;
        if (!va || !n || va >= size) continue;
        if (va + n > size) n = size - va;
        const BYTE* p = (const BYTE*)(base + va);

        for (DWORD i = 0; i + 39 <= n; i++)
        {
            if (p[i] != 0x55 || p[i + 1] != 0x8B || p[i + 2] != 0xEC) continue;
            if (memcmp(p + i, A_P1, sizeof(A_P1)) != 0) continue;
            if (memcmp(p + i + 19, A_P2, sizeof(A_P2)) != 0) continue;
            if (memcmp(p + i + 23, A_P3, sizeof(A_P3)) != 0) continue;
            if (memcmp(p + i + 29, A_P4, sizeof(A_P4)) != 0) continue;
            DWORD curMgr = *(const DWORD*)(p + i + 25);
            if (countA == 0) mgrVar = curMgr;
            else if (curMgr != mgrVar)
            {
                g_fitDbInit = -1;
                strcpy_s(g_fitDbStatus, "TAT:A_KHAC_MGR");
                return;
            }
            countA++;
        }

        for (DWORD i = 0; i + 21 <= n; i++)
        {
            if (p[i] != 0x8B || p[i + 1] != 0x01 || p[i + 2] != 0x83) continue;
            if (memcmp(p + i, B_P1, sizeof(B_P1)) != 0) continue;
            if (memcmp(p + i + 11, B_P2, sizeof(B_P2)) != 0) continue;
            hitB = p + i;
            hitBSecStart = p;
            countB++;
        }

        for (DWORD i = 0; i + 12 <= n; i++)
        {
            if (p[i] != 0x8B || p[i + 1] != 0x47 || p[i + 2] != 0x08) continue;
            if (memcmp(p + i, C_P1A, sizeof(C_P1A)) != 0) continue;
            if (memcmp(p + i + 7, C_P1B, sizeof(C_P1B)) != 0) continue;
            int hasP2 = 0;
            DWORD maxJ = i + 12 + 0x20;
            for (DWORD j = i + 12; j <= maxJ && j + 12 <= n; j++)
            {
                if (p[j] == 0x8B && memcmp(p + j, C_P2A, sizeof(C_P2A)) == 0 && memcmp(p + j + 7, C_P2B, sizeof(C_P2B)) == 0)
                {
                    hasP2 = 1;
                    break;
                }
            }
            if (!hasP2) continue;
            hitC = p + i;
            countC++;
        }
    }

    if (countA < 1) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:A_KHONG_THAY"); return; }
    if (size < 4 || mgrVar < base || (mgrVar - base) > size - 4) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:MGR_NGOAI_EXE"); return; }
    if (countB == 0) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:B_KHONG_THAY"); return; }
    if (countB > 1)  { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:B_NHIEU"); return; }

    DWORD offB = (DWORD)(hitB - hitBSecStart);
    DWORD scanStart = offB > 0x70 ? (offB - 0x70) : 0;
    int hasBMgr = 0;
    for (DWORD k = scanStart; k + 16 <= offB; k++)
    {
        const BYTE* q = hitBSecStart + k;
        if (q[0] == 0x8B && q[1] == 0x0D && *(const DWORD*)(q + 2) == mgrVar && memcmp(q + 6, B_MGR, sizeof(B_MGR)) == 0)
        {
            hasBMgr = 1;
            break;
        }
    }
    if (!hasBMgr) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:B_MGR"); return; }

    if (countC == 0) { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:C_KHONG_THAY"); return; }
    if (countC > 1)  { g_fitDbInit = -1; strcpy_s(g_fitDbStatus, "TAT:C_NHIEU"); return; }

    g_fitDbMgrVar = mgrVar;
    g_fitDbHitBRva = (DWORD)((DWORD)hitB - base);
    g_fitDbInit = 1;
    sprintf_s(g_fitDbStatus, "OK a=%d mgr=%06lX b=%06lX c=%06lX",
        countA,
        (unsigned long)(mgrVar - base),
        (unsigned long)g_fitDbHitBRva,
        (unsigned long)((DWORD)hitC - base));
}

static void FitDbInit()
{
    if (g_fitDbInit != 0) return;
    g_fitDbMgrVar = 0;
    g_fitDbHitBRva = 0;
    __try
    {
        DWORD base = (DWORD)GetModuleHandleA(NULL);
        FitDbInitSafe(base);
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        g_fitDbInit = -1;
        g_fitDbMgrVar = 0;
        g_fitDbHitBRva = 0;
        strcpy_s(g_fitDbStatus, "TAT:SEH");
    }
}

static int FitDbHasDressSafe(int visId)
{
    if (g_fitDbInit != 1 || !g_fitDbMgrVar || visId <= 0) return -1;
    DWORD mgrAddr = *(const DWORD*)g_fitDbMgrVar;
    if (!mgrAddr) return -1;
    void* mgr = (void*)mgrAddr;
    void** mgrVt = *(void***)mgr;
    if (!mgrVt) return -1;
    fn_dbc_open fnOpen = (fn_dbc_open)mgrVt[0x40 / sizeof(void*)];
    if (!fnOpen) return -1;
    void* tbl13D = fnOpen(mgr, 0x13D);
    if (!tbl13D) return -1;
    void** vt13D = *(void***)tbl13D;
    if (!vt13D || !vt13D[0]) return -1;
    fn_dbc_search fnSearch13D = (fn_dbc_search)vt13D[0];
    return fnSearch13D(tbl13D, visId) ? 1 : 0;
}

static const char* FitVisInfoSafe(const char* csv, char* out, size_t outCap)
{
    out[0] = '\0';
    DWORD mgrAddr = *(const DWORD*)g_fitDbMgrVar;
    if (!mgrAddr) return "CHUA_SAN_SANG";
    void* mgr = (void*)mgrAddr;
    void** mgrVt = *(void***)mgr;
    if (!mgrVt) return "CHUA_SAN_SANG";
    fn_dbc_open fnOpen = (fn_dbc_open)mgrVt[0x40 / sizeof(void*)];
    if (!fnOpen) return "CHUA_SAN_SANG";
    void* tbl13D = fnOpen(mgr, 0x13D);
    void* tbl12D = fnOpen(mgr, 0x12D);
    if (!tbl13D || !tbl12D) return "CHUA_SAN_SANG";
    void** vt13D = *(void***)tbl13D;
    void** vt12D = *(void***)tbl12D;
    if (!vt13D || !vt12D || !vt13D[0] || !vt12D[0]) return "CHUA_SAN_SANG";
    fn_dbc_search fnSearch13D = (fn_dbc_search)vt13D[0];
    fn_dbc_search fnSearch12D = (fn_dbc_search)vt12D[0];

    size_t outLen = 0;
    const char* p = csv;
    while (p && *p && outLen < 1000 && outLen + 1 < outCap)
    {
        const char* tokStart = p;
        while (*p && *p != ',') p++;
        const char* tokEnd = p;
        if (*p == ',') p++;

        while (tokStart < tokEnd && (*tokStart == ' ' || *tokStart == '\t')) tokStart++;
        while (tokEnd > tokStart && (tokEnd[-1] == ' ' || tokEnd[-1] == '\t')) tokEnd--;

        int visId = 0;
        int valid = (tokStart < tokEnd) ? 1 : 0;
        for (const char* q = tokStart; q < tokEnd && valid; q++)
        {
            if (*q < '0' || *q > '9') { valid = 0; break; }
            if (visId > 200000000) { valid = 0; break; }
            visId = visId * 10 + (*q - '0');
        }
        if (!valid || visId <= 0)
        {
            out[outLen++] = '0';
            continue;
        }

        void* dressRec = fnSearch13D(tbl13D, visId);
        if (!dressRec)
        {
            out[outLen++] = '0';
            continue;
        }
        int bits = 0;
        int bodyId = *(const int*)((const BYTE*)dressRec + 8);
        if (bodyId > 0)
        {
            void* modRec = fnSearch12D(tbl12D, bodyId);
            if (modRec)
            {
                const char* const* cols = (const char* const*)modRec;
                if (cols[1] && cols[1][0] != '\0') bits |= 1; // 0 = Nữ -> rec[0*2+1]
                if (cols[3] && cols[3][0] != '\0') bits |= 2; // 1 = Nam -> rec[1*2+1]
            }
        }
        out[outLen++] = (char)('4' + bits);
    }
    out[outLen] = '\0';
    return "OK";
}

static int __cdecl Lua_KL3D_FitVisInfo(void* L)
{
    FitDbInit();
    if (g_fitDbInit != 1)
    {
        g_luaPushString(L, "");
        g_luaPushString(L, g_fitDbStatus);
        return 2;
    }
    if (!g_luaIsString(L, 1))
    {
        g_luaPushString(L, "");
        g_luaPushString(L, "BADARG");
        return 2;
    }
    const char* csv = g_luaToString(L, 1);
    char out[1004];
    out[0] = '\0';
    const char* st = "SEH_ERR";
    __try
    {
        st = FitVisInfoSafe(csv, out, sizeof(out));
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        out[0] = '\0';
        st = "SEH_ERR";
    }
    if (strcmp(st, "OK") != 0) out[0] = '\0';
    g_luaPushString(L, out);
    g_luaPushString(L, st);
    return 2;
}

// GHOST-01 (46w): KL3D_SelfIds() -> "cid|sid|ptr" của MySelf (chỉ đọc; không thấy khoá -> -1)
// Ghi chú (mục 15): WalkServerMap duyệt bảng +0x58 (Client ID), WalkMap(OFF_OM_CLIENT_MAP, ...) duyệt bảng +0x60 (Server ID).
static void SelfIdsSafe(char* out, size_t cap)
{
    out[0] = '\0';
    DWORD om = ObjMgr();
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) { strcpy_s(out, cap, "-1|-1|0x00000000"); return; }
    SvrIdCtx cl = { me, -1, 0 };
    WalkServerMap(VisitFindKeyByObj, &cl);
    SvrIdCtx sv = { me, -1, 0 };
    WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, &sv);
    sprintf_s(out, cap, "%d|%d|0x%08X", cl.found ? cl.key : -1, sv.found ? sv.key : -1, (unsigned int)me);
}
static int __cdecl Lua_KL3D_SelfIds(void* L)
{
    char buf[64];
    buf[0] = '\0';
    __try { SelfIdsSafe(buf, sizeof(buf)); }
    __except (EXCEPTION_EXECUTE_HANDLER) { strcpy_s(buf, "SEH_ERR"); }
    g_luaPushString(L, buf);
    return 1;
}

// ============================================================================
// LOG-01 (A5): Chi tiet SEH (ma loi, module+offset, chuoi goi EBP, kieu C++ 0xE06D7363)
// + KL3D_LastSeh() cho lenh wParam=0 + KL3D_CoreVer() bao ban Core dang trong game.
// Khong cap phat bo nho dong; moi lan doc bo nho ngoai boc __try/__except rieng.
// ============================================================================
static char g_sehText[1024] = "";
static char g_sehLast[1024] = "";

static int SafeReadByte(DWORD a, BYTE* out)
{
    __try { *out = *(const BYTE*)a; return 1; }
    __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
}

static void SehAppend(char* buf, size_t cap, size_t* pos, const char* fmt, ...)
{
    if (!buf || !pos || *pos + 1 >= cap) return;
    va_list ap;
    va_start(ap, fmt);
    int n = _vsnprintf_s(buf + *pos, cap - *pos, _TRUNCATE, fmt, ap);
    va_end(ap);
    if (n < 0) *pos = cap - 1;
    else *pos += (size_t)n;
    buf[cap - 1] = '\0';
}

static void FormatAddrModOff(DWORD addr, char* out, size_t cap)
{
    MEMORY_BASIC_INFORMATION mbi;
    if (addr != 0 && VirtualQuery((LPCVOID)addr, &mbi, sizeof(mbi)) == sizeof(mbi)
        && mbi.Type == MEM_IMAGE && mbi.AllocationBase != NULL)
    {
        char modPath[MAX_PATH];
        DWORD len = GetModuleFileNameA((HMODULE)mbi.AllocationBase, modPath, MAX_PATH);
        if (len > 0 && len < MAX_PATH)
        {
            const char* base = modPath;
            for (const char* p = modPath; *p; p++)
            {
                if (*p == '\\' || *p == '/') base = p + 1;
            }
            DWORD off = addr - (DWORD)mbi.AllocationBase;
            _snprintf_s(out, cap, _TRUNCATE, "%s+0x%lX", base, (unsigned long)off);
            return;
        }
    }
    _snprintf_s(out, cap, _TRUNCATE, "0x%08lX", (unsigned long)addr);
}

static void ReadMsvcExceptionType(DWORD throwInfo, char* out, size_t cap)
{
    out[0] = '\0';
    if (!throwInfo) return;
    DWORD cta = SafeReadDword(throwInfo + 0x0C);
    if (!cta) return;
    DWORD count = SafeReadDword(cta);
    if (count == 0 || count > 64) return;
    DWORD ct = SafeReadDword(cta + 0x04);
    if (!ct) return;
    DWORD td = SafeReadDword(ct + 0x04);
    if (!td) return;
    DWORD nameAddr = td + 0x08;
    size_t maxCopy = cap > 1 ? cap - 1 : 0;
    if (maxCopy > 80) maxCopy = 80;
    size_t i = 0;
    for (; i < maxCopy; i++)
    {
        BYTE b = 0;
        if (!SafeReadByte(nameAddr + (DWORD)i, &b)) break;
        if (b == 0 || b < 0x20 || b >= 0x7F) break;
        out[i] = (char)b;
    }
    out[i] = '\0';
}

static LONG SehLoc(EXCEPTION_POINTERS* ep)
{
    g_sehText[0] = '\0';
    if (!ep || !ep->ExceptionRecord)
    {
        _snprintf_s(g_sehText, sizeof(g_sehText), _TRUNCATE, "0x00000000");
        return EXCEPTION_EXECUTE_HANDLER;
    }

    EXCEPTION_RECORD* er = ep->ExceptionRecord;
    DWORD code = er->ExceptionCode;
    DWORD faultAddr = (DWORD)er->ExceptionAddress;

    size_t pos = 0;
    char addrBuf[128];
    FormatAddrModOff(faultAddr, addrBuf, sizeof(addrBuf));
    SehAppend(g_sehText, sizeof(g_sehText), &pos, "0x%08lX@%s", (unsigned long)code, addrBuf);

    if (code == EXCEPTION_ACCESS_VIOLATION && er->NumberParameters >= 2)
    {
        const char* op = (er->ExceptionInformation[0] == 1) ? "ghi" : "doc";
        SehAppend(g_sehText, sizeof(g_sehText), &pos, " %s 0x%08lX", op, (unsigned long)er->ExceptionInformation[1]);
    }

    if (code == 0xE06D7363u && er->NumberParameters >= 3)
    {
        char typeName[96];
        ReadMsvcExceptionType((DWORD)er->ExceptionInformation[2], typeName, sizeof(typeName));
        if (typeName[0] != '\0')
            SehAppend(g_sehText, sizeof(g_sehText), &pos, " kieu=%s", typeName);
    }

    if (code != EXCEPTION_STACK_OVERFLOW && ep->ContextRecord)
    {
        DWORD stackBase = __readfsdword(4);
        DWORD stackLimit = __readfsdword(8);
        DWORD ebp = ep->ContextRecord->Ebp;
        int frames = 0;
        while (frames < 8 && ebp >= stackLimit && ebp + 8 <= stackBase && (ebp & 3) == 0)
        {
            DWORD nextEbp = SafeReadDword(ebp);
            DWORD retAddr = SafeReadDword(ebp + 4);
            if (!retAddr) break;
            FormatAddrModOff(retAddr, addrBuf, sizeof(addrBuf));
            SehAppend(g_sehText, sizeof(g_sehText), &pos, frames == 0 ? " goi=%s" : "<%s", addrBuf);
            frames++;
            if (nextEbp <= ebp) break;
            ebp = nextEbp;
        }
    }

    return EXCEPTION_EXECUTE_HANDLER;
}

static int __cdecl Lua_KL3D_LastSeh(void* L)
{
    g_luaPushString(L, g_sehLast);
    g_sehLast[0] = '\0';
    return 1;
}

static int __cdecl Lua_KL3D_CoreVer(void* L)
{
    g_luaPushString(L, __DATE__ " " __TIME__);
    return 1;
}

// ============================================================================
// KEY-01: Đánh theo đội trưởng (KL3D_KeyTarget, KL3D_SelectTarget)
// Dò 1 lần 4 mẫu byte M1..M4 trong section thực thi; không ghi cứng địa chỉ.
// ============================================================================
typedef int(__thiscall* fn_key_get_guid)(void* self);
typedef int(__thiscall* fn_key_get_rel)(void* self, void* obj1, void* obj2);
typedef void(__thiscall* fn_key_select_target)(void* self, int sid, int a2, int a3);

static int   g_keyInit = 0; // 0 = chưa dò, 1 = OK, -1 = TAT
static char  g_keyStatus[192] = "CHUA_DO";
static char  g_keyOut[512];
static DWORD g_keyDataPoolVar = 0;
static DWORD g_keyOffTeam = 0;
static DWORD g_keyOmVar = 0;
static DWORD g_keyOffLeaderGuid = 0;
static DWORD g_keyVtGuidOff = 0;
static DWORD g_keyOffSkill = 0;
static DWORD g_keyOffTarget = 0;
static DWORD g_keyOffSeq = 0;
static DWORD g_keyRelVar = 0;
static DWORD g_keyVtRelOff = 0;

static int KeyScanExecPattern(DWORD base, IMAGE_NT_HEADERS* nt, const short* pat, int patLen, const BYTE** firstHit)
{
    IMAGE_SECTION_HEADER* sec = IMAGE_FIRST_SECTION(nt);
    int count = 0;
    *firstHit = NULL;
    for (int si = 0; si < nt->FileHeader.NumberOfSections; si++, sec++)
    {
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        const BYTE* p = (const BYTE*)(base + sec->VirtualAddress);
        DWORD n = sec->Misc.VirtualSize;
        if (n < (DWORD)patLen) continue;
        for (DWORD i = 0; i + (DWORD)patLen <= n; i++)
        {
            if (pat[0] >= 0 && p[i] != (BYTE)pat[0]) continue;
            int ok = 1;
            for (int k = 1; k < patLen; k++)
            {
                if (pat[k] >= 0 && p[i + k] != (BYTE)pat[k]) { ok = 0; break; }
            }
            if (ok)
            {
                if (count == 0) *firstHit = p + i;
                count++;
            }
        }
    }
    return count;
}

static int KeyHasBytes(const BYTE* p, int range, const BYTE* needle, int needleLen)
{
    if (!p || range < needleLen) return 0;
    for (int i = 0; i + needleLen <= range; i++)
        if (p[i] == needle[0] && memcmp(p + i, needle, needleLen) == 0) return 1;
    return 0;
}

static void KeyInitSafe()
{
    static const short PAT_M1[66] = {
        0x55,0x8B,0xEC,0x53,0x56,0x8B,0x35,-1,-1,-1,-1,
        0x57,0x33,0xFF,0x8D,0x5F,0x01,0x81,0xC6,-1,-1,-1,-1,
        0x74,-1,0x68,0xFF,0x00,0x00,0x00,0x8B,0xCE,0xE8,-1,-1,-1,-1,
        0x85,0xC0,0x7E,-1,0xA1,-1,-1,-1,-1,
        0x8B,0x48,0x3C,0x85,0xC9,0x74,-1,0x8B,0x01,0x8B,0x76,-1,
        0xFF,0x90,-1,-1,-1,-1,0x3B,0xF0
    };
    static const short PAT_M2[27] = {
        0x8D,0x4E,0x10,0x8B,0x01,0xBA,0x01,0x00,0x00,0x00,
        0x8B,0x79,0x04,0x3B,0xC7,0x74,-1,0x8B,0x30,0x8D,0x4A,0xFF,0x8B,0x5D,0xFC,0x39,0x1E
    };
    static const short PAT_M3[40] = {
        0x8B,0x43,0x10,0x89,0x87,-1,-1,-1,-1,
        0x8B,0x43,0x14,0x89,0x87,-1,-1,-1,-1,
        0xC7,0x87,-1,-1,-1,-1,0x00,0x00,0x00,0x00,
        0x8B,0x43,0x0C,0x89,0x4D,-1,0x89,0x87,-1,-1,-1,-1
    };
    static const short PAT_M4[30] = {
        0x8B,0x0D,-1,-1,-1,-1,
        0x56,0xFF,0x73,0x3C,0x8B,0x01,0xFF,0x90,-1,-1,-1,-1,
        0x85,0xC0,0x75,-1,0x83,0xBE,0x48,0x01,0x00,0x00,0x09,0x74
    };

    if (g_npcInit != 1 || !g_vtNpc || g_playerInit != 1 || !g_vtPlayer)
    {
        g_keyInit = -1;
        strcpy_s(g_keyStatus, "TAT:khong co vtable NPC/Player");
        return;
    }

    DWORD base = (DWORD)GetModuleHandleA(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(base + dos->e_lfanew);

    const BYTE* hit1 = NULL;
    const BYTE* hit2 = NULL;
    const BYTE* hit3 = NULL;
    const BYTE* hit4 = NULL;

    int c1 = KeyScanExecPattern(base, nt, PAT_M1, 66, &hit1);
    if (c1 != 1 || !hit1) { g_keyInit = -1; sprintf_s(g_keyStatus, "TAT:M1(%d)", c1); return; }

    int c2 = KeyScanExecPattern(base, nt, PAT_M2, 27, &hit2);
    if (c2 < 1 || c2 > 4 || !hit2) { g_keyInit = -1; sprintf_s(g_keyStatus, "TAT:M2(%d)", c2); return; }

    int c3 = KeyScanExecPattern(base, nt, PAT_M3, 40, &hit3);
    DWORD offSkill = 0, offTarget = 0, offSeq = 0;
    if (c3 == 1 && hit3)
    {
        offSkill = *(const DWORD*)(hit3 + 5);
        offTarget = *(const DWORD*)(hit3 + 14);
        offSeq = *(const DWORD*)(hit3 + 36);
    }
    else
    {
        // Biến thể compiler trên KL3DClient.exe (0x436A8D..0x436AF7):
        //   lea eax,[ebx+0x14]; lea ecx,[edi+offTarget] ...
        //   mov eax,[ebx+0x10]; mov ecx,[ebp+0x08]; mov [edi+offSkill],eax; mov eax,[edx];
        //   mov [edi+offZero],0; mov [ecx],eax; mov eax,[ebx+0x0C]; mov [edi+offSeq],eax
        static const short PAT_M3_HEAD[15] = {
            0x8D,0x43,0x14,0x8D,0x8F,-1,-1,-1,-1,
            0x83,0x7D,0xFC,0x00,0x8B,0xD0
        };
        static const short PAT_M3_TAIL[35] = {
            0x8B,0x43,0x10,0x8B,0x4D,0x08,0x89,0x87,-1,-1,-1,-1,
            0x8B,0x02,0xC7,0x87,-1,-1,-1,-1,0x00,0x00,0x00,0x00,
            0x89,0x01,0x8B,0x43,0x0C,0x89,0x87,-1,-1,-1,-1
        };
        const BYTE* hHead = NULL;
        const BYTE* hTail = NULL;
        int ch = KeyScanExecPattern(base, nt, PAT_M3_HEAD, 15, &hHead);
        int ct = KeyScanExecPattern(base, nt, PAT_M3_TAIL, 35, &hTail);
        if (ch == 1 && hHead && ct == 1 && hTail && hTail > hHead && (hTail - hHead) < 0x100)
        {
            offTarget = *(const DWORD*)(hHead + 5);
            offSkill = *(const DWORD*)(hTail + 8);
            offSeq = *(const DWORD*)(hTail + 31);
        }
        else
        {
            g_keyInit = -1;
            sprintf_s(g_keyStatus, "TAT:M3(%d,%d,%d)", c3, ch, ct);
            return;
        }
    }

    int c4 = KeyScanExecPattern(base, nt, PAT_M4, 30, &hit4);
    if (c4 != 1 || !hit4) { g_keyInit = -1; sprintf_s(g_keyStatus, "TAT:M4(%d)", c4); return; }

    DWORD dpVar = *(const DWORD*)(hit1 + 7);
    DWORD offTeam = *(const DWORD*)(hit1 + 19);
    DWORD omVar = *(const DWORD*)(hit1 + 42);
    int offGuidSigned = (int)(signed char)hit1[57];
    DWORD vtGuidOff = *(const DWORD*)(hit1 + 60);

    DWORD relVar = *(const DWORD*)(hit4 + 2);
    DWORD vtRelOff = *(const DWORD*)(hit4 + 14);

    if (offTeam > 0x2000 || offGuidSigned < 0 || offGuidSigned > 0x2000 ||
        vtGuidOff > 0x2000 || (vtGuidOff & 3) != 0 ||
        offSkill > 0x2000 || offTarget > 0x2000 || offSeq > 0x2000 ||
        vtRelOff > 0x2000 || (vtRelOff & 3) != 0 ||
        !dpVar || !omVar || !relVar)
    {
        g_keyInit = -1;
        strcpy_s(g_keyStatus, "TAT:offset ngoai 0..0x2000");
        return;
    }

    g_keyDataPoolVar = dpVar;
    g_keyOffTeam = offTeam;
    g_keyOmVar = omVar;
    g_keyOffLeaderGuid = (DWORD)offGuidSigned;
    g_keyVtGuidOff = vtGuidOff;
    g_keyOffSkill = offSkill;
    g_keyOffTarget = offTarget;
    g_keyOffSeq = offSeq;
    g_keyRelVar = relVar;
    g_keyVtRelOff = vtRelOff;

    g_keyInit = 1;
    sprintf_s(g_keyStatus, "OK team=+0x%X mt=+0x%X seq=+0x%X m2=%d", offTeam, offTarget, offSeq, c2);
}

static void KeyInit()
{
    if (g_keyInit != 0) return;
    NpcInit();
    PlayerInit();
    __try { KeyInitSafe(); }
    __except (EXCEPTION_EXECUTE_HANDLER) { g_keyInit = -1; strcpy_s(g_keyStatus, "TAT:loi SEH khi do Key"); }
}

struct KeyPlayerExactCtx { const char* name; DWORD obj; };
static int VisitKeyPlayerExact(int key, DWORD obj, void* p)
{
    (void)key;
    KeyPlayerExactCtx* c = (KeyPlayerExactCtx*)p;
    if (!obj || *(void***)obj != g_vtPlayer) return 1;
    char nm[128];
    if (ReadObjNameSafe(obj, nm, sizeof(nm)) < 0) return 1;
    if (strcmp(nm, c->name) == 0) { c->obj = obj; return 0; }
    return 1;
}

static void KeySanitizeName(const char* src, int maxLen, char* dst, size_t dstCap)
{
    if (!dst || dstCap == 0) return;
    dst[0] = '\0';
    if (!src) return;
    int n = 0;
    int lim = (int)dstCap - 1;
    if (maxLen > 0 && maxLen < lim) lim = maxLen;
    while (n < lim && src[n] != '\0')
    {
        char ch = src[n];
        dst[n] = (ch == '|') ? ' ' : ch;
        n++;
    }
    dst[n] = '\0';
}

static int KeyReadMyMainTargetSid(DWORD om)
{
    const BYTE* getter = om ? (const BYTE*)(*(void***)om)[21] : NULL;
    if (!getter || memcmp(getter, GET_MAIN_TARGET_CODE, sizeof(GET_MAIN_TARGET_CODE)) != 0) return -1;
    DWORD curMt = *(DWORD*)(om + OFF_OM_MAIN_TARGET);
    if (!curMt) return -1;
    SvrIdCtx sv = { curMt, -1, 0 };
    WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, &sv);
    return sv.found ? sv.key : -1;
}

static int KeyTargetSafe(const char* backupName, char* out, size_t outCap, char* errOut, size_t errCap)
{
    DWORD omVar = ResolveGlobal(&g_gsObjMgr);
    if (!omVar) { strcpy_s(errOut, errCap, "TAM:chua co ObjMgr"); return 0; }
    if (omVar != g_keyOmVar) { strcpy_s(errOut, errCap, "TAT:OM khong khop M1"); return -1; }
    DWORD om = SafeReadDword(omVar);
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) { strcpy_s(errOut, errCap, "TAM:chua co MySelf"); return 0; }

    DWORD dp = SafeReadDword(g_keyDataPoolVar);
    if (!dp) { strcpy_s(errOut, errCap, "TAM:chua co DataPool"); return 0; }

    int sidMinhChon = KeyReadMyMainTargetSid(om);
    int myAct = *(int*)(me + OFF_MYSELF_ACTION);
    int myGuid = ((fn_key_get_guid)(*(void***)me)[g_keyVtGuidOff / 4])((void*)me);

    DWORD teamPtr = dp + g_keyOffTeam;
    int teamType = *(int*)teamPtr;
    int leaderGuid = *(int*)(teamPtr + g_keyOffLeaderGuid);

    const char* status = "KHONG_KEY";
    int sidKey = -1;
    char tenKey[128] = "";
    int mapKey = -1;
    float kx = -1.0f, ky = -1.0f;
    int act = -1, seq = -1, sidMT = -1, dich = -1, chet = -1;
    float xMT = -1.0f, yMT = -1.0f;
    DWORD keyObj = 0;

    if (teamType == 1 && leaderGuid != 0 && leaderGuid != -1)
    {
        if (leaderGuid == myGuid)
        {
            status = "LA_KEY";
        }
        else
        {
            status = "KHONG_THAY";
            DWORD arrBegin = *(DWORD*)(teamPtr + 0x10);
            DWORD arrEnd = *(DWORD*)(teamPtr + 0x14);
            if (arrBegin && arrEnd >= arrBegin && ((arrEnd - arrBegin) & 3) == 0)
            {
                DWORD cnt = (arrEnd - arrBegin) / 4;
                if (cnt >= 1 && cnt <= 6)
                {
                    for (DWORD i = 0; i < cnt; i++)
                    {
                        DWORD mem = *(DWORD*)(arrBegin + i * 4);
                        if (!mem) continue;
                        if (*(int*)(mem + 0) == leaderGuid)
                        {
                            sidKey = *(int*)(mem + 4);
                            mapKey = (int)*(WORD*)(mem + 8);
                            KeySanitizeName((const char*)(mem + 0x0C), 30, tenKey, sizeof(tenKey));
                            break;
                        }
                    }
                }
            }
            if (sidKey >= 0)
            {
                ObjByPtrCtx o = { 0, sidKey };
                WalkMap(OFF_OM_CLIENT_MAP, VisitClientKey, &o);
                if (o.obj && *(void***)o.obj == g_vtPlayer)
                {
                    keyObj = o.obj;
                    if (tenKey[0] == '\0')
                    {
                        char nm[128];
                        if (ReadObjNameSafe(keyObj, nm, sizeof(nm)) > 0)
                            KeySanitizeName(nm, 120, tenKey, sizeof(tenKey));
                    }
                }
            }
        }
    }
    else
    {
        if (backupName && backupName[0] != '\0')
        {
            KeySanitizeName(backupName, 120, tenKey, sizeof(tenKey));
            KeyPlayerExactCtx fc = { backupName, 0 };
            WalkServerMap(VisitKeyPlayerExact, &fc);
            if (fc.obj)
            {
                keyObj = fc.obj;
                SvrIdCtx sv = { keyObj, -1, 0 };
                WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, &sv);
                if (sv.found) sidKey = sv.key;
            }
            else
            {
                status = "KHONG_THAY";
            }
        }
        else
        {
            status = "KHONG_KEY";
        }
    }

    if (keyObj)
    {
        status = "OK";
        kx = *(float*)(keyObj + OFF_OBJ_POS_X);
        ky = *(float*)(keyObj + OFF_OBJ_POS_Z);
        act = *(int*)(keyObj + OFF_MYSELF_ACTION);
        seq = *(int*)(keyObj + g_keyOffSeq);
        sidMT = *(int*)(keyObj + g_keyOffTarget);
        dich = 0;
        chet = 1;
        if (sidMT >= 0)
        {
            ObjByPtrCtx to = { 0, sidMT };
            WalkMap(OFF_OM_CLIENT_MAP, VisitClientKey, &to);
            if (to.obj)
            {
                int mtAct = *(int*)(to.obj + OFF_MYSELF_ACTION);
                chet = (mtAct == 9) ? 1 : 0;
                xMT = *(float*)(to.obj + OFF_OBJ_POS_X);
                yMT = *(float*)(to.obj + OFF_OBJ_POS_Z);
                if (*(void***)to.obj == g_vtNpc)
                {
                    void* relMgr = (void*)SafeReadDword(g_keyRelVar);
                    if (relMgr)
                    {
                        fn_key_get_rel fnRel = (fn_key_get_rel)(*(void***)relMgr)[g_keyVtRelOff / 4];
                        if (fnRel && fnRel(relMgr, (void*)me, (void*)to.obj) == 0) dich = 1;
                    }
                }
            }
        }
    }

    sprintf_s(out, outCap, "%s|%d|%s|%d|%.1f|%.1f|%d|%d|%d|%d|%d|%.1f|%.1f|%d|%d",
        status, sidKey, tenKey, mapKey, kx, ky, act, seq, sidMT, dich, chet, xMT, yMT, sidMinhChon, myAct);
    return 1;
}

static int __cdecl Lua_KL3D_KeyTarget(void* L)
{
    KeyInit();
    if (g_keyInit != 1)
    {
        g_luaPushString(L, "TAT");
        g_luaPushString(L, g_keyStatus);
        return 2;
    }
    const char* backup = ArgStr(L, 1);
    g_keyOut[0] = '\0';
    char errBuf[128] = "";
    int ok = 0;
    __try
    {
        ok = KeyTargetSafe(backup, g_keyOut, sizeof(g_keyOut), errBuf, sizeof(errBuf));
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        ok = 0;
        strcpy_s(errBuf, "TAM:SEH");
    }
    if (ok < 0)
    {
        g_luaPushString(L, "TAT");
        g_luaPushString(L, errBuf[0] ? errBuf : "TAT:loi");
        return 2;
    }
    if (ok == 0)
    {
        g_luaPushString(L, "TAM");
        g_luaPushString(L, errBuf[0] ? errBuf : "TAM:loi");
        return 2;
    }
    g_luaPushString(L, g_keyOut);
    g_luaPushString(L, g_keyStatus);
    return 2;
}

static const char* SelectTargetSafe(int sid, char* offBuf, size_t offCap)
{
    static const short SEL_PROLOG[19] = {
        0x55,0x8B,0xEC,0x6A,0xFF,0x68,-1,-1,-1,-1,
        0x64,0xA1,0x00,0x00,0x00,0x00,0x50,0x83,0xEC
    };
    static const BYTE PAT_CMP_NEG1[3] = { 0x83, 0xFA, 0xFF };
    static const BYTE PAT_CALL_44[3]  = { 0xFF, 0x50, 0x44 };
    static const BYTE PAT_RET_0C[3]   = { 0xC2, 0x0C, 0x00 };

    DWORD omVar = ResolveGlobal(&g_gsObjMgr);
    if (!omVar || omVar != g_keyOmVar) { strcpy_s(offBuf, offCap, "OFF:OM khong khop M1"); return offBuf; }
    DWORD om = SafeReadDword(omVar);
    DWORD me = om ? *(DWORD*)(om + OFF_OM_MYSELF) : 0;
    if (!me) { strcpy_s(offBuf, offCap, "OFF:chua co MySelf"); return offBuf; }

    const BYTE* fn = (const BYTE*)(*(void***)om)[20]; // +0x50
    if (!fn) { strcpy_s(offBuf, offCap, "OFF:vt+0x50 null"); return offBuf; }
    for (int k = 0; k < 19; k++)
    {
        if (SEL_PROLOG[k] >= 0 && fn[k] != (BYTE)SEL_PROLOG[k])
        {
            strcpy_s(offBuf, offCap, "OFF:prolog vt+0x50 sai");
            return offBuf;
        }
    }
    if (!KeyHasBytes(fn, 0x60, PAT_CMP_NEG1, 3) || !KeyHasBytes(fn, 0x60, PAT_CALL_44, 3))
    {
        strcpy_s(offBuf, offCap, "OFF:than vt+0x50 thieu dau hieu");
        return offBuf;
    }
    if (!KeyHasBytes(fn, 0x900, PAT_RET_0C, 3))
    {
        strcpy_s(offBuf, offCap, "OFF:vt+0x50 khong co ret 0x0C");
        return offBuf;
    }

    ObjByPtrCtx to = { 0, sid };
    WalkMap(OFF_OM_CLIENT_MAP, VisitClientKey, &to);
    if (!to.obj) return "KHONG_CO";
    if (*(void***)to.obj != g_vtNpc) return "KHONG_DICH";
    if (*(int*)(to.obj + OFF_MYSELF_ACTION) == 9) return "CHET";

    void* relMgr = (void*)SafeReadDword(g_keyRelVar);
    if (!relMgr) { strcpy_s(offBuf, offCap, "OFF:chua co quan he"); return offBuf; }
    fn_key_get_rel fnRel = (fn_key_get_rel)(*(void***)relMgr)[g_keyVtRelOff / 4];
    if (!fnRel || fnRel(relMgr, (void*)me, (void*)to.obj) != 0) return "KHONG_DICH";

    ((fn_key_select_target)fn)((void*)om, sid, 0, 1);

    const BYTE* getter = (const BYTE*)(*(void***)om)[21];
    if (!getter || memcmp(getter, GET_MAIN_TARGET_CODE, sizeof(GET_MAIN_TARGET_CODE)) != 0)
        return "HUT";
    DWORD curMt = *(DWORD*)(om + OFF_OM_MAIN_TARGET);
    return (curMt == to.obj) ? "OK" : "HUT";
}

static int __cdecl Lua_KL3D_SelectTarget(void* L)
{
    KeyInit();
    char offBuf[192] = "";
    if (g_keyInit != 1)
    {
        sprintf_s(offBuf, "OFF:%s", g_keyStatus);
        g_luaPushString(L, offBuf);
        return 1;
    }
    const char* arg = ArgStr(L, 1);
    if (!arg || !arg[0])
    {
        g_luaPushString(L, "KHONG_CO");
        return 1;
    }
    int sid = atoi(arg);
    const char* res = "ERR";
    __try
    {
        res = SelectTargetSafe(sid, offBuf, sizeof(offBuf));
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        res = "ERR";
    }
    g_luaPushString(L, res);
    return 1;
}

static void RegisterTripperFunctions(void* L)
{
    if (!g_luaPushCClosure || !g_luaSetTable || !g_luaType || !g_luaPushString || !g_luaGetTable || !g_luaSetTop ||
        !g_luaIsString || !g_luaToString) return;
    RegisterOne(L, "KL3D_ListTrippers", Lua_KL3D_ListTrippers);
    RegisterOne(L, "KL3D_TripperActive", Lua_KL3D_TripperActive);
    RegisterOne(L, "KL3D_ActionState", Lua_KL3D_ActionState);
    RegisterOne(L, "KL3D_FindNpc", Lua_KL3D_FindNpc);
    RegisterOne(L, "KL3D_FindPlayer", Lua_KL3D_FindPlayer);
    RegisterOne(L, "KL3D_NpcByClientId", Lua_KL3D_NpcByClientId);
    RegisterOne(L, "KL3D_MainTargetNpc", Lua_KL3D_MainTargetNpc);
    RegisterOne(L, "KL3D_KeyTarget", Lua_KL3D_KeyTarget);
    RegisterOne(L, "KL3D_SelectTarget", Lua_KL3D_SelectTarget);
    RegisterOne(L, "KL3D_ShopSell", Lua_KL3D_ShopSell);
    RegisterOne(L, "KL3D_BagItemParam", Lua_KL3D_BagItemParam);
    RegisterOne(L, "KL3D_BagItemRaw", Lua_KL3D_BagItemRaw);
    RegisterOne(L, "KL3D_SwapBagItem", Lua_KL3D_SwapBagItem);
    RegisterOne(L, "KL3D_ShopBuy", Lua_KL3D_ShopBuy);
    RegisterOne(L, "KL3D_DlgOptionInfo", Lua_KL3D_DlgOptionInfo);
    RegisterOne(L, "KL3D_EventSend", Lua_KL3D_EventSend);
    RegisterOne(L, "KL3D_MissionAbandon", Lua_KL3D_MissionAbandon);
    RegisterOne(L, "KL3D_MissionAccept", Lua_KL3D_MissionAccept);
    RegisterOne(L, "KL3D_MissionContinue", Lua_KL3D_MissionContinue);
    RegisterOne(L, "KL3D_MissionSubmit", Lua_KL3D_MissionSubmit);
    RegisterOne(L, "KL3D_ListNpcs", Lua_KL3D_ListNpcs);
    RegisterOne(L, "KL3D_ListMobs", Lua_KL3D_ListMobs);
    RegisterOne(L, "KL3D_MobHpRaw", Lua_KL3D_MobHpRaw);
    RegisterOne(L, "KL3D_ClientMapId", Lua_KL3D_ClientMapId);
    RegisterOne(L, "KL3D_MobTitles", Lua_KL3D_MobTitles);
    RegisterOne(L, "KL3D_SelfPos", Lua_KL3D_SelfPos);
    RegisterOne(L, "KL3D_ListTransports", Lua_KL3D_ListTransports);
    RegisterOne(L, "KL3D_ListPlatforms", Lua_KL3D_ListPlatforms);
    RegisterOne(L, "KL3D_TakeSecret", Lua_KL3D_TakeSecret);
    RegisterOne(L, "KL3D_PreviewOutfit", Lua_KL3D_PreviewOutfit);
    RegisterOne(L, "KL3D_PreviewOutfitSig", Lua_KL3D_PreviewOutfitSig);
    RegisterOne(L, "KL3D_PreviewOutfitSelf", Lua_KL3D_PreviewOutfitSelf);
    RegisterOne(L, "KL3D_PreviewOutfitSelfRestore", Lua_KL3D_PreviewOutfitSelfRestore);
    RegisterOne(L, "KL3D_FitVisInfo", Lua_KL3D_FitVisInfo);
    RegisterOne(L, "KL3D_SelfIds", Lua_KL3D_SelfIds);
    RegisterOne(L, "KL3D_LastSeh", Lua_KL3D_LastSeh);
    RegisterOne(L, "KL3D_CoreVer", Lua_KL3D_CoreVer);
}

static void ExecuteSharedLuaSafe(WPARAM wParam)
{
    if (!g_pSharedBuf || g_pSharedBuf[0] == '\0') return;
    if (!g_luaDoString)
    {
        HMODULE hLua = GetModuleHandleA("LuaPlus.dll");
        if (hLua)
        {
            g_luaDoString   = (fn_lua_dostring)GetProcAddress(hLua, "lua_dostring");
            g_luaGetTop     = (fn_lua_gettop)GetProcAddress(hLua, "lua_gettop");
            g_luaSetTop     = (fn_lua_settop)GetProcAddress(hLua, "lua_settop");
            g_luaPushString = (fn_lua_pushstring)GetProcAddress(hLua, "lua_pushstring");
            g_luaGetTable   = (fn_lua_gettable)GetProcAddress(hLua, "lua_gettable");
            g_luaIsString   = (fn_lua_isstring)GetProcAddress(hLua, "lua_isstring");
            g_luaToString   = (fn_lua_tostring)GetProcAddress(hLua, "lua_tostring");
            g_luaPushCClosure = (fn_lua_pushcclosure)GetProcAddress(hLua, "lua_pushcclosure");
            g_luaSetTable   = (fn_lua_settable)GetProcAddress(hLua, "lua_settable");
            g_luaType       = (fn_lua_type)GetProcAddress(hLua, "lua_type");
        }
    }
    if (!g_luaDoString) return;

    DWORD ssVar = ResolveGlobal(&g_gsScript);
    if (!ssVar) return;
    void* pScriptSys = *(void**)ssVar;
    if (!pScriptSys) return;

    void** vtable = *(void***)pScriptSys;
    if (!vtable) return;

    fn_get_luastate getState = (fn_get_luastate)vtable[0x38 / sizeof(void*)];
    if (!getState) return;

    void** pLuaStateObj = (void**)getState(pScriptSys);
    if (!pLuaStateObj || !*pLuaStateObj) return;

    void* L = *pLuaStateObj;
    int top = g_luaGetTop ? g_luaGetTop(L) : 0;
    RegisterTripperFunctions(L);
    g_luaDoString(L, g_pSharedBuf);

    if (wParam == 1 && g_luaPushString && g_luaGetTable && g_luaIsString && g_luaToString)
    {
        g_pSharedBuf[RESULT_OFFSET] = '\0';
        g_luaPushString(L, "__KL3D_OUT");
        g_luaGetTable(L, LUA_GLOBALS_50);
        if (g_luaIsString(L, -1))
        {
            const char* res = g_luaToString(L, -1);
            if (res)
                strncpy_s(g_pSharedBuf + RESULT_OFFSET, SECRET_OFFSET - RESULT_OFFSET, res, _TRUNCATE);
        }
    }

    if (g_luaSetTop)
        g_luaSetTop(L, top);
}

static void ExecuteSharedLua(WPARAM wParam)
{
    __try
    {
        ExecuteSharedLuaSafe(wParam);
    }
    __except (SehLoc(GetExceptionInformation()))
    {
        // Nuốt ngoại lệ SEH để không làm crash tiến trình game, đồng thời báo chi tiết lỗi về GUI ngay
        // (tránh rò bộ đếm nCcalls của Lua 5.0.1 trong im lặng rồi dẫn tới C stack overflow).
        if (wParam == 1 && g_pSharedBuf)
            _snprintf_s(g_pSharedBuf + RESULT_OFFSET, SECRET_OFFSET - RESULT_OFFSET, _TRUNCATE, "SEH_ERR:%s", g_sehText);
        else if (wParam == 0)
            _snprintf_s(g_sehLast, sizeof(g_sehLast), _TRUNCATE, "%s", g_sehText);
    }
    if (g_pSharedBuf)
    {
        g_pSharedBuf[0] = '\0';
        WipeSecret();
    }
}

// ============================================================================
// HK-01: Phím tắt qua WndProc (Core <-> GUI qua FileMapping KL3DAuto_Hotkey_<pid>)
// ============================================================================
static const DWORD HK_MAGIC        = 0x4B484C4B;
static const DWORD HK_VER          = 1;
static const DWORD HK_MAX_DONG     = 64;
static const DWORD HK_MAX_PROBE    = 20;
static const DWORD HK_MAP_SIZE     = 4096;
static const DWORD HK_MOD_CTRL     = 0x10000;
static const DWORD HK_MOD_ALT      = 0x20000;
static const DWORD HK_MOD_SHIFT    = 0x40000;
static const DWORD HK_PROBE_MASKED = 0xFFFFFFFF;

struct HkEntry
{
    DWORD combo;
    DWORD id;
};

struct HkSharedTable
{
    DWORD   magic;        // 0: Core ghi cuối cùng
    DWORD   ver;          // 4: phiên bản giao kèo (= 1)
    DWORD   reserved0;    // 8
    DWORD   keySeen;      // 12: đếm phím thật tới WndProc
    DWORD   hwndGui;      // 16: cửa sổ GUI nhận tin
    DWORD   pidGui;       // 20: PID của GUI
    DWORD   count;        // 24: số dòng hợp lệ (0..64)
    DWORD   probeOn;      // 28: 1 = bật dò phím
    DWORD   probeCount;   // 32: số phím đã ghi (0..20)
    DWORD   reserved1[3]; // 36..47
    HkEntry dong[64];     // 48..559
    DWORD   probe[20];    // 560..639
};

static_assert(offsetof(HkSharedTable, dong) == 48, "HkSharedTable::dong phai o offset 48");
static_assert(offsetof(HkSharedTable, probe) == 560, "HkSharedTable::probe phai o offset 560");

static UINT                    g_wmHotkey         = 0;
static HANDLE                  g_hHkMap           = NULL;
static volatile HkSharedTable* g_pHkTable         = NULL;
static DWORD                   g_hkPid            = 0;
static BYTE                    g_hkSwallowed[256] = { 0 };
static BYTE                    g_hkEatChar        = 0;

static int HkIsModifierVk(DWORD vk)
{
    return vk == VK_SHIFT || vk == VK_CONTROL || vk == VK_MENU ||
           vk == VK_LSHIFT || vk == VK_RSHIFT ||
           vk == VK_LCONTROL || vk == VK_RCONTROL ||
           vk == VK_LMENU || vk == VK_RMENU ||
           vk == VK_LWIN || vk == VK_RWIN;
}

static int HkIsPrintableVk(DWORD vk)
{
    if ((vk >= '0' && vk <= '9') || (vk >= 'A' && vk <= 'Z')) return 1;
    if (vk == VK_SPACE) return 1;
    if (vk >= VK_NUMPAD0 && vk <= VK_DIVIDE) return 1;
    if ((vk >= VK_OEM_1 && vk <= VK_OEM_3) ||
        (vk >= VK_OEM_4 && vk <= VK_OEM_8) ||
        vk == VK_OEM_102)
        return 1;
    return 0;
}

static void HkCleanup()
{
    if (g_pHkTable)
    {
        UnmapViewOfFile(const_cast<const HkSharedTable*>(g_pHkTable));
        g_pHkTable = NULL;
    }
    if (g_hHkMap)
    {
        CloseHandle(g_hHkMap);
        g_hHkMap = NULL;
    }
    memset(g_hkSwallowed, 0, sizeof(g_hkSwallowed));
    g_hkEatChar = 0;
}

static void HkInit(DWORD pid)
{
    g_hkPid = pid;
    g_wmHotkey = RegisterWindowMessageA("WM_KL3D_HOTKEY");
    memset(g_hkSwallowed, 0, sizeof(g_hkSwallowed));
    g_hkEatChar = 0;

    char mapName[64];
    sprintf_s(mapName, "KL3DAuto_Hotkey_%lu", pid);
    HANDLE hMap = CreateFileMappingA(INVALID_HANDLE_VALUE, NULL, PAGE_READWRITE, 0, HK_MAP_SIZE, mapName);
    if (!hMap) return;
    void* view = MapViewOfFile(hMap, FILE_MAP_ALL_ACCESS, 0, 0, HK_MAP_SIZE);
    if (!view)
    {
        CloseHandle(hMap);
        return;
    }
    memset(view, 0, HK_MAP_SIZE);
    volatile HkSharedTable* tbl = (volatile HkSharedTable*)view;
    tbl->ver = HK_VER;
    MemoryBarrier();
    tbl->magic = HK_MAGIC;
    g_hHkMap = hMap;
    g_pHkTable = tbl;
}

static int HkOnMessageSafe(UINT msg, WPARAM wParam, LPARAM lParam)
{
    if (msg == WM_CHAR || msg == WM_SYSCHAR)
        return g_hkEatChar ? 1 : 0;

    if (msg == WM_KEYUP || msg == WM_SYSKEYUP)
    {
        if (wParam < 256 && g_hkSwallowed[wParam])
        {
            g_hkSwallowed[wParam] = 0;
            g_hkEatChar = 0;
            return 1;
        }
        return 0;
    }

    // WM_KEYDOWN / WM_SYSKEYDOWN
    DWORD vk = (DWORD)wParam;
    if (vk >= 256 || HkIsModifierVk(vk))
        return 0;

    DWORD mods = 0;
    if (GetKeyState(VK_CONTROL) & 0x8000) mods |= HK_MOD_CTRL;
    if (GetKeyState(VK_MENU)    & 0x8000) mods |= HK_MOD_ALT;
    if (GetKeyState(VK_SHIFT)   & 0x8000) mods |= HK_MOD_SHIFT;
    DWORD combo = vk | mods;
    int isRepeat = ((lParam & 0x40000000) != 0) ? 1 : 0;

    // Đếm phím thật không lặp và ghi dò nếu đang bật
    if (!isRepeat && (GetKeyState((int)vk) & 0x8000))
    {
        DWORD ks = g_pHkTable->keySeen;
        g_pHkTable->keySeen = ks + 1;
        if (g_pHkTable->probeOn)
        {
            DWORD pc = g_pHkTable->probeCount;
            if (pc < HK_MAX_PROBE)
            {
                DWORD val = ((mods & (HK_MOD_CTRL | HK_MOD_ALT)) == 0 && HkIsPrintableVk(vk))
                            ? HK_PROBE_MASKED : combo;
                g_pHkTable->probe[pc] = val;
                MemoryBarrier();
                g_pHkTable->probeCount = pc + 1;
            }
        }
    }

    // Giữ phím rồi thả phím phụ trước: lặp tiếp theo của phím đang nuốt vẫn nuốt
    if (isRepeat && g_hkSwallowed[vk])
    {
        g_hkEatChar = 1;
        return 1;
    }

    DWORD count = g_pHkTable->count;
    DWORD matchedId = 0;
    int matched = 0;
    if (count > 0 && count <= HK_MAX_DONG)
    {
        for (DWORD i = 0; i < count; i++)
        {
            if (g_pHkTable->dong[i].combo == combo)
            {
                matchedId = g_pHkTable->dong[i].id;
                matched = 1;
                break;
            }
        }
    }

    if (matched)
    {
        HWND hwndGui = (HWND)(ULONG_PTR)g_pHkTable->hwndGui;
        DWORD pidGui = g_pHkTable->pidGui;
        DWORD actualPid = 0;
        if (hwndGui && pidGui && IsWindow(hwndGui) &&
            GetWindowThreadProcessId(hwndGui, &actualPid) != 0 &&
            actualPid == pidGui)
        {
            if (isRepeat)
            {
                g_hkEatChar = 1;
                return 1;
            }
            if (PostMessageA(hwndGui, g_wmHotkey, (WPARAM)matchedId, (LPARAM)g_hkPid))
            {
                g_hkSwallowed[vk] = 1;
                g_hkEatChar = 1;
                return 1;
            }
        }
    }

    g_hkSwallowed[vk] = 0;
    g_hkEatChar = 0;
    return 0;
}

static int HkOnMessage(UINT msg, WPARAM wParam, LPARAM lParam)
{
    if (msg != WM_KEYDOWN && msg != WM_SYSKEYDOWN &&
        msg != WM_KEYUP && msg != WM_SYSKEYUP &&
        msg != WM_CHAR && msg != WM_SYSCHAR)
        return 0;
    if (!g_pHkTable || !g_wmHotkey)
        return 0;
    __try
    {
        return HkOnMessageSafe(msg, wParam, lParam);
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        return 0;
    }
}

static LRESULT CALLBACK HookedWndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam)
{
    if (msg == g_wmDoString && g_wmDoString != 0)
    {
        ExecuteSharedLua(wParam);
        return 1;
    }
    if (HkOnMessage(msg, wParam, lParam))
        return 0;
    return CallWindowProcA(g_origWndProc, hwnd, msg, wParam, lParam);
}

static DWORD WINAPI InitThread(LPVOID)
{
    g_wmDoString = RegisterWindowMessageA("WM_KL3D_DOSTRING");

    // Sửa lỗi: trước đây chỉ chờ cửa sổ 5 giây rồi bỏ cuộc nhưng VẪN tạo FileMapping,
    // khiến Auto tưởng Core đã sẵn sàng (IsCoreInjected = true) trong khi WndProc chưa được móc
    // => mọi lệnh Lua bị nuốt im lặng. Giờ chờ tối đa 120 giây và chỉ tạo FileMapping SAU KHI móc thành công.
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    DWORD myPid = GetCurrentProcessId();
    for (int i = 0; i < 1200 && !g_origWndProc; i++)
    {
        // Ưu tiên tìm cửa sổ WuXiaShiJie theo đúng PID (không phụ thuộc RVA_MAIN_HWND có thể lệch khi game cập nhật).
        HWND h = NULL;
        HWND it = NULL;
        while ((it = FindWindowExA(NULL, it, "WuXiaShiJie WndClass", NULL)) != NULL)
        {
            DWORD wpid = 0;
            GetWindowThreadProcessId(it, &wpid);
            if (wpid == myPid) { h = it; break; }
        }
        if (!h)
        {
            HWND cand = (HWND)SafeReadDword(base + RVA_MAIN_HWND);
            if (cand && IsWindow(cand))
            {
                DWORD wpid = 0;
                GetWindowThreadProcessId(cand, &wpid);
                if (wpid == myPid) h = cand;
            }
        }
        if (h && IsWindow(h))
        {
            g_gameHwnd = h;
            g_origWndProc = (WNDPROC)SetWindowLongPtrA(g_gameHwnd, GWLP_WNDPROC, (LONG_PTR)HookedWndProc);
            if (g_origWndProc) break;
        }
        Sleep(100);
    }
    if (!g_origWndProc) return 0;

    char mapName[64];
    sprintf_s(mapName, "KL3DAuto_Lua_%lu", myPid);
    g_hMapFile = CreateFileMappingA(INVALID_HANDLE_VALUE, NULL, PAGE_READWRITE, 0, 65536, mapName);
    if (g_hMapFile)
    {
        g_pSharedBuf = (char*)MapViewOfFile(g_hMapFile, FILE_MAP_ALL_ACCESS, 0, 0, 65536);
        if (g_pSharedBuf) g_pSharedBuf[0] = '\0';
    }
    HkInit(myPid);
    return 0;
}

BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID)
{
    if (ul_reason_for_call == DLL_PROCESS_ATTACH)
    {
        DisableThreadLibraryCalls(hModule);
        HANDLE hThread = CreateThread(NULL, 0, InitThread, NULL, 0, NULL);
        if (hThread) CloseHandle(hThread);
    }
    else if (ul_reason_for_call == DLL_PROCESS_DETACH)
    {
        if (g_gameHwnd && g_origWndProc && IsWindow(g_gameHwnd))
            SetWindowLongPtrA(g_gameHwnd, GWLP_WNDPROC, (LONG_PTR)g_origWndProc);
        HkCleanup();
        if (g_pSharedBuf) UnmapViewOfFile(g_pSharedBuf);
        if (g_hMapFile) CloseHandle(g_hMapFile);
    }
    return TRUE;
}
