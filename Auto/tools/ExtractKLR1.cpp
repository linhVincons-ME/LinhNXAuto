#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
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

int main()
{
    SetDllDirectoryA("D:\\AI\\KiemLong3DFULL\\BinRelease");
    HMODULE hMain = LoadLibraryA("D:\\AI\\KiemLong3DFULL\\BinRelease\\Main.dll");
    if (!hMain)
    {
        printf("[ERR] LoadLibrary Main.dll failed: %lu\n", GetLastError());
        return 1;
    }

    BYTE* base = (BYTE*)hMain;
    fn_parse_hdr parseHdr = (fn_parse_hdr)(base + 0x12BFF0);
    fn_decrypt_klr1 decryptFn = (fn_decrypt_klr1)(base + 0x12A900);

    FILE* fp = fopen("D:\\AI\\KiemLong3DFULL\\_Data_\\Config.axp", "rb");
    if (!fp)
    {
        printf("[ERR] Cannot open Config.axp\n");
        return 1;
    }

    bool ok1 = ExtractBlock(fp, 20576763u, 4271540u, "commonitem.txt", "C:\\Users\\linhSandy\\Downloads\\CommonItem.txt", parseHdr, decryptFn);
    bool ok2 = ExtractBlock(fp, 24921237u, 8669481u, "equipbase.txt", "C:\\Users\\linhSandy\\Downloads\\EquipBase.txt", parseHdr, decryptFn);

    fclose(fp);
    return (ok1 && ok2) ? 0 : 2;
}
