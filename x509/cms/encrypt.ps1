param(
    [Parameter(Mandatory)][string]$CN,
    [Parameter(Mandatory, ParameterSetName='Text')][string]$Message,
    [Parameter(Mandatory, ParameterSetName='File')][string]$Path
)

$ErrorActionPreference = 'Stop'
$cert = @(Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert | Where-Object Subject -eq "CN=$CN")
if ($cert.Count -ne 1) { throw "Expected one encryption certificate for CN=$CN" }

if ($Path) {
    $bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path).ProviderPath)
    $Message = [Convert]::ToBase64String($bytes)
}
Protect-CmsMessage -To $cert[0] -Content $Message
