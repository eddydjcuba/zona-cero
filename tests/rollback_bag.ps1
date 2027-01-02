param([Parameter(Mandatory)][string]$Godot,[int]$Port=43850)
$ErrorActionPreference="Stop"
if ($Port -lt 34000 -or $Port -gt 48997) {throw "Puerto fuera de rango"}
$game=(Resolve-Path "$PSScriptRoot/..").Path
$base=New-Item -ItemType Directory -Path "$env:TEMP/zc08-$([guid]::NewGuid().ToString('N'))/rollback07"
$old=New-Item -ItemType Directory -Path "$base/old"
New-Item -ItemType File -Path "$base/SYNTHETIC" | Out-Null
git -C $game archive --format=zip --output="$base/old.zip" 41a7208f0e074c0efb56884402ab159577d215fd -- "*.gd" project.godot
if ($LASTEXITCODE) {throw "Falta la revisión ZC-07"}
Expand-Archive -LiteralPath "$base/old.zip" -DestinationPath $old.FullName
& $Godot --headless --path $old.FullName --script res://tests/rollback_previous.gd -- seed $base.FullName pre $Port
if ($LASTEXITCODE) {throw "Fallo de preparación"}
function Invoke-BagProbe([string]$Case,[string]$Project,[int]$Udp){
 $jobs=foreach($role in 'host','A','B'){
  $log="$base/$Udp-$role.log"
  $params="--headless --path `"$Project`" --log-file `"$log`" --quit-after 1500 --script res://tests/rollback_previous.gd -- $role `"$base`" $Case $Udp"
  Start-Process -WindowStyle Hidden -FilePath $Godot -ArgumentList $params -PassThru
  if ($role -eq 'host'){Start-Sleep -Milliseconds 650}
 }
 foreach($job in $jobs){$job.WaitForExit()}
 foreach($role in 'host','A','B'){
  $log="$base/$Udp-$role.log"
  Get-Content $log -Tail 3
  if (!(Select-String -Path $log -Pattern "PASS $Case $role") -or (Select-String -Path $log -Pattern 'ERROR:')){throw "Fallo en $log"}
 }
}
Copy-Item -LiteralPath "$base/pre" -Destination "$base/previous" -Recurse
Invoke-BagProbe previous $old.FullName $Port
$hashes=Get-ChildItem "$base/previous/*" -File | Get-FileHash | ForEach-Object {$_.Hash} | Sort-Object
if (!(Get-ChildItem "$base/previous/*.commit")){throw "Falta corte antiguo"}
Copy-Item -LiteralPath "$base/previous" -Destination "$base/migrated" -Recurse
Invoke-BagProbe migrated $game ($Port+1)
Invoke-BagProbe migrated $game ($Port+2)
Copy-Item -LiteralPath "$base/previous" -Destination "$base/restored" -Recurse
$copy=Get-ChildItem "$base/restored/*" -File | Get-FileHash | ForEach-Object {$_.Hash} | Sort-Object
if (Compare-Object $hashes $copy){throw "Copia alterada"}
Invoke-BagProbe restored $old.FullName ($Port+3)
"PASS ZC-07, migración, reinicio y restauración en $base"
