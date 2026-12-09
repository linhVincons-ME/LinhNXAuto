<#
.SYNOPSIS
    Công cụ xuất toàn bộ thông số (Specs) từ TLBB.db của GAuto sang file Lua (gauto_specs_data.lua)
    để sử dụng trực tiếp trong KL3D-Auto.
#>
param(
    [string]$DbPath = "",
    [string]$SqliteDllDir = "",
    [string]$OutLuaPath = ""
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ParentRoot = Split-Path -Parent $ProjectRoot

if ([string]::IsNullOrWhiteSpace($OutLuaPath)) {
    $OutLuaPath = Join-Path $ProjectRoot "lua\gauto_specs_data.lua"
}

if ([string]::IsNullOrWhiteSpace($DbPath)) {
    $dbCandidates = @(
        (Join-Path $ProjectRoot "TLBB.db"),
        (Join-Path $ProjectRoot "GAuto_Auto_Full\TLBB.db"),
        (Join-Path $ParentRoot "GAuto_Auto_Full\TLBB.db")
    )
    foreach ($c in $dbCandidates) {
        if (Test-Path $c) { $DbPath = $c; break }
    }
}

if ([string]::IsNullOrWhiteSpace($SqliteDllDir) -and -not [string]::IsNullOrWhiteSpace($DbPath)) {
    $SqliteDllDir = Split-Path -Parent $DbPath
}

if ([string]::IsNullOrWhiteSpace($DbPath) -or -not (Test-Path $DbPath)) {
    throw "Không tìm thấy TLBB.db. Hãy truyền tham số -DbPath <đường_dẫn_TLBB.db> (và -SqliteDllDir nếu khác thư mục)."
}

# Nạp System.Data.SQLite.dll (x86) có sẵn trong GAuto_Auto_Full
Add-Type -Path (Join-Path $SqliteDllDir "System.Data.SQLite.dll")

$conn = New-Object System.Data.SQLite.SQLiteConnection("Data Source=$DbPath;Version=3;Read Only=True;")
$conn.Open()

function Escape-LuaStr([object]$val) {
    if ($null -eq $val -or $val -is [DBNull]) { return "" }
    $s = [string]$val
    return $s.Replace("\", "\\").Replace('"', '\"').Replace("`r", "").Replace("`n", " ")
}

function Get-Rows([string]$sql) {
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $sql
    $da = New-Object System.Data.SQLite.SQLiteDataAdapter($cmd)
    $dt = New-Object System.Data.DataTable
    [void]$da.Fill($dt)
    return ,$dt
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("-- ============================================================================")
[void]$sb.AppendLine("-- Tệp: lua/gauto_specs_data.lua (Tự động xuất từ TLBB.db bằng Export-GAutoSpecs.ps1)")
[void]$sb.AppendLine("-- Thời gian xuất: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$sb.AppendLine("-- ============================================================================")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("GAutoSpecs = GAutoSpecs or {}")
[void]$sb.AppendLine("")

# 1. auto_paths
$dtPaths = Get-Rows "SELECT mapid, mapname, gatetype, gateposx, gateposy, tomapid, tomapname, tomapx, tomapy, npcmenuindex1 FROM auto_paths"
[void]$sb.AppendLine("GAutoSpecs.AutoPaths = {")
foreach ($r in $dtPaths.Rows) {
    $mName = Escape-LuaStr $r["mapname"]
    $tName = Escape-LuaStr $r["tomapname"]
    $gType = Escape-LuaStr $r["gatetype"]
    $gx = if ($r["gateposx"] -is [DBNull]) { 0 } else { $r["gateposx"] }
    $gy = if ($r["gateposy"] -is [DBNull]) { 0 } else { $r["gateposy"] }
    $tx = if ($r["tomapx"] -is [DBNull]) { 0 } else { $r["tomapx"] }
    $ty = if ($r["tomapy"] -is [DBNull]) { 0 } else { $r["tomapy"] }
    $m1 = if ($r["npcmenuindex1"] -is [DBNull]) { "nil" } else { $r["npcmenuindex1"] }
    [void]$sb.AppendLine("    { mapid = $($r['mapid']), mapname = `"$mName`", gatetype = `"$gType`", gateposx = $gx, gateposy = $gy, tomapid = $($r['tomapid']), tomapname = `"$tName`", tomapx = $tx, tomapy = $ty, npcmenuindex1 = $m1 },")
}
[void]$sb.AppendLine("}")
[void]$sb.AppendLine("")

# 2. RunFastTN
$dtTN = Get-Rows "SELECT IDMenpai, Menpai, SkillID, SkillName, Delay FROM RunFastTN"
[void]$sb.AppendLine("GAutoSpecs.RunFastTN = {")
foreach ($r in $dtTN.Rows) {
    $mp = Escape-LuaStr $r["Menpai"]
    $sk = Escape-LuaStr $r["SkillName"]
    $dl = if ($r["Delay"] -is [DBNull]) { 30000 } else { $r["Delay"] }
    # Sửa lỗi: IDMenpai trong TLBB.db đều = 0 nên dùng làm khóa [ID] sẽ ghi đè nhau (chỉ còn 1 dòng).
    $idm = if ($r["IDMenpai"] -is [DBNull]) { 0 } else { $r["IDMenpai"] }
    [void]$sb.AppendLine("    { idMenpai = $idm, menpai = `"$mp`", skillId = $($r['SkillID']), skillName = `"$sk`", delay = $dl },")
}
[void]$sb.AppendLine("}")
[void]$sb.AppendLine("")

# 3. TrongTrot
$dtTT = Get-Rows "SELECT Name, Cap, Som, Muon FROM TrongTrot"
[void]$sb.AppendLine("GAutoSpecs.TrongTrot = {")
foreach ($r in $dtTT.Rows) {
    $n = Escape-LuaStr $r["Name"]
    [void]$sb.AppendLine("    { name = `"$n`", cap = $($r['Cap']), som = $($r['Som']), muon = $($r['Muon']) },")
}
[void]$sb.AppendLine("}")
[void]$sb.AppendLine("")

# 4. KhoangDuoc
$dtKD = Get-Rows "SELECT Map, posX, posY, Desc FROM KhoangDuoc"
[void]$sb.AppendLine("GAutoSpecs.KhoangDuoc = {")
foreach ($r in $dtKD.Rows) {
    $d = Escape-LuaStr $r["Desc"]
    [void]$sb.AppendLine("    { map = $($r['Map']), x = $($r['posX']), y = $($r['posY']), desc = `"$d`" },")
}
[void]$sb.AppendLine("}")
[void]$sb.AppendLine("")

# 5. ATAB
$dtATAB = Get-Rows "SELECT Map, posX, posY, Desc, Horse FROM ATAB"
[void]$sb.AppendLine("GAutoSpecs.ATAB = {")
[void]$sb.AppendLine("    AcTac = {")
foreach ($r in $dtATAB.Rows) {
    if ([string]$r["Desc"] -match "Ác Tặc") {
        $h = if ($r["Horse"] -is [DBNull]) { 0 } else { $r["Horse"] }
        [void]$sb.AppendLine("        { map = $($r['Map']), x = $($r['posX']), y = $($r['posY']), horse = $h },")
    }
}
[void]$sb.AppendLine("    },")
[void]$sb.AppendLine("    AcBa = {")
foreach ($r in $dtATAB.Rows) {
    if ([string]$r["Desc"] -notmatch "Ác Tặc") {
        $d = Escape-LuaStr $r["Desc"]
        [void]$sb.AppendLine("        { map = $($r['Map']), x = $($r['posX']), y = $($r['posY']), desc = `"$d`" },")
    }
}
[void]$sb.AppendLine("    },")
[void]$sb.AppendLine("}")

[void]$sb.AppendLine("")

# 6. HPItem / MPItem (ID thuốc chính xác, Auto ưu tiên dùng trước khi dò theo tên)
foreach ($tbl in @("HPItem", "MPItem")) {
    $dtItem = Get-Rows "SELECT ID, Name, Amount FROM $tbl"
    [void]$sb.AppendLine("GAutoSpecs.$($tbl)s = {")
    foreach ($r in $dtItem.Rows) {
        if ($r["ID"] -is [DBNull]) { continue }
        $n = Escape-LuaStr $r["Name"]
        $am = if ($r["Amount"] -is [DBNull]) { 0 } else { $r["Amount"] }
        [void]$sb.AppendLine("    { id = $($r['ID']), name = `"$n`", amount = $am },")
    }
    [void]$sb.AppendLine("}")
    [void]$sb.AppendLine("")
}

# 7. Map (tên bản đồ, kích thước)
$dtMap = Get-Rows "SELECT MapID, MapName, MapWidth, MapHeight FROM Map"
[void]$sb.AppendLine("GAutoSpecs.Maps = {")
foreach ($r in $dtMap.Rows) {
    $n = Escape-LuaStr $r["MapName"]
    $w = if ($r["MapWidth"] -is [DBNull]) { 0 } else { $r["MapWidth"] }
    $h = if ($r["MapHeight"] -is [DBNull]) { 0 } else { $r["MapHeight"] }
    [void]$sb.AppendLine("    { id = $($r['MapID']), name = `"$n`", w = $w, h = $h },")
}
[void]$sb.AppendLine("}")

$conn.Close()

[System.IO.File]::WriteAllText($OutLuaPath, $sb.ToString(), [System.Text.Encoding]::UTF8)
Write-Host "Da xuat thanh cong:"
Write-Host "  - AutoPaths  : $($dtPaths.Rows.Count) tuyen"
Write-Host "  - RunFastTN  : $($dtTN.Rows.Count) mon phai"
Write-Host "  - TrongTrot  : $($dtTT.Rows.Count) giong cay"
Write-Host "  - KhoangDuoc : $($dtKD.Rows.Count) toa do"
Write-Host "  - ATAB       : $($dtATAB.Rows.Count) toa do"
Write-Host "  - HPItem/MPItem/Map: da xuat"
