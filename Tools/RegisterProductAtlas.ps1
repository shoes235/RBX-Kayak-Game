# Register the ordered, published atlas produced by the image packing step.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[1-9][0-9]*$')][string]$AssetId,
    [Parameter(Mandatory)][string]$LayoutJson,
    [string]$ProductArt = (Join-Path $PSScriptRoot '../Source/ProductArt.luau')
)
$ErrorActionPreference = 'Stop'
$layout = Get-Content -Raw -LiteralPath $LayoutJson | ConvertFrom-Json
$columns = [int]$layout.Columns
$tile = [int]$layout.TileSize
$ids = @($layout.ProductIds)
if ($columns -lt 1 -or $tile -lt 1 -or $columns * $tile -gt 1024 -or
    !$ids.Count -or [Math]::Ceiling($ids.Count / $columns) * $tile -gt 1024) {
    throw 'Invalid atlas dimensions or number of product IDs'
}
foreach ($id in $ids) {
    if ($id -cnotmatch '^[A-Za-z0-9_]+$') { throw "Invalid product ID $id" }
}
if (@($ids | Sort-Object -Unique).Count -ne $ids.Count) { throw 'Duplicate ID in layout' }
$path = (Resolve-Path -LiteralPath $ProductArt).Path
$source = [IO.File]::ReadAllText($path)
$newLine = if ($source.Contains("`r`n")) { "`r`n" } else { "`n" }
$list = ($ids | ForEach-Object { '"' + $_ + '"' }) -join ', '
$entry = 'atlas("{0}", {1}, {2}, {{{3}}})' -f $AssetId,$columns,$tile,$list
if ($source.Contains($entry)) { return }
foreach ($id in $ids) {
    if ($source.Contains('"' + $id + '"')) { throw "Existing mapping for $id. Review replacement separately." }
}
if ($source.Contains('atlas("' + $AssetId + '"')) { throw 'Asset already registered with a different layout' }
$tail = [regex]::new('(?m)^return art\s*\z')
if (!$tail.IsMatch($source)) { throw 'Missing ProductArt return statement' }
$next = $tail.Replace($source, $entry + $newLine + 'return art' + $newLine)
[IO.File]::WriteAllText($path, $next, [Text.UTF8Encoding]::new($false))
