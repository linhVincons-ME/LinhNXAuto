param(
    [string]$Root = (Join-Path (Split-Path -Parent $PSScriptRoot) 'LOG_LOI')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression

$Root = [System.IO.Path]::GetFullPath($Root)
$nhanDir = Join-Path $Root 'NHAN'
$daGomDir = Join-Path $Root 'DA_GOM'
$trungDir = Join-Path $nhanDir 'TRUNG'
$daGomIndexPath = Join-Path $daGomDir 'da_gom.txt'
$tongHopPath = Join-Path $Root 'TONG_HOP.md'

$MaxEntries = 200
$MaxBytes = [long]200 * 1024 * 1024

function Get-UniquePath {
    param(
        [string]$Directory,
        [string]$FileName
    )
    $candidate = Join-Path $Directory $FileName
    if (-not (Test-Path -LiteralPath $candidate)) {
        return $candidate
    }
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
    $ext = [System.IO.Path]::GetExtension($FileName)
    $idx = 2
    while ($true) {
        $candidate = Join-Path $Directory ("{0}_{1}{2}" -f $stem, $idx, $ext)
        if (-not (Test-Path -LiteralPath $candidate)) {
            return $candidate
        }
        $idx++
    }
}

function Get-FileSha256Hex {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $hash = $sha.ComputeHash($fs)
        return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $fs.Dispose()
        $sha.Dispose()
    }
}

function Parse-DateOrFallback {
    param(
        [string]$DateText,
        [datetime]$FallbackTime
    )
    $dt = [datetime]::MinValue
    if (-not [string]::IsNullOrEmpty($DateText) -and
        [datetime]::TryParseExact($DateText, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$dt)) {
        return $dt.ToString('yyyy-MM-dd')
    }
    return $FallbackTime.ToString('yyyy-MM-dd')
}

function Escape-MdCell {
    param(
        [string]$Text,
        [int]$MaxLen = 0
    )
    if ($null -eq $Text) { $Text = '' }
    $r = $Text -replace "`r`n", ' '
    $r = $r -replace "[`r`n]", ' '
    $r = $r.Replace('|', '/').Replace('`', "'").Replace('<', '(').Replace('>', ')').Trim()
    if ($MaxLen -gt 0 -and $r.Length -gt $MaxLen) {
        if ($MaxLen -gt 3) {
            $r = $r.Substring(0, $MaxLen - 3) + '...'
        }
        else {
            $r = $r.Substring(0, $MaxLen)
        }
    }
    return $r
}

function Strip-Digits {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    return ($Text -replace '[0-9]', '')
}

if (-not (Test-Path -LiteralPath $daGomDir)) {
    [void](New-Item -ItemType Directory -Path $daGomDir -Force)
}

# Nap danh sach SHA256 da gom
$daGomHashes = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
if (Test-Path -LiteralPath $daGomIndexPath) {
    foreach ($ln in [System.IO.File]::ReadAllLines($daGomIndexPath, [System.Text.Encoding]::UTF8)) {
        $t = $ln.Trim()
        if ($t.Length -eq 0) { continue }
        $parts = $t -split '\s+', 2
        if ($parts.Length -ge 1 -and $parts[0].Length -gt 0) {
            [void]$daGomHashes.Add($parts[0])
        }
    }
}

$soGom = 0
$soTuChoi = 0
$soTrung = 0

