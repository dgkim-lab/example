param(
    [Parameter(Mandatory)][string]$Path,
    [string]$OutFile
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security

$pem = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Path).ProviderPath)
if ($pem -cnotmatch '\A\s*-----BEGIN CMS-----\r?\n(?<Body>[A-Za-z0-9+/=\s]+)\r?\n-----END CMS-----\s*\z') {
    throw "Expected a CMS PEM message in $Path"
}

$cms = [Security.Cryptography.Pkcs.EnvelopedCms]::new()
$cms.Decode([Convert]::FromBase64String($Matches.Body))
$cms.Decrypt()
$bytes = $cms.ContentInfo.Content

if ($PSBoundParameters.ContainsKey('OutFile')) {
    $destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
    [IO.File]::WriteAllBytes($destination, $bytes)
} else {
    [Text.Encoding]::UTF8.GetString($bytes)
}
