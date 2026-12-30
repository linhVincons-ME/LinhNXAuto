param(
    [Parameter(Mandatory = $true)][string]$AppDir,
    [switch]$CheckOnly,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Read-IniConfig([string]$path) {
    $cfg = @{
        Repo         = "linhVincons-ME/Auto_free_mk_123456"
        Branch       = "main"
        Token        = ""
        DirectZipUrl = ""
        AutoStart    = "1"
    }
    if (Test-Path $path) {
        Get-Content $path -Encoding UTF8 | ForEach-Object {
            $line = $_.Trim()
            if ($line -eq "" -or $line.StartsWith("#") -or $line.StartsWith(";")) { return }
            $idx = $line.IndexOf("=")
            if ($idx -gt 0) {
                $k = $line.Substring(0, $idx).Trim()
                $v = $line.Substring($idx + 1).Trim()
                if ($v -ne "") { $cfg[$k] = $v }
            }
        }
    }
    if (-not $cfg["Token"] -and $env:LNX_GITHUB_TOKEN) {
        $cfg["Token"] = $env:LNX_GITHUB_TOKEN.Trim()
    }
    return $cfg
}

function Stop-LinhNXAuto([string]$exePath) {
    $target = [IO.Path]::GetFullPath($exePath)
    $getTargetProcs = {
        $res = @()
        $all = @(Get-Process -Name "LinhNXAuto" -ErrorAction SilentlyContinue)
        foreach ($p in $all) {
            try { if ($p.HasExited) { continue } } catch {}
            $pPath = $null
            try { $pPath = $p.Path } catch { $pPath = $null }
            if ([string]::IsNullOrEmpty($pPath)) {
                $res += $p
            } elseif ([string]::Equals([IO.Path]::GetFullPath($pPath), $target, [StringComparison]::OrdinalIgnoreCase)) {
                $res += $p
            }
        }
        return $res
    }

    $procs = @(& $getTargetProcs)
    if ($procs.Count -eq 0) { return $false }

    Write-Host "[*] Dang dong LinhNXAuto.exe..." -ForegroundColor Yellow
    foreach ($p in $procs) {
        try { $null = $p.CloseMainWindow() } catch {}
    }

    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt 15) {
        $procs = @(& $getTargetProcs)
        if ($procs.Count -eq 0) { return $true }
        Start-Sleep -Milliseconds 500
    }
    $procs = @(& $getTargetProcs)
    if ($procs.Count -eq 0) { return $true }

    Write-Host "[!] Chua tu dong duoc LinhNXAuto.exe (co the dang chay quyen Admin). Hay dong Auto bang tay (cho toi da 120 giay)..." -ForegroundColor Yellow
    $sw.Restart()
    while ($sw.Elapsed.TotalSeconds -lt 120) {
        $procs = @(& $getTargetProcs)
        if ($procs.Count -eq 0) { return $true }
        Start-Sleep -Milliseconds 1000
    }
    $procs = @(& $getTargetProcs)
    if ($procs.Count -eq 0) { return $true }

    throw "LinhNXAuto van dang chay, chua thay gi. Hay dong Auto roi chay lai."
}

function Copy-NeuKhac([string]$src, [string]$dst) {
    # Chay ngay trong thu muc Auto thi nguon va dich la mot file: bo qua.
    if (-not (Test-Path -LiteralPath $src)) { return }
    if ([string]::Equals([IO.Path]::GetFullPath($src), [IO.Path]::GetFullPath($dst), [StringComparison]::OrdinalIgnoreCase)) { return }
    if (Test-Path -LiteralPath $dst) {
        $h1 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
        $h2 = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($h1 -eq $h2) { return }
    }
    Copy-Item -LiteralPath $src -Destination $dst -Force
}

