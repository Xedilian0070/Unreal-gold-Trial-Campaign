# This script compiles only the new companion package using the compiler
# already included in the local 227i game installation.
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$system = Join-Path $root 'System'
$source = Join-Path $root 'TrailMalcom\Classes'
$package = Join-Path $system 'TrailMalcom.u'
$marker = Join-Path $system 'TrailMalcom.release'
$release = 'Malcom-2.0-test1'
$profile = Join-Path $system 'Malcom.ini'
$builder = Join-Path $system 'MalcomBuild.ini'
$enc = [System.Text.Encoding]::Default
Push-Location -LiteralPath $system
try {
    foreach ($name in @('UCC.exe','Unreal.exe','Trail.u','TrailScout.ini','User.ini')) {
        if (-not (Test-Path -LiteralPath (Join-Path $system $name) -PathType Leaf)) {
            throw "Required game file is missing: $name"
        }
    }
    foreach ($name in @('MalcomScout.uc','MalcomRules.uc','MalcomConsole.uc')) {
        if (-not (Test-Path -LiteralPath (Join-Path $source $name) -PathType Leaf)) {
            throw "Missing companion source: $name"
        }
    }
    $ini = [System.IO.File]::ReadAllText((Join-Path $system 'TrailScout.ini'), $enc)
    $valid = $false
    if ((Test-Path -LiteralPath $package) -and (Test-Path -LiteralPath $marker)) {
        $valid = ([System.IO.File]::ReadAllText($marker).Trim() -eq $release)
        if ((Get-Item -LiteralPath $package).Length -lt 1024) { $valid = $false }
    }
    if (-not $valid) {
        Write-Host 'Preparing Malcom on this computer (first launch only)...'
        # Preserve an existing Malcom package (if any) without touching Trail.u.
        if (Test-Path -LiteralPath $package) {
            $backup = "$package.previous"
            if (Test-Path -LiteralPath $backup) {
                $backup = "$package.previous.$([DateTime]::Now.ToString('yyyyMMddHHmmss'))"
            }
            Move-Item -LiteralPath $package -Destination $backup
        }
        if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker -Force }
        # Use the working 227i profile and append the dependencies only to
        # the build profile, in the existing Engine.EditorEngine section.
        $build = [regex]::Replace($ini, '(?im)^EditPackages=(Trail|TrailMalcom)[ \t]*\r?\n', '')
        $matches = [regex]::Matches($build, '(?im)^EditPackages=[^\r\n]+')
        if ($matches.Count -eq 0) { throw 'No EditPackages list in TrailScout.ini.' }
        $last = $matches[$matches.Count - 1]
        $build = $build.Insert($last.Index + $last.Length, "`r`nEditPackages=Trail`r`nEditPackages=TrailMalcom")
        [System.IO.File]::WriteAllText($builder, $build, $enc)
        # UCC is the Unreal Engine script compiler shipped with the game.
        $proc = Start-Process -FilePath (Join-Path $system 'UCC.exe') `
            -ArgumentList @('make','-ini=MalcomBuild.ini','-log=MalcomBuild.log') `
            -WorkingDirectory $system -NoNewWindow -Wait -PassThru
        if ($proc.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $package -PathType Leaf)) {
            throw "UCC did not produce TrailMalcom.u (exit code $($proc.ExitCode))."
        }
        $bytes = [System.IO.File]::ReadAllBytes($package)
        if ($bytes.Length -lt 1024 -or [BitConverter]::ToUInt32($bytes, 0) -ne [uint32]2653586369) {
            throw 'The compiled package did not pass the Unreal package header check.'
        }
        [System.IO.File]::WriteAllText($marker, $release, [System.Text.Encoding]::ASCII)
        Write-Host 'Malcom package created.'
    }
    # Duplicate the user profile only on first launch; never modify it.
    if (-not (Test-Path -LiteralPath $profile -PathType Leaf)) {
        $new = [regex]::Replace($ini, '(?im)^Console=Trail\.TrailConsole[ \t]*$', 'Console=TrailMalcom.MalcomConsole')
        # CR in a CRLF line may need an explicit match.
        if ($new -eq $ini) {
            $new = [regex]::Replace($ini, '(?im)^Console=Trail\.TrailConsole(?=\r?$)', 'Console=TrailMalcom.MalcomConsole')
        }
        if ($new -eq $ini) { throw 'Could not identify the Trail companion console in TrailScout.ini.' }
        [System.IO.File]::WriteAllText($profile, $new, $enc)
    }
    Write-Host 'Malcom is ready.'
    exit 0
} catch {
    Write-Host ('Malcom setup error: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}
