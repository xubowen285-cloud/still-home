param([switch]$HeadlessSmoke)
$ErrorActionPreference='Stop'
function ExactSha([string]$Path){
 $s=[IO.File]::OpenRead($Path);$a=[Security.Cryptography.SHA256]::Create()
 try{return ([BitConverter]::ToString($a.ComputeHash($s))).Replace('-','').ToLowerInvariant()}finally{$a.Dispose();$s.Dispose()}
}
$ArchiveSha='31e3cc71a557cc9c3ccf67d66595b9eacfd368b290fdb096970d701bdc56d374'
$ArchiveBytes=[long]1221680104
$PackageUrl=''
$PackSha='c30223a1192c0f5f30557ef9b9aa6c8c5383d877b6020c250071d3871048e71e'
$CmdSha='0948150736e6d05aeadc34cabb4ad9379dc365d2fd9dc258a90b24375c2ddadf'
$LaunchSha='72b6de885a44c691534be2c60f88d932e5351f0f94ca8a806bdeaee8db285be7'
function IsExact([string]$File,[long]$Bytes,[string]$Sha){return (Test-Path -LiteralPath $File -PathType Leaf) -and ([IO.FileInfo]$File).Length -eq $Bytes -and (ExactSha $File) -eq $Sha}
function AssertContained([string]$Path,[string]$Parent){
 $a=[IO.Path]::GetFullPath($Path);$b=[IO.Path]::GetFullPath($Parent).TrimEnd('\')+'\'
 if(!$a.StartsWith($b,[StringComparison]::OrdinalIgnoreCase)){throw ('Outside portable project: '+$a)}
}
try{
 if(-not [Environment]::Is64BitOperatingSystem){throw 'Still Home R61 requires 64-bit Windows.'}
 $root=(Resolve-Path -LiteralPath $PSScriptRoot).Path
 $store=Join-Path $root 'portable-r61';New-Item -ItemType Directory -Force -Path $store|Out-Null
 if((Get-Item -LiteralPath $store -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Portable game directory must not be a junction or symlink.'}
 $pointer=Join-Path $store 'active-verified-install.txt';$install=$null
 if(Test-Path -LiteralPath $pointer -PathType Leaf){
  if((Get-Item -LiteralPath $pointer -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Portable pointer must not be a junction or symlink.'}
  $leaf=([IO.File]::ReadAllText($pointer)).Trim()
  if($leaf -notmatch '^install-[0-9a-f]{32}$'){throw 'Invalid portable install pointer.'}
  $candidate=Join-Path $store $leaf;AssertContained $candidate $store
  if((Test-Path -LiteralPath $candidate -PathType Container) -and !((Get-Item -LiteralPath $candidate -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -and (Test-Path -LiteralPath (Join-Path $candidate 'Start-R61.cmd') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $candidate 'StillHome-R61.pck') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $candidate 'Launch-R61.ps1') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $candidate 'verified-package.sha256') -PathType Leaf) -and ([IO.File]::ReadAllText((Join-Path $candidate 'verified-package.sha256'))).Trim() -eq $ArchiveSha){
   foreach($leafCheck in @('Start-R61.cmd','Launch-R61.ps1','StillHome-R61.pck','runtime','verified-package.sha256')){if((Get-Item -LiteralPath (Join-Path $candidate $leafCheck) -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Installed package cannot use reparse paths.'}}
   if((ExactSha (Join-Path $candidate 'Start-R61.cmd')) -eq $CmdSha -and (ExactSha (Join-Path $candidate 'Launch-R61.ps1')) -eq $LaunchSha){$install=$candidate}
  }
 }
 if(!$install){
  $disk=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($root));if($disk.AvailableFreeSpace -lt 4GB){throw 'At least 4 GiB free is required for the one-time package download and extraction.'}
  $archive=Join-Path $store 'StillHome-R61-Windows-x64.zip'
  if(!(IsExact $archive $ArchiveBytes $ArchiveSha)){
   if([string]::IsNullOrWhiteSpace($PackageUrl)){throw 'The verified R61 collaboration package is not installed. Place the authorized StillHome-R61-Windows-x64.zip in portable-r61 and run again. No public binary release is assumed.'}
   if(Test-Path -LiteralPath $archive){$archive=Join-Path $store ('StillHome-R61-'+[Guid]::NewGuid().ToString('N')+'.zip')}
   $part=$archive+'.part';AssertContained $part $store
   if(Test-Path -LiteralPath $part){$part=$part+'.'+[Guid]::NewGuid().ToString('N')}
   Write-Host 'First run: downloading the verified portable release from the original GitHub project. No engine installation or asset import.'
   $curl=Get-Command curl.exe -ErrorAction Stop
   & $curl.Source --fail --location --connect-timeout 30 --retry 2 --output $part $PackageUrl
   if($LASTEXITCODE -ne 0 -or !(IsExact $part $ArchiveBytes $ArchiveSha)){throw 'Download was incomplete or hash verification failed. No game files changed.'}
   AssertContained $archive $store;Move-Item -LiteralPath $part -Destination $archive -ErrorAction Stop
  }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $leaf='install-'+[Guid]::NewGuid().ToString('N');$install=Join-Path $store $leaf;AssertContained $install $store
  New-Item -ItemType Directory -Path $install|Out-Null
  $allow=@('StillHome-R61.pck','Start-R61.cmd','Launch-R61.ps1','README-R61.md','LICENSE-StillHome-MIT.txt','THIRD_PARTY_R12.txt','RELEASE-ASSET-SCOPE.md','runtime/_sc_','runtime/Godot_v4.5.1-stable_win64_console.exe','runtime/Godot_v4.5.1-stable_win64.exe','runtime/GODOT-LICENSE.txt','runtime/GODOT-COPYRIGHT.txt','licenses/ASSETS-original.md','licenses/Original-LICENSE.txt','licenses/Original-art-attribution.txt','licenses/MakeHuman-CC0.txt','licenses/MakeHuman-LICENSE.txt','licenses/Noto-OFL.txt','SHA256SUMS.json')
  $zip=[IO.Compression.ZipFile]::OpenRead($archive)
  try{
   $names=@($zip.Entries|ForEach-Object{$_.FullName})
   if($names.Count -ne $allow.Count -or @($names|Select-Object -Unique).Count -ne $allow.Count -or @($names|Where-Object{$allow -cnotcontains $_}).Count -ne 0){throw 'Unexpected package contents.'}
   foreach($entry in $zip.Entries){$file=Join-Path $install ($entry.FullName.Replace('/','\'));AssertContained $file $install;New-Item -ItemType Directory -Force -Path ([IO.Path]::GetDirectoryName($file))|Out-Null;[IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$file,$false)}
  }finally{$zip.Dispose()}
  $manifest=Get-Content -LiteralPath (Join-Path $install 'SHA256SUMS.json') -Raw|ConvertFrom-Json
  foreach($rel in $allow){if($rel -eq 'SHA256SUMS.json'){continue};$rec=$manifest.psobject.Properties[$rel].Value;$file=Join-Path $install ($rel.Replace('/','\'));if(!$rec -or !(IsExact $file ([long]$rec.bytes) ([string]$rec.sha256))){throw ('Extracted file failed SHA: '+$rel)}}
  if($manifest.psobject.Properties['StillHome-R61.pck'].Value.sha256 -ne $PackSha){throw 'Unexpected package build.'}
  [IO.File]::WriteAllText((Join-Path $install 'verified-package.sha256'),$ArchiveSha)
  $pointTemp=Join-Path $store ('pointer-'+[Guid]::NewGuid().ToString('N')+'.tmp');[IO.File]::WriteAllText($pointTemp,$leaf)
  if(Test-Path -LiteralPath $pointer){$pointBackup=Join-Path $store ('pointer-'+[Guid]::NewGuid().ToString('N')+'.backup');[IO.File]::Replace($pointTemp,$pointer,$pointBackup)}else{[IO.File]::Move($pointTemp,$pointer)}
 }
 Write-Host ('Game is in: '+$install)
 Push-Location -LiteralPath $install
 try{if($HeadlessSmoke){& (Join-Path $install 'Start-R61.cmd') '--headless-smoke'}else{& (Join-Path $install 'Start-R61.cmd')};$rc=$LASTEXITCODE}finally{Pop-Location}
 exit $rc
}catch{Write-Error -ErrorAction Continue $_;exit 1}