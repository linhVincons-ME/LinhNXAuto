// Kiểm tra mọi mẫu dò (RTTI, chuỗi, mẫu byte) của KL3DAuto.Core trên KL3DClient.exe thật, KHÔNG chạy game.
// Chỉ ĐỌC file exe rồi chép từng section vào vùng nhớ của chính bài test: không chạy lệnh nào của game, không mở mạng.
// Exe game không có bảng relocation nên phải nằm đúng 0x400000. Tiến trình cha tạo tiến trình con (treo), giữ chỗ
// 0x400000 trước khi hệ thống kịp cấp heap ở đó, rồi cho con chạy. Tham số: <đường dẫn KL3DClient.exe>
#include <windows.h>
static HMODULE g_fakeExe = NULL;
static HMODULE WINAPI TestModule(LPCSTR n) { return n ? ::GetModuleHandleA(n) : g_fakeExe; }
#define GetModuleHandleA TestModule
#define DllMain CoreDllMain
#include "../../src/KL3DAuto.Core/dllmain.cpp"
#undef DllMain
#undef GetModuleHandleA

static int g_ok = 0, g_bad = 0, g_known = 0;
static void Check(const char* id, int pass, const char* info)
{
    if (pass) g_ok++; else g_bad++;
    printf("%s %s  [%s]\n", pass ? "DAT  " : "HONG ", id, info);
}

// Chép exe vào vùng đã giữ sẵn ở ImageBase (giống bộ nạp Windows, trừ phần import).
static HMODULE MapExe(const char* path)
{
    HANDLE f = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) return NULL;
    DWORD n = GetFileSize(f, NULL), got = 0;
    BYTE* raw = (BYTE*)malloc(n);
    ReadFile(f, raw, n, &got, NULL);
    CloseHandle(f);
    if (got != n) return NULL;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(raw + ((IMAGE_DOS_HEADER*)raw)->e_lfanew);
    BYTE* img = (BYTE*)VirtualAlloc((void*)nt->OptionalHeader.ImageBase, nt->OptionalHeader.SizeOfImage, MEM_COMMIT, PAGE_READWRITE);
    if (!img) return NULL;
    memcpy(img, raw, nt->OptionalHeader.SizeOfHeaders);
    IMAGE_SECTION_HEADER* s = IMAGE_FIRST_SECTION(nt);
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++)
    {
        DWORD len = s[i].SizeOfRawData < s[i].Misc.VirtualSize ? s[i].SizeOfRawData : s[i].Misc.VirtualSize;
        memcpy(img + s[i].VirtualAddress, raw + s[i].PointerToRawData, len);
    }
    free(raw);
    return (HMODULE)img;
}

static int RunChild(const char* exe)
{
    char self[MAX_PATH], cmd[2 * MAX_PATH + 16];
    GetModuleFileNameA(NULL, self, MAX_PATH);
    sprintf_s(cmd, "\"%s\" \"%s\" con", self, exe);
    for (int i = 0; i < 20; i++)
    {
        STARTUPINFOA si = { sizeof(si) };
        PROCESS_INFORMATION pi;
        if (!CreateProcessA(NULL, cmd, NULL, NULL, TRUE, CREATE_SUSPENDED, NULL, NULL, &si, &pi)) return 97;
        void* p = VirtualAllocEx(pi.hProcess, (void*)0x400000, 0x1000000, MEM_RESERVE, PAGE_READWRITE);
        DWORD code = 96;
        if (p) { ResumeThread(pi.hThread); WaitForSingleObject(pi.hProcess, INFINITE); GetExitCodeProcess(pi.hProcess, &code); }
        else TerminateProcess(pi.hProcess, 96);
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
        if (p) return (int)code;
    }
    printf("LOI_NAP khong giu duoc 0x400000\n");
    return 96;
}

int main(int argc, char** argv)
{
    if (argc < 2) return 99;
    if (argc < 3) return RunChild(argv[1]);
    g_fakeExe = MapExe(argv[1]);
    if (!g_fakeExe) { printf("LOI_NAP exe %lu\n", GetLastError()); return 98; }
    printf("base=%p\n", (void*)g_fakeExe);
    TripperInit();   Check("CORE-SIG-01 boc khoang/duoc", g_trInit == 1, g_trStatus);
    NpcInit();       Check("CORE-SIG-02 NPC", g_npcInit == 1 && strncmp(g_npcStatus, "OK", 2) == 0, g_npcStatus);
    PlayerInit();    Check("CORE-SIG-03 nguoi choi khac", g_playerInit == 1, g_playerStatus);
    SellInit();      Check("CORE-SIG-04 ban do", g_sellInit == 1, g_sellStatus);
    Check("CORE-SIG-05 pool goi tin", PoolInit() != 0, "PoolInit");
    SwapBagInit();   Check("CORE-SIG-06 xep tui", g_swapInit == 1, g_swapStatus);
    BuyInit();       Check("CORE-SIG-07 mua do", g_buyInit == 1, g_buyStatus);
    EvtReqInit();    Check("CORE-SIG-08 chon muc NPC", g_evtReqInit == 1, g_evtReqStatus);
    MapInit();       Check("CORE-SIG-09 cong dich chuyen", g_tpInit == 1 && strncmp(g_platStatus, "TAT", 3) != 0 && strncmp(g_mapStatus, "TAT", 3) != 0, g_platStatus);
    MobHpInit();     Check("CORE-SIG-10 mau quai", g_mobHpOk == 1, g_mobStatus);
    ClientMapInit(); Check("CORE-SIG-11 map client", g_clientMapOk == 1, g_clientMapStatus);
    MobTitleInit();  Check("CORE-SIG-12 danh hieu quai", g_mobTitleOk == 1, g_mobTitleStatus);
    KeyInit();       Check("CORE-SIG-13 danh theo Key", g_keyInit == 1, g_keyStatus);
    for (int i = 0; i < 4; i++)
    {
        char id[64];
        sprintf_s(id, "CORE-SIG-%d goi nhiem vu %d", 14 + i, i);
        MisInitOne(&g_misSlots[i]);
        Check(id, g_misSlots[i].init == 1, g_misSlots[i].status);
    }
    int fit = FitCheck((DWORD)g_fakeExe) ? 1 : 0;
    // R3 (REVIEW KT-01): 4 địa chỉ thời trang ghi cứng đã lệch ở bản game 27/12/2026; tính năng tự tắt, không gọi bừa.
    // Khi đã dò bằng mẫu byte và khớp lại thì đổi nhánh này thành Check.
    if (fit) Check("CORE-SIG-18 R3 loi da biet nay da het, doi thanh Check", 0, g_fitSig);
    else { g_known++; printf("DA_BIET R3 xem truoc thoi trang: dia chi ghi cung khong khop ban game hien tai [%s]\n", g_fitWhy); }
    printf("TONG dat %d hong %d da_biet %d\n", g_ok, g_bad, g_known);
    return g_bad ? 1 : 0;
}
