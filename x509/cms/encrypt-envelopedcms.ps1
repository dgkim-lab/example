param(
    [Parameter(Mandatory)][string]$EmailAddress,
    [Parameter(Mandatory, ParameterSetName='Text')][string]$Message,
    [Parameter(Mandatory, ParameterSetName='File')][string]$Path
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security

$cert = @(Get-ChildItem Cert:\CurrentUser\My | Where-Object {
    $_.GetNameInfo([Security.Cryptography.X509Certificates.X509NameType]::EmailName, $false) -eq $EmailAddress
})
if ($cert.Count -ne 1) {
    throw "Expected one certificate for $EmailAddress, found $($cert.Count)"
}

if ($PSCmdlet.ParameterSetName -eq 'File') {
    $bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path).ProviderPath)
} else {
    $bytes = [Text.Encoding]::UTF8.GetBytes($Message)
}

$content = [Security.Cryptography.Pkcs.ContentInfo]::new($bytes)
$algorithm = [Security.Cryptography.Pkcs.AlgorithmIdentifier]::new(
    [Security.Cryptography.Oid]::new('2.16.840.1.101.3.4.1.42')
)
$cms = [Security.Cryptography.Pkcs.EnvelopedCms]::new($content, $algorithm)
$cms.Encrypt([Security.Cryptography.Pkcs.CmsRecipient]::new($cert[0]))

'-----BEGIN CMS-----'
[Convert]::ToBase64String($cms.Encode(), [Base64FormattingOptions]::InsertLineBreaks)
'-----END CMS-----'
