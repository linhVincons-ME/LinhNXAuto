# Tạo logo LinhNXAuto (thiết kế riêng): ô vuông bo góc nền xanh đêm -> ngọc, chữ "LN" trắng,
# một thanh kiếm vàng chéo phía sau. Xuất:
#   src\LinhNXAuto.ico   (16, 24, 32, 48, 64, 128, 256 - dạng PNG trong ICO)
#   src\LinhNXAuto.png   (ảnh gốc 512 px)
#   bin\LinhNXAuto_logo.png (ảnh xem trước 256 px)
# Chạy: powershell -ExecutionPolicy Bypass -File tools\make_logo.ps1
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot

function New-RoundRect([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function Draw-Logo([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.Clear([System.Drawing.Color]::Transparent)
    $s = [single]$size
    $m = [Math]::Max(0.5, $s * 0.03)

    # Nền bo góc + viền vàng mảnh
    $bg = New-RoundRect $m $m ($s - 2 * $m) ($s - 2 * $m) ($s * 0.2)
    $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF($s, $s)),
        [System.Drawing.Color]::FromArgb(255, 18, 24, 64), [System.Drawing.Color]::FromArgb(255, 0, 128, 128))
    $g.FillPath($br, $bg)
    $gold = [System.Drawing.Color]::FromArgb(255, 255, 196, 48)
    if ($size -ge 32) {
        $pen = New-Object System.Drawing.Pen($gold, [single]([Math]::Max(1, $s * 0.025)))
        $g.DrawPath($pen, $bg)
    }

    # Kiếm chéo: mũi ở góc trên phải, chuôi ở góc dưới trái
    $state = $g.Save()
    $g.TranslateTransform($s / 2, $s / 2)
    $g.RotateTransform(45)
    $L = $s * 0.78; $bw = [Math]::Max(1.5, $s * 0.07)
    $blade = New-Object System.Drawing.Drawing2D.GraphicsPath
    $tipY = -$L / 2; $guardY = $L * 0.22
    $blade.AddPolygon(@(
        (New-Object System.Drawing.PointF(0, $tipY)),
        (New-Object System.Drawing.PointF(($bw / 2), ($tipY + $bw))),
        (New-Object System.Drawing.PointF(($bw / 2), $guardY)),
        (New-Object System.Drawing.PointF((-$bw / 2), $guardY)),
        (New-Object System.Drawing.PointF((-$bw / 2), ($tipY + $bw)))))
    $bladeBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(235, 230, 240, 255))
    $g.FillPath($bladeBrush, $blade)
    $goldBrush = New-Object System.Drawing.SolidBrush($gold)
    $gw = $s * 0.30; $gh = [Math]::Max(1.5, $s * 0.055)
    $g.FillRectangle($goldBrush, (-$gw / 2), $guardY, $gw, $gh)
    $hw = [Math]::Max(1.2, $s * 0.045)
    $g.FillRectangle($goldBrush, (-$hw / 2), ($guardY + $gh), $hw, ($L * 0.16))
    $pr = [Math]::Max(1.2, $s * 0.05)
    $g.FillEllipse($goldBrush, (-$pr), ($guardY + $gh + $L * 0.16 - $pr * 0.3), ($pr * 2), ($pr * 2))
    $g.Restore($state)

    # Chữ
    $txt = if ($size -ge 32) { "LN" } else { "L" }
    $fs = if ($size -ge 32) { $s * 0.42 } else { $s * 0.62 }
    $font = New-Object System.Drawing.Font("Segoe UI", [single]$fs, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $rect = New-Object System.Drawing.RectangleF(0, ($s * 0.02), $s, $s)
    if ($size -ge 24) {
        $shadow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(150, 0, 0, 0))
        $off = [Math]::Max(1, $s * 0.02)
        $g.DrawString($txt, $font, $shadow, (New-Object System.Drawing.RectangleF($off, ($s * 0.02 + $off), $s, $s)), $sf)
    }
    $g.DrawString($txt, $font, [System.Drawing.Brushes]::White, $rect, $sf)
    $g.Dispose()
    return $bmp
}

function Get-PngBytes($bmp) {
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    return , $ms.ToArray()
}

$sizes = 16, 24, 32, 48, 64, 128, 256
$pngs = @()
foreach ($sz in $sizes) { $b = Draw-Logo $sz; $pngs += , (Get-PngBytes $b); $b.Dispose() }

$icoPath = Join-Path $root "src\LinhNXAuto.ico"
$fsIco = [System.IO.File]::Create($icoPath)
$w = New-Object System.IO.BinaryWriter($fsIco)
$w.Write([UInt16]0); $w.Write([UInt16]1); $w.Write([UInt16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $d = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }
    $w.Write([byte]$d); $w.Write([byte]$d); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([UInt16]1); $w.Write([UInt16]32)
    $w.Write([UInt32]$pngs[$i].Length); $w.Write([UInt32]$offset)
    $offset += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
$w.Close()

$big = Draw-Logo 512
$big.Save((Join-Path $root "src\LinhNXAuto.png"), [System.Drawing.Imaging.ImageFormat]::Png); $big.Dispose()
$prev = Draw-Logo 256
$prev.Save((Join-Path $root "bin\LinhNXAuto_logo.png"), [System.Drawing.Imaging.ImageFormat]::Png); $prev.Dispose()
"OK $icoPath"
