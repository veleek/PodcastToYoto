<#
.SYNOPSIS
    Restores a backup zip (Settings → Backups, or {data}/backups) into a data directory.

.DESCRIPTION
    Stop the app first. The script replaces app.db and keys/ with the ones in the zip; the current app.db
    (with its -shm/-wal files) and keys/ are moved to {data}/pre-restore-<timestamp>/ first, so a restore can be undone.
    Any migrations newer than the backup are applied the next time the app starts.

    Yoto refresh tokens are single-use, so the login stored in an older backup has usually been used already.
    Expect to reconnect Yoto in Settings after restoring.

.EXAMPLE
    ./restore-backup.ps1                                                    # newest zip in .data/backups
.EXAMPLE
    ./restore-backup.ps1 ~/Downloads/podcast-to-yoto-20261217-033000.zip
.EXAMPLE
    ./restore-backup.ps1 backup.zip -DataDirectory D:\yoto-data -WhatIf     # show what would happen
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    # Backup zip to restore. Defaults to the newest podcast-to-yoto-*.zip in {DataDirectory}/backups.
    [Parameter(Position = 0)]
    [string] $Path,

    # Data directory to restore into (App:DataDirectory). Defaults to the dev location, .data next to this script.
    [string] $DataDirectory = (Join-Path $PSScriptRoot '.data')
)

$ErrorActionPreference = 'Stop'

$DataDirectory = [IO.Path]::GetFullPath($DataDirectory)
$dbPath = Join-Path $DataDirectory 'app.db'
$keysPath = Join-Path $DataDirectory 'keys'

if (-not $Path) {
    $latest = Get-ChildItem (Join-Path $DataDirectory 'backups') -Filter 'podcast-to-yoto-*.zip' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $latest) { throw "No backup given and none found in $(Join-Path $DataDirectory 'backups'). Pass the zip path." }
    $Path = $latest.FullName
}
$zip = (Resolve-Path -LiteralPath $Path).ProviderPath

# The app keeps app.db open while it runs (pooled connections), so an exclusive open fails if it's still running.
if (Get-Process -Name 'PodcastToYoto.Web' -ErrorAction SilentlyContinue) {
    throw 'PodcastToYoto.Web is running. Stop the app before restoring.'
}
if (Test-Path -LiteralPath $dbPath) {
    try { [IO.File]::Open($dbPath, 'Open', 'ReadWrite', 'None').Dispose() }
    catch [IO.IOException] { throw "$dbPath is in use. Stop the app before restoring." }
}

$temp = Join-Path ([IO.Path]::GetTempPath()) "podcast-to-yoto-restore-$([guid]::NewGuid().ToString('n').Substring(0, 8))"
try {
    Expand-Archive -LiteralPath $zip -DestinationPath $temp -WhatIf:$false
    $newDb = Join-Path $temp 'app.db'
    $newKeys = Join-Path $temp 'keys'

    if (-not (Test-Path -LiteralPath $newDb)) { throw "$zip has no app.db; is it a PodcastToYoto backup?" }
    $header = [byte[]]::new(16)
    $stream = [IO.File]::OpenRead($newDb)
    try { $null = $stream.Read($header, 0, 16) } finally { $stream.Dispose() }
    if ([Text.Encoding]::ASCII.GetString($header, 0, 15) -ne 'SQLite format 3') { throw "app.db in $zip isn't a SQLite database." }
    if (-not (Test-Path -LiteralPath $newKeys)) {
        Write-Warning 'The backup has no keys/ folder, so the stored Yoto login and other protected data cannot be decrypted.'
    }

    if (-not $PSCmdlet.ShouldProcess($DataDirectory, "Replace app.db and keys/ with the contents of $(Split-Path $zip -Leaf)")) { return }

    New-Item -ItemType Directory -Force -Path $DataDirectory | Out-Null

    $existing = @('app.db', 'app.db-shm', 'app.db-wal', 'keys') |
        ForEach-Object { Join-Path $DataDirectory $_ } | Where-Object { Test-Path -LiteralPath $_ }
    if ($existing) {
        $safety = Join-Path $DataDirectory "pre-restore-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        New-Item -ItemType Directory -Path $safety | Out-Null
        $existing | ForEach-Object { Move-Item -LiteralPath $_ -Destination $safety }
        Write-Host "Moved the current app.db and keys/ to $safety"
    }

    Copy-Item -LiteralPath $newDb -Destination $dbPath
    if (Test-Path -LiteralPath $newKeys) { Copy-Item -LiteralPath $newKeys -Destination $keysPath -Recurse }

    Write-Host "Restored $(Split-Path $zip -Leaf) into $DataDirectory"
    if ($IsLinux) {
        Write-Host 'If this is the container''s data volume, run: sudo chown -R 1654:1654' $DataDirectory
    }
    Write-Warning 'Yoto refresh tokens are single-use, so the login in this backup has probably expired. Reconnect Yoto in Settings after starting the app.'
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false
}
