param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9._-]+$')][string]$CN)

$store = 'Cert:\CurrentUser\My'
if (Get-ChildItem $store | Where-Object Subject -eq "CN=$CN") {
    throw "Certificate already exists: CN=$CN"
}
New-SelfSignedCertificate -Type DocumentEncryptionCert -KeyAlgorithm RSA -KeyLength 3072 -Subject "CN=$CN" -CertStoreLocation $store
