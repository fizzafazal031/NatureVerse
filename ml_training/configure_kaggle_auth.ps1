# Securely stores your Kaggle API token locally without displaying or logging it.
$ErrorActionPreference = 'Stop'

$secureToken = Read-Host 'Paste your Kaggle API token (input is hidden)' -AsSecureString
$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureToken)
try {
    $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr).Trim()
    if ([string]::IsNullOrWhiteSpace($plain)) {
        Write-Error 'No token entered. Nothing was saved.'
        exit 1
    }

    $kaggleDir = Join-Path $env:USERPROFILE '.kaggle'
    if (-not (Test-Path $kaggleDir)) {
        New-Item -ItemType Directory -Path $kaggleDir -Force | Out-Null
    }

    $tokenFile = Join-Path $kaggleDir 'access_token'
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($tokenFile, $plain, $utf8NoBom)

    Write-Host "Saved token securely to $tokenFile (contents hidden)." -ForegroundColor Green
}
finally {
    $plain = $null
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}
