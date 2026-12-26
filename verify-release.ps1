param([Parameter(Mandatory)][string]$Folder,[Parameter(Mandatory)][string]$CertificateSHA256)
$ErrorActionPreference='Stop'
$certPath=Join-Path $Folder 'publisher.cer'
if($CertificateSHA256 -notmatch '^[A-Fa-f0-9]{64}$' -or (Get-FileHash -LiteralPath $certPath -Algorithm SHA256).Hash -ne $CertificateSHA256){throw 'Wrong publisher certificate'}
$cert=[Security.Cryptography.X509Certificates.X509Certificate2]::new($certPath)
if($cert.HasPrivateKey -or $cert.NotAfter -lt (Get-Date) -or $cert.NotBefore -gt (Get-Date)){throw 'Certificate not applicable'}
$key=[Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($cert)
function Read-WorkshopSignedJson([string]$Base){
 $raw=[IO.File]::ReadAllBytes("$Base.json")
 $sig=[IO.File]::ReadAllBytes("$Base.sig")
 if(!$key.VerifyData($raw,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Signature mismatch'}
 [Text.Encoding]::UTF8.GetString($raw) | ConvertFrom-Json
}
$update=Read-WorkshopSignedJson (Join-Path $Folder 'update')
if($update.product -ne 'workshop-desktop' -or $update.platform -ne 'win-x64' -or $update.version -notmatch '^\d+\.\d+\.\d+$' -or [version]$update.version -lt [version]'0.5.0' -or $update.file -cne "engineering-workshop-windows-$($update.version).zip"){throw 'Unexpected release'}
if((Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $Folder $update.file)).Hash -ne $update.sha256){throw 'ZIP mismatch'}
Write-Output "Release signature and ZIP digest OK $($update.version)"
$base=Join-Path $Folder 'marketplace\plugins\workshop-desktop'
if(Test-Path -LiteralPath $base){
 $local=Read-WorkshopSignedJson (Join-Path $base 'integrity')
 if($local.version -ne $update.version -or $local.product -ne $update.product){throw 'Incorrect product version'}
 foreach($file in @('Workshop.exe','WorkshopCore.dll','assets/logo.svg','.codex-plugin/plugin.json','.mcp.json')){
  $path=Join-Path $base $file
  if((Get-FileHash -LiteralPath $path).Hash -ne $local.files.$file){throw "Changed $file"}
  if($file -match '\.(exe|dll)$'){
   $auth=Get-AuthenticodeSignature -LiteralPath $path
   if($auth.SignerCertificate.Thumbprint -ne $cert.Thumbprint -or $auth.Status -eq 'HashMismatch'){throw "File signature mismatch $file"}
   Add-Type -AssemblyName System.Security
   $bytes=[IO.File]::ReadAllBytes($path)
   $opt=[BitConverter]::ToInt32($bytes,60)+24
   if([BitConverter]::ToUInt16($bytes,$opt) -ne 523){throw 'Not x64 PE'}
   $start=[BitConverter]::ToInt32($bytes,$opt+144)
   $size=[BitConverter]::ToInt32($bytes,$start)
   $cms=[Security.Cryptography.Pkcs.SignedCms]::new()
   $cms.Decode([byte[]]$bytes[($start+8)..($start+$size-1)])
   $cms.CheckSignature($true)
   if($cms.SignerInfos.Count -ne 1 -or $cms.SignerInfos[0].Certificate.Thumbprint -ne $cert.Thumbprint){throw 'Unexpected signer'}
   Write-Output "$file CMS signature and signed digest OK. Windows trust: $($auth.Status)"
  }
 }
}
$key.Dispose()
