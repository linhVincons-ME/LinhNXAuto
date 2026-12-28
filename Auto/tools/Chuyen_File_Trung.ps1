# Dung chung cho Update_Auto.bat va Update_LinhNXAuto.ps1 (UPD-01).
# File tren may chua nam trong git ma ban moi cung co se lam "git pull" dung lai.
# Script chuyen cac file do sang thu muc sao luu, khong xoa gi.
#   -TraLai : chuyen nguoc file tu thu muc sao luu ve cho cu (khi pull that bai).
# Ma thoat: 0 = xong, 1 = loi (da tra lai file da chuyen).
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][string]$SaoLuu,
    [string]$Ref = "origin/main",
    [switch]$TraLai
)
$ErrorActionPreference = "Stop"

function Move-VeCho([string]$goc, [string]$dich) {
    if (-not (Test-Path -LiteralPath $goc)) { return }
    Get-ChildItem -LiteralPath $goc -Recurse -File -Force | ForEach-Object {
        $rel = $_.FullName.Substring($goc.Length).TrimStart('\')
        $den = Join-Path $dich $rel
        if (-not (Test-Path -LiteralPath $den)) {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $den) | Out-Null
            Move-Item -LiteralPath $_.FullName -Destination $den
        }
    }
}

try {
    $Root = [IO.Path]::GetFullPath($Root).TrimEnd('\')
    $SaoLuu = [IO.Path]::GetFullPath($SaoLuu).TrimEnd('\')
    if ($TraLai) { Move-VeCho $SaoLuu $Root; exit 0 }

    [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false)
    $them = @(git -C $Root -c core.quotepath=off diff --name-only --no-renames --diff-filter=A HEAD $Ref)
    if ($LASTEXITCODE -ne 0) { throw "git diff loi." }
    $so = 0
    foreach ($f in $them) {
        $rel = $f.Replace('/', '\')
        $src = Join-Path $Root $rel
        if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { continue }
        $den = Join-Path $SaoLuu $rel
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $den) | Out-Null
        Move-Item -LiteralPath $src -Destination $den
        Write-Host "    $f"
        $so++
    }
    if ($so -gt 0) { Write-Host "    Da chuyen $so file trung ten vao: $SaoLuu" }
    exit 0
} catch {
    Write-Host "[LOI] Khong chuyen duoc file trung ten: $($_.Exception.Message)"
    if (-not $TraLai) { try { Move-VeCho $SaoLuu $Root } catch {} }
    exit 1
}
