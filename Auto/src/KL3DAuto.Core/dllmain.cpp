// ============================================================================
// Tệp: src/KL3DAuto.Core/dllmain.cpp
// Mục đích: DLL tiêm vào KL3DClient.exe (tương tự tinydll.dll của GAuto).
// Sửa lỗi crash LuaPlus.dll + 0x1abf3:
//   - Lưu & khôi phục Lua stack (lua_gettop / lua_settop) sau mỗi lần gọi.
//   - Bọc __try / __except (SEH) chống crash game khi Lua có lỗi.
// ============================================================================

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>

typedef int(__cdecl* fn_lua_dostring)(void* L, const char* str);
typedef int(__cdecl* fn_lua_gettop)(void* L);
typedef void(__cdecl* fn_lua_settop)(void* L, int idx);
typedef void(__cdecl* fn_lua_pushstring)(void* L, const char* s);
typedef void(__cdecl* fn_lua_gettable)(void* L, int idx);
typedef int(__cdecl* fn_lua_isstring)(void* L, int idx);
typedef const char*(__cdecl* fn_lua_tostring)(void* L, int idx);
typedef void*(__thiscall* fn_get_luastate)(void* pScriptSystem);

static const DWORD RVA_SCRIPT_SYSTEM = 0x002820E0; // DAT_006820e0
static const DWORD RVA_MAIN_HWND     = 0x0026F620; // DAT_0066f620
static const int   LUA_GLOBALS_50    = -10001;     // Lua 5.0.1 LUA_GLOBALSINDEX
static const int   RESULT_OFFSET     = 32768;      // Nửa sau buffer 64KB dùng trả kết quả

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
        }
    }
    if (!g_luaDoString) return;

    DWORD base = (DWORD)GetModuleHandleA(NULL);
    void* pScriptSys = *(void**)(base + RVA_SCRIPT_SYSTEM);
    if (!pScriptSys) return;

    void** vtable = *(void***)pScriptSys;
    if (!vtable) return;

    fn_get_luastate getState = (fn_get_luastate)vtable[0x38 / sizeof(void*)];
    if (!getState) return;

    void** pLuaStateObj = (void**)getState(pScriptSys);
    if (!pLuaStateObj || !*pLuaStateObj) return;

    void* L = *pLuaStateObj;
    int top = g_luaGetTop ? g_luaGetTop(L) : 0;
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
                strncpy_s(g_pSharedBuf + RESULT_OFFSET, 32768, res, _TRUNCATE);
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
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        // Nuốt ngoại lệ SEH để không làm crash tiến trình game
    }
    if (g_pSharedBuf)
        g_pSharedBuf[0] = '\0';
}

static LRESULT CALLBACK HookedWndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam)
{
    if (msg == g_wmDoString && g_wmDoString != 0)
    {
        ExecuteSharedLua(wParam);
        return 1;
    }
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
        HWND h = *(HWND*)(base + RVA_MAIN_HWND);
        if (!h || !IsWindow(h))
        {
            h = NULL;
            HWND it = NULL;
            while ((it = FindWindowExA(NULL, it, "WuXiaShiJie WndClass", NULL)) != NULL)
            {
                DWORD wpid = 0;
                GetWindowThreadProcessId(it, &wpid);
                if (wpid == myPid) { h = it; break; }   // chỉ móc cửa sổ của CHÍNH tiến trình này (nhiều game)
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
        if (g_pSharedBuf) UnmapViewOfFile(g_pSharedBuf);
        if (g_hMapFile) CloseHandle(g_hMapFile);
    }
    return TRUE;
}
