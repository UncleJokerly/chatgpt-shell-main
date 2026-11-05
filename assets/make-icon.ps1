# 生成 chatgpt-shell 的应用图标（1024x1024 PNG）。
# 图形直接取自 assets/chatgpt-mark.png（官方 ChatGPT “结”标识，黑字白底 282x320）：
# 按亮度反相当作 alpha 通道，重涂成白色，再居中叠到 OpenAI 绿渐变的圆角方块上。
#
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File assets/make-icon.ps1
#   产出 assets/icon-source.png，随后交给 `npm run icon` 切成各平台尺寸。
#
# 说明：
# - 不用 AI 生图：生成图右下角带水印，缩到 16x16 托盘图标后很脏。
# - 官方标识是 OpenAI 商标，本机自用没问题；若要公开分发安装包请先换成自绘图形。
# - 想改成“白底黑结”的官方配色，把 $BgTop/$BgBottom 换成白色、并把 $Invert 置 $true。

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$Size = 1024
$Mark = Join-Path $PSScriptRoot 'chatgpt-mark.png'
$Out = Join-Path $PSScriptRoot 'icon-source.png'
$GlyphRatio = 0.72   # 结形占画布的比例，太小在 16x16 托盘里会糊
$Invert = $true      # true = 深色图形（官方配色：白底黑结）；false = 白色图形（配深色底）

# 黑白配色：底色就是纯白（两端相同，渐变退化成平涂）。想回到绿底白结：
#   $Invert = $false; $BgTop = FromArgb(255,8,84,64); $BgBottom = FromArgb(255,35,205,154)
$BgTop = [System.Drawing.Color]::White
$BgBottom = [System.Drawing.Color]::White
# 白底在浅色任务栏 / 开始菜单上会“化掉”，描一圈极淡的灰边把方块轮廓留住。设 0 关闭。
$BorderWidth = 16

function New-RoundedPath([double]$X, [double]$Y, [double]$W, [double]$H, [double]$R) {
    $d = $R * 2
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc($X, $Y, $d, $d, 180, 90)
    $p.AddArc($X + $W - $d, $Y, $d, $d, 270, 90)
    $p.AddArc($X + $W - $d, $Y + $H - $d, $d, $d, 0, 90)
    $p.AddArc($X, $Y + $H - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function Get-Luma([System.Drawing.Color]$C) {
    return (0.299 * $C.R + 0.587 * $C.G + 0.114 * $C.B)
}

# ---------- 1) 读源图，求暗色像素包围盒（源图是白底黑形，留白不均，必须裁紧再居中） ----------
$SrcMark = New-Object System.Drawing.Bitmap $Mark
$minX = $SrcMark.Width; $minY = $SrcMark.Height; $maxX = -1; $maxY = -1
for ($y = 0; $y -lt $SrcMark.Height; $y++) {
    for ($x = 0; $x -lt $SrcMark.Width; $x++) {
        if ((Get-Luma $SrcMark.GetPixel($x, $y)) -lt 200) {
            if ($x -lt $minX) { $minX = $x }
            if ($x -gt $maxX) { $maxX = $x }
            if ($y -lt $minY) { $minY = $y }
            if ($y -gt $maxY) { $maxY = $y }
        }
    }
}
if ($maxX -lt 0) { throw "chatgpt-mark.png 里找不到深色图形" }
$bw = $maxX - $minX + 1
$bh = $maxY - $minY + 1
Write-Host ("mark bbox: x={0} y={1} w={2} h={3}" -f $minX, $minY, $bw, $bh)

# ---------- 2) 反相成 alpha，重涂成单色图形 ----------
$Glyph = New-Object System.Drawing.Bitmap($bw, $bh, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $bh; $y++) {
    for ($x = 0; $x -lt $bw; $x++) {
        $lum = Get-Luma $SrcMark.GetPixel($x + $minX, $y + $minY)
        $a = [int][Math]::Max(0, [Math]::Min(255, 255 - $lum))
        if ($Invert) {
            $Glyph.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($a, 0, 0, 0))
        } else {
            $Glyph.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($a, 255, 255, 255))
        }
    }
}
$SrcMark.Dispose()

# ---------- 3) 画布：绿渐变圆角底 + 居中图形 ----------
$Bmp = New-Object System.Drawing.Bitmap($Size, $Size)
$G = [System.Drawing.Graphics]::FromImage($Bmp)
$G.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$G.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$G.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$G.Clear([System.Drawing.Color]::Transparent)

$Rect = New-Object System.Drawing.RectangleF(0, 0, $Size, $Size)
$Brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $Rect, $BgTop, $BgBottom, [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal)
$Base = New-RoundedPath 0 0 $Size $Size 232
$G.FillPath($Brush, $Base)

if ($BorderWidth -gt 0) {
    $Pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 226, 226, 226), [single]$BorderWidth)
    $half = $BorderWidth / 2.0
    $BorderPath = New-RoundedPath $half $half ($Size - $BorderWidth) ($Size - $BorderWidth) (232 - $half)
    $G.DrawPath($Pen, $BorderPath)
    $Pen.Dispose()
    $BorderPath.Dispose()
}

$target = $Size * $GlyphRatio
$scale = [Math]::Min($target / $bw, $target / $bh)
$dw = $bw * $scale
$dh = $bh * $scale
$dx = ($Size - $dw) / 2.0
$dy = ($Size - $dh) / 2.0
$G.DrawImage($Glyph, [single]$dx, [single]$dy, [single]$dw, [single]$dh)

$Glyph.Dispose()
$Base.Dispose()
$G.Dispose()
$Bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$Bmp.Dispose()

Write-Host "icon written: $Out"
