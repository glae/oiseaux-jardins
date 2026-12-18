$ErrorActionPreference = 'Stop'

$configPath = Join-Path $PSScriptRoot '.sftp-deploy.conf'
$indexPath = Join-Path $PSScriptRoot 'index.html'
if (-not (Test-Path -LiteralPath $configPath)) {
    throw "Missing SFTP configuration: $configPath"
}

$sftp = Get-Command sftp.exe -ErrorAction SilentlyContinue
if (-not $sftp) {
    throw 'OpenSSH sftp.exe is required to deploy.'
}

$source = [System.IO.File]::ReadAllText($indexPath)
$datePattern = '(<time id="publication-date" datetime=")\d{4}-\d{2}-\d{2}(">)'
if ([regex]::Matches($source, $datePattern).Count -ne 1) {
    throw 'Expected exactly one publication date in index.html.'
}

$publicationDate = (Get-Date).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
$deployContent = [regex]::Replace(
    $source,
    $datePattern,
    [System.Text.RegularExpressions.MatchEvaluator]{
        param($match)
        $match.Groups[1].Value + $publicationDate + $match.Groups[2].Value
    },
    1
)

$temporaryIndex = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.html')
$batchPath = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.sftp')
$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
try {
    [System.IO.File]::WriteAllText($temporaryIndex, $deployContent, $utf8WithoutBom)
    $sftpLocalPath = $temporaryIndex.Replace('\', '/')
    $batch = 'put "' + $sftpLocalPath + '" oiseaux-jardins/index.html' + [Environment]::NewLine + 'bye'
    [System.IO.File]::WriteAllText($batchPath, $batch, $utf8WithoutBom)

    & $sftp.Source -F $configPath -b $batchPath oiseaux-jardins
    if ($LASTEXITCODE -ne 0) {
        throw "SFTP deployment failed with exit code $LASTEXITCODE."
    }

    [System.IO.File]::WriteAllText($indexPath, $deployContent, $utf8WithoutBom)
    Write-Host "Deployed successfully. Publication date: $publicationDate"
}
finally {
    Remove-Item -LiteralPath $temporaryIndex, $batchPath -Force -ErrorAction SilentlyContinue
}
