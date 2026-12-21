param([Parameter(Mandatory)][string]$Path, [string]$OutFile)

$ErrorActionPreference = 'Stop'
$message = Unprotect-CmsMessage -LiteralPath $Path
if ($OutFile) {
    $dest = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
    [IO.File]::WriteAllBytes($dest, [Convert]::FromBase64String($message))
} else {
    $message
}
