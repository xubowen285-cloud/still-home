param([switch]$HeadlessSmoke,[switch]$Import,[string]$EnginePath)
$ErrorActionPreference='Stop'
$pinZip='DEFCCC78669E644861B4247626B01AE362CD9F23975EDF19C8BFD2EB1F6A1783'
$pinConsole='F0336C8B2AE039D39767A64C416F01B1B49D95D8DDE87724012874DD4BE1C1A8'
$pinGui='A829242096D640007DE9FA93EA923D0F666D13D6A3B472A0231C820BE6DC7627'
$consoleName='Godot_v4.5.1-stable_win64_console.exe'
$guiName='Godot_v4.5.1-stable_win64.exe'
function Get-ExactSha([string]$Path) {
 $stream=[System.IO.File]::OpenRead($Path)
 $algorithm=[System.Security.Cryptography.SHA256]::Create()
 try {
  return ([BitConverter]::ToString($algorithm.ComputeHash($stream))).Replace('-','').ToLowerInvariant()
 } finally { $algorithm.Dispose(); $stream.Dispose() }
}
function Test-Exact([string]$Path,[string]$Hash) {
 return (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-ExactSha $Path) -eq $Hash)
}
function Require-Exact([string]$Path,[string]$Hash) {
 if(!(Test-Exact $Path $Hash)){throw "Missing or invalid checksum: $Path"}
}
function Set-PortableEnvironment([string]$Portable) {
 foreach($dir in @('userdata','logs','userdata\appdata','userdata\localappdata','tmp','config')){New-Item -ItemType Directory -Force -Path (Join-Path $Portable $dir)|Out-Null}
 $env:SH_PORTABLE_ROOT=$Portable
 $env:APPDATA=Join-Path $Portable 'userdata\appdata'
 $env:LOCALAPPDATA=Join-Path $Portable 'userdata\localappdata'
 $env:TEMP=Join-Path $Portable 'tmp'
 $env:TMP=$env:TEMP
 $env:XDG_DATA_HOME=$env:APPDATA
 $env:XDG_CACHE_HOME=$env:LOCALAPPDATA
 $env:XDG_CONFIG_HOME=Join-Path $Portable 'config'
}
function Ensure-Runtime([string]$Runtime,[string]$LocalEngine) {
 New-Item -ItemType Directory -Force -Path $Runtime|Out-Null
 $exe=Join-Path $Runtime $consoleName
 $gui=Join-Path $Runtime $guiName
 if((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $gui)){
  Require-Exact $exe $pinConsole
  Require-Exact $gui $pinGui
 } elseif($LocalEngine) {
  $source=(Resolve-Path -LiteralPath $LocalEngine).Path
  $srcConsole=Join-Path $source $consoleName
  $srcGui=Join-Path $source $guiName
  Require-Exact $srcConsole $pinConsole
  Require-Exact $srcGui $pinGui
  Copy-Item -LiteralPath $srcConsole -Destination $exe
  Copy-Item -LiteralPath $srcGui -Destination $gui
 } else {
  $zip=Join-Path $Runtime 'Godot_v4.5.1-stable_win64.exe.zip'
  if(!(Test-Path -LiteralPath $zip -PathType Leaf)){
   $partial=Join-Path $Runtime ('godot-download-'+[Guid]::NewGuid().ToString('N')+'.partial')
   Write-Host 'First launch: downloading official Godot 4.5.1 (73 MiB). No administrator rights required.'
   [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
   $client=New-Object Net.WebClient
   $client.Headers['User-Agent']='StillHome-R90-collaboration-launcher'
   try { $client.DownloadFile('https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_win64.exe.zip',$partial) } finally { $client.Dispose() }
   Require-Exact $partial $pinZip
   Move-Item -LiteralPath $partial -Destination $zip
  }
  Require-Exact $zip $pinZip
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [System.IO.Compression.ZipFile]::ExtractToDirectory($zip,$Runtime)
 }
 Require-Exact $exe $pinConsole
 Require-Exact $gui $pinGui
 $sc=Join-Path $Runtime '_sc_'
 if(!(Test-Path -LiteralPath $sc)){New-Item -ItemType File -Path $sc|Out-Null}
 return $exe
}
function Require-ReleaseClosure([string]$Project,[string]$Manifest,[bool]$Fresh) {
 $doc=Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json
 if($doc.schema -ne 1 -or $doc.entry -ne 'res://remake61/slice.tscn' -or $doc.engine -ne '4.5.1.stable.official.f62fdbde1'){throw 'Invalid R61 release manifest'}
 Require-Exact (Join-Path $Project 'project.godot') $doc.project_config.sha256
 $groups=@($doc.resources,$doc.license_provenance)
 if($Fresh){$groups+=@($doc.source_import_metadata)}
 foreach($group in $groups){
  foreach($p in $group.PSObject.Properties){
   if($p.Name -match '(^|/)(\.\.|\.)($|/)' -or $p.Name -match '[:\\]' -or $p.Name.StartsWith('/')){throw "Invalid relative manifest path: $($p.Name)"}
   $f=Join-Path $Project ($p.Name -replace '/', '\')
   if(!(Test-Path -LiteralPath $f -PathType Leaf) -or (Get-Item -LiteralPath $f).Length -ne [long]$p.Value.bytes){throw "Release input missing/incorrect length: $($p.Name)"}
   Require-Exact $f $p.Value.sha256
  }
 }
}
function Invoke-SafeImport([string]$Exe,[string]$Project,[string]$ImportLog) {
 # Godot 4.5 official ProjectSettings editor/import/use_multiple_threads.
 # This project-local official override applies to editor import only.
 $path=Join-Path $Project 'override.cfg'
 $content=(@('; StillHome R61 launcher-owned import-only setting','[editor]','import/use_multiple_threads=false','[rendering]','textures/lossless_compression/force_png=true','') -join [char]10)
 $bytes=[System.Text.Encoding]::ASCII.GetBytes($content)
 $alg=[Security.Cryptography.SHA256]::Create()
 try{$sha=([BitConverter]::ToString($alg.ComputeHash($bytes))).Replace('-','').ToLowerInvariant()}finally{$alg.Dispose()}
 $owned=$false
 if(Test-Path -LiteralPath $path){
  $item=Get-Item -LiteralPath $path
  # Existing user config is never replaced or removed.
  Write-Host 'Existing project override.cfg preserved. Resource import will use your existing configuration.'
 }else{
  $stream=[System.IO.File]::Open($path,[System.IO.FileMode]::CreateNew,[System.IO.FileAccess]::Write)
  try{$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
  Require-Exact $path $sha
  $owned=$true
 }
 try{
  if($owned){Write-Host 'First-time resource import: official sequential import with lossless PNG storage. Leave enough system memory for the initial import.'}
  & $Exe --headless --path $Project --editor --import --log-file $ImportLog
  $importExit=$LASTEXITCODE
  if($importExit -ne 0){throw "Godot import exited $importExit"}
 }finally{
  if($owned -and (Test-Path -LiteralPath $path -PathType Leaf)){
   $item=Get-Item -LiteralPath $path
   if(!($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -and (Test-Exact $path $sha)){Remove-Item -LiteralPath $path}
  }
 }
}

function Require-OverlayClosure([string]$Root) {
 $overlay=Join-Path $Root 'azhao-r102-overlay'
 $manifest=Join-Path $overlay 'overlay-sha256.json'
 if(!(Test-Path -LiteralPath $manifest -PathType Leaf)){throw 'R102 overlay manifest missing. Pull complete branch.'}
 Require-Exact $manifest 'B3FD67BC91C6406EB28ADE9FA9D76F7240E3613E76AFC94770384B9774CEB26A'
 if((Get-Item -LiteralPath $overlay -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Overlay cannot use reparse path.'}
 $pins=Get-Content -LiteralPath $manifest -Raw|ConvertFrom-Json
 foreach($p in $pins.PSObject.Properties){
  $rel=$p.Name
  if($rel -match '(^|/)(\.\.|\.)($|/)' -or $rel -match '[:\\]' -or $rel.StartsWith('/') -or $rel -match '(^|/)(userdata|\.godot|cache|logs)($|/)'){throw ('Invalid overlay path: '+$rel)}
  $file=Join-Path $overlay ($rel.Replace('/','\'))
  if(!(Test-Path -LiteralPath $file -PathType Leaf) -or ((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw ('Missing overlay source: '+$rel)}
  Require-Exact $file ([string]$p.Value).ToUpperInvariant()
 }
 return (Join-Path $overlay 'bootstrap.gd')
}

function Get-ImportKey([string]$Manifest) {
 if(!(Test-Path -LiteralPath $Manifest -PathType Leaf)){throw "Missing release manifest: $Manifest"}
 return ('Godot-4.5.1-f62fdbde1 manifest-sha256='+ (Get-ExactSha $Manifest))
}
try {
 if(![Environment]::Is64BitOperatingSystem){throw 'Windows x64 required.'}
 $root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
 $project=Join-Path $root 'game-r51'
 $entry=Require-OverlayClosure $root
 foreach($req in @('project.godot','remake61/slice.tscn','remake61/slice.gd')){
  if(!(Test-Path -LiteralPath (Join-Path $project $req) -PathType Leaf)){throw "Missing project file: $req. Extract or clone the entire release."}
 }
 Require-Exact (Join-Path $root 'RELEASE-MANIFEST-R83.json') '10995F5CBCDE437151D83A9E88D8B5B92D40513C43CEEAEF1EBD45190A19DEFA'
 $key=Get-ImportKey (Join-Path $root 'RELEASE-MANIFEST-R83.json')
 $common=Join-Path $root 'portable-r102-source'
 if((Test-Path -LiteralPath $common) -and ((Get-Item -LiteralPath $common -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Portable game store cannot use reparse path.'}
 $portable=$common
 if($HeadlessSmoke){$portable=Join-Path $common ('smoke-'+[Guid]::NewGuid().ToString('N'))}
 Set-PortableEnvironment $portable
 $log=Join-Path $portable 'logs'
 $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
 if(!$EnginePath){
  foreach($priorName in @('portable-r101-source/runtime','portable-r97-source/runtime','portable-r90-source/runtime','portable-r89-source/runtime','portable-r83-source/runtime','portable-r56/runtime','portable-r54/runtime','portable-r53/runtime','portable-r51/runtime')){
   $prior=Join-Path $root $priorName
   if((Test-Exact (Join-Path $prior $consoleName) $pinConsole) -and (Test-Exact (Join-Path $prior $guiName) $pinGui)){$EnginePath=$prior;break}
  }
 }
 $exe=Ensure-Runtime (Join-Path $common 'runtime') $EnginePath
 $v=(& $exe --version | Out-String).Trim()
 if($LASTEXITCODE -ne 0 -or $v -notmatch '^4\.5\.1\.stable\.official\.f62fdbde1'){throw "Unexpected Godot version: $v"}
 $marker=Join-Path $common 'import-ready-r102.txt'
 $cache=Join-Path $project '.godot/imported'
 $cachedKey=''
 if(Test-Path -LiteralPath $marker -PathType Leaf){$cachedKey=(Get-Content -LiteralPath $marker -Raw).Trim()}
 $cacheReady=(Test-Path -LiteralPath $cache -PathType Container) -and !((Get-Item -LiteralPath $cache -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -and (@(Get-ChildItem -LiteralPath $cache -File | Select-Object -First 1).Count -gt 0)
 # R102 inherits the exact R101/R97/R90/R89 game-r51 tree, same Godot and R83 resource manifest.
 # Only accept a previous marker within this checkout and verify the real warm source closure.
 # No earlier user data or marker is written; the new marker is local to R102.
 if(!$Import -and $cacheReady -and $cachedKey -ne $key){
  foreach($priorRelative in @('portable-r101-source/import-ready-r101.txt','portable-r97-source/import-ready-r97.txt','portable-r90-source/import-ready-r90.txt','portable-r89-source/import-ready-r89.txt','portable-r83-source/import-ready-r83.txt')){
   $priorMarker=Join-Path $root $priorRelative
   if((Test-Path -LiteralPath $priorMarker -PathType Leaf) -and !((Get-Item -LiteralPath $priorMarker -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -and ((Get-Content -LiteralPath $priorMarker -Raw).Trim() -eq $key)){
    Require-ReleaseClosure $project (Join-Path $root 'RELEASE-MANIFEST-R83.json') $false
    Set-Content -LiteralPath $marker -Value $key -Encoding ASCII
    $cachedKey=$key
    Write-Host 'Using the matching verified prior import in this same checkout; no resource reimport.'
    break
   }
  }
 }
 if($Import -or !$cacheReady -or $cachedKey -ne $key){
  Require-ReleaseClosure $project (Join-Path $root 'RELEASE-MANIFEST-R83.json') (!(Test-Path -LiteralPath $cache -PathType Container))
  Write-Host 'Preparing original project resources. First launch can take several minutes; please wait.'
  Invoke-SafeImport $exe $project (Join-Path $log "import-$stamp.log")
  if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $cache -PathType Container)){throw 'Godot import failed; see portable-r102-source logs.'}
  & $exe --headless --path $project --check-only --script 'res://remake61/slice.gd' --log-file (Join-Path $log "check-$stamp.log")
  if($LASTEXITCODE -ne 0){throw 'Project dependency or script check failed; see logs.'}
  Set-Content -LiteralPath $marker -Value $key -Encoding ASCII
 }
 Write-Host "Save target: $(Join-Path $portable 'userdata/r89_first_night.cfg')"
 $launchArgs=@('--path',$project,'--log-file',(Join-Path $log "play-$stamp.log"))
 $launchArgs+=@('--script',$entry)
 if($HeadlessSmoke){$launchArgs+=@('--headless','--max-fps','60','--','--r102-headless-smoke')}else{$launchArgs+=@('--rendering-method','forward_plus','--resolution','1280x720','--windowed')}
 Push-Location -LiteralPath $portable
 try { & $exe @launchArgs; $rc=$LASTEXITCODE } finally { Pop-Location }
 if($rc -ne 0){throw "Game exited with code $rc; see portable-r102-source logs."}
 exit 0
} catch { Write-Error -ErrorAction Continue $_; exit 1 }
