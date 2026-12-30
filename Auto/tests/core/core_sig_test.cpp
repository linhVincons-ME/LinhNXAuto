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
    Check("CORE-SIG-18 xem truoc thoi trang (mau byte)", fit, fit ? g_fitSig : g_fitWhy);
    DWORD pRes = (DWORD)g_fitRestore, pRace = (DWORD)g_fitSetRace,
          pEquip = (DWORD)g_fitSetEquip, pVis = (DWORD)g_fitSetVisual;
    int fitPtrs = fit && pRes && pRace && pEquip && pVis
        && pRes != pRace && pRes != pEquip && pRes != pVis
        && pRace != pEquip && pRace != pVis && pEquip != pVis
        && g_fitOffAvatar == 0x654;
    Check("CORE-SIG-19 4 ham thoi trang hop le va offAvatar=0x654", fitPtrs, g_fitSig);
    int fitBad = 0;
    char why20[64] = "";
    unsigned long syncRva = 0;
    if (fit && sscanf_s(g_fitSig, "sync=%lx", &syncRva) == 1)
    {
        BYTE* syncByte = (BYTE*)((DWORD)g_fakeExe + (DWORD)syncRva);
        BYTE orig = *syncByte;
        *syncByte ^= 0xFF;
        g_fitChk = 0;
        int fit2 = FitCheck((DWORD)g_fakeExe) ? 1 : 0;
        strcpy_s(why20, g_fitWhy);
        fitBad = (!fit2 && strcmp(g_fitWhy, "SIG_SAI:DONG_BO") == 0);
        *syncByte = orig;
    }
    Check("CORE-SIG-20 hong mau ham dong bo -> SIG_SAI:DONG_BO", fitBad, why20);
    FitDbInit();
    Check("CORE-SIG-21 bang thoi trang FitDbInit (mau byte)", g_fitDbInit == 1, g_fitDbStatus);
    int dbBad = 0;
    char why22[128] = "";
    if (g_fitDbInit == 1 && g_fitDbHitBRva != 0)
    {
        BYTE* bByte = (BYTE*)((DWORD)g_fakeExe + g_fitDbHitBRva);
        BYTE orig = *bByte;
        *bByte ^= 0xFF;
        g_fitDbInit = 0;
        FitDbInit();
        strcpy_s(why22, g_fitDbStatus);
        dbBad = (g_fitDbInit == -1 && strcmp(g_fitDbStatus, "TAT:B_KHONG_THAY") == 0);
        *bByte = orig;
        g_fitDbInit = 0;
        FitDbInit();
    }
    Check("CORE-SIG-22 hong 1 byte mau (b) -> TAT:B_KHONG_THAY", dbBad, why22);
    DlgInit();
    Check("CORE-SIG-23 DlgInit (mau A + B)", g_dlgInit == 1, g_dlgStatus);
    int dlgBadA = 0;
    char why24[128] = "";
    if (g_dlgInit == 1 && g_dlgHitARva != 0)
    {
        BYTE* aByte = (BYTE*)((DWORD)g_fakeExe + g_dlgHitARva);
        BYTE orig = *aByte;
        *aByte ^= 0xFF;
        g_dlgInit = 0;
        DlgInit();
        strcpy_s(why24, g_dlgStatus);
        dlgBadA = (g_dlgInit == -1 && strcmp(g_dlgStatus, "TAT:A_KHONG_THAY") == 0);
        *aByte = orig;
        g_dlgInit = 0;
        DlgInit();
    }
    Check("CORE-SIG-24 hong 1 byte mau A -> TAT:A_KHONG_THAY", dlgBadA, why24);
    int dlgBadB = 0;
    char why25[128] = "";
    if (g_dlgInit == 1 && g_dlgHitBRva != 0)
    {
        BYTE* bByte = (BYTE*)((DWORD)g_fakeExe + g_dlgHitBRva);
        BYTE orig = *bByte;
        *bByte ^= 0xFF;
        g_dlgInit = 0;
        DlgInit();
        strcpy_s(why25, g_dlgStatus);
        dlgBadB = (g_dlgInit == -1 && strcmp(g_dlgStatus, "TAT:B_KHONG_THAY") == 0);
        *bByte = orig;
        g_dlgInit = 0;
        DlgInit();
    }
    Check("CORE-SIG-25 hong 1 byte mau B -> TAT:B_KHONG_THAY", dlgBadB, why25);
    {
        BYTE fakeList[8 + 3 * 0x118];
        memset(fakeList, 0, sizeof(fakeList));
        *(int*)(fakeList + 0) = 123456;
        fakeList[4] = 3;
        BYTE* r0 = fakeList + 8 + 0 * 0x118;
        *(int*)(r0 + 0)     = 2; // "text" trùng số -> phải bỏ qua
        *(int*)(r0 + 0x08)  = 7;
        *(int*)(r0 + 0x110) = 714001;
        *(int*)(r0 + 0x114) = 999;
        BYTE* r1 = fakeList + 8 + 1 * 0x118;
        *(int*)(r1 + 0)     = 1; // "id" khớp đầu tiên -> phải lấy
        *(int*)(r1 + 0x08)  = 7;
        *(int*)(r1 + 0x110) = 714001;
        *(int*)(r1 + 0x114) = 42;
        BYTE* r2 = fakeList + 8 + 2 * 0x118;
        *(int*)(r2 + 0)     = 1; // "id" trùng thứ hai -> không ghi đè dòng 1
        *(int*)(r2 + 0x08)  = 7;
        *(int*)(r2 + 0x110) = 714001;
        *(int*)(r2 + 0x114) = 88;
        int svr = 0, hid = -999;
        int okMatch   = (DlgFindOption(fakeList, 714001, 7, &svr, &hid) == 1 && hid == 42);
        int okBadScr  = (DlgFindOption(fakeList, 714002, 7, &svr, &hid) == 0);
        int okBadOpt  = (DlgFindOption(fakeList, 714001, 8, &svr, &hid) == 0);
        fakeList[4] = 1; // chỉ còn dòng text
        int okTextOnly = (DlgFindOption(fakeList, 714001, 7, &svr, &hid) == 0);
        fakeList[4] = 0; // 0 dòng
        int okZero    = (DlgFindOption(fakeList, 714001, 7, &svr, &hid) == 0);
        int ok26 = okMatch && okBadScr && okBadOpt && okTextOnly && okZero;
        Check("CORE-SIG-26 DlgFindOption tren danh sach gia", ok26, ok26 ? "OK" : "SAI");
    }
    {
        DWORD pkt[8];
        for (int i = 0; i < 8; i++) pkt[i] = 0xA5A5A500u + (DWORD)i;
        EvtFillFields(pkt, 112233, 714001, 7, -1);
        int ok27 = (pkt[0] == 0xA5A5A500u)
            && (pkt[1] == 0xA5A5A501u)
            && (*(int*)((BYTE*)pkt + 0x08) == 714001)
            && (*(int*)((BYTE*)pkt + 0x0C) == 7)
            && (*(int*)((BYTE*)pkt + 0x10) == 112233)
            && (*(int*)((BYTE*)pkt + 0x14) == -1)
            && (pkt[6] == 0xA5A5A506u)
            && (pkt[7] == 0xA5A5A507u);
        Check("CORE-SIG-27 EvtFillFields dung 4 o, khong dung o khac", ok27, ok27 ? "OK" : "SAI");
    }
    {
        BYTE fakeList[8 + 0x118];
        memset(fakeList, 0, sizeof(fakeList));
        *(int*)(fakeList + 0) = 987654;
        fakeList[4] = 1;
        BYTE* r0 = fakeList + 8;
        *(int*)(r0 + 0)     = 1;
        *(int*)(r0 + 0x08)  = 3;
        *(int*)(r0 + 0x110) = 714001;
        *(int*)(r0 + 0x114) = -1;
        int svr = 0, hid = 0;
        int ok28 = (DlgFindOption(fakeList, 714001, 3, &svr, &hid) == 1 && svr == 987654 && hid == -1);
        Check("CORE-SIG-28 doc dung ma NPC tu danh sach gia", ok28, ok28 ? "OK" : "SAI");
    }
    printf("TONG dat %d hong %d da_biet %d\n", g_ok, g_bad, g_known);
    return g_bad ? 1 : 0;
}
