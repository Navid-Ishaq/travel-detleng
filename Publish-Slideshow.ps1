# Run from the repository root. Uploads images to private Supabase Storage, never Git.
$ErrorActionPreference='Stop'
$root=(Get-Location).Path
$folder=Join-Path $root 'Content\images'
if(!(Test-Path -LiteralPath $folder -PathType Container)){throw 'Content/images folder not found.'}
$tracked=@(git ls-files)
if($LASTEXITCODE -ne 0){throw 'Run from the TRAVEL Git repository.'}
if(@($tracked|Where-Object{$_ -match '(?i)^Content/images/'}).Count){throw 'Private folder is tracked by Git. Stop and review repository exposure.'}
git check-ignore -q -- 'Content/images/Group 1/test.jpg'
if($LASTEXITCODE -ne 0){throw 'Private folder is not ignored by Git. Install the patch first.'}
$base='https://juwvsckgbutlydzspxjj.supabase.co'
$config=[IO.File]::ReadAllText((Join-Path $root 'js\config.js'))
$m=[regex]::Match($config,'(?i)["'']?publishableKey["'']?\s*:\s*["'']([^"'']+)["'']')
$key=if($m.Success){$m.Groups[1].Value}else{Read-Host 'Supabase publishable or legacy anon key (NOT secret/service_role)'}
if($key -match '^sb_secret_' -or !$key){throw 'Use only a publishable or legacy anon key.'}
if($key.StartsWith('eyJ')){ $payload=$key.Split('.')[1].Replace('-','+').Replace('_','/');while($payload.Length%4){$payload+='='};$claims=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload))|ConvertFrom-Json;if($claims.role -ne 'anon'){throw 'Only an anon JWT is permitted.'} }elseif(!$key.StartsWith('sb_publishable_')){throw 'Invalid publishable key format.'}
$cred=Get-Credential -UserName 'info@detleng.com' -Message 'TRAVEL Admin login for private photo publishing'
if(!$cred){throw 'Cancelled.'}
$headers=@{apikey=$key;Origin='https://travel.detleng.com'}
$auth=$null
function Encode-Name([string]$name){[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($name)).TrimEnd('=').Replace('+','-').Replace('/','_')}
$mime=@{'.jpg'='image/jpeg';'.jpeg'='image/jpeg';'.png'='image/png';'.webp'='image/webp';'.gif'='image/gif';'.bmp'='image/bmp'}
try{
 $body=@{email=$cred.UserName;password=$cred.GetNetworkCredential().Password}|ConvertTo-Json -Compress
 try{$auth=Invoke-RestMethod -Uri "$base/auth/v1/token?grant_type=password" -Method Post -Headers $headers -ContentType 'application/json' -Body $body}finally{$body=$null;$cred=$null}
 $headers.Authorization='Bearer '+$auth.access_token
 $p=Invoke-RestMethod -Uri "$base/functions/v1/travel-auth" -Method Post -Headers $headers -ContentType 'application/json' -Body '{"action":"my_profile"}'
 if($p.role -ne 'admin' -or !$p.family_id){throw 'Only an approved TRAVEL admin can publish photos.'}
 $family=[guid]::Parse($p.family_id).ToString()
 $headers['x-upsert']='true';$headers['Cache-Control']='max-age=0';$count=0
 foreach($group in @(Get-ChildItem -LiteralPath $folder -Directory | Sort-Object Name)){
  if($group.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked directories are not supported.'}
  $g='g-'+(Encode-Name $group.Name)
  foreach($file in @(Get-ChildItem -LiteralPath $group.FullName -File|Sort-Object Name)){
   $ext=$file.Extension.ToLowerInvariant();if(!$mime.ContainsKey($ext)){continue}
   if($file.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked files are not supported.'}
   if($file.Length -gt 20971520){throw ('Image exceeds 20 MB: '+$file.Name)}
   $name='f-'+(Encode-Name $file.Name)+$ext
   $uri="$base/storage/v1/object/travel-family-slides-v174/$family/$g/$name"
   if([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() -gt ([long]$auth.expires_at-120)){
    $refresh=@{refresh_token=$auth.refresh_token}|ConvertTo-Json -Compress
    $auth=Invoke-RestMethod -Uri "$base/auth/v1/token?grant_type=refresh_token" -Method Post -Headers @{apikey=$key} -ContentType 'application/json' -Body $refresh
    $headers.Authorization='Bearer '+$auth.access_token
   }
   Invoke-WebRequest -UseBasicParsing -Uri $uri -Method Post -Headers $headers -ContentType $mime[$ext] -InFile $file.FullName | Out-Null
   $count++;Write-Host ('Uploaded: '+$group.Name+' / '+$file.Name)
  }
 }
 Write-Host "$count images uploaded to private storage. Refresh Slideshow groups in TRAVEL." -ForegroundColor Green
}finally{if($auth){try{Invoke-RestMethod -Uri "$base/auth/v1/logout?scope=local" -Method Post -Headers @{apikey=$key;Authorization=('Bearer '+$auth.access_token)}|Out-Null}catch{}}$auth=$null;$headers=$null;$key=$null}
