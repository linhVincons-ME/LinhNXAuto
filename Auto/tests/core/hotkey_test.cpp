// Kiểm thử đơn vị cho HK-01 (phím tắt trong KL3DAuto.Core/dllmain.cpp).
// Biên dịch: cl /utf-8 /W3 /O2 /MT tests\core\hotkey_test.cpp user32.lib
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#define DllMain CoreDllMain
#include "../../src/KL3DAuto.Core/dllmain.cpp"
#undef DllMain

// Offset theo giao kèo Core <-> GUI (ghi bằng số để bắt sai layout struct)
static const DWORD OFF_MAGIC      = 0;
static const DWORD OFF_VER        = 4;
static const DWORD OFF_KEYSEEN    = 12;
static const DWORD OFF_HWNDGUI    = 16;
static const DWORD OFF_PIDGUI     = 20;
static const DWORD OFF_COUNT      = 24;
static const DWORD OFF_PROBEON    = 28;
static const DWORD OFF_PROBECOUNT = 32;
static const DWORD OFF_DONG       = 48;
static const DWORD OFF_PROBE      = 560;

static const DWORD T_CTRL    = 0x10000;
static const DWORD T_ALT     = 0x20000;
static const DWORD T_SHIFT   = 0x40000;

static int    g_ok  = 0;
static int    g_bad = 0;

static int    g_cntKeyDown    = 0;
static int    g_cntSysKeyDown = 0;
static int    g_cntKeyUp      = 0;
static int    g_cntSysKeyUp   = 0;
static int    g_cntChar       = 0;
static int    g_cntSysChar    = 0;
static WPARAM g_lastChar      = 0;

static void Check(const char* id, const char* desc, int pass)
{
    if (pass) g_ok++; else g_bad++;
    printf("%s %s %s\n", pass ? "DAT  " : "HONG ", id, desc);
}

static void ResetGameCounts()
{
    g_cntKeyDown = g_cntSysKeyDown = 0;
    g_cntKeyUp = g_cntSysKeyUp = 0;
    g_cntChar = g_cntSysChar = 0;
    g_lastChar = 0;
}

static LRESULT CALLBACK FakeGameWndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam)
{
    switch (msg)
    {
    case WM_KEYDOWN:    g_cntKeyDown++;    return 0;
    case WM_SYSKEYDOWN: g_cntSysKeyDown++; return 0;
    case WM_KEYUP:      g_cntKeyUp++;      return 0;
    case WM_SYSKEYUP:   g_cntSysKeyUp++;   return 0;
    case WM_CHAR:       g_cntChar++; g_lastChar = wParam; return 0;
    case WM_SYSCHAR:    g_cntSysChar++; g_lastChar = wParam; return 0;
    default: break;
    }
    return DefWindowProcA(hwnd, msg, wParam, lParam);
}

static DWORD ReadU32(const BYTE* base, DWORD off)
{
    return *(const volatile DWORD*)(base + off);
}

static void WriteU32(BYTE* base, DWORD off, DWORD val)
{
    *(volatile DWORD*)(base + off) = val;
}

static void WriteEntry(BYTE* base, DWORD idx, DWORD combo, DWORD id)
{
    WriteU32(base, OFF_DONG + idx * 8 + 0, combo);
    WriteU32(base, OFF_DONG + idx * 8 + 4, id);
}

static void GuiWriteSingle(BYTE* base, HWND hwndGui, DWORD pidGui, DWORD combo, DWORD id)
{
    WriteU32(base, OFF_COUNT, 0);
    WriteEntry(base, 0, combo, id);
    WriteU32(base, OFF_HWNDGUI, (DWORD)(ULONG_PTR)hwndGui);
    WriteU32(base, OFF_PIDGUI, pidGui);
    WriteU32(base, OFF_COUNT, 1);
}

static void SetKeys(int ctrl, int alt, int shift, int pressedVk)
{
    BYTE ks[256];
    memset(ks, 0, sizeof(ks));
    if (ctrl)  { ks[VK_CONTROL] = 0x80; ks[VK_LCONTROL] = 0x80; }
    if (alt)   { ks[VK_MENU]    = 0x80; ks[VK_LMENU]    = 0x80; }
    if (shift) { ks[VK_SHIFT]   = 0x80; ks[VK_LSHIFT]   = 0x80; }
    if (pressedVk > 0 && pressedVk < 256) ks[pressedVk] = 0x80;
    SetKeyboardState(ks);
}

