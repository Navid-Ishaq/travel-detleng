$ErrorActionPreference='Stop'
$root=Join-Path (Get-Location).Path 'public-slideshow'
if(!(Test-Path $root)){throw 'Public slideshow folder missing'}
$groups=@(Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name | ForEach-Object {
 $g=$_; $images=@(Get-ChildItem -LiteralPath $g.FullName -File | Where-Object {$_.Extension -match '^\.(jpg|jpeg|png|webp|gif|bmp)$'} | Sort-Object Name | ForEach-Object { @{name=$_.Name;url=('public-slideshow/'+[Uri]::EscapeDataString($g.Name)+'/'+[Uri]::EscapeDataString($_.Name))} }); if($images.Count){@{name=$g.Name;images=$images}}
})
[IO.File]::WriteAllText((Join-Path $root 'groups.json'),(ConvertTo-Json -InputObject $groups -Depth 6),(New-Object System.Text.UTF8Encoding($false)))
Write-Host 'Public sample groups refreshed. Review files before Git push.' -ForegroundColor Green
