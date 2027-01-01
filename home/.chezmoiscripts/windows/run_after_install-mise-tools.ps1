# Install mise and the tools declared in ~/.config/mise. This does nothing when all
# of them are installed.
$ErrorActionPreference = 'Stop'
$bin = Join-Path $HOME '.local\bin'
$mise = Join-Path $bin 'mise.exe'
$shims = Join-Path $env:LOCALAPPDATA 'mise\shims'

# Use the same release and directory as scripts/bootstrap-cli.sh on macOS and Linux.
# Update mise with `mise self-update`.
if (-not (Test-Path $mise)) {
    $arch = if ('ARM64' -in $env:PROCESSOR_ARCHITECTURE, $env:PROCESSOR_ARCHITEW6432) { 'arm64' } else { 'x64' }
    $checksums = Join-Path $env:CHEZMOI_WORKING_TREE 'scripts/mise-checksums.txt'
    $checksum, $asset = (Get-Content $checksums | Where-Object { $_ -like "*-windows-$arch.zip" }) -split '\s+'
    $version = $asset -replace '^mise-v(.+)-windows-.+$', '$1'
    $workdir = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
    New-Item -ItemType Directory -Path $workdir | Out-Null
    try {
        $archive = Join-Path $workdir $asset
        # The progress bar makes downloads very slow in Windows PowerShell.
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/jdx/mise/releases/download/v$version/$asset" -OutFile $archive
        if ((Get-FileHash -Algorithm SHA256 $archive).Hash -ne $checksum) {
            throw "Checksum verification failed: $asset"
        }
        Expand-Archive -Path $archive -DestinationPath $workdir
        New-Item -ItemType Directory -Path $bin -Force | Out-Null
        # mise.exe needs mise-shim.exe next to it to create shims.
        Copy-Item (Join-Path $workdir 'mise\bin\*.exe') $bin -Force
    } finally {
        Remove-Item -Recurse -Force $workdir
    }
}

# Put the tools first in the user's PATH. Older setups installed some with scoop.
$userPath = @([Environment]::GetEnvironmentVariable('Path', 'User') -split ';' | Where-Object { $_ })
$newPath = @($shims, $bin) + @($userPath | Where-Object { $_ -notin $shims, $bin })
if (($newPath -join ';') -ne ($userPath -join ';')) {
    [Environment]::SetEnvironmentVariable('Path', ($newPath -join ';'), 'User')
}
$env:Path = "$shims;$bin;$env:Path"

# Native commands report failures through exit codes. Windows PowerShell would turn
# their redirected stderr into errors.
$ErrorActionPreference = 'Continue'

# Avoid the GitHub API rate limit for unauthenticated requests.
if (-not $env:GITHUB_TOKEN -and (Get-Command gh -ErrorAction SilentlyContinue)) {
    $token = gh auth token --hostname github.com 2>$null
    if ($LASTEXITCODE -eq 0 -and $token) {
        $env:GITHUB_TOKEN = $token
    }
}

# Run in the home directory to ignore project-local mise configuration.
& $mise --cd $HOME install --yes
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
& $mise --cd $HOME reshim
exit $LASTEXITCODE