static int PopHotkey(HWND hwndGui, UINT wmHk, WPARAM* outId, LPARAM* outPid)
{
    MSG m;
    if (PeekMessageA(&m, hwndGui, wmHk, wmHk, PM_REMOVE))
    {
        if (outId)  *outId  = m.wParam;
        if (outPid) *outPid = m.lParam;
        return 1;
    }
    return 0;
}

static void DrainHotkeys(HWND hwndGui, UINT wmHk)
{
    MSG m;
    while (PeekMessageA(&m, hwndGui, wmHk, wmHk, PM_REMOVE)) {}
}

int main()
{
    HINSTANCE hInst = GetModuleHandleA(NULL);
    WNDCLASSA wc;
    memset(&wc, 0, sizeof(wc));
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = hInst;
    wc.lpszClassName = "KL3DTestHk";
    RegisterClassA(&wc);

    // Không dùng class game thật và không hiện cửa sổ lên màn hình
    HWND hwndGui = CreateWindowExA(0, "KL3DTestHk", "GuiGia", WS_OVERLAPPED,
                                   0, 0, 100, 100, NULL, NULL, hInst, NULL);
    HWND hwndGame = CreateWindowExA(0, "KL3DTestHk", "GameGia", WS_OVERLAPPED,
                                    0, 0, 100, 100, NULL, NULL, hInst, NULL);
    if (!hwndGui || !hwndGame)
    {
        printf("HONG  CORE-HK-00 khong tao duoc cua so gia\nTONG dat 0 hong 1\n");
        return 1;
    }

    SetWindowLongPtrA(hwndGame, GWLP_WNDPROC, (LONG_PTR)FakeGameWndProc);
    g_gameHwnd = hwndGame;
    g_origWndProc = (WNDPROC)SetWindowLongPtrA(g_gameHwnd, GWLP_WNDPROC, (LONG_PTR)HookedWndProc);

    DWORD myPid = GetCurrentProcessId();
    HkInit(myPid);

    UINT wmHk = RegisterWindowMessageA("WM_KL3D_HOTKEY");
    char mapName[64];
    sprintf_s(mapName, "KL3DAuto_Hotkey_%lu", myPid);
    HANDLE hGuiMap = OpenFileMappingA(FILE_MAP_ALL_ACCESS, FALSE, mapName);
    BYTE* guiView = hGuiMap ? (BYTE*)MapViewOfFile(hGuiMap, FILE_MAP_ALL_ACCESS, 0, 0, 4096) : NULL;
    if (!guiView)
    {
        printf("HONG  CORE-HK-01 khong mo duoc mapping %s\nTONG dat 0 hong 1\n", mapName);
        return 1;
    }

    // CORE-HK-01: kiểm tra magic và ver ở đúng offset
    Check("CORE-HK-01", "mapping dung magic va ver",
          ReadU32(guiView, OFF_MAGIC) == 0x4B484C4B && ReadU32(guiView, OFF_VER) == 1);

    // CORE-HK-02: khớp Ctrl+K gửi đúng id và pid, game không nhận KEYDOWN/CHAR/KEYUP
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 101);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 0x0B, 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        WPARAM gotId = 0; LPARAM gotPid = 0;
        int got1 = PopHotkey(hwndGui, wmHk, &gotId, &gotPid);
        int got2 = PopHotkey(hwndGui, wmHk, NULL, NULL);
        Check("CORE-HK-02", "khop Ctrl+K gui dung id/pid, game khong nhan tin",
              got1 && !got2 && gotId == 101 && (DWORD)gotPid == myPid &&
              g_cntKeyDown == 0 && g_cntChar == 0 && g_cntKeyUp == 0);
    }

    // CORE-HK-03: K đơn và Ctrl+Shift+K không khớp, game nhận đủ
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 101);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(0, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 'k', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        int okPlain = !PopHotkey(hwndGui, wmHk, NULL, NULL) &&
                      g_cntKeyDown == 1 && g_cntChar == 1 && g_cntKeyUp == 1;

        ResetGameCounts();
        SetKeys(1, 0, 1, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 0x0B, 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        int okCSK = !PopHotkey(hwndGui, wmHk, NULL, NULL) &&
                    g_cntKeyDown == 1 && g_cntChar == 1 && g_cntKeyUp == 1;

        Check("CORE-HK-03", "K don va Ctrl+Shift+K khong khop, game nhan du", okPlain && okCSK);
    }

    // CORE-HK-04: Alt+F1 qua WM_SYSKEYDOWN
    {
        GuiWriteSingle(guiView, hwndGui, myPid, VK_F1 | T_ALT, 102);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(0, 1, 0, VK_F1);
        SendMessageA(hwndGame, WM_SYSKEYDOWN, VK_F1, 0x20000001);
        SendMessageA(hwndGame, WM_SYSCHAR, 0, 0x20000001);
        SendMessageA(hwndGame, WM_SYSKEYUP, VK_F1, (LPARAM)0xE0000001);
        WPARAM gotId = 0; LPARAM gotPid = 0;
        int got = PopHotkey(hwndGui, wmHk, &gotId, &gotPid);
        Check("CORE-HK-04", "Alt+F1 qua SYSKEYDOWN khop va nuot",
              got && gotId == 102 && (DWORD)gotPid == myPid &&
              g_cntSysKeyDown == 0 && g_cntSysChar == 0 && g_cntSysKeyUp == 0);
    }

    // CORE-HK-05: Insert đơn
    {
        GuiWriteSingle(guiView, hwndGui, myPid, VK_INSERT, 103);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(0, 0, 0, VK_INSERT);
        SendMessageA(hwndGame, WM_KEYDOWN, VK_INSERT, 0);
        SendMessageA(hwndGame, WM_KEYUP, VK_INSERT, (LPARAM)0xC0000001);
        WPARAM gotId = 0; LPARAM gotPid = 0;
        int got = PopHotkey(hwndGui, wmHk, &gotId, &gotPid);
        Check("CORE-HK-05", "Insert don khop va nuot",
              got && gotId == 103 && (DWORD)gotPid == myPid &&
              g_cntKeyDown == 0 && g_cntKeyUp == 0);
    }

    // CORE-HK-06: giữ phím (bit 30) chỉ gửi 1 lần
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 104);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 0x0B, 0);
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0x40000001);
        SendMessageA(hwndGame, WM_CHAR, 0x0B, 0x40000001);
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0x40000001);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        WPARAM gotId = 0;
        int got1 = PopHotkey(hwndGui, wmHk, &gotId, NULL);
        int got2 = PopHotkey(hwndGui, wmHk, NULL, NULL);
        Check("CORE-HK-06", "giu phim (bit 30) chi gui 1 lan va nuot het",
              got1 && !got2 && gotId == 104 &&
              g_cntKeyDown == 0 && g_cntChar == 0 && g_cntKeyUp == 0);
    }

    // CORE-HK-07: thả Ctrl trước khi thả K vẫn nuốt lặp của K
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 105);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        // Thả Ctrl trước
        SetKeys(0, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYUP, VK_CONTROL, (LPARAM)0xC0000001);
        // K lặp tiếp khi Ctrl đã thả
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0x40000001);
        SendMessageA(hwndGame, WM_CHAR, 'k', 0x40000001);
        // Thả K
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        WPARAM gotId = 0;
        int got1 = PopHotkey(hwndGui, wmHk, &gotId, NULL);
        int got2 = PopHotkey(hwndGui, wmHk, NULL, NULL);
        Check("CORE-HK-07", "tha Ctrl truoc khi tha K van nuot lap",
              got1 && !got2 && gotId == 105 &&
              g_cntKeyDown == 0 && g_cntChar == 0 && g_cntKeyUp == 1);
    }

    // CORE-HK-08: count = 0 không nuốt
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 106);
        WriteU32(guiView, OFF_COUNT, 0);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        Check("CORE-HK-08", "count=0 khong nuot",
              !PopHotkey(hwndGui, wmHk, NULL, NULL) && g_cntKeyDown == 1 && g_cntKeyUp == 1);
    }

    // CORE-HK-09: count = 65 không nuốt
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 106);
        WriteU32(guiView, OFF_COUNT, 65);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        Check("CORE-HK-09", "count=65 khong nuot",
              !PopHotkey(hwndGui, wmHk, NULL, NULL) && g_cntKeyDown == 1 && g_cntKeyUp == 1);
    }

    // CORE-HK-10: pidGui sai không nuốt
    {
        GuiWriteSingle(guiView, hwndGui, myPid + 12345, 'K' | T_CTRL, 107);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        Check("CORE-HK-10", "pidGui sai khong nuot",
              !PopHotkey(hwndGui, wmHk, NULL, NULL) && g_cntKeyDown == 1 && g_cntKeyUp == 1);
    }

    // CORE-HK-11: GUI giả đã DestroyWindow không nuốt
    {
        HWND hwndDead = CreateWindowExA(0, "KL3DTestHk", "GuiChet", WS_OVERLAPPED,
                                        0, 0, 100, 100, NULL, NULL, hInst, NULL);
        DestroyWindow(hwndDead);
        GuiWriteSingle(guiView, hwndDead, myPid, 'K' | T_CTRL, 108);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        Check("CORE-HK-11", "GUI da DestroyWindow khong nuot",
              !PopHotkey(hwndGui, wmHk, NULL, NULL) && g_cntKeyDown == 1 && g_cntKeyUp == 1);
    }

    // CORE-HK-12: dòng cuối thứ 64 vẫn khớp
    {
        WriteU32(guiView, OFF_COUNT, 0);
        for (DWORD i = 0; i < 63; i++)
            WriteEntry(guiView, i, (VK_F2 + (i % 10)) | T_CTRL | T_ALT, 200 + i);
        WriteEntry(guiView, 63, 'M' | T_CTRL, 164);
        WriteU32(guiView, OFF_HWNDGUI, (DWORD)(ULONG_PTR)hwndGui);
        WriteU32(guiView, OFF_PIDGUI, myPid);
        WriteU32(guiView, OFF_COUNT, 64);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        SetKeys(1, 0, 0, 'M');
        SendMessageA(hwndGame, WM_KEYDOWN, 'M', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'M', (LPARAM)0xC0000001);
        WPARAM gotId = 0;
        int got = PopHotkey(hwndGui, wmHk, &gotId, NULL);
        Check("CORE-HK-12", "dong cuoi thu 64 van khop",
              got && gotId == 164 && g_cntKeyDown == 0 && g_cntKeyUp == 0);
    }

    // CORE-HK-13: keySeen chỉ tăng với phím thật không lặp, không tăng với phím giả/lặp/phím phụ
    {
        WriteU32(guiView, OFF_COUNT, 0);
        DWORD ks0 = ReadU32(guiView, OFF_KEYSEEN);
        // Phím giả: SetKeyboardState không nhấn 'A'
        SetKeys(0, 0, 0, 0);
        SendMessageA(hwndGame, WM_KEYDOWN, 'A', 0);
        DWORD ksFake = ReadU32(guiView, OFF_KEYSEEN);
        // Phím phụ: bỏ qua
        SetKeys(1, 0, 0, VK_CONTROL);
        SendMessageA(hwndGame, WM_KEYDOWN, VK_CONTROL, 0);
        DWORD ksMod = ReadU32(guiView, OFF_KEYSEEN);
        // Phím thật không lặp: tăng 1
        SetKeys(0, 0, 0, 'A');
        SendMessageA(hwndGame, WM_KEYDOWN, 'A', 0);
        DWORD ksReal = ReadU32(guiView, OFF_KEYSEEN);
        // Phím thật lặp (bit 30): không tăng thêm
        SendMessageA(hwndGame, WM_KEYDOWN, 'A', 0x40000001);
        DWORD ksRep = ReadU32(guiView, OFF_KEYSEEN);
        Check("CORE-HK-13", "keySeen chi tang voi phim that khong lap",
              ksFake == ks0 && ksMod == ks0 && ksReal == ks0 + 1 && ksRep == ks0 + 1);
    }

    // CORE-HK-14: dò tắt thì probeCount = 0
    {
        WriteU32(guiView, OFF_PROBEON, 0);
        WriteU32(guiView, OFF_PROBECOUNT, 0);
        SetKeys(0, 0, 0, 'A');
        SendMessageA(hwndGame, WM_KEYDOWN, 'A', 0);
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SetKeys(0, 0, 0, VK_INSERT);
        SendMessageA(hwndGame, WM_KEYDOWN, VK_INSERT, 0);
        Check("CORE-HK-14", "do tat thi probeCount = 0",
              ReadU32(guiView, OFF_PROBECOUNT) == 0);
    }

    // CORE-HK-15: dò bật ghi đúng 20 và chữ đơn bị che 0xFFFFFFFF
    {
        WriteU32(guiView, OFF_PROBECOUNT, 0);
        WriteU32(guiView, OFF_PROBEON, 1);

        // 0: 'A' đơn -> che 0xFFFFFFFF
        SetKeys(0, 0, 0, 'A');
        SendMessageA(hwndGame, WM_KEYDOWN, 'A', 0);
        // 1: Shift+'B' -> che 0xFFFFFFFF
        SetKeys(0, 0, 1, 'B');
        SendMessageA(hwndGame, WM_KEYDOWN, 'B', 0);
        // 2: '5' đơn -> che 0xFFFFFFFF
        SetKeys(0, 0, 0, '5');
        SendMessageA(hwndGame, WM_KEYDOWN, '5', 0);
        // 3: Ctrl+'K' -> ghi rõ combo
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        // 4: Insert đơn -> không phải chữ in được, ghi rõ VK_INSERT
        SetKeys(0, 0, 0, VK_INSERT);
        SendMessageA(hwndGame, WM_KEYDOWN, VK_INSERT, 0);
        // 5..24: gửi thêm 20 phím nữa (tổng 25) để kiểm tra giới hạn 20
        for (int i = 0; i < 20; i++)
        {
            DWORD vk = (DWORD)('A' + i);
            SetKeys(1, 0, 0, (int)vk);
            SendMessageA(hwndGame, WM_KEYDOWN, vk, 0);
        }
        WriteU32(guiView, OFF_PROBEON, 0);

        DWORD pc = ReadU32(guiView, OFF_PROBECOUNT);
        int okProbe = (pc == 20) &&
                      (ReadU32(guiView, OFF_PROBE + 0 * 4) == 0xFFFFFFFF) &&
                      (ReadU32(guiView, OFF_PROBE + 1 * 4) == 0xFFFFFFFF) &&
                      (ReadU32(guiView, OFF_PROBE + 2 * 4) == 0xFFFFFFFF) &&
                      (ReadU32(guiView, OFF_PROBE + 3 * 4) == ('K' | T_CTRL)) &&
                      (ReadU32(guiView, OFF_PROBE + 4 * 4) == VK_INSERT) &&
                      (ReadU32(guiView, OFF_PROBE + 19 * 4) == ((DWORD)('A' + 14) | T_CTRL));
        Check("CORE-HK-15", "do bat ghi dung 20 va chu don bi che 0xFFFFFFFF", okProbe);
    }

    // CORE-HK-16: sau phím nuốt, phím chữ thường sau đó WM_CHAR vẫn tới game
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'W' | T_CTRL, 116);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        // Nhấn Ctrl+W (nuốt cả KEYDOWN lẫn CHAR 0x17)
        SetKeys(1, 0, 0, 'W');
        SendMessageA(hwndGame, WM_KEYDOWN, 'W', 0);
        SendMessageA(hwndGame, WM_CHAR, 0x17, 0);
        // Ngay sau đó gõ phím chữ 'x' (kể cả khi chưa có KEYUP của W)
        SetKeys(0, 0, 0, 'X');
        SendMessageA(hwndGame, WM_KEYDOWN, 'X', 0);
        SendMessageA(hwndGame, WM_CHAR, 'x', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'X', (LPARAM)0xC0000001);
        // Dọn KEYUP của W
        SendMessageA(hwndGame, WM_KEYUP, 'W', (LPARAM)0xC0000001);
        Check("CORE-HK-16", "sau phim nuot, phim chu thuong WM_CHAR van toi game",
              g_cntKeyDown == 1 && g_cntChar == 1 && g_lastChar == 'x' && g_cntKeyUp == 1);
    }

    // CORE-HK-17: đang nuốt Ctrl+K (chưa thả), KEYDOWN 'K' mới không lặp và không Ctrl -> game nhận đủ
    {
        GuiWriteSingle(guiView, hwndGui, myPid, 'K' | T_CTRL, 117);
        DrainHotkeys(hwndGui, wmHk);
        ResetGameCounts();
        // Đang nuốt Ctrl+K (chưa thả)
        SetKeys(1, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 0x0B, 0);
        // KEYDOWN 'K' mới không lặp (bit 30 = 0) và không có Ctrl
        SetKeys(0, 0, 0, 'K');
        SendMessageA(hwndGame, WM_KEYDOWN, 'K', 0);
        SendMessageA(hwndGame, WM_CHAR, 'k', 0);
        SendMessageA(hwndGame, WM_KEYUP, 'K', (LPARAM)0xC0000001);
        WPARAM gotId = 0;
        int got1 = PopHotkey(hwndGui, wmHk, &gotId, NULL);
        int got2 = PopHotkey(hwndGui, wmHk, NULL, NULL);
        Check("CORE-HK-17", "dang nuot Ctrl+K, KEYDOWN K moi khong lap/khong Ctrl -> game nhan du",
              got1 && !got2 && gotId == 117 &&
              g_cntKeyDown == 1 && g_cntChar == 1 && g_lastChar == 'k' && g_cntKeyUp == 1);
    }

    // Dọn dẹp
    SetWindowLongPtrA(hwndGame, GWLP_WNDPROC, (LONG_PTR)g_origWndProc);
    HkCleanup();
    UnmapViewOfFile(guiView);
    CloseHandle(hGuiMap);
    DestroyWindow(hwndGame);
    DestroyWindow(hwndGui);

    printf("TONG dat %d hong %d\n", g_ok, g_bad);
    return g_bad ? 1 : 0;
}
