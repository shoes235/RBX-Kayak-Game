# Input filenames are stable ShopCatalog IDs. Keep the emitted mapping with the published sheet.
param(
    [Parameter(Mandatory)][string]$InputDirectory,
    [Parameter(Mandatory)][string]$OutputPng,
    [ValidateRange(64, 512)][int]$TileSize = 256
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$files = @(Get-ChildItem -LiteralPath $InputDirectory -Filter '*.png' -File | Sort-Object Name)
if (!$files.Count) { throw 'No product images found' }
if (Test-Path -LiteralPath $OutputPng) { throw 'Choose a new output filename' }
$columns = [int][Math]::Ceiling([Math]::Sqrt($files.Count))
if ($columns * $TileSize -gt 1024) { throw 'Split this batch so the atlas fits 1024 x 1024' }
$sheet = [Drawing.Bitmap]::new($columns * $TileSize, $columns * $TileSize)
$graphics = [Drawing.Graphics]::FromImage($sheet)
try {
    $graphics.InterpolationMode = 'HighQualityBicubic'
    for ($index = 0; $index -lt $files.Count; $index++) {
        $file = $files[$index]
        if ($file.BaseName -cnotmatch '^[A-Za-z0-9_]+$') { throw "Invalid product ID $($file.BaseName)" }
        $image = [Drawing.Bitmap]::new($file.FullName)
        try {
            if ($image.Width -ne $image.Height) { throw "Expected a square product image: $file" }
            $x = ($index % $columns) * $TileSize
            $y = [int][Math]::Floor($index / $columns) * $TileSize
            $graphics.DrawImage($image, [Drawing.Rectangle]::new($x, $y, $TileSize, $TileSize))
        } finally { $image.Dispose() }
    }
    $sheet.Save($OutputPng, [Drawing.Imaging.ImageFormat]::Png)
    [pscustomobject]@{Columns=$columns; TileSize=$TileSize; ProductIds=@($files.BaseName)} | ConvertTo-Json
} finally {
    $graphics.Dispose()
    $sheet.Dispose()
}
