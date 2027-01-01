# Install the tools declared in ~/.config/mise. This does nothing when all of them
# are installed. install-packages.ps1 installs mise itself with scoop.
$scoopRoot = if ($env:SCOOP) { $env:SCOOP } else { Join-Path $HOME 'scoop' }
$mise = Join-Path $scoopRoot 'shims\mise.exe'
$shims = Join-Path $env:LOCALAPPDATA 'mise\shims'

# Put the tools first in the user's PATH. Older setups installed some with scoop.
$userPath = @([Environment]::GetEnvironmentVariable('Path', 'User') -split ';' | Where-Object { $_ })
if ($userPath.Count -eq 0 -or $userPath[0] -ne $shims) {
    $newPath = @($shims) + @($userPath | Where-Object { $_ -ne $shims })
    [Environment]::SetEnvironmentVariable('Path', ($newPath -join ';'), 'User')
}
$env:Path = "$shims;$env:Path"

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
