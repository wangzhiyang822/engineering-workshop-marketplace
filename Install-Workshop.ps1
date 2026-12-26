# PowerShell 5.1+ on Windows. No admin rights and no policy bypass.
[CmdletBinding()]
param([ValidateSet('Install','Update','Check')][string]$Action='Install')
$ErrorActionPreference='Stop'
$market='engineering-workshop-marketplace'
$slug='wangzhiyang822/'+$market
$id='workshop-desktop@'+$market
$pin='5BD8FB91564A7A26E5AB0EFF8785D7E02157FC88EFC5FC4C9A119C8C003ACBFC'
function Invoke-WorkshopCli([string[]]$Options) {
 $lines=& codex @Options
 if($LASTEXITCODE -ne 0){throw ('Codex command failed: '+($Options -join ' '))}
 return ($lines -join [Environment]::NewLine)
}
function Find-WorkshopMarket {
 $listing=Invoke-WorkshopCli @('plugin','marketplace','list','--json') | ConvertFrom-Json
 return $listing.marketplaces | Where-Object {$_.name -eq $market}
}
function Read-WorkshopPackage([string]$SourceRoot) {
 $manifest=Get-Content -LiteralPath (Join-Path $SourceRoot '.agents/plugins/marketplace.json') -Raw -Encoding UTF8 | ConvertFrom-Json
 if($manifest.name -cne $market -or @($manifest.plugins).Count -ne 1 -or $manifest.plugins[0].name -cne 'workshop-desktop' -or $manifest.plugins[0].source.path -cne './plugins/workshop-desktop'){throw 'Unexpected marketplace entry'}
 $cert=Join-Path $SourceRoot 'publisher.cer'
 if((Get-FileHash -LiteralPath $cert -Algorithm SHA256).Hash -ne $pin){throw 'Publisher mismatch'}
 $pub=[Security.Cryptography.X509Certificates.X509Certificate2]::new($cert)
 if($pub.HasPrivateKey -or $pub.NotAfter -lt (Get-Date) -or $pub.NotBefore -gt (Get-Date)){throw 'Invalid certificate'}
 $key=[Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($pub)
 $dir=Join-Path $SourceRoot 'plugins/workshop-desktop'
 $bytes=[IO.File]::ReadAllBytes((Join-Path $dir 'integrity.json'))
 $sig=[IO.File]::ReadAllBytes((Join-Path $dir 'integrity.sig'))
 try{
  if(!$key.VerifyData($bytes,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Signature verification failed'}
 }finally{$key.Dispose()}
 $signed=[Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json
 if($signed.product -cne 'workshop-desktop' -or [version]$signed.version -lt [version]'0.5.0'){throw 'Wrong product or old release'}
 $paths=@('WorkshopCore.dll','Workshop.exe','.mcp.json','.codex-plugin/plugin.json','assets/logo.svg')
 foreach($path in $paths){
  if((Get-FileHash -LiteralPath (Join-Path $dir $path) -Algorithm SHA256).Hash -ne $signed.files.$path){throw "Signature check failed for $path"}
 }
 $all=@(Get-ChildItem -LiteralPath $dir -Recurse -Force -File)
 if($all.Count -ne 7){throw 'Unexpected files in plugin directory'}
 $metadata=Get-Content -LiteralPath (Join-Path $dir '.codex-plugin/plugin.json') -Encoding UTF8 -Raw | ConvertFrom-Json
 if($metadata.version -ne $signed.version -or $metadata.name -ne 'workshop-desktop'){throw 'Metadata mismatch'}
 return $signed.version
}
$entry=Find-WorkshopMarket
if(!$entry){
 if($Action -ne 'Install'){throw 'Run -Action Install first.'}
 Invoke-WorkshopCli @('plugin','marketplace','add',$slug)
 $entry=Find-WorkshopMarket
 if(!$entry){throw 'Marketplace not registered'}
}
if($Action -eq 'Update'){
 Invoke-WorkshopCli @('plugin','marketplace','upgrade',$market)
 $entry=Find-WorkshopMarket
}
$version=Read-WorkshopPackage $entry.root
Write-Output "Verified marketplace build $version"
$installed=(Invoke-WorkshopCli @('plugin','list','-m',$market,'--json') | ConvertFrom-Json).installed | Where-Object {$_.pluginId -eq $id}
if($installed -and [version]$installed.version -gt [version]$version){throw 'Downgrade rejected'}
if($Action -ne 'Check'){
 if(!$installed -or !$installed.enabled -or $installed.version -ne $version){
  Invoke-WorkshopCli @('plugin','add',$id)
 }
 $installed=(Invoke-WorkshopCli @('plugin','list','-m',$market,'--json') | ConvertFrom-Json).installed | Where-Object {$_.pluginId -eq $id}
 if(!$installed.enabled -or $installed.version -ne $version){throw 'Installation could not be confirmed'}
}
if($installed){Write-Output "Installed $($installed.version), enabled=$($installed.enabled)"}else{Write-Output 'Not installed'}
