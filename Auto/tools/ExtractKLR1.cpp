#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string>
#include <vector>

typedef bool(__cdecl* fn_parse_hdr)(const std::string* vpath, const void* enc, size_t encLen, size_t* outPlainLen, std::string* err);
typedef bool(__cdecl* fn_decrypt_klr1)(const std::string* vpath, const void* enc, size_t encLen, void* outBuf, size_t outCap, std::string* err);

static bool ExtractBlock(
    FILE* fp,
    uint32_t offset,
    uint32_t size,
    const char* vpath,
    const char* outPath,
    fn_parse_hdr parseHdr,
    fn_decrypt_klr1 decryptFn)
{
    std::vector<uint8_t> enc(size);
    _fseeki64(fp, offset, SEEK_SET);
    if (fread(enc.data(), 1, size, fp) != size)
    {
        printf("[ERR] Read failed for %s\n", vpath);
        return false;
    }

    std::string vp(vpath);
    std::string err;
    size_t plainLen = 0;
    if (!parseHdr(&vp, enc.data(), enc.size(), &plainLen, &err))
    {
        printf("[ERR] ParseHeader failed for %s: %s\n", vpath, err.c_str());
        return false;
    }

    std::vector<uint8_t> plain(plainLen);
    err.clear();
    if (!decryptFn(&vp, enc.data(), enc.size(), plain.data(), plain.size(), &err))
    {
        printf("[ERR] Decrypt failed for %s: %s\n", vpath, err.c_str());
        return false;
    }

    FILE* out = fopen(outPath, "wb");
    if (!out)
    {
        printf("[ERR] Cannot write %s\n", outPath);
        return false;
    }
    fwrite(plain.data(), 1, plain.size(), out);
    fclose(out);
    printf("[OK] %s -> %s (%zu bytes)\n", vpath, outPath, plain.size());
    return true;
}

static std::string GetExeDir()
{
    char buf[MAX_PATH] = { 0 };
    DWORD n = GetModuleFileNameA(NULL, buf, MAX_PATH);
    if (n == 0 || n >= MAX_PATH) return ".";
    std::string s(buf);
    size_t pos = s.find_last_of("\\/");
    return (pos == std::string::npos) ? "." : s.substr(0, pos);
}

static std::string StripTrailingSlash(std::string s)
{
    while (!s.empty() && (s.back() == '\\' || s.back() == '/')) s.pop_back();
    return s;
}

int main(int argc, char** argv)
{
    std::string gameDir;
    if (argc >= 2 && argv[1] && argv[1][0])
    {
        gameDir = StripTrailingSlash(argv[1]);
    }
    else
    {
        const char* envDir = getenv("KL3D_GAME_DIR");
        if (envDir && envDir[0]) gameDir = StripTrailingSlash(envDir);
    }

    if (gameDir.empty())
    {
        printf("Cach dung: ExtractKLR1.exe <thu_muc_game_KL3D> [thu_muc_xuat]\n");
        printf("Hoac dat bien moi truong KL3D_GAME_DIR=<thu_muc_game_KL3D>\n");
        return 1;
    }

    std::string outDir = (argc >= 3 && argv[2] && argv[2][0])
        ? StripTrailingSlash(argv[2])
        : (GetExeDir() + "\\extracted");
    CreateDirectoryA(outDir.c_str(), NULL);

    std::string binDir = gameDir + "\\BinRelease";
    std::string mainDll = binDir + "\\Main.dll";
    std::string cfgAxp = gameDir + "\\_Data_\\Config.axp";

    SetDllDirectoryA(binDir.c_str());
    HMODULE hMain = LoadLibraryA(mainDll.c_str());
    if (!hMain)
    {
        printf("[ERR] LoadLibrary %s failed: %lu\n", mainDll.c_str(), GetLastError());
        return 1;
    }

    BYTE* base = (BYTE*)hMain;
    fn_parse_hdr parseHdr = (fn_parse_hdr)(base + 0x12BFF0);
    fn_decrypt_klr1 decryptFn = (fn_decrypt_klr1)(base + 0x12A900);

    FILE* fp = fopen(cfgAxp.c_str(), "rb");
    if (!fp)
    {
        printf("[ERR] Cannot open %s\n", cfgAxp.c_str());
        return 1;
    }

    std::string out1 = outDir + "\\CommonItem.txt";
    std::string out2 = outDir + "\\EquipBase.txt";
    bool ok1 = ExtractBlock(fp, 20576763u, 4271540u, "commonitem.txt", out1.c_str(), parseHdr, decryptFn);
    bool ok2 = ExtractBlock(fp, 24921237u, 8669481u, "equipbase.txt", out2.c_str(), parseHdr, decryptFn);

    fclose(fp);
    return (ok1 && ok2) ? 0 : 2;
}