if (Test-Path -LiteralPath $nhanDir) {
    $files = @(Get-ChildItem -LiteralPath $nhanDir -File | Sort-Object Name)
    foreach ($file in $files) {
        if ($file.Name.StartsWith('.')) { continue }

        try {
            $ext = $file.Extension.ToLowerInvariant()
            if ($ext -eq '.zip') {
                $hash = Get-FileSha256Hex -Path $file.FullName
                if ($daGomHashes.Contains($hash)) {
                    if (-not (Test-Path -LiteralPath $trungDir)) {
                        [void](New-Item -ItemType Directory -Path $trungDir -Force)
                    }
                    $dupDest = Get-UniquePath -Directory $trungDir -FileName $file.Name
                    Move-Item -LiteralPath $file.FullName -Destination $dupDest
                    Write-Host ("[TRUNG] {0} -> NHAN\TRUNG\{1}" -f $file.Name, [System.IO.Path]::GetFileName($dupDest))
                    $soTrung++
                    continue
                }

                # Kiem tra toan bo entry truoc khi ghi bat cu gi
                $validEntries = New-Object 'System.Collections.Generic.List[object]'
                $fs = $null
                $zip = $null
                $tmpDir = $null
                try {
                    $fs = [System.IO.File]::Open($file.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
                    $zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Read, $false)

                    if ($zip.Entries.Count -gt $MaxEntries) {
                        throw ("Qua nhieu entry ({0} > {1})." -f $zip.Entries.Count, $MaxEntries)
                    }

                    [long]$declaredTotal = 0
                    foreach ($entry in $zip.Entries) {
                        $full = $entry.FullName
                        if ($full.Contains('..') -or $full.StartsWith('/') -or $full.StartsWith('\') -or $full.Contains(':')) {
                            throw ("Duong dan entry khong an toan: {0}" -f $full)
                        }
                        if ($entry.Length -lt 0) {
                            throw ("Kich thuoc entry khong hop le: {0}" -f $full)
                        }
                        $declaredTotal += $entry.Length
                        if ($declaredTotal -gt $MaxBytes) {
                            throw ("Tong kich thuoc khai bao vuot 200 MB ({0} bytes)." -f $declaredTotal)
                        }

                        # Bo qua entry thu muc
                        if ($full.EndsWith('/') -or $full.EndsWith('\')) { continue }

                        $entryName = [System.IO.Path]::GetFileName($full.Replace('/', '\'))
                        if ([string]::IsNullOrEmpty($entryName)) { continue }

                        $entryExt = [System.IO.Path]::GetExtension($entryName).ToLowerInvariant()
                        if ($entryExt -ne '.log' -and $entryExt -ne '.txt') {
                            Write-Warning ("[{0}] Bo qua entry khong phai .log/.txt: {1}" -f $file.Name, $full)
                            continue
                        }

                        if ($entryName -notmatch '^[A-Za-z0-9._-]+$') {
                            throw ("Ten file trong zip khong hop le: {0}" -f $entryName)
                        }

                        $validEntries.Add([pscustomobject]@{
                            Entry = $entry
                            FileName = $entryName
                        })
                    }

                    # Xac dinh nhan va ngay tu ten zip
                    $nhan = 'KHONG_RO'
                    $ngay = $file.LastWriteTime.ToString('yyyy-MM-dd')
                    if ($file.Name -match '^LOG_([A-Za-z0-9_-]{1,20})_(\d{4})(\d{2})(\d{2})-(\d{6})(?:_\d+)?\.zip$') {
                        $nhan = $Matches[1]
                        $ngay = Parse-DateOrFallback -DateText ("{0}-{1}-{2}" -f $Matches[2], $Matches[3], $Matches[4]) -FallbackTime $file.LastWriteTime
                    }
                    elseif ($file.Name -match '_(\d{4})(\d{2})(\d{2})-(\d{6})(?:_\d+)?\.zip$') {
                        $ngay = Parse-DateOrFallback -DateText ("{0}-{1}-{2}" -f $Matches[1], $Matches[2], $Matches[3]) -FallbackTime $file.LastWriteTime
                    }

                    # Giai nen vao thu muc tam trong DA_GOM
                    $tmpDir = Join-Path $daGomDir ('_tmp_' + [System.Guid]::NewGuid().ToString('N'))
                    [void](New-Item -ItemType Directory -Path $tmpDir -Force)

                    [long]$actualTotal = 0
                    $buf = New-Object byte[] 81920
                    foreach ($item in $validEntries) {
                        $tmpFile = Get-UniquePath -Directory $tmpDir -FileName $item.FileName
                        $inStream = $item.Entry.Open()
                        $outStream = $null
                        try {
                            $outStream = [System.IO.File]::Open($tmpFile, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
                            while ($true) {
                                $n = $inStream.Read($buf, 0, $buf.Length)
                                if ($n -le 0) { break }
                                $actualTotal += $n
                                if ($actualTotal -gt $MaxBytes) {
                                    throw "Tong dung luong giai nen that vuot 200 MB."
                                }
                                $outStream.Write($buf, 0, $n)
                            }
                        }
                        finally {
                            if ($null -ne $outStream) { $outStream.Dispose() }
                            if ($null -ne $inStream) { $inStream.Dispose() }
                        }
                    }

                    $zip.Dispose(); $zip = $null
                    $fs.Dispose(); $fs = $null

                    $destDir = Join-Path (Join-Path $daGomDir $nhan) $ngay
                    if (-not (Test-Path -LiteralPath $destDir)) {
                        [void](New-Item -ItemType Directory -Path $destDir -Force)
                    }

                    foreach ($extracted in @(Get-ChildItem -LiteralPath $tmpDir -File)) {
                        $destFile = Get-UniquePath -Directory $destDir -FileName $extracted.Name
                        Move-Item -LiteralPath $extracted.FullName -Destination $destFile
                    }

                    Remove-Item -LiteralPath $tmpDir -Recurse -Force
                    $tmpDir = $null

                    $destZip = Get-UniquePath -Directory $destDir -FileName $file.Name
                    Move-Item -LiteralPath $file.FullName -Destination $destZip

                    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
                    [System.IO.File]::AppendAllText($daGomIndexPath, ("{0} {1}`r`n" -f $hash, $file.Name), $utf8NoBom)
                    [void]$daGomHashes.Add($hash)

                    Write-Host ("[GOM] {0} -> DA_GOM\{1}\{2}\" -f $file.Name, $nhan, $ngay)
                    $soGom++
                }
                catch {
                    if ($null -ne $zip) { $zip.Dispose() }
                    if ($null -ne $fs) { $fs.Dispose() }
                    if ($null -ne $tmpDir -and (Test-Path -LiteralPath $tmpDir)) {
                        try { Remove-Item -LiteralPath $tmpDir -Recurse -Force } catch { }
                    }
                    throw
                }
            }
            elseif ($ext -eq '.log') {
                if ($file.Name -match '^([A-Za-z0-9_-]{1,20})_(Auto|Loi)_(\d{4}-\d{2}-\d{2})\.log$') {
                    $nhan = $Matches[1]
                    $prefix = $Matches[2]
                    $ngayRaw = $Matches[3]
                    $dt = [datetime]::MinValue
                    if (-not [datetime]::TryParseExact($ngayRaw, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$dt)) {
                        throw ("Ngay trong ten file khong hop le: {0}" -f $file.Name)
                    }
                    $ngay = $dt.ToString('yyyy-MM-dd')
                    $destDir = Join-Path (Join-Path $daGomDir $nhan) $ngay
                    if (-not (Test-Path -LiteralPath $destDir)) {
                        [void](New-Item -ItemType Directory -Path $destDir -Force)
                    }
                    $targetName = "{0}_{1}.log" -f $prefix, $ngay
                    $destFile = Get-UniquePath -Directory $destDir -FileName $targetName
                    Move-Item -LiteralPath $file.FullName -Destination $destFile
                    Write-Host ("[GOM] {0} -> DA_GOM\{1}\{2}\{3}" -f $file.Name, $nhan, $ngay, [System.IO.Path]::GetFileName($destFile))
                    $soGom++
                }
                else {
                    Write-Warning ("[TU CHOI] File .log le khong khop mau <nhan>_(Auto|Loi)_yyyy-MM-dd.log: {0}" -f $file.Name)
                    $soTuChoi++
                }
            }
            else {
                Write-Warning ("[TU CHOI] Dinh dang khong ho tro: {0}" -f $file.Name)
                $soTuChoi++
            }
        }
        catch {
            Write-Warning ("[TU CHOI] {0}: {1}" -f $file.Name, $_.Exception.Message)
            $soTuChoi++
        }
    }
}

# Tao lai TONG_HOP.md tu MOI Loi_*.log trong DA_GOM
$seenRecords = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$groups = @{}

$loiFiles = @()
if (Test-Path -LiteralPath $daGomDir) {
    $loiFiles = @(Get-ChildItem -LiteralPath $daGomDir -Recurse -File | Where-Object {
        $_.FullName -notmatch '\\_tmp_[0-9a-f]{32}\\' -and
        ($_.Name -like 'Loi_*.log' -or $_.Name -like '*_Loi_*.log')
    } | Sort-Object FullName)
}

function Add-ErrorRecord {
    param(
        [string]$Kind,
        [string]$Gio,
        [string]$Loai,
        [string]$Nhan,
        [string]$Ban,
        [string]$Nv,
        [string]$ChiTiet,
        [long]$Count,
        [string]$FileLine
    )
    if ([string]::IsNullOrEmpty($Loai)) { return }
    if ($null -eq $Nv) { $Nv = '' }
    if ($null -eq $ChiTiet) { $ChiTiet = '' }
    $Nv = $Nv.Replace('|', '/')
    $ChiTiet = $ChiTiet.Replace('|', '/')
    $dedupKey = "{0}|{1}|{2}|{3}|{4}|{5}" -f $Kind, $Nhan, $Gio, $Loai, $Nv, $ChiTiet
    if (-not $seenRecords.Add($dedupKey)) { return }

    $normDetail = Strip-Digits -Text $ChiTiet
    $groupKey = "{0}`n{1}" -f $Loai, $normDetail
    if (-not $groups.ContainsKey($groupKey)) {
        $groups[$groupKey] = [pscustomobject]@{
            Loai = $Loai
            ChiTiet = $ChiTiet
            SoLan = [long]0
            MaySet = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase))
            BanSet = (New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase))
            LanCuoi = ''
            FileDong = ''
        }
    }

    $g = $groups[$groupKey]
    $g.SoLan += $Count
    if (-not [string]::IsNullOrEmpty($Nhan)) { [void]$g.MaySet.Add($Nhan) }
    if (-not [string]::IsNullOrEmpty($Ban) -and $Ban -ne '?') { [void]$g.BanSet.Add($Ban) }
    if ([string]::Compare($Gio, $g.LanCuoi, [System.StringComparison]::Ordinal) -ge 0) {
        $g.LanCuoi = $Gio
        $g.FileDong = $FileLine
        if (-not [string]::IsNullOrEmpty($ChiTiet)) {
            $g.ChiTiet = $ChiTiet
        }
    }
}

$rootPrefix = $Root.TrimEnd('\', '/') + '\'
$rxLoi = [regex]'^=== LOI (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) \| ([^|]+) \| nhan=([^|]+) \| ban=([^|]+)'
$rxLapPattern = '^=== LAP (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) \| ([^|]+) \| nhan=([^|]+) \| nv=([^|]*) \| chitiet=([^|]*) \| \(l' + [char]0x1EB7 + 'p (\d{1,6}) l' + [char]0x1EA7 + 'n\)$'
$rxLap = [regex]$rxLapPattern

foreach ($lf in $loiFiles) {
    $relPath = $lf.FullName
    if ($relPath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        $relPath = $relPath.Substring($rootPrefix.Length)
    }
    $relPath = $relPath.Replace('\', '/')

    $lines = $null
    try {
        $lines = [System.IO.File]::ReadAllLines($lf.FullName, [System.Text.Encoding]::UTF8)
    }
    catch {
        Write-Warning ("[TONG_HOP] Khong doc duoc {0}: {1}" -f $relPath, $_.Exception.Message)
        continue
    }

    $cur = $null
    $inRecent = $false
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $lineNo = $i + 1
        $ln = $lines[$i]
        if ($i -eq 0 -and $ln.Length -gt 0 -and $ln[0] -eq [char]0xFEFF) {
            $ln = $ln.Substring(1)
        }

        $mLoi = $rxLoi.Match($ln)
        if ($mLoi.Success) {
            if ($null -ne $cur) {
                Add-ErrorRecord -Kind 'LOI' -Gio $cur.Gio -Loai $cur.Loai -Nhan $cur.Nhan -Ban $cur.Ban -Nv $cur.Nv -ChiTiet $cur.ChiTiet -Count 1 -FileLine $cur.FileLine
            }
            $cur = [pscustomobject]@{
                Gio = $mLoi.Groups[1].Value.Trim()
                Loai = $mLoi.Groups[2].Value.Trim()
                Nhan = $mLoi.Groups[3].Value.Trim()
                Ban = $mLoi.Groups[4].Value.Trim()
                Nv = ''
                ChiTiet = ''
                FileLine = ("{0}:{1}" -f $relPath, $lineNo)
            }
            $inRecent = $false
            continue
        }

        $mLap = $rxLap.Match($ln)
        if ($mLap.Success) {
            if ($null -ne $cur) {
                Add-ErrorRecord -Kind 'LOI' -Gio $cur.Gio -Loai $cur.Loai -Nhan $cur.Nhan -Ban $cur.Ban -Nv $cur.Nv -ChiTiet $cur.ChiTiet -Count 1 -FileLine $cur.FileLine
                $cur = $null
                $inRecent = $false
            }
            $lapCount = [long]$mLap.Groups[6].Value
            Add-ErrorRecord -Kind 'LAP' -Gio $mLap.Groups[1].Value.Trim() -Loai $mLap.Groups[2].Value.Trim() -Nhan $mLap.Groups[3].Value.Trim() -Ban '' -Nv $mLap.Groups[4].Value.Trim() -ChiTiet $mLap.Groups[5].Value.Trim() -Count $lapCount -FileLine ("{0}:{1}" -f $relPath, $lineNo)
            continue
        }

        if ($null -ne $cur) {
            if ($ln -eq '=== HET') {
                Add-ErrorRecord -Kind 'LOI' -Gio $cur.Gio -Loai $cur.Loai -Nhan $cur.Nhan -Ban $cur.Ban -Nv $cur.Nv -ChiTiet $cur.ChiTiet -Count 1 -FileLine $cur.FileLine
                $cur = $null
                $inRecent = $false
            }
            elseif ($ln -eq '--- log gan nhat') {
                $inRecent = $true
            }
            elseif (-not $inRecent) {
                if ($ln.StartsWith('nv=')) {
                    $cur.Nv = $ln.Substring(3)
                }
                elseif ($ln.StartsWith('chitiet=')) {
                    $cur.ChiTiet = $ln.Substring(8)
                }
            }
        }
    }

    if ($null -ne $cur) {
        Add-ErrorRecord -Kind 'LOI' -Gio $cur.Gio -Loai $cur.Loai -Nhan $cur.Nhan -Ban $cur.Ban -Nv $cur.Nv -ChiTiet $cur.ChiTiet -Count 1 -FileLine $cur.FileLine
    }
}

$sortedGroups = @($groups.Values | Sort-Object -Property @{ Expression = { $_.SoLan }; Descending = $true }, @{ Expression = { $_.LanCuoi }; Descending = $true }, @{ Expression = { $_.Loai }; Ascending = $true })

[long]$totalEvents = 0
foreach ($g in $sortedGroups) { $totalEvents += $g.SoLan }

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('# Tổng hợp lỗi Auto')
[void]$sb.AppendLine('')
[void]$sb.AppendLine(("Cập nhật: {0} | Số nhóm lỗi: {1} | Tổng số lần: {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $sortedGroups.Count, $totalEvents))
[void]$sb.AppendLine('')
[void]$sb.AppendLine('| Loại | Chi tiết | Số lần | Số máy | Các bản build | Lần cuối | File:dòng |')
[void]$sb.AppendLine('|---|---|---:|---:|---|---|---|')

foreach ($g in $sortedGroups) {
    $bans = @($g.BanSet | Sort-Object) -join ', '
    $cLoai = Escape-MdCell -Text $g.Loai
    $cDetail = Escape-MdCell -Text $g.ChiTiet -MaxLen 160
    $cBans = Escape-MdCell -Text $bans
    $cLast = Escape-MdCell -Text $g.LanCuoi
    $cLoc = Escape-MdCell -Text $g.FileDong
    [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} | {5} | {6} |" -f $cLoai, $cDetail, $g.SoLan, $g.MaySet.Count, $cBans, $cLast, $cLoc))
}

$utf8NoBomOut = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($tongHopPath, $sb.ToString(), $utf8NoBomOut)

Write-Host ("Tom tat: gom={0}, tu_choi={1}, trung={2}, nhom_loi={3}" -f $soGom, $soTuChoi, $soTrung, $sortedGroups.Count)