function Update-GitRepo([string]$gitRoot, [string]$branch) {
    $ref = "origin/$branch"
    git merge-base --is-ancestor HEAD $ref
    if ($LASTEXITCODE -ne 0) { throw "May nay co commit rieng chua co tren GitHub, khong cap nhat thang duoc. Khong co gi thay doi." }

    $moi = @(git -c core.quotepath=off diff --name-only --no-renames HEAD $ref)
    $sua = @(git -c core.quotepath=off diff --name-only HEAD)
    $trung = @($sua | Where-Object { $moi -contains $_ })
    # exe/dll build tren may va cau hinh: luu tam, tra ve ban git, pull xong chep lai (exe/dll se build lai).
    $buildRa = @("Auto/bin/KL3DAuto.Gui.exe", "Auto/bin/KL3DAuto.Core.dll", "Auto/bin/KL3DAuto.Bridge.exe", "Release/LinhNXAuto.exe")
    $ini = "Auto/bin/KL3DAuto.ini"
    $maNguon = @($trung | Where-Object { $buildRa -notcontains $_ -and $_ -ne $ini })
    if ($maNguon.Count -gt 0) {
        throw "File da sua tren may trung voi ban moi: $($maNguon -join ', '). Khong co gi thay doi. Hay chay Auto\Update_Auto.bat de cat tam cac sua doi nay."
    }

    $luc = Get-Date -Format "yyyyMMdd_HHmmss"
    $saoLuu = Join-Path $gitRoot "_sao_luu_update\$luc"
    $tam = Join-Path $env:TEMP "lnx_upd_giu_$luc"
    $chuyen = Join-Path $gitRoot "Auto\tools\Chuyen_File_Trung.ps1"
    New-Item -ItemType Directory -Force -Path $tam | Out-Null
    $xong = $false
    $daChuyen = $false
    try {
        foreach ($f in $trung) { Copy-Item -LiteralPath (Join-Path $gitRoot $f) -Destination (Join-Path $tam (Split-Path -Leaf $f)) -Force }
        foreach ($f in $trung) {
            git checkout HEAD -- $f
            if ($LASTEXITCODE -ne 0) { throw "Khong thay duoc $f (dang bi game hoac Auto giu). Hay tat game va Auto roi chay lai." }
        }
        powershell -NoProfile -ExecutionPolicy Bypass -File $chuyen -Root $gitRoot -SaoLuu $saoLuu -Ref $ref | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Khong chuyen duoc file trung ten voi ban moi." }
        $daChuyen = $true
        git merge --ff-only $ref | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Khong cap nhat duoc ma nguon, ly do o dong loi git ngay tren." }
        $xong = $true
    } finally {
        foreach ($f in $trung) {
            if (-not $xong -or $f -eq $ini) {
                $luu = Join-Path $tam (Split-Path -Leaf $f)
                if (Test-Path -LiteralPath $luu) { Copy-Item -LiteralPath $luu -Destination (Join-Path $gitRoot $f) -Force -ErrorAction Continue }
            }
        }
        if (-not $xong -and $daChuyen) {
            powershell -NoProfile -ExecutionPolicy Bypass -File $chuyen -Root $gitRoot -SaoLuu $saoLuu -TraLai | Out-Host
        }
        Remove-Item -LiteralPath $tam -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Find-GitRoot([string]$startDir) {
    $d = $startDir
    for ($i = 0; $i -lt 3; $i++) {
        if (Test-Path (Join-Path $d ".git")) { return $d }
        $parent = Split-Path -Parent $d
        if (-not $parent -or $parent -eq $d) { break }
        $d = $parent
    }
    return $null
}

function Invoke-BuildFromSource([string]$autoDir, [string]$targetOutDir, [string]$sourceUpdateBat, [string]$sourceUpdatePs1, [string]$sourceExampleIni) {
    $buildAuto = Join-Path $autoDir "Build_Auto.bat"
    $buildStandalone = Join-Path $autoDir "Build_Standalone.bat"

    # Neu may co san C++ Build Tools (vcvars32.bat) thi build lai Core.dll truoc
    $hasVc = $false
    foreach ($w in @(
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe",
        "${env:ProgramFiles}\Microsoft Visual Studio\Installer\vswhere.exe"
    )) {
        if (Test-Path $w) {
            try {
                $inst = & $w -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
                if ($inst -and (Test-Path (Join-Path $inst "VC\Auxiliary\Build\vcvars32.bat"))) { $hasVc = $true }
            } catch {}
        }
    }
    if (-not $hasVc) {
        foreach ($r in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
            foreach ($y in @("2022", "2019", "2017")) {
                foreach ($e in @("BuildTools", "Community", "Professional", "Enterprise")) {
                    if ($r -and (Test-Path (Join-Path $r "Microsoft Visual Studio\$y\$e\VC\Auxiliary\Build\vcvars32.bat"))) {
                        $hasVc = $true
                    }
                }
            }
        }
    }

    if ($hasVc -and (Test-Path $buildAuto)) {
        Write-Host "[*] Phat hien Visual Studio C++ Tools -> dang build lai Core.dll / Gui..." -ForegroundColor Cyan
        cmd /c "echo. | `"$buildAuto`""
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[CANH BAO] Build_Auto.bat loi, thu dung KL3DAuto.Core.dll co san trong ban tai ve." -ForegroundColor Yellow
        }
    } else {
        Write-Host "[INFO] Khong co Visual Studio C++ Tools -> dung KL3DAuto.Core.dll co san & chi build lai C# + Lua." -ForegroundColor Gray
    }

    if (-not (Test-Path $buildStandalone)) {
        throw "Khong tim thay Build_Standalone.bat tai: $buildStandalone"
    }

    Write-Host "[*] Dang build file doc lap LinhNXAuto.exe..." -ForegroundColor Cyan
    cmd /c "echo. | `"$buildStandalone`""
    if ($LASTEXITCODE -ne 0) {
        throw "Build_Standalone.bat that bai (ma loi $LASTEXITCODE)."
    }

    $builtExe = Join-Path (Split-Path -Parent $autoDir) "Release\LinhNXAuto.exe"
    if (-not (Test-Path $builtExe)) {
        throw "Khong tim thay file sau build: $builtExe"
    }

    $destExe = Join-Path $targetOutDir "LinhNXAuto.exe"
    $destPrev = Join-Path $targetOutDir "LinhNXAuto.prev.exe"

    # Sao luu ban cu va chep ban moi neu dang build o thu muc tam
    if (([System.IO.Path]::GetFullPath($builtExe)).ToLowerInvariant() -ne ([System.IO.Path]::GetFullPath($destExe)).ToLowerInvariant()) {
        if (Stop-LinhNXAuto $destExe) { $script:wasRunning = $true }
        if (Test-Path $destExe) {
            Copy-Item -Path $destExe -Destination $destPrev -Force
        }
        Copy-Item -Path $builtExe -Destination $destExe -Force
    }

    # Neu thu muc dich co file KL3DAuto.Core.dll roi (khong phai thu muc dev Auto\bin), cap nhat luon de tranh Auto nap Core cu
    $strayCore = Join-Path $targetOutDir "KL3DAuto.Core.dll"
    $newCore = Join-Path $autoDir "bin\KL3DAuto.Core.dll"
    if ((Test-Path -LiteralPath $strayCore) -and (Test-Path -LiteralPath $newCore)) {
        if ([IO.Path]::GetFullPath($strayCore).ToLowerInvariant() -ne [IO.Path]::GetFullPath($newCore).ToLowerInvariant()) {
            try {
                Copy-Item -LiteralPath $newCore -Destination $strayCore -Force
                Write-Host "[INFO] Da cap nhat file KL3DAuto.Core.dll nam canh LinhNXAuto.exe." -ForegroundColor Yellow
            } catch {
                Write-Host "[CANH BAO] Khong ghi de duoc KL3DAuto.Core.dll canh LinhNXAuto.exe (game dang mo). Hay tat han game va xoa file KL3DAuto.Core.dll roi trong thu muc nay!" -ForegroundColor Red
            }
        }
    }

    # Cap nhat luon file update trong thu muc dich
    Copy-NeuKhac $sourceUpdateBat (Join-Path $targetOutDir "Update_LinhNXAuto.bat")
    Copy-NeuKhac $sourceUpdatePs1 (Join-Path $targetOutDir "Update_LinhNXAuto.ps1")
    Copy-NeuKhac $sourceExampleIni (Join-Path $targetOutDir "update_config.example.ini")
}

$AppDir = [System.IO.Path]::GetFullPath($AppDir)
$cfgPath = Join-Path $AppDir "update_config.ini"
$verPath = Join-Path $AppDir "version.txt"
$cfg = Read-IniConfig $cfgPath
$localVer = if (Test-Path $verPath) { (Get-Content $verPath -Raw).Trim() } else { "" }

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "         CAP NHAT & TU BUILD LINHNXAUTO" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "Thu muc dich : $AppDir"
Write-Host "Repo         : $($cfg['Repo']) ($($cfg['Branch']))"
Write-Host ""

$script:wasRunning = $false
$gitRoot = Find-GitRoot $AppDir

function Start-LinhNXAutoIfNeeded {
    if ($cfg["AutoStart"] -eq "1" -and $script:wasRunning) {
        $exe = Join-Path $AppDir "LinhNXAuto.exe"
        if (Test-Path -LiteralPath $exe) {
            Write-Host "[*] Dang mo lai LinhNXAuto.exe..." -ForegroundColor Cyan
            Start-Process -FilePath $exe -WorkingDirectory $AppDir
        }
    }
}

try {
# ---------------------------------------------------------------------------
# CHE DO 1: Co DirectZipUrl (khong can login GitHub, khong can token)
# ---------------------------------------------------------------------------
if ($cfg["DirectZipUrl"]) {
    Write-Host "[1/3] Dang tai ban moi tu DirectZipUrl (khong can GitHub)..." -ForegroundColor Green
    if ($CheckOnly) {
        Write-Host "[CHE DO THU] Se tai tu: $($cfg['DirectZipUrl'])"
        exit 0
    }
    $tmpRoot = Join-Path $env:TEMP ("lnx_upd_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmpRoot -Force | Out-Null
    try {
        $zipPath = Join-Path $tmpRoot "src.zip"
        $headers = @{ "User-Agent" = "LinhNXAuto-Updater" }
        if ($cfg["Token"]) { $headers["Authorization"] = "Bearer $($cfg['Token'])" }
        Invoke-WebRequest -Uri $cfg["DirectZipUrl"] -Headers $headers -OutFile $zipPath -UseBasicParsing

        Write-Host "[2/3] Dang giai nen va kiem tra ma nguon..." -ForegroundColor Green
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $extractDir = Join-Path $tmpRoot "ext"
        [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)

        $autoDir = Get-ChildItem -Path $extractDir -Recurse -Directory -Filter "Auto" |
            Where-Object { Test-Path (Join-Path $_.FullName "Build_Standalone.bat") } |
            Select-Object -First 1 -ExpandProperty FullName
        if (-not $autoDir) {
            throw "File zip khong chua thu muc Auto\Build_Standalone.bat hop le."
        }

        Write-Host "[3/3] Dang build ban moi..." -ForegroundColor Green
        Invoke-BuildFromSource $autoDir $AppDir `
            (Join-Path $autoDir "Update_LinhNXAuto.bat") `
            (Join-Path $autoDir "Update_LinhNXAuto.ps1") `
            (Join-Path $autoDir "update_config.example.ini")

        Set-Content -Path $verPath -Value ("direct:" + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")) -Encoding UTF8
        Write-Host "[OK] Cap nhat va build thanh cong!" -ForegroundColor Green
    } finally {
        Remove-Item -Path $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
# ---------------------------------------------------------------------------
# CHE DO 2: Co Token GitHub (Fine-grained Read-only) -> KHONG can login GitHub
# ---------------------------------------------------------------------------
elseif ($cfg["Token"]) {
    Write-Host "[1/3] Dang kiem tra phien ban moi tren GitHub (bang Token chi doc)..." -ForegroundColor Green
    $repo = $cfg["Repo"]
    $branch = $cfg["Branch"]
    $headers = @{
        "Authorization"        = "Bearer $($cfg['Token'])"
        "User-Agent"           = "LinhNXAuto-Updater"
        "Accept"               = "application/vnd.github+json"
        "X-GitHub-Api-Version" = "2022-11-28"
    }
    $commitUrl = "https://api.github.com/repos/$repo/commits/$branch"
    $resp = Invoke-RestMethod -Uri $commitUrl -Headers $headers -UseBasicParsing
    $remoteSha = [string]$resp.sha
    $shortRemote = if ($remoteSha.Length -ge 7) { $remoteSha.Substring(0, 7) } else { $remoteSha }
    $commitMsg = ([string]$resp.commit.message).Split("`n")[0]

    Write-Host "Ban tren GitHub : $shortRemote - $commitMsg"
    if ($localVer) { Write-Host "Ban dang co     : $localVer" }

    if (-not $Force -and $localVer -eq $remoteSha -and (Test-Path (Join-Path $AppDir "LinhNXAuto.exe"))) {
        Write-Host "[OK] Ban dang dung da la ban moi nhat ($shortRemote). Dung /force de build lai." -ForegroundColor Green
        exit 0
    }
    if ($CheckOnly) {
        Write-Host "[CHE DO THU] Co ban cap nhat moi ($shortRemote). Bo /thu de tai va build." -ForegroundColor Yellow
        exit 0
    }

    $tmpRoot = Join-Path $env:TEMP ("lnx_upd_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmpRoot -Force | Out-Null
    try {
        $zipUrl = "https://api.github.com/repos/$repo/zipball/$branch"
        $zipPath = Join-Path $tmpRoot "src.zip"
        Write-Host "[2/3] Dang tai ma nguon moi ($shortRemote)..." -ForegroundColor Green
        Invoke-WebRequest -Uri $zipUrl -Headers $headers -OutFile $zipPath -UseBasicParsing

        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $extractDir = Join-Path $tmpRoot "ext"
        [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $extractDir)

        $autoDir = Get-ChildItem -Path $extractDir -Recurse -Directory -Filter "Auto" |
            Where-Object { Test-Path (Join-Path $_.FullName "Build_Standalone.bat") } |
            Select-Object -First 1 -ExpandProperty FullName
        if (-not $autoDir) {
            throw "Khong tim thay thu muc Auto\Build_Standalone.bat trong goi tai ve."
        }

        Write-Host "[3/3] Dang build ban moi..." -ForegroundColor Green
        Invoke-BuildFromSource $autoDir $AppDir `
            (Join-Path $autoDir "Update_LinhNXAuto.bat") `
            (Join-Path $autoDir "Update_LinhNXAuto.ps1") `
            (Join-Path $autoDir "update_config.example.ini")

        Set-Content -Path $verPath -Value $remoteSha -Encoding UTF8
        Write-Host "[OK] Cap nhat thanh cong len ban $shortRemote!" -ForegroundColor Green
    } finally {
        Remove-Item -Path $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
# ---------------------------------------------------------------------------
# CHE DO 3: Dang nam trong kho Git cuc bo -> dung git pull + build standalone
# ---------------------------------------------------------------------------
elseif ($gitRoot -and (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "[1/3] Dang kiem tra ban moi qua Git ($gitRoot)..." -ForegroundColor Green
    Push-Location $gitRoot
    try {
        $branch = $cfg["Branch"]
        git fetch origin $branch
        if ($LASTEXITCODE -ne 0) {
            throw "Khong ket noi duoc GitHub (git fetch loi). Neu khong muon login GitHub, hay cau hinh Token hoac DirectZipUrl trong update_config.ini."
        }
        $oldHead = (git rev-parse HEAD).Trim()
        $newHead = (git rev-parse "origin/$branch").Trim()
        $behind = [int](git rev-list --count "HEAD..origin/$branch").Trim()

        $destExe = Join-Path $AppDir "LinhNXAuto.exe"
        if ($behind -eq 0 -and -not $Force) {
            Write-Host "[OK] Ma nguon da la ban moi nhat ($($oldHead.Substring(0,7)))." -ForegroundColor Green
            if ($CheckOnly) { exit 0 }
        } else {
            Write-Host "Co $behind ban cap nhat moi:" -ForegroundColor Yellow
            git log --oneline "HEAD..origin/$branch"
            if ($CheckOnly) {
                Write-Host "[CHE DO THU] Khong thay doi gi." -ForegroundColor Yellow
                exit 0
            }
            if (Stop-LinhNXAuto $destExe) { $script:wasRunning = $true }
            Update-GitRepo $gitRoot $branch
        }

        $autoDir = Join-Path $gitRoot "Auto"
        if (Stop-LinhNXAuto $destExe) { $script:wasRunning = $true }
        Write-Host "[2/3] Dang build ban moi..." -ForegroundColor Green
        Invoke-BuildFromSource $autoDir $AppDir `
            (Join-Path $autoDir "Update_LinhNXAuto.bat") `
            (Join-Path $autoDir "Update_LinhNXAuto.ps1") `
            (Join-Path $autoDir "update_config.example.ini")

        $nowHead = (git rev-parse HEAD).Trim()
        Set-Content -Path $verPath -Value $nowHead -Encoding UTF8
        Write-Host "[3/3] [OK] Hoan tat! Phien ban: $($nowHead.Substring(0,7))" -ForegroundColor Green
    } finally {
        Pop-Location
    }
}
else {
    Write-Host "[LOI] Chua co cau hinh cap nhat!" -ForegroundColor Red
    Write-Host "Repo '$($cfg['Repo'])' dang o che do Private, nen de tu tai khong can dang nhap GitHub, hay:" -ForegroundColor Yellow
    Write-Host "  1. Doi ten 'update_config.example.ini' thanh 'update_config.ini'" -ForegroundColor White
    Write-Host "  2. Dien 'Token=' (Fine-grained PAT chi quyen Contents: Read-only cho dung repo nay)" -ForegroundColor White
    Write-Host "     HOAC dien 'DirectZipUrl=' (link tai truc tiep file .zip tu VPS / R2 / Google Drive / Public Repo)." -ForegroundColor White
    exit 1
}
} catch {
    $msg = $_.Exception.Message
    if (-not $msg) { $msg = [string]$_ }
    if ($cfg["Token"] -and $msg) { $msg = $msg.Replace($cfg["Token"], "***") }
    Write-Host "[LOI] $msg" -ForegroundColor Red
    Start-LinhNXAutoIfNeeded
    exit 1
}

Start-LinhNXAutoIfNeeded
exit 0
