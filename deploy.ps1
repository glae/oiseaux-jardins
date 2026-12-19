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
$compilerPath = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $compilerPath)) {
    $compilerPath = 'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path -LiteralPath $compilerPath)) {
    throw 'The .NET Framework C# compiler is required for password-authenticated SFTP.'
}

$settings = @{}
foreach ($line in [System.IO.File]::ReadAllLines($configPath)) {
    if ($line -match '^\s*(Host|HostName|Port|User|Password|RemotePath|HostKeySHA256)\s+(.+?)\s*$') {
        $settings[$matches[1].ToLowerInvariant()] = $matches[2].Trim().Trim('"')
    }
}

foreach ($requiredSetting in @('host', 'hostname', 'port', 'user', 'password', 'remotepath', 'hostkeysha256')) {
    if (-not $settings.ContainsKey($requiredSetting) -or [string]::IsNullOrWhiteSpace($settings[$requiredSetting])) {
        throw "Missing $requiredSetting in .sftp-deploy.conf."
    }
}
if ($settings['host'] -ne 'oiseaux-jardins' -or
    $settings['hostname'] -ne 'ftp.cluster121.hosting.ovh.net' -or
    $settings['port'] -ne '22' -or
    $settings['remotepath'] -ne 'www/oiseaux-jardins/index.html' -or
    $settings['hostkeysha256'] -ne '6053kGsbCzj0rOIpNAz9SNbToAfBc/rUoX/LlnG1AhY') {
    throw 'SFTP endpoint or pinned host key does not match the verified deployment server.'
}
if ($settings['password'] -match '[\r\n]' -or $settings['user'] -match '[\r\n:]') {
    throw 'SFTP username or password contains unsupported characters.'
}

$knownHostsPath = Join-Path (Join-Path $HOME '.ssh') 'known_hosts'
$sshKeygen = Get-Command ssh-keygen.exe -ErrorAction SilentlyContinue
if (-not $sshKeygen -or -not (Test-Path -LiteralPath $knownHostsPath)) {
    throw 'The verified SSH known_hosts entry is required for deployment.'
}
$knownHostEntry = & $sshKeygen.Source -F $settings['hostname'] -f $knownHostsPath 2>$null
$knownHostFingerprint = $knownHostEntry | & $sshKeygen.Source -lf - 2>$null
if (-not ($knownHostFingerprint -match [regex]::Escape('SHA256:' + $settings['hostkeysha256']))) {
    throw 'The SFTP host key is missing or does not match the pinned fingerprint.'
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
$temporaryDownloaded = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.verify')
$temporarySshConfig = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.ssh')
$temporaryAskpassSource = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.cs')
$temporaryAskpass = Join-Path $env:TEMP ('oiseaux-jardins-' + [guid]::NewGuid().ToString('N') + '.exe')
$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
$originalAskpass = [Environment]::GetEnvironmentVariable('SSH_ASKPASS', 'Process')
$originalAskpassRequire = [Environment]::GetEnvironmentVariable('SSH_ASKPASS_REQUIRE', 'Process')
$originalDisplay = [Environment]::GetEnvironmentVariable('DISPLAY', 'Process')
$originalPassword = [Environment]::GetEnvironmentVariable('OISEAUX_SFTP_PASSWORD', 'Process')
try {
    [System.IO.File]::WriteAllText($temporaryIndex, $deployContent, $utf8WithoutBom)

    $sshConfig = @"
Host oiseaux-jardins
    HostName $($settings['hostname'])
    Port $($settings['port'])
    User $($settings['user'])
    StrictHostKeyChecking yes
    UserKnownHostsFile "$($knownHostsPath.Replace('\', '/'))"
    PreferredAuthentications password
    PubkeyAuthentication no
"@
    [System.IO.File]::WriteAllText($temporarySshConfig, $sshConfig, $utf8WithoutBom)

    $askpassSource = @'
using System;
public static class SftpAskpass {
    public static int Main() {
        string password = Environment.GetEnvironmentVariable("OISEAUX_SFTP_PASSWORD");
        if (password == null) return 1;
        Console.WriteLine(password);
        return 0;
    }
}
'@
    [System.IO.File]::WriteAllText($temporaryAskpassSource, $askpassSource, $utf8WithoutBom)
    & $compilerPath /nologo /target:exe ("/out:" + $temporaryAskpass) $temporaryAskpassSource
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not prepare the temporary SFTP password prompt.'
    }

    [Environment]::SetEnvironmentVariable('SSH_ASKPASS', $temporaryAskpass, 'Process')
    [Environment]::SetEnvironmentVariable('SSH_ASKPASS_REQUIRE', 'force', 'Process')
    [Environment]::SetEnvironmentVariable('DISPLAY', '1', 'Process')
    [Environment]::SetEnvironmentVariable('OISEAUX_SFTP_PASSWORD', $settings['password'], 'Process')
    $commands = @(
        'put "' + $temporaryIndex.Replace('\', '/') + '" ' + $settings['remotepath']
        'get ' + $settings['remotepath'] + ' "' + $temporaryDownloaded.Replace('\', '/') + '"'
        'bye'
    )
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $sftpOutput = @($commands | & $sftp.Source -F $temporarySshConfig oiseaux-jardins 2>&1)
        $sftpExitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    if ($sftpExitCode -ne 0) {
        throw "SFTP deployment failed with exit code $sftpExitCode."
    }
    if (-not (Test-Path -LiteralPath $temporaryDownloaded)) {
        throw 'SFTP did not return the deployed file for verification.'
    }

    $uploadedHash = (Get-FileHash -LiteralPath $temporaryIndex -Algorithm SHA256).Hash
    $downloadedHash = (Get-FileHash -LiteralPath $temporaryDownloaded -Algorithm SHA256).Hash
    if ($uploadedHash -ne $downloadedHash) {
        throw 'The downloaded remote file does not match the page that was uploaded.'
    }

    [System.IO.File]::WriteAllText($indexPath, $deployContent, $utf8WithoutBom)
    Write-Host "Deployed and verified at $($settings['remotepath']). Publication date: $publicationDate"
}
finally {
    [Environment]::SetEnvironmentVariable('SSH_ASKPASS', $originalAskpass, 'Process')
    [Environment]::SetEnvironmentVariable('SSH_ASKPASS_REQUIRE', $originalAskpassRequire, 'Process')
    [Environment]::SetEnvironmentVariable('DISPLAY', $originalDisplay, 'Process')
    [Environment]::SetEnvironmentVariable('OISEAUX_SFTP_PASSWORD', $originalPassword, 'Process')
    Remove-Item -LiteralPath $temporaryIndex, $temporaryDownloaded, $temporarySshConfig, $temporaryAskpassSource, $temporaryAskpass -Force -ErrorAction SilentlyContinue
}
