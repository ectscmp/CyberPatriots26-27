### RUN " Set-ExecutionPolicy Unrestricted "

[CmdletBinding()]
param(
    [string]$Action,
    [string]$UserName,
    [string]$GroupName,
    [string]$AppName,
    [string]$UserListPath,
    [string]$ScanRoot,
    [switch]$AutoConfirm,
    [ValidateSet('Enable', 'Disable', 'Keep')][string]$RdpMode = 'Keep'
)

$ErrorActionPreference = 'Stop'
$script:ApprovedUsers = @()
$BuiltInSidPattern = '-(500|501|503|504)$'
$DefaultPassword = '3CTS_t3@mp@$$w0rd!!'
$CreateBackupAccount = $true   # extra local admin 'backup' for lockout recovery

$script:MediaExtensions = @(
    'mp3', 'wav', 'wma', 'aac', 'flac', 'ogg', 'm4a', 'aiff', 'opus',
    'mp4', 'm4v', 'avi', 'mov', 'wmv', 'mkv', 'flv', 'webm', 'mpg', 'mpeg', '3gp', 'ts',
    'jpg', 'jpeg', 'png', 'gif', 'bmp', 'tif', 'tiff', 'webp', 'heic', 'svg'
)

# Applications the script opens a download page for. Edit this list as needed.
$DownloadPages = @(
    @{ Name = '7-Zip'; Url = 'https://release-assets.githubusercontent.com/github-production-release-asset/466446150/778c0d45-3017-489d-877b-311948cb21f3?sp=r&sv=2018-11-09&sr=b&spr=https&se=2026-11-10T18%3A16%3A02Z&rscd=attachment%3B+filename%3D7z2606-x64.exe&rsct=application%2Foctet-stream&skoid=96c2d410-5711-43a1-aedd-ab1947aa7ab0&sktid=398a6654-997b-47e9-b12b-9515b896b4de&skt=2026-11-10T17%3A15%3A55Z&ske=2026-11-10T18%3A16%3A02Z&sks=b&skv=2018-11-09&sig=288RREdTYGrEofvne4fJwHMsek1xNMO7hWscqr0YNOM%3D&jwt=eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJnaXRodWIuY29tIiwiYXVkIjoicmVsZWFzZS1hc3NldHMuZ2l0aHVidXNlcmNvbnRlbnQuY29tIiwia2V5Ijoia2V5MSIsImV4cCI6MTc5NDMzMTQ3MSwibmJmIjoxNzk0MzMxMTcxLCJwYXRoIjoicmVsZWFzZWFzc2V0cHJvZHVjdGlvbi5ibG9iLmNvcmUud2luZG93cy5uZXQifQ.JS84MMj0VaF34dAcb99-JZYjQUGeflBtC5_4870zYXo&response-content-disposition=attachment%3B%20filename%3D7z2606-x64.exe&response-content-type=application%2Foctet-stream' },
    @{ Name = 'Chrome'; Url = 'https://dl.google.com/tag/s/appguid%3D%7B8A69D345-D564-463C-AFF1-A69D9E530F96%7D%26iid%3D%7B127A12AE-3D2D-112C-0E8E-13FC20104076%7D%26lang%3Den%26browser%3D0%26usagestats%3D1%26appname%3DGoogle%2520Chrome%26needsadmin%3Dprefers%26ap%3D-arch_x64-statsdef_1%26installdataindex%3Dempty/update2/installers/ChromeSetup.exe' },
    @{ Name = 'Notepad++'; Url = 'https://release-assets.githubusercontent.com/github-production-release-asset/33014811/8783d079-b56f-4b11-8de2-30abaef4373c?sp=r&sv=2018-11-09&sr=b&spr=https&se=2026-11-10T17%3A55%3A56Z&rscd=attachment%3B+filename%3Dnpp.8.9.9.Installer.x64.exe&rsct=application%2Foctet-stream&skoid=96c2d410-5711-43a1-aedd-ab1947aa7ab0&sktid=398a6654-997b-47e9-b12b-9515b896b4de&skt=2026-11-10T16%3A55%3A36Z&ske=2026-11-10T17%3A55%3A56Z&sks=b&skv=2018-11-09&sig=s7XOdrv59s9vCgi7cUrWU1jf54MI80QhXO8IU0a1D6s%3D&jwt=eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJnaXRodWIuY29tIiwiYXVkIjoicmVsZWFzZS1hc3NldHMuZ2l0aHVidXNlcmNvbnRlbnQuY29tIiwia2V5Ijoia2V5MSIsImV4cCI6MTc5NDMzMTQyNiwibmJmIjoxNzk0MzMxMTI2LCJwYXRoIjoicmVsZWFzZWFzc2V0cHJvZHVjdGlvbi5ibG9iLmNvcmUud2luZG93cy5uZXQifQ.k0y4ma9YuV9tu5s6ufWtqAiEBhHMFoPLvsFshsvglb0&response-content-disposition=attachment%3B%20filename%3Dnpp.8.9.9.Installer.x64.exe&response-content-type=application%2Foctet-stream' },
    @{ Name = 'Libre'; Url = 'https://southfront.mm.fcix.net/tdf/libreoffice/stable/26.8.2/win/x86_64/LibreOffice_26.8.2_Win_x86-64.msi' },
    @{ Name = 'Openrocket'; Url = 'https://release-assets.githubusercontent.com/github-production-release-asset/6010939/078a18ec-cb45-4410-b180-99869eb9570a?sp=r&sv=2018-11-09&sr=b&spr=https&se=2026-11-10T18%3A03%3A23Z&rscd=attachment%3B+filename%3DOpenRocket-24.12-installer-Windows-x86_64.exe&rsct=application%2Foctet-stream&skoid=96c2d410-5711-43a1-aedd-ab1947aa7ab0&sktid=398a6654-997b-47e9-b12b-9515b896b4de&skt=2026-11-10T17%3A02%3A33Z&ske=2026-11-10T18%3A03%3A23Z&sks=b&skv=2018-11-09&sig=hKdbSI%2Fns1PRLaBtu6JWoEFUrHy0ipac2zvtJCejhgo%3D&jwt=eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJnaXRodWIuY29tIiwiYXVkIjoicmVsZWFzZS1hc3NldHMuZ2l0aHVidXNlcmNvbnRlbnQuY29tIiwia2V5Ijoia2V5MSIsImV4cCI6MTc5NDMzNDA5MSwibmJmIjoxNzk0MzMwNDkxLCJwYXRoIjoicmVsZWFzZWFzc2V0cHJvZHVjdGlvbi5ibG9iLmNvcmUud2luZG93cy5uZXQifQ.K8AKghl6q0-qQv8kbF8-_A8RbcFoQdFgknK1sAQd2YY&response-content-disposition=attachment%3B%20filename%3DOpenRocket-24.12-installer-Windows-x86_64.exe&response-content-type=application%2Foctet-stream' },
    @{ Name = 'ThunderBird'; Url = 'https://download-installer.cdn.mozilla.net/pub/thunderbird/releases/159.0/win64/en-US/Thunderbird%20Setup%20159.0.exe' }
)

function Get-ScriptPassword {
    param([string]$Prompt = 'Enter password')
    if ($DefaultPassword) {
        Write-Host 'Using the default password configured in script.ps1.' -ForegroundColor Yellow
        return ConvertTo-SecureString $DefaultPassword -AsPlainText -Force
    }
    Read-Host $Prompt -AsSecureString
}

function Write-Log { param($Message) Write-Host $Message }

#Theme
function Initialize-ConsoleTheme {
    try {
        $rawUi = $Host.UI.RawUI
        $rawUi.BackgroundColor = 'Black'
        $rawUi.WindowTitle = 'ECTS WIN 11 Terminal'
        Clear-Host
    }
    catch { Write-Host 'theme skipped' -ForegroundColor Red }
}

# Ascii Logo (no effect on script)
function Show-AsciiLogo {
    $logo = @'

                                 .####.
                                ##.  ##
                                ##  ##
                               ##    ##
                               #     ##
                              .#     #.
                              .#     .#.#####..####
                              ##      ###         ##
                               #.     ##          ###
                               ##        ##         .##
                               ##      .##  .##      ##
                               ##        ##  ##      .##
                              .#         ##.   #      ##
                               ####        #####     ###
                                  ##.              ###
                                   ##             ###
                           ..       ###      . ####    ########
                        ##.  .#####   #######     ###         ##
                     .###          ###          .##            ###
                     #.              ##        ##               ##.
                    ##      .####     ###    .##    #####.       #####
                  .##       .#  ##      ##  .##     ##   ##.        ##
                  .#      ##.  .#.       #.  ##      ..# .##        #
                   #.     .#..###       ##   ###      ##   ##.      .#
                   ##      ####        ###   ###         .##  .     #.
                    .##      #.       ##       ###           ##     .##
                      ######         ##          ##         ###     ###
                       ###           ###          #####..###..##    ##.
                    .###         .#####                       ##     .#
                  ##.         ####                            ##    .#.
              #####        .###                               ##.   ##
              ##         ####                                  ##  ##
               #######.#.                                     ##  ###
                                                               #####

'@
    $logo -split "`r?`n" | ForEach-Object { Write-Host $_ -ForegroundColor Magenta }
    Write-Host ('=' * 81) -ForegroundColor Magenta
    Write-Host ''
}

function Invoke-Change {
    param([string]$Description, [scriptblock]$ScriptBlock, [string]$FailureLevel = 'ERROR')
    try { & $ScriptBlock }
    catch { Write-Log "$Description failed: $($_.Exception.Message)" }
}

function Invoke-Native {
    param([string]$Description, [string]$FilePath, [string[]]$Arguments = @(), [string]$FailureLevel = 'ERROR')
    Invoke-Change -Description $Description -FailureLevel $FailureLevel -ScriptBlock {
        $output = & $FilePath @Arguments 2>&1
        if ($LASTEXITCODE -ne 0) { throw "exit code $LASTEXITCODE. $($output -join ' ')" }
    }
}

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [ValidateSet('DWord', 'String')][string]$Type = 'DWord')
    Invoke-Change "Registry: $Path\$Name = $Value ($Type)" {
        if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
        New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
    }
}

function Set-RegMap {
    param([string]$Path, [hashtable]$Values, [string]$Type = 'DWord')
    foreach ($key in $Values.Keys) { Set-Reg $Path $key $Values[$key] $Type }
}

function Confirm-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not ([Security.Principal.WindowsPrincipal]::new($identity)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Log 'admin rights required'
        throw 'This script must be run as Administrator.'
    }
}

function Test-Confirm {
    param([string]$Prompt)
    if ($AutoConfirm) {
        Write-Host "$Prompt Y (auto)" -ForegroundColor Yellow
        return $true
    }
    (Read-Host $Prompt) -match '^(y|yes)$'
}

function Get-WellKnownGroupName {
    param([string]$Sid)
    (Get-LocalGroup -SID $Sid -ErrorAction Stop).Name
}

function Test-LocalGroupMember {
    param([string]$GroupName, [string]$UserName)
    try {
        $group = [ADSI]"WinNT://./$GroupName,group"
        foreach ($member in @($group.Invoke('Members'))) {
            $adsPath = [string]$member.GetType().InvokeMember('ADsPath', 'GetProperty', $null, $member, $null)
            if ($adsPath -match ('(^|/)' + [regex]::Escape($UserName) + '$')) { return $true }
        }
    }
    catch { Write-Log "Group membership check for '$GroupName' failed: $($_.Exception.Message)" }
    return $false
}

function Get-DefaultScanRoot {
    $root = if ([string]::IsNullOrWhiteSpace($env:SystemDrive)) { $env:USERPROFILE } else { "$($env:SystemDrive)\" }
    if ([string]::IsNullOrWhiteSpace($root) -or -not (Test-Path -LiteralPath $root)) {
        $root = if (-not [string]::IsNullOrWhiteSpace($env:USERPROFILE) -and (Test-Path -LiteralPath $env:USERPROFILE)) { $env:USERPROFILE } else { 'C:\' }
    }
    return $root
}

# True for Windows/Program Files/ProgramData\Microsoft paths, which hold built-in media.
function Test-SystemMediaPath {
    param([string]$Path)
    $fullPath = $Path
    try { $fullPath = [System.IO.Path]::GetFullPath($Path) } catch { }
    $excludedRoots = @($env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)})
    if (-not [string]::IsNullOrWhiteSpace($env:ProgramData)) { $excludedRoots += (Join-Path $env:ProgramData 'Microsoft') }
    foreach ($root in $excludedRoots) {
        $normalized = $root.TrimEnd('\')
        if ([string]::IsNullOrWhiteSpace($normalized)) { continue }
        if ($fullPath.Equals($normalized, [System.StringComparison]::OrdinalIgnoreCase) -or
            $fullPath.StartsWith($normalized + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
            return $true
        }
    }
    if ($fullPath -match '(?i)\\(System Volume Information|\$Recycle\.Bin)(\\|$)') { return $true }
    if ($fullPath -match '(?i)^[A-Za-z]:\\Windows\.old(\\|$)') { return $true }
    return $false
}

function Get-MediaFiles {
    param([string]$RootPath, [switch]$IncludeSystemMedia)
    $root = if ([string]::IsNullOrWhiteSpace($RootPath)) { Get-DefaultScanRoot } else { $RootPath.Trim() }
    if (-not (Test-Path -LiteralPath $root)) { throw "Path '$root' does not exist." }
    if ($root.TrimEnd('\') -match '^[A-Za-z]:$') {
        $candidates = @(Get-ChildItem -LiteralPath $root -File -Force -ErrorAction SilentlyContinue)
        foreach ($dir in @(Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue)) {
            if (-not $IncludeSystemMedia -and (Test-SystemMediaPath -Path $dir.FullName)) { continue }
            $candidates += @(Get-ChildItem -LiteralPath $dir.FullName -Recurse -File -Force -ErrorAction SilentlyContinue)
        }
    }
    else {
        $candidates = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue)
    }
    $files = @($candidates | Where-Object {
            $script:MediaExtensions -contains $_.Extension.TrimStart('.').ToLowerInvariant() -and
            ($IncludeSystemMedia -or -not (Test-SystemMediaPath -Path $_.FullName))
        } | Select-Object FullName, Name, Extension, Length, LastWriteTime)
    return @($files | Sort-Object Length -Descending)
}

function Show-MediaFileScan {
    param([string]$RootPath)
    $root = if ([string]::IsNullOrWhiteSpace($RootPath)) { Get-DefaultScanRoot } else { $RootPath.Trim() }
    Write-Host "Scanning '$root' for media files (system media is ignored)..." -ForegroundColor Cyan
    $files = @(Get-MediaFiles -RootPath $root)
    if ($files.Count -eq 0) {
        Write-Host 'No media files found outside system media locations.' -ForegroundColor Green
        return
    }
    Write-Host "Found $($files.Count) media file(s)" -ForegroundColor Yellow
    $files | Select-Object @{Name = 'Modified'; Expression = { $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm') } }, FullName |
        Format-Table -AutoSize -Wrap
   $review = @($files | Where-Object {
    $_.FullName -match '(?i)\\(Temp|Temporary Internet Files|Downloads|Users\\Public|ProgramData)\\' -and
    $_.FullName -notmatch [regex]::Escape($env:USERPROFILE)
})
    if ($review.Count -gt 0) {
        Write-Host "Review $($review.Count) media file(s) in Temp, Downloads, Public, or ProgramData:" -ForegroundColor Yellow
        foreach ($item in ($review | Select-Object -First 20)) { Write-Host "  - $($item.FullName)" -ForegroundColor Yellow }
        if ($review.Count -gt 20) { Write-Host "  ... and $($review.Count - 20) more." -ForegroundColor Yellow }
    }
}

# user list parsing
function Get-FormattedUserList {
    param([string]$Text)
    $result = @()
    $currentGroup = $null
    foreach ($line in ($Text -split "`r?`n")) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        if ($trimmed -match '^Authorized\s+Administrators\s*:\s*$') { $currentGroup = 'Admin'; continue }
        if ($trimmed -match '^Authorized\s+Users\s*:\s*$') { $currentGroup = 'User'; continue }
        if ($trimmed -match '^(password|pass)\s*:\s*') { continue }
        $normalized = $trimmed
        if ($normalized -match '^(?<Name>[^()]+?)(?:\s*\([^)]*\))?$') { $normalized = $matches['Name'].Trim() }
        if (-not [string]::IsNullOrWhiteSpace($normalized)) {
            $result += [PSCustomObject]@{ UserName = $normalized; IsAdmin = ($currentGroup -eq 'Admin') }
        }
    }
    return $result
}

# user list import
function Import-ApprovedUserList {
    param([Parameter(Mandatory = $true)][string]$FormattedText)
    if ([string]::IsNullOrWhiteSpace($FormattedText)) { throw 'No user list was provided.' }
    $parsedUsers = @(Get-FormattedUserList -Text $FormattedText)
    if ($parsedUsers.Count -eq 0) { throw 'No valid local users were found in the pasted list.' }
    $byName = @{}
    foreach ($entry in $parsedUsers) {
        $key = $entry.UserName.ToLowerInvariant()
        if ($byName.ContainsKey($key)) {
            if ($entry.IsAdmin) { $byName[$key].IsAdmin = $true }
        }
        else { $byName[$key] = [PSCustomObject]@{ UserName = $entry.UserName; IsAdmin = $entry.IsAdmin } }
    }
    $script:ApprovedUsers = @($byName.Values)
    return $script:ApprovedUsers
}

function Read-ConsoleLines {
    $lines = while (($l = Read-Host) -ne 'END') { $l }
    return ($lines -join "`n")
}

function Get-ClipboardText {
    try {
        $text = Get-Clipboard -Raw -ErrorAction Stop
        if (-not [string]::IsNullOrWhiteSpace($text)) { return $text }
        Write-Log 'The clipboard is empty.'
    }
    catch { Write-Log "Could not read the clipboard: $($_.Exception.Message)" }
    return $null
}

# Load the approved user list from the clipboard (the list copied with Ctrl+C).
# Returns $true when a usable list was loaded. The existing list is left alone on failure.
function Import-ApprovedUserListFromClipboard {
    $clipboardText = Get-ClipboardText
    if (-not $clipboardText) { return $false }
    try { $null = Import-ApprovedUserList -FormattedText $clipboardText }
    catch {
        Write-Log "The clipboard does not contain a usable user list: $($_.Exception.Message)"
        return $false
    }
    $localUserNames = @(Get-LocalUser -ErrorAction SilentlyContinue | ForEach-Object { $_.Name.ToLowerInvariant() })
    if ($localUserNames.Count -gt 0) {
        $knownUsers = @($script:ApprovedUsers | Where-Object { $localUserNames -contains $_.UserName.ToLowerInvariant() })
        if ($knownUsers.Count -eq 0) {
            Write-Log 'The clipboard list names no existing local users.'
            $script:ApprovedUsers = @()
            return $false
        }
    }
    return $true
}

function Read-MultilineText {
    $mode = Read-Host 'Load the list from [C]lipboard or [T]ype/paste lines (finish with a line containing only END)'
    if ($mode.Trim() -match '^[Cc]') {
        $clipboardText = Get-ClipboardText
        if ($clipboardText) { return $clipboardText }
        Write-Log 'Falling back to typing/pasting.'
    }
    return (Read-ConsoleLines)
}

#New Group
function New-CyberGroup {
    param([Parameter(Mandatory = $true)][string]$Name, [string]$Description = ' N/A')
    $existingGroup = Get-LocalGroup -Name $Name -ErrorAction SilentlyContinue
    if ($existingGroup) {
        Write-Host "Group '$Name' already exists."
        return $existingGroup
    }
    Invoke-Change "Create local group '$Name'" {
        New-LocalGroup -Name $Name -Description $Description -ErrorAction Stop | Out-Null
        Write-Host "Created group '$Name'." -ForegroundColor Green
    }
}

# New User
function New-CyberUser {
    param(
        [Parameter(Mandatory = $true)][string]$UserName,
        [System.Security.SecureString]$SecurePassword,
        [string]$FullName = 'README USER',
        [string]$Description = 'README USER'
    )
    $existingUser = Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue
    if ($existingUser) {
        Write-Host "User '$UserName' already exists."
        return $existingUser
    }
    $params = @{ Name = $UserName; Password = $SecurePassword }
    if (-not [string]::IsNullOrWhiteSpace($FullName)) { $params['FullName'] = $FullName }
    if (-not [string]::IsNullOrWhiteSpace($Description)) { $params['Description'] = $Description }
    New-LocalUser @params -ErrorAction Stop | Out-Null
    Write-Host "Created user '$UserName'." -ForegroundColor Green
}

# Add User to Group
function Add-CyberUserToGroup {
    param([Parameter(Mandatory = $true)][string[]]$UserName, [Parameter(Mandatory = $true)][string]$GroupName)
    # Trim stray commas and spaces from the name list.
    $names = @($UserName | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
    if ($names.Count -eq 0) { throw 'No usernames given.' }
    $missing = @($names | Where-Object { !(Get-LocalUser -Name $_ -ErrorAction SilentlyContinue) })
    if ($missing.Count -gt 0) { throw "These users do not exist: $($missing -join ', ')" }
    if (-not (Get-LocalGroup -Name $GroupName -ErrorAction SilentlyContinue)) {
        New-CyberGroup -Name $GroupName | Out-Null
        if (-not (Get-LocalGroup -Name $GroupName -ErrorAction SilentlyContinue)) {
            throw "Group '$GroupName' does not exist and could not be created."
        }
    }
    foreach ($name in $names) {
        if (Test-LocalGroupMember -GroupName $GroupName -UserName $name) {
            Write-Host "$name is already in $GroupName"
            continue
        }
        Invoke-Change "Add '$name' to group '$GroupName'" {
            Add-LocalGroupMember -Group $GroupName -Member $name -ErrorAction Stop
            Write-Host "Added $name to $GroupName" -ForegroundColor Green
        }
    }
}

# Add User to RDP Group
function Add-CyberUserToRdpGroup {
    param([Parameter(Mandatory = $true)][string]$UserName)
    $rdpGroup = Get-WellKnownGroupName -Sid 'S-1-5-32-555'   # Remote Desktop Users
    Add-CyberUserToGroup -UserName $UserName -GroupName $rdpGroup
}

# Remove User from Group
function Remove-CyberUserFromGroup {
    param([Parameter(Mandatory = $true)][string]$UserName, [Parameter(Mandatory = $true)][string]$GroupName)
    if (-not (Get-LocalGroup -Name $GroupName -ErrorAction SilentlyContinue)) {
        Write-Host "Group '$GroupName' does not exist."
        return
    }
    if (-not (Test-LocalGroupMember -GroupName $GroupName -UserName $UserName)) {
        Write-Host "'$UserName' is not a member of '$GroupName'."
        return
    }
    Invoke-Change "Remove '$UserName' from group '$GroupName'" {
        Remove-LocalGroupMember -Group $GroupName -Member $UserName -ErrorAction Stop
        Write-Host "Removed '$UserName' from '$GroupName'." -ForegroundColor Green
    }
}

# Require a password change at next logon
function Set-RequiredPasswordChange {
    param([Parameter(Mandatory = $true)][string]$UserName)
    Invoke-Native "Require password change at next logon for '$UserName'" 'net' `
        @('user', $UserName, '/logonpasswordchg:yes', '/passwordreq:yes') -FailureLevel WARN
}

# Set All User Passwords
function Set-AllUserPasswords {
    param([System.Security.SecureString]$SecurePassword)
    $current = $env:USERNAME
    $targets = @(Get-LocalUser | Where-Object {
            $_.Enabled -and $_.SID.Value -notmatch $BuiltInSidPattern -and $_.Name -ne $current
        })
    if ($targets.Count -eq 0) {
        Write-Host 'No eligible accounts found.'
        return
    }
    Write-Host 'Passwords will be reset for:'
    $targets | ForEach-Object { Write-Host "  - $($_.Name)" }
    Write-Host "(Built-in accounts and the current user '$current' are skipped.)" -ForegroundColor Yellow
    if (-not (Test-Confirm 'Continue? [Y/N]')) {
        Write-Host 'Cancelled.' -ForegroundColor Yellow
        return
    }
    if (-not $SecurePassword) { $SecurePassword = Get-ScriptPassword 'Enter the new password' }
    foreach ($target in $targets) {
        $targetName = $target.Name
        Invoke-Change "Reset password for '$targetName'" {
            Set-LocalUser -Name $targetName -Password $SecurePassword -ErrorAction Stop
            Write-Host "Password updated for: $targetName" -ForegroundColor Green
        }
        Set-RequiredPasswordChange -UserName $targetName
    }
}

# Disable Service
function Disable-ServiceSafely {
    param([string]$ServiceName)
    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    Invoke-Change "Stop and disable service '$ServiceName'" {
        if ($svc.Status -ne 'Stopped') { Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue }
        Set-Service -Name $ServiceName -StartupType Disabled -ErrorAction Stop
        Write-Host "Disabled service: $ServiceName"
    }
}

function Disable-OptionalFeatureSafely {
    param([string]$FeatureName)
    try { $feature = Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop }
    catch { return }
    if ($feature.State -ne 'Enabled') { return }
    Invoke-Change "Disable optional feature '$FeatureName'" {
        Disable-WindowsOptionalFeature -Online -FeatureName $FeatureName -NoRestart -ErrorAction Stop | Out-Null
        Write-Host "Disabled feature: $FeatureName"
    }
}

# Netcat is commonly hidden as mfc.exe; stop the process before deleting the file.
function Remove-Netcat {
    foreach ($file in @("$env:SystemRoot\System32\mfc.exe", "$env:SystemRoot\SysWOW64\mfc.exe")) {
        if (!(Test-Path $file)) { continue }
        Invoke-Change "Delete netcat $file" {
            Get-Process mfc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 500
            Remove-Item $file -Force -ErrorAction Stop
            Write-Host "Deleted $file"
        }
    }
    # Warn if a service still points at the removed binary.
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue |
        Where-Object { $_.PathName -like '*mfc.exe*' } |
        ForEach-Object { Write-Log "Service '$($_.Name)' is pointing at mfc.exe" }
}

# Return installed desktop apps (registry uninstall entries) and Appx packages.
function Get-InstalledApplication {
    $apps = @()
    foreach ($root in @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
            'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
        )) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        foreach ($key in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
            $props = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
            if ([string]::IsNullOrWhiteSpace($props.DisplayName)) { continue }
            if ($props.SystemComponent -eq 1 -or $props.ParentKeyName) { continue }
            if ([string]::IsNullOrWhiteSpace($props.UninstallString) -and [string]::IsNullOrWhiteSpace($props.QuietUninstallString)) { continue }
            $apps += [PSCustomObject]@{
                Name                 = [string]$props.DisplayName
                Version              = [string]$props.DisplayVersion
                Publisher            = [string]$props.Publisher
                UninstallString      = [string]$props.UninstallString
                QuietUninstallString = [string]$props.QuietUninstallString
                Source               = 'Registry'
                Key                  = $key.PSPath
            }
        }
    }
    try {
        foreach ($package in @(Get-AppxPackage -ErrorAction Stop)) {
            $apps += [PSCustomObject]@{
                Name                 = [string]$package.Name
                Version              = [string]$package.Version
                Publisher            = [string]$package.Publisher
                UninstallString      = ''
                QuietUninstallString = ''
                Source               = 'Appx'
                Key                  = [string]$package.PackageFullName
            }
        }
    }
    catch { Write-Log "Appx enumeration failed: $($_.Exception.Message)" }
    return @($apps | Sort-Object Name, Source)
}

# Run one app's uninstaller and wait for it to finish before returning.
function Uninstall-Application {
    param($Application)

    if ($Application.Source -eq 'Appx') {
        $package = Get-AppxPackage -Name $Application.Name -ErrorAction SilentlyContinue |
            Where-Object { $_.PackageFullName -eq $Application.Key }
        if (-not $package) { throw "Package '$($Application.Name)' is no longer installed." }
        try { Remove-AppxPackage -Package $package.PackageFullName -AllUsers -ErrorAction Stop }
        catch { Remove-AppxPackage -Package $package.PackageFullName -ErrorAction Stop }
        # Remove the provisioned copy so new users do not get it back.
        try {
            foreach ($provisioned in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop |
                        Where-Object { $_.DisplayName -eq $Application.Name })) {
                Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
            }
        }
        catch { Write-Log "Provisioned package cleanup skipped: $($_.Exception.Message)" }
        return
    }

    $uninstallCommand = if ([string]::IsNullOrWhiteSpace($Application.UninstallString)) {
        $Application.QuietUninstallString
    }
    else { $Application.UninstallString }

    if ([string]::IsNullOrWhiteSpace($uninstallCommand)) {
        throw "No uninstall command was found for '$($Application.Name)'."
    }

    $command = $uninstallCommand.Trim()
    $exe = $command
    $arguments = ''
    if ($command.StartsWith('"')) {
        $closing = $command.IndexOf('"', 1)
        if ($closing -gt 0) {
            $exe = $command.Substring(1, $closing - 1)
            $arguments = $command.Substring($closing + 1).Trim()
        }
    }
    elseif ($command -match '^(?<exe>\S+)\s+(?<args>.+)$') {
        $exe = $Matches['exe']
        $arguments = $Matches['args']
    }

    # Uninstall strings sometimes use msiexec /I (modify); /X actually removes the product.
    if ([System.IO.Path]::GetFileNameWithoutExtension($exe) -ieq 'msiexec' -and $arguments -match '^/I') {
        $arguments = $arguments -replace '^/I', '/X'
    }

    $startParams = @{ FilePath = $exe; Wait = $true; PassThru = $true }
    if ($arguments) { $startParams['ArgumentList'] = $arguments }
    $process = Start-Process @startParams
    if ($process.ExitCode -ne 0) {
        Write-Log "Uninstaller for '$($Application.Name)' exited with code $($process.ExitCode)."
    }
}

# Delete each app in a comma-separated list one at a time, waiting on each uninstaller.
function Remove-ApplicationByName {
    param([string[]]$Name)

    $names = @($Name | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if ($names.Count -eq 0) { throw 'Enter at least one application name.' }

    $installed = @(Get-InstalledApplication)
    foreach ($appName in $names) {
        Write-Host ''
        Write-Host "Searching for '$appName'..." -ForegroundColor Cyan
        $wildcard = [System.Management.Automation.WildcardPattern]::new(
            "*$([System.Management.Automation.WildcardPattern]::Escape($appName))*",
            [System.Management.Automation.WildcardOptions]::IgnoreCase)
        $found = @($installed | Where-Object { $wildcard.IsMatch($_.Name) })

        if ($found.Count -eq 0) {
            Write-Host "No installed app matched '$appName'." -ForegroundColor Yellow
            continue
        }

        $target = $null
        if ($found.Count -eq 1) {
            $target = $found[0]
        }
        else {
            Write-Host "Found $($found.Count) apps matching '$appName':"
            for ($i = 0; $i -lt $found.Count; $i++) {
                Write-Host ("  {0}: {1} {2} [{3}]" -f ($i + 1), $found[$i].Name, $found[$i].Version, $found[$i].Source)
            }
            $selection = Read-Host 'Enter the number to delete, or press Enter to skip'
            if ([string]::IsNullOrWhiteSpace($selection)) {
                Write-Host "Skipped '$appName'." -ForegroundColor Yellow
                continue
            }
            $index = 0
            if (-not [int]::TryParse($selection, [ref]$index) -or $index -lt 1 -or $index -gt $found.Count) {
                Write-Host "Invalid selection; skipped '$appName'." -ForegroundColor Yellow
                continue
            }
            $target = $found[$index - 1]
        }

        if (-not (Test-Confirm "Delete '$($target.Name)'? (y/n)")) {
            Write-Host "Skipped '$($target.Name)'." -ForegroundColor Yellow
            continue
        }

        try {
            Write-Host "Uninstalling '$($target.Name)'..." -ForegroundColor Cyan
            Uninstall-Application -Application $target
            $installed = @($installed | Where-Object { $_.Key -ne $target.Key })
            Write-Host "Finished '$($target.Name)'. Moving to the next app." -ForegroundColor Green
        }
        catch { Write-Log "Could not delete '$($target.Name)': $($_.Exception.Message)" }
    }
    Write-Host ''
    Write-Host 'App deletion finished.' -ForegroundColor Green
}

# Open each application's download page in the default browser for manual install or update.
function Open-Downloads {
    foreach ($app in $DownloadPages) {
        try {
            Start-Process $app.Url -ErrorAction Stop
            Write-Host "opened $($app.Name): $($app.Url)" -ForegroundColor Green
        }
        catch { Write-Log "could not open the $($app.Name) page: $($_.Exception.Message)" }
    }
    Write-Host 'install or update them from the pages that opened.' -ForegroundColor Yellow
}

# Ensure a service exists, has the right startup type, and is running.
function Ensure-Service {
    param([string]$Name, [string]$StartupType = 'Automatic', [switch]$OnlyFixDisabled)
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    Invoke-Change "Ensure service '$Name' is $StartupType and running" {
        $needsFix = if ($OnlyFixDisabled) { $svc.StartType -eq 'Disabled' } else { $svc.StartType -ne $StartupType }
        if ($needsFix) { Set-Service -Name $Name -StartupType $StartupType -ErrorAction Stop }
        if ($svc.Status -ne 'Running') { Start-Service -Name $Name -ErrorAction SilentlyContinue }
    }
}

function Set-UpdatePolicy {
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'NoAutoUpdate' 0
    Invoke-Change 'Remove Windows Update access restrictions' {
        Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' `
            -Name 'DisableWindowsUpdateAccess' -ErrorAction SilentlyContinue
    }
}

# Configure Windows Update to check for, download, and install updates automatically.
function Enable-AutomaticUpdates {
    foreach ($serviceName in @('wuauserv', 'BITS', 'UsoSvc')) {
        Ensure-Service -Name $serviceName -StartupType Manual -OnlyFixDisabled
    }
    $auKeys = @('NoAutoUpdate', 'AUOptions', 'ScheduledInstallDay', 'ScheduledInstallTime',
        'AutoInstallMinorUpdates', 'DetectionFrequencyEnabled', 'DetectionFrequency')
    $auValues = @(0, 4, 0, 3, 1, 1, 22)
    foreach ($auPath in @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update',
            'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
        )) {
        for ($i = 0; $i -lt $auKeys.Count; $i++) { Set-Reg $auPath $auKeys[$i] $auValues[$i] }
    }
    Set-UpdatePolicy
    Write-Host 'Windows Update is configured to check for and install updates automatically.' -ForegroundColor Green
}

# Firewall and Defender Settings
function Enable-WindowsSecurityBaseline {
    $logDir = Join-Path $env:SystemRoot 'System32\LogFiles\Firewall'
    if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
    foreach ($fwProfile in @('Domain', 'Public', 'Private')) {
        Invoke-Change "Enable firewall profile '$fwProfile'" {
            Set-NetFirewallProfile -Name $fwProfile -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow `
                -NotifyOnListen True -LogFileName (Join-Path $logDir 'pfirewall.log') -LogMaxSizeKilobytes 4096 `
                -LogBlocked True -LogAllowed False -ErrorAction Stop
        }
    }
    foreach ($serviceName in @('MpsSvc', 'WinDefend', 'wscsvc')) {
        Ensure-Service -Name $serviceName -StartupType Automatic
    }
    $uacPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    Set-RegMap 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection' @{
        DisableRealtimeMonitoring = 0; DisableBehaviorMonitoring = 0
        DisableOnAccessProtection = 0; DisableScanOnRealtimeEnable = 0
    }
    Set-RegMap $uacPath @{ EnableLUA = 1; ConsentPromptBehaviorAdmin = 2; PromptOnSecureDesktop = 1 }
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' 'EnableScriptBlockLogging' 1
    Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' 'SmartScreenEnabled' 'RequireAdmin' String
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableSmartScreen' 1
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'ShellSmartScreenLevel' 'Block' String
    Set-RegMap 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' @{ SmartScreenEnabled = 1; SmartScreenPuaEnabled = 1 }
    Set-RegMap 'HKLM:\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters' @{
        RequireSignOrSeal = 1; SealSecureChannel = 1; SignSecureChannel = 1
        RequireStrongKey = 1; DisablePasswordChange = 0; MaximumPasswordAge = 30
    }
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\LDAP' 'ldapclientintegrity' 1
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa\MSV1_0' 'UseMachineId' 1
    Set-RegMap 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' @{
        RestrictNullSessAccess = 1; SmbServerNameHardeningLevel = 1
    }
    Set-RegMap $uacPath @{ NoConnectedUser = 3; UndockWithoutLogon = 0 }
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Providers\LanMan Print Services\Servers' 'AddPrinterDrivers' 1
    Set-RegMap 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Setup\RecoveryConsole' @{ SecurityLevel = 0; SetCommand = 0 }
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'obcaseinsensitive' 1
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'ProtectionMode' 1
    Invoke-Change 'Blank optional subsystems' {
        New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\SubSystems' `
            -Name 'Optional' -PropertyType MultiString -Value @() -Force | Out-Null
    }
    foreach ($setting in @(
            @{ DisableRealtimeMonitoring = $false },
            @{ PUAProtection = 1 },
            @{ ScanAvgCPULoadFactor = 5 },
            @{ MAPSReporting = 1 }
        )) {
        Invoke-Change "Defender preference: $($setting.Keys | Select-Object -First 1)" {
            Set-MpPreference @setting -ErrorAction Stop
        }
    }
}

# Apply an INF template with secedit.
function Invoke-Secedit {
    param([string]$Inf, [string]$Name, [string]$Area, [string]$DbPath)
    Invoke-Change "Apply secedit $Name policy" {
        $tempDir = Join-Path $env:TEMP 'CyberHardening'
        if (-not (Test-Path -LiteralPath $tempDir)) { New-Item -ItemType Directory -Path $tempDir -Force | Out-Null }
        $infPath = Join-Path $tempDir "$Name.inf"
        Set-Content -Path $infPath -Value $Inf -Encoding Unicode
        if (-not $DbPath) { $DbPath = Join-Path $tempDir "$Name.sdb" }
        $output = secedit /configure /db $DbPath /cfg $infPath /areas $Area /quiet 2>&1
        if ($LASTEXITCODE -ne 0) { throw "secedit exit code $LASTEXITCODE. $($output -join ' ')" }
    }
}

# Password Policy and Lockout Settings
function Set-PasswordAndLockoutPolicy {
    Invoke-Native 'Min password length 10' 'net' @('accounts', '/minpwlen:10')
    Invoke-Native 'Max password age 60'    'net' @('accounts', '/maxpwage:60')
    Invoke-Native 'Min password age 1'     'net' @('accounts', '/minpwage:1')
    Invoke-Native 'Password history 24'    'net' @('accounts', '/uniquepw:24')
    Invoke-Native 'Lockout threshold 10'   'net' @('accounts', '/lockoutthreshold:10')
    Invoke-Native 'Lockout duration 30'    'net' @('accounts', '/lockoutduration:30')
    Invoke-Native 'Lockout window 30'      'net' @('accounts', '/lockoutwindow:30')
    $inf = @'
[Unicode]
Unicode=yes

[Version]
signature="$CHICAGO$"
Revision=1

[System Access]
MinimumPasswordAge = 1
MaximumPasswordAge = 60
MinimumPasswordLength = 10
PasswordComplexity = 1
PasswordHistorySize = 24
ClearTextPassword = 0
LockoutBadCount = 10
ResetLockoutCount = 30
LockoutDuration = 30
'@
    Invoke-Secedit -Inf $inf -Name 'CyberHardening' -Area SECURITYPOLICY `
        -DbPath "$env:windir\security\database\securepc.sdb"
    Invoke-Native 'Enable success/failure auditing for all categories' 'auditpol' @('/set', '/category:*', '/success:enable', '/failure:enable')
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'SCENoApplyLegacyAuditPolicy' 1
}

# User Rights Assignment
function Set-UserRightsAssignment {
    # Well-known SIDs: 544 Administrators, 545 Users, 546 Guests, 551 Backup Operators,
    # 555 Remote Desktop Users, 6 SERVICE, 19 LOCAL SERVICE, 20 NETWORK SERVICE.
    $inf = @'
[Unicode]
Unicode=yes

[Version]
signature="$CHICAGO$"
Revision=1

[Privilege Rights]
SeTrustedCredManAccessPrivilege =
SeNetworkLogonRight = *S-1-5-32-544
SeTcbPrivilege =
SeAssignPrimaryTokenPrivilege = *S-1-5-19,*S-1-5-20
SeIncreaseQuotaPrivilege = *S-1-5-32-544,*S-1-5-19,*S-1-5-20
SeInteractiveLogonRight = *S-1-5-32-544,*S-1-5-32-545
SeRemoteInteractiveLogonRight = *S-1-5-32-544,*S-1-5-32-555
SeBackupPrivilege = *S-1-5-32-544
SeSystemTimePrivilege = *S-1-5-32-544,*S-1-5-19
SeTimeZonePrivilege = *S-1-5-32-544,*S-1-5-19,*S-1-5-32-545
SeCreatePagefilePrivilege = *S-1-5-32-544
SeCreateTokenPrivilege =
SeCreateGlobalPrivilege = *S-1-5-32-544,*S-1-5-19,*S-1-5-20,*S-1-5-6
SeCreatePermanentPrivilege =
SeCreateSymbolicLinkPrivilege = *S-1-5-32-544
SeDebugPrivilege = *S-1-5-32-544
SeDenyNetworkLogonRight = *S-1-5-32-546
SeDenyBatchLogonRight = *S-1-5-32-546
SeDenyServiceLogonRight = *S-1-5-32-546
SeDenyInteractiveLogonRight = *S-1-5-32-546
SeDenyRemoteInteractiveLogonRight = *S-1-5-32-546
SeEnableDelegationPrivilege =
SeRemoteShutdownPrivilege = *S-1-5-32-544
SeAuditPrivilege = *S-1-5-19,*S-1-5-20
SeImpersonatePrivilege = *S-1-5-6,*S-1-5-19,*S-1-5-20,*S-1-5-32-544,*S-1-5-99-216390572-1995538116-3857911515-2404958512-2623887229
SeIncreaseBasePriorityPrivilege = *S-1-5-32-544,*S-1-5-90-0
SeLoadDriverPrivilege = *S-1-5-32-544
SeLockMemoryPrivilege =
SeBatchLogonRight = *S-1-5-32-544
SeShutdownPrivilege = *S-1-5-32-544,*S-1-5-32-545
SeSecurityPrivilege = *S-1-5-32-544
SeTakeOwnershipPrivilege = *S-1-5-32-544
SeProfileSingleProcessPrivilege = *S-1-5-32-544
SeRestorePrivilege = *S-1-5-32-544
SeManageVolumePrivilege = *S-1-5-32-544
SeSystemEnvironmentPrivilege = *S-1-5-32-544
SeRelabelPrivilege =
'@
    Invoke-Secedit -Inf $inf -Name 'CyberHardeningRights' -Area USER_RIGHTS
}

# Remove unapproved users from a local group
function Remove-UnauthorizedGroupMembers {
    param([Parameter(Mandatory = $true)][string]$GroupName, [string[]]$KeepNames = @())
    if (-not (Get-LocalGroup -Name $GroupName -ErrorAction SilentlyContinue)) { return }
    $keep = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $script:ApprovedUsers) { $null = $keep.Add($entry.UserName) }
    foreach ($name in $KeepNames) { $null = $keep.Add($name) }
    $null = $keep.Add($env:USERNAME)
    foreach ($member in @(Get-LocalGroupMember -Group $GroupName -ErrorAction SilentlyContinue)) {
        if ($member.ObjectClass -ne 'User') { continue }
        $memberName = $member.Name -replace '^.*\\', ''
        if ($keep.Contains($memberName)) { continue }
        Invoke-Change "Remove unapproved user '$memberName' from '$GroupName'" {
            Remove-LocalGroupMember -Group $GroupName -Member $member -ErrorAction Stop
            Write-Host "Removed '$memberName' from '$GroupName'." -ForegroundColor Green
        }
    }
}

# Approved User Review
function Invoke-AccountReview {
    $current = $env:USERNAME
    $adminGroupName = Get-WellKnownGroupName -Sid 'S-1-5-32-544'
    $userGroupName = Get-WellKnownGroupName -Sid 'S-1-5-32-545'
    $approvedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $script:ApprovedUsers) { $null = $approvedSet.Add($entry.UserName) }
    foreach ($localUser in @(Get-LocalUser | Where-Object { $_.SID.Value -notmatch $BuiltInSidPattern -and -not $approvedSet.Contains($_.Name) })) {
        $name = $localUser.Name
        if ($name -ieq $current) {
            Write-Log "Skipping '$name': it is the account running this script and is not on the approved list."
            continue
        }
        if ($localUser.Enabled -and (Test-Confirm "User '$name' is not in the approved list. Disable this account? [Y/N]")) {
            Invoke-Change "Disable account '$name'" {
                Disable-LocalUser -Name $name -ErrorAction Stop
                Write-Host "Disabled '$name'." -ForegroundColor Green
            }
        }
        if (Test-LocalGroupMember -GroupName $adminGroupName -UserName $name) {
            Invoke-Change "Remove unapproved account '$name' from '$adminGroupName'" {
                Remove-LocalGroupMember -Group $adminGroupName -Member $name -ErrorAction Stop
                Write-Host "Removed '$name' from $adminGroupName." -ForegroundColor Green
            }
        }
    }
    foreach ($entry in $script:ApprovedUsers) {
        $name = $entry.UserName
        $localUser = Get-LocalUser -Name $name -ErrorAction SilentlyContinue
        if (-not $localUser) {
            Write-Log "Approved user '$name' does not exist locally; skipping."
            continue
        }
        $isAdminMember = Test-LocalGroupMember -GroupName $adminGroupName -UserName $name
        if ($entry.IsAdmin) {
            if (-not $isAdminMember) {
                Invoke-Change "Add '$name' to '$adminGroupName'" {
                    Add-LocalGroupMember -Group $adminGroupName -Member $name -ErrorAction Stop
                }
            }
        }
        else {
            if ($isAdminMember) {
                if ($name -ieq $current) { Write-Log "Refusing to demote '$name': it is the account running this script." }
                else {
                    Invoke-Change "Remove '$name' from '$adminGroupName'" {
                        Remove-LocalGroupMember -Group $adminGroupName -Member $name -ErrorAction Stop
                    }
                }
            }
            if (-not (Test-LocalGroupMember -GroupName $userGroupName -UserName $name)) {
                Invoke-Change "Add '$name' to '$userGroupName'" {
                    Add-LocalGroupMember -Group $userGroupName -Member $name -ErrorAction Stop
                }
            }
        }
        if ($null -eq $localUser.PasswordLastSet) {
            Write-Log "User '$name' has no password set; skipping password-required and password-expiry enforcement."
            continue
        }
        if (-not $localUser.PasswordRequired) {
            Invoke-Native "Require password for '$name'" 'net' @('user', $name, '/passwordreq:yes') -FailureLevel WARN
        }
        if ($null -eq $localUser.PasswordExpires) {
            Invoke-Change "Allow password expiry for '$name'" {
                try { Set-LocalUser -Name $name -PasswordNeverExpires $false -ErrorAction Stop }
                catch {
                    Write-Log ("Cannot enable password expiry for '{0}': {1} " +
                        "The user must set a policy-compliant password first, then re-run hardening.") `
                        -f $name, $_.Exception.Message
                }
            }
        }
        Set-RequiredPasswordChange -UserName $name
    }
    $approvedAdminsEnabled = @($script:ApprovedUsers | Where-Object {
            $_.IsAdmin -and
            (Get-LocalUser -Name $_.UserName -ErrorAction SilentlyContinue).Enabled -and
            (Test-LocalGroupMember -GroupName $adminGroupName -UserName $_.UserName)
        })
    $builtInAdmin = Get-LocalUser | Where-Object { $_.SID.Value -match '-500$' } | Select-Object -First 1
    if ($builtInAdmin -and $builtInAdmin.Enabled) {
        if ($builtInAdmin.Name -ieq $current) {
            Write-Log "Not disabling built-in Administrator '$($builtInAdmin.Name)': you are logged in as it."
        }
        elseif ($approvedAdminsEnabled.Count -eq 0) {
            Write-Log 'Not disabling built-in Administrator: no enabled approved administrator exists (lock-out risk).'
        }
        else {
            Invoke-Change "Disable built-in Administrator '$($builtInAdmin.Name)'" {
                Disable-LocalUser -Name $builtInAdmin.Name -ErrorAction Stop
            }
        }
    }
    $guest = Get-LocalUser | Where-Object { $_.SID.Value -match '-501$' } | Select-Object -First 1
    if ($guest -and $guest.Enabled) {
        Invoke-Change "Disable Guest account '$($guest.Name)'" {
            Disable-LocalUser -Name $guest.Name -ErrorAction Stop
        }
    }
    $guestsGroup = Get-LocalGroup -SID 'S-1-5-32-546' -ErrorAction SilentlyContinue
    if ($guestsGroup) {
        $keepNames = @()
        if ($guest) { $keepNames += $guest.Name }
        Remove-UnauthorizedGroupMembers -GroupName $guestsGroup.Name -KeepNames $keepNames
    }
    foreach ($sid in @(
            'S-1-5-32-551',   # Backup Operators
            'S-1-5-32-555',   # Remote Desktop Users
            'S-1-5-32-556',   # Network Configuration Operators
            'S-1-5-32-578'    # Hyper-V Administrators
        )) {
        $privilegedGroup = Get-LocalGroup -SID $sid -ErrorAction SilentlyContinue
        if ($privilegedGroup) { Remove-UnauthorizedGroupMembers -GroupName $privilegedGroup.Name }
    }
}

# Create or refresh the lockout-recovery administrator.
function New-BackupAccount {
    param([string]$Name = 'backup')
    $adminGroup = Get-WellKnownGroupName -Sid 'S-1-5-32-544'
    Invoke-Change "Create or refresh backup account '$Name'" {
        $secure = ConvertTo-SecureString $DefaultPassword -AsPlainText -Force
        if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
            Set-LocalUser -Name $Name -Password $secure -PasswordNeverExpires $true -ErrorAction Stop
        }
        else {
            New-LocalUser -Name $Name -Password $secure -FullName 'Backup recovery account' `
                -Description 'Local lockout recovery account' -PasswordNeverExpires -ErrorAction Stop | Out-Null
        }
        Enable-LocalUser -Name $Name -ErrorAction Stop
        if (Get-Command Unlock-LocalUser -ErrorAction SilentlyContinue) {
            Unlock-LocalUser -Name $Name -ErrorAction SilentlyContinue
        }
        if (-not (Test-LocalGroupMember -GroupName $adminGroup -UserName $Name)) {
            Add-LocalGroupMember -Group $adminGroup -Member $Name -ErrorAction Stop
        }
        Invoke-Native "Allow immediate logon for '$Name'" 'net' @('user', $Name, '/logonpasswordchg:no') -FailureLevel WARN
        Write-Host "Backup account '$Name' is ready (default password)." -ForegroundColor Green
    }
}

# UAC and Logon Settings
function Set-UacAndLogonSettings {
    $sys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    Set-RegMap $sys @{
        EnableLUA = 1; ConsentPromptBehaviorAdmin = 2; ConsentPromptBehaviorUser = 0
        PromptOnSecureDesktop = 1; EnableInstallerDetection = 1; ValidateAdminCodeSignatures = 0
        EnableVirtualization = 1; EnableSecureUIAPaths = 1; DontDisplayLastUserName = 1
        ShutdownWithoutLogon = 0; HideFastUserSwitching = 1; FilterAdministratorToken = 1
        InactivityTimeoutSecs = 900; PasswordExpiryWarning = 14; DisableCAD = 0
        MaxDevicePasswordFailedAttempts = 10; DontDisplayLockedUserId = 3
    }
    # Do not enumerate administrator accounts on the elevation prompt.
    Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\CredUI' 'EnumerateAdministrators' 0
    $winlogon = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-RegMap $winlogon @{
        AutoAdminLogon = '0'; ForceAutoLogon = '0'; CachedLogonsCount = '4'; ScRemoveOption = '1'
    } -Type String
    Set-RegMap $winlogon @{ AutoLogonCount = 0; ScForceOption = 0; ForceUnlockLogon = 0 }
    Invoke-Change 'Remove stored DefaultPassword (auto-logon) if present' {
        Remove-ItemProperty -Path $winlogon -Name 'DefaultPassword' -ErrorAction SilentlyContinue
    }
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' 'EnableScriptBlockLogging' 1
    Set-RegMap 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' @{
        NoDriveTypeAutoRun = 255; NoAutorun = 1
    }
    Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers' 'DisableAutoplay' 1
    $desktop = 'HKCU:\Control Panel\Desktop'
    $screenSaver = if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\logon.scr')) { 'logon.scr' } else { 'scrnsave.scr' }
    Set-RegMap $desktop @{
        ScreenSaveTimeOut = '600'; 'SCRNSAVE.EXE' = $screenSaver; ScreenSaverIsSecure = '1'; ScreenSaveActive = '1'
    } -Type String
    Invoke-Change 'Remove OneDrive autorun entry' {
        Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'OneDrive' -ErrorAction SilentlyContinue
    }
}

function Set-ServicesAndFeatures {
    foreach ($svcName in @('upnphost', 'SSDPSRV', 'Telnet', 'SNMPTRAP', 'RemoteRegistry', 'Fax', 'simptcp')) {
        Disable-ServiceSafely -ServiceName $svcName
    }
    Ensure-Service -Name 'Wecsvc' -StartupType Automatic
    foreach ($feature in @(
            'TelnetClient', 'TelnetServer', 'SNMP', 'RIPListener', 'ClientForNFS',
            'IIS-WebServerRole', 'IIS-WebServer', 'MSMQ-Server', 'WCF-Services45', 'SMB1Protocol', 'TFTP-Client',
            'Simple-TCPIP'
        )) {
        Disable-OptionalFeatureSafely -FeatureName $feature
    }
    Invoke-Change 'Disable SMBv1 server' {
        Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction Stop
    }
}

function Set-NetworkHardening {
    foreach ($dns in @(Get-DnsClient -ErrorAction SilentlyContinue)) {
        $idx = $dns.InterfaceIndex
        Invoke-Change "Disable DNS registration on interface $idx" {
            Set-DnsClient -InterfaceIndex $idx -RegisterThisConnectionsAddress $false -ErrorAction Stop
        }
    }
    $adapterBindingsToDisable = @(
        @{ Id = 'ms_tcpip6'; Label = 'Internet Protocol version 6 (IPv6)' },
        @{ Id = 'ms_msclient'; Label = 'Client for Microsoft Networks' },
        @{ Id = 'ms_server'; Label = 'File and Printer Sharing for Microsoft Networks' },
        @{ Id = 'ms_pacer'; Label = 'QoS Packet Scheduler' },
        @{ Id = 'ms_implat'; Label = 'Microsoft Network Adapter Multiplexor Protocol' },
        @{ Id = 'ms_lldp'; Label = 'Microsoft LLDP Protocol Driver' },
        @{ Id = 'ms_lltdio'; Label = 'Link-Layer Topology Discovery Mapper I/O Driver' },
        @{ Id = 'ms_rspndr'; Label = 'Link-Layer Topology Discovery Responder' }
    )
    foreach ($adapter in @(Get-NetAdapter -ErrorAction SilentlyContinue)) {
        foreach ($binding in $adapterBindingsToDisable) {
            $current = Get-NetAdapterBinding -Name $adapter.Name -ComponentID $binding.Id -ErrorAction SilentlyContinue
            if ($current -and $current.Enabled) {
                Invoke-Change "Disable '$($binding.Label)' on adapter '$($adapter.Name)'" {
                    Disable-NetAdapterBinding -Name $adapter.Name -ComponentID $binding.Id -ErrorAction Stop
                } -FailureLevel WARN
            }
        }
    }
    $netbtInterfaces = 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces'
    if (Test-Path -LiteralPath $netbtInterfaces) {
        foreach ($iface in @(Get-ChildItem -LiteralPath $netbtInterfaces -ErrorAction SilentlyContinue)) {
            $ifacePath = $iface.PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_LOCAL_MACHINE', 'HKLM:'
            Set-Reg $ifacePath 'NetbiosOptions' 2
        }
    }
    Set-Reg 'HKLM:\Software\Microsoft\DirectplayNATHelp\DPNHUPnP' 'UPnPMode' 2
    if (Test-Path -LiteralPath 'HKLM:\Software\Microsoft\WlanSvc\Features') {
        Set-Reg 'HKLM:\Software\Microsoft\WlanSvc\Features' 'AutoConnectAllowed' 0
    }
    $firewallTargets = @(
        @{ Label = 'Microsoft Edge'; Match = @('Microsoft Edge') },
        @{ Label = 'Search'; Match = @('Search', 'Microsoft.Windows.Search', 'Cortana') },
        @{ Label = 'MSN Money'; Match = @('MSN Money', 'BingFinance') },
        @{ Label = 'MSN Sports'; Match = @('MSN Sports', 'BingSports') },
        @{ Label = 'MSN News'; Match = @('MSN News', 'BingNews') },
        @{ Label = 'MSN Weather'; Match = @('MSN Weather', 'BingWeather') },
        @{ Label = 'Microsoft Photos'; Match = @('Microsoft Photos', 'Windows.Photos') },
        @{ Label = 'Xbox'; Match = @('Xbox') }
    )
    $inboundRules = @(Get-NetFirewallRule -Direction Inbound -ErrorAction SilentlyContinue)
    foreach ($target in $firewallTargets) {
        $rulePattern = ($target.Match | ForEach-Object { [regex]::Escape($_) }) -join '|'
        $rules = @($inboundRules | Where-Object { [string]$_.DisplayName -match $rulePattern })
        if ($rules.Count -eq 0) {
            Write-Host "Inbound firewall rules for '$($target.Label)' not found; skipping."
            continue
        }
        Invoke-Change "Disable $($rules.Count) inbound firewall rule(s) for '$($target.Label)'" {
            $rules | Disable-NetFirewallRule -ErrorAction Stop
            Write-Host "Disabled inbound firewall rule(s) for: $($target.Label)"
        }
    }
    $lsa = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
    Set-RegMap $lsa @{
        LmCompatibilityLevel = 5; NoLMHash = 1; RestrictAnonymous = 1; RestrictAnonymousSAM = 1
        EveryoneIncludesAnonymous = 0; LimitBlankPasswordUse = 1; DisableDomainCreds = 1; forceguest = 0
    }
    Set-RegMap (Join-Path $lsa 'MSV1_0') @{
        NtlmMinClientSec = 537395200; NtlmMinServerSec = 537395200; allownullsessionfallback = 0
        RestrictReceivingNTLMTraffic = 2; RestrictSendingNTLMTraffic = 2
    }
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa\pku2u' 'AllowOnlineID' 0
    Invoke-Change 'Require SMB client signing' {
        Set-SmbClientConfiguration -RequireSecuritySignature $true -EnableSecuritySignature $true -Force -ErrorAction Stop
    }
    Invoke-Change 'Require SMB server signing' {
        Set-SmbServerConfiguration -RequireSecuritySignature $true -EnableSecuritySignature $true `
            -EnableForcedLogoff $true -Force -ErrorAction Stop
    }
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' 'EnablePlainTextPassword' 0
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' 'AutoDisconnect' 15
    $shares = @(Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { -not $_.Special -and $_.Name -ne 'print$' })
    foreach ($share in $shares) {
        $shareName = $share.Name
        Invoke-Change "Remove share '$shareName'" {
            Remove-SmbShare -Name $shareName -Force -ErrorAction Stop
            Write-Host "Removed unauthorized share: $shareName"
        }
    }
}

function Get-RdpEnabled {
    $ts = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' `
        -Name 'fDenyTSConnections' -ErrorAction SilentlyContinue
    if ($null -eq $ts -or $null -eq $ts.fDenyTSConnections) { return $false }
    return ([int]$ts.fDenyTSConnections -eq 0)
}

function Set-RdpEnabled {
    param([Parameter(Mandatory = $true)][bool]$Enabled)
    $terminalServer = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
    $rdpTcp = Join-Path $terminalServer 'WinStations\RDP-Tcp'
    if ($Enabled) {
        Set-Reg $terminalServer 'fDenyTSConnections' 0
        if (Test-Path -LiteralPath $rdpTcp) {
            Set-Reg $rdpTcp 'UserAuthentication' 1
            Set-Reg $rdpTcp 'SecurityLayer' 2
            Set-Reg $rdpTcp 'MinEncryptionLevel' 3
        }
        Ensure-Service -Name 'TermService' -StartupType Automatic -OnlyFixDisabled
        Invoke-Change 'Enable Remote Desktop firewall rules' {
            Get-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue |
                Enable-NetFirewallRule -ErrorAction Stop
        } -FailureLevel WARN
        Write-Host 'Remote Desktop enabled. Add approved users with menu option 6.' -ForegroundColor Yellow
    }
    else {
        Set-Reg $terminalServer 'fDenyTSConnections' 1
        Invoke-Change 'Disable Remote Desktop firewall rules' {
            Get-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue |
                Disable-NetFirewallRule -ErrorAction Stop
        } -FailureLevel WARN
        Write-Host 'Remote Desktop disabled.' -ForegroundColor Green
    }
}

function Invoke-RdpToggle {
    $state = if (Get-RdpEnabled) { 'ENABLED' } else { 'DISABLED' }
    Write-Host "Remote Desktop is currently $state." -ForegroundColor Cyan
    $answer = Read-Host 'Type E to enable Remote Desktop or D to disable it'
    switch -Regex ($answer.Trim()) {
        '^[Ee]' { Set-RdpEnabled -Enabled $true }
        '^[Dd]' { Set-RdpEnabled -Enabled $false }
        default { Write-Host 'No change.' -ForegroundColor Yellow }
    }
}

# Remote Desktop hardening (does not enable RDP)
function Set-RemoteDesktopSettings {
    $rdp = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'
    if (Test-Path -LiteralPath $rdp) {
        Set-Reg $rdp 'UserAuthentication' 1
        Set-Reg $rdp 'SecurityLayer' 2
        Set-Reg $rdp 'MinEncryptionLevel' 3
    }
    $terminalServer = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' `
        -Name 'fDenyTSConnections' -ErrorAction SilentlyContinue
    if ($terminalServer -and $terminalServer.fDenyTSConnections -ne 0) {
        Write-Host 'Remote Desktop is disabled. Enable it only if the README allows RDP, then add approved users with menu option 6.' -ForegroundColor Yellow
    }
}

# Windows Update
function Install-WindowsUpdates {
    foreach ($serviceName in @('wuauserv', 'BITS')) {
        Ensure-Service -Name $serviceName -StartupType Manual -OnlyFixDisabled
    }
    Set-UpdatePolicy
    Invoke-Change 'Search for Windows updates' {
        $session = New-Object -ComObject 'Microsoft.Update.Session'
        $searcher = $session.CreateUpdateSearcher()
        $result = $searcher.Search("IsInstalled=0 and Type='Software' and IsHidden=0")
        if ($result.Updates.Count -eq 0) {
            Write-Host 'No applicable Windows updates found.' -ForegroundColor Green
            return
        }
        Write-Host "$($result.Updates.Count) Windows update(s) available:" -ForegroundColor Yellow
        foreach ($update in $result.Updates) { Write-Host "  - $($update.Title)" }
        # Automatically deny installing updates.
        Write-Host 'Windows updates skipped.' -ForegroundColor Yellow
    } -FailureLevel WARN
}
function Set-ChromeDefault{
# Chrome default-browser setter.
#self optimized version of https://www.ninjaone.com/script-hub/set-default-browser-powershell/  
function Get-HexDateTime {
        $now = [DateTime]::Now
        $dateTime = [DateTime]::New($now.Year, $now.Month, $now.Day, $now.Hour, $now.Minute, 0)
        $fileTime = $dateTime.ToFileTime()
        $hi = ($fileTime -shr 32)
        $low = ($fileTime -band 0xFFFFFFFFL)
        ($hi.ToString("X8") + $low.ToString("X8")).ToLower()
    }
function Get-Hash {
        param([string]$BaseInfo)
        function local:Get-ShiftRight {
            param([long]$iValue, [int]$iCount)
            if ($iValue -band 0x80000000) {
                Write-Output (( $iValue -shr $iCount) -bxor 0xFFFF0000)
            }
            else {
                Write-Output ($iValue -shr $iCount)
            }
        }
        function local:Get-Long {
            param([byte[]]$Bytes, [int]$Index = 0)
            Write-Output ([BitConverter]::ToInt32($Bytes, $Index))
        }
        function local:Convert-Int32 {
            param([long]$Value)
            [byte[]] $bytes = [BitConverter]::GetBytes($Value)
            return [BitConverter]::ToInt32( $bytes, 0) 
        }
        [Byte[]] $bytesBaseInfo = [System.Text.Encoding]::Unicode.GetBytes($baseInfo) 
        $bytesBaseInfo += 0x00, 0x00  
        $MD5 = New-Object -TypeName System.Security.Cryptography.MD5CryptoServiceProvider
        [Byte[]] $bytesMD5 = $MD5.ComputeHash($bytesBaseInfo)
        $lengthBase = ($baseInfo.Length * 2) + 2 
        $length = (($lengthBase -band 4) -le 1) + (Get-ShiftRight $lengthBase 2) - 1
        $base64Hash = ""
        if ($length -gt 1) {
            $map = @{PDATA = 0; CACHE = 0; COUNTER = 0 ; INDEX = 0; MD51 = 0; MD52 = 0; OUTHASH1 = 0; OUTHASH2 = 0;
                R0 = 0; R1 = @(0, 0); R2 = @(0, 0); R3 = 0; R4 = @(0, 0); R5 = @(0, 0); R6 = @(0, 0); R7 = @(0, 0)
            }
            $map.CACHE = 0
            $map.OUTHASH1 = 0
            $map.PDATA = 0
            $map.MD51 = (((Get-Long $bytesMD5) -bor 1) + 0x69FB0000L)
            $map.MD52 = ((Get-Long $bytesMD5 4) -bor 1) + 0x13DB0000L
            $map.INDEX = Get-ShiftRight ($length - 2) 1
            $map.COUNTER = $map.INDEX + 1
            while ($map.COUNTER) {
                $map.R0 = Convert-Int32 ((Get-Long $bytesBaseInfo $map.PDATA) + [long]$map.OUTHASH1)
                $map.R1[0] = Convert-Int32 (Get-Long $bytesBaseInfo ($map.PDATA + 4))
                $map.PDATA = $map.PDATA + 8
                $map.R2[0] = Convert-Int32 (($map.R0 * ([long]$map.MD51)) - (0x10FA9605L * ((Get-ShiftRight $map.R0 16))))
                $map.R2[1] = Convert-Int32 ((0x79F8A395L * ([long]$map.R2[0])) + (0x689B6B9FL * (Get-ShiftRight $map.R2[0] 16)))
                $map.R3 = Convert-Int32 ((0xEA970001L * $map.R2[1]) - (0x3C101569L * (Get-ShiftRight $map.R2[1] 16) ))
                $map.R4[0] = Convert-Int32 ($map.R3 + $map.R1[0])
                $map.R5[0] = Convert-Int32 ($map.CACHE + $map.R3)
                $map.R6[0] = Convert-Int32 (($map.R4[0] * [long]$map.MD52) - (0x3CE8EC25L * (Get-ShiftRight $map.R4[0] 16)))
                $map.R6[1] = Convert-Int32 ((0x59C3AF2DL * $map.R6[0]) - (0x2232E0F1L * (Get-ShiftRight $map.R6[0] 16)))
                $map.OUTHASH1 = Convert-Int32 ((0x1EC90001L * $map.R6[1]) + (0x35BD1EC9L * (Get-ShiftRight $map.R6[1] 16)))
                $map.OUTHASH2 = Convert-Int32 ([long]$map.R5[0] + [long]$map.OUTHASH1)
                $map.CACHE = ([long]$map.OUTHASH2)
                $map.COUNTER = $map.COUNTER - 1
            }
            [Byte[]] $outHash = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00)
            [byte[]] $buffer = [BitConverter]::GetBytes($map.OUTHASH1)
            $buffer.CopyTo($outHash, 0)
            $buffer = [BitConverter]::GetBytes($map.OUTHASH2)
            $buffer.CopyTo($outHash, 4)
            $map = @{PDATA = 0; CACHE = 0; COUNTER = 0 ; INDEX = 0; MD51 = 0; MD52 = 0; OUTHASH1 = 0; OUTHASH2 = 0;
                R0 = 0; R1 = @(0, 0); R2 = @(0, 0); R3 = 0; R4 = @(0, 0); R5 = @(0, 0); R6 = @(0, 0); R7 = @(0, 0)
            }
            $map.CACHE = 0
            $map.OUTHASH1 = 0
            $map.PDATA = 0
            $map.MD51 = ((Get-Long $bytesMD5) -bor 1)
            $map.MD52 = ((Get-Long $bytesMD5 4) -bor 1)
            $map.INDEX = Get-ShiftRight ($length - 2) 1
            $map.COUNTER = $map.INDEX + 1
            while ($map.COUNTER) {
                $map.R0 = Convert-Int32 ((Get-Long $bytesBaseInfo $map.PDATA) + ([long]$map.OUTHASH1))
                $map.PDATA = $map.PDATA + 8
                $map.R1[0] = Convert-Int32 ($map.R0 * [long]$map.MD51)
                $map.R1[1] = Convert-Int32 ((0xB1110000L * $map.R1[0]) - (0x30674EEFL * (Get-ShiftRight $map.R1[0] 16)))
                $map.R2[0] = Convert-Int32 ((0x5B9F0000L * $map.R1[1]) - (0x78F7A461L * (Get-ShiftRight $map.R1[1] 16)))
                $map.R2[1] = Convert-Int32 ((0x12CEB96DL * (Get-ShiftRight $map.R2[0] 16)) - (0x46930000L * $map.R2[0]))
                $map.R3 = Convert-Int32 ((0x1D830000L * $map.R2[1]) + (0x257E1D83L * (Get-ShiftRight $map.R2[1] 16)))
                $map.R4[0] = Convert-Int32 ([long]$map.MD52 * ([long]$map.R3 + (Get-Long $bytesBaseInfo ($map.PDATA - 4))))
                $map.R4[1] = Convert-Int32 ((0x16F50000L * $map.R4[0]) - (0x5D8BE90BL * (Get-ShiftRight $map.R4[0] 16)))
                $map.R5[0] = Convert-Int32 ((0x96FF0000L * $map.R4[1]) - (0x2C7C6901L * (Get-ShiftRight $map.R4[1] 16)))
                $map.R5[1] = Convert-Int32 ((0x2B890000L * $map.R5[0]) + (0x7C932B89L * (Get-ShiftRight $map.R5[0] 16)))
                $map.OUTHASH1 = Convert-Int32 ((0x9F690000L * $map.R5[1]) - (0x405B6097L * (Get-ShiftRight ($map.R5[1]) 16)))
                $map.OUTHASH2 = Convert-Int32 ([long]$map.OUTHASH1 + $map.CACHE + $map.R3) 
                $map.CACHE = ([long]$map.OUTHASH2)
                $map.COUNTER = $map.COUNTER - 1
            }
            $buffer = [BitConverter]::GetBytes($map.OUTHASH1)
            $buffer.CopyTo($outHash, 8)
            $buffer = [BitConverter]::GetBytes($map.OUTHASH2)
            $buffer.CopyTo($outHash, 12)
            [Byte[]] $outHashBase = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00)
            $hashValue1 = ((Get-Long $outHash 8) -bxor (Get-Long $outHash))
            $hashValue2 = ((Get-Long $outHash 12) -bxor (Get-Long $outHash 4))
            $buffer = [BitConverter]::GetBytes($hashValue1)
            $buffer.CopyTo($outHashBase, 0)
            $buffer = [BitConverter]::GetBytes($hashValue2)
            $buffer.CopyTo($outHashBase, 4)
            $base64Hash = [Convert]::ToBase64String($outHashBase) 
        }
        $base64Hash
    }
# Fresh hash per key, hash last to match the key's last-write time.
function Set-UserChoice {
    param([string]$Sid, [string]$Association, [string]$ProgId, [string]$KeyPath)
    $hexDateTime = Get-HexDateTime
    $HashBase = "$Association$Sid$ProgId$hexDateTime$UserExperience".ToLower()
    $Hash = Get-Hash -BaseInfo $HashBase
    if (-not (Test-Path -Path $KeyPath)) { New-Item -Path $KeyPath -Force -ErrorAction Stop | Out-Null }
    New-ItemProperty -Path $KeyPath -Name "ProgId" -Value $ProgId -PropertyType String -Force -ErrorAction Stop | Out-Null
    New-ItemProperty -Path $KeyPath -Name "Hash" -Value $Hash -PropertyType String -Force -ErrorAction Stop | Out-Null
    Write-Host "$KeyPath -> $ProgId ($Hash)"
}
# Retry unload so handles release; a stuck hive locks NTUSER.DAT.
function Unload-UserHive {
    param([string]$Sid)
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        & reg.exe UNLOAD "HKU\$Sid" 2>$null
        if ($LASTEXITCODE -eq 0) {
            return $true
        }
        [gc]::Collect()
        [gc]::WaitForPendingFinalizers()
        Start-Sleep -Seconds 1
    }
    Write-Host "[Error] Unable to unload the registry hive for $Sid after 5 attempts."
    return $false
}
# Main
$identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object System.Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[Error] Access Denied. Please run with Administrator privileges."
    exit 1
}
# Chrome ProgId must exist system-wide.
if (-not (Test-Path -Path "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Classes\ChromeHTML")) {
    Write-Host "[Error] Google Chrome is not installed system-wide."
    exit 1
}
$ProgId = "ChromeHTML"
$Protocols = "http", "https"
$Extensions = ".htm", ".html", ".xhtml"
$UserExperience = "User Choice set via Windows User Experience {D18B6DD5-6124-4341-9318-804003BAFA0B}"
# Local/domain (S-1-5-21) and Entra ID (S-1-12-1) profiles.
$Profiles = Get-ItemProperty -Path "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\*" |
    Where-Object { $_.PSChildName -match '^S-1-(?:5-21|12-1)(?:-\d+){4}$' } |
    Select-Object @{Name = "SID"; Expression = { $_.PSChildName } },
    @{Name = "UserName"; Expression = { "$($_.ProfileImagePath | Split-Path -Leaf)" } },
    @{Name = "UserHive"; Expression = { "$($_.ProfileImagePath)\NTUSER.DAT" } }
$Failed = $false
foreach ($Profile in $Profiles) {
    if (-not (Test-Path -LiteralPath $Profile.UserHive)) {
        Write-Host "[Warning] Skipping $($Profile.UserName): $($Profile.UserHive) does not exist."
        continue
    }
    # Load hive if not already loaded
    $LoadedByUs = $false
    if (-not (Test-Path "Registry::HKEY_USERS\$($Profile.SID)")) {
        & reg.exe LOAD "HKU\$($Profile.SID)" $Profile.UserHive 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[Warning] Skipping $($Profile.UserName): unable to load $($Profile.UserHive)."
            continue
        }
        $LoadedByUs = $true
    }
    try {
        Write-Host "`nSetting Chrome as the default browser for $($Profile.UserName)."
        foreach ($Protocol in $Protocols) {
            Set-UserChoice -Sid $Profile.SID -Association $Protocol -ProgId $ProgId `
                -KeyPath "Registry::HKEY_USERS\$($Profile.SID)\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\$Protocol\UserChoice"
        }
        foreach ($Extension in $Extensions) {
            Set-UserChoice -Sid $Profile.SID -Association $Extension -ProgId $ProgId `
                -KeyPath "Registry::HKEY_USERS\$($Profile.SID)\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$Extension\UserChoice"
        }
    }
    catch {
        Write-Host "[Error] Failed to set Chrome as the default browser for $($Profile.UserName)."
        $Failed = $true
    }
    finally {
        if ($LoadedByUs -and -not (Unload-UserHive -Sid $Profile.SID)) {
            $Failed = $true
        }
    }
}
if ($Failed) {
    exit 1
}
Write-Host "`nDefault Browser Set."
}

# Main Hardening Function
function Invoke-CyberHardening {
    Confirm-Admin
    if (@($script:ApprovedUsers).Count -eq 0) {
        Write-Host 'No approved user list is loaded. Reading it from the clipboard...' -ForegroundColor Yellow
        if (Import-ApprovedUserListFromClipboard) {
            Write-Host "Loaded $(@($script:ApprovedUsers).Count) approved users from the clipboard."
        }
        else {
            Write-Host 'Could not read the approved user list from the clipboard.' -ForegroundColor Yellow
            Write-Host 'Paste the list now (copy it with Ctrl+C first), then a line containing only END:' -ForegroundColor Yellow
            $null = Import-ApprovedUserList -FormattedText (Read-ConsoleLines)
        }
    }
    if (@($script:ApprovedUsers).Count -eq 0) {
        Write-Host 'Hardening needs an approved user list. Copy the list to the clipboard, use option 2 (or -UserListPath), then run hardening again.' -ForegroundColor Yellow
        return
    }
    $authorizedUsers = @($script:ApprovedUsers)
    Write-Host ''
    Write-Host 'Approved Administrators:'
    foreach ($u in ($authorizedUsers | Where-Object { $_.IsAdmin })) { Write-Host "  - $($u.UserName)" }
    Write-Host 'Approved Users:'
    foreach ($u in ($authorizedUsers | Where-Object { -not $_.IsAdmin })) { Write-Host "  - $($u.UserName)" }
    Write-Host 'This will modify local accounts, group membership, registry settings, services, firewall rules, and Windows security policies.' -ForegroundColor Yellow
    if (-not (Test-Confirm 'Continue? [Y/N]')) {
        Write-Host 'Hardening cancelled.' -ForegroundColor Yellow
        return
    }
    Invoke-AccountReview
    if ($CreateBackupAccount) { New-BackupAccount }
    Remove-Netcat
    Open-Downloads
    Enable-AutomaticUpdates
    Set-PasswordAndLockoutPolicy
    Set-UserRightsAssignment
    Set-UacAndLogonSettings
    Enable-WindowsSecurityBaseline
    Set-ServicesAndFeatures
    Set-NetworkHardening
    Set-RemoteDesktopSettings
    if ($RdpMode -eq 'Enable') { Set-RdpEnabled -Enabled $true }
    elseif ($RdpMode -eq 'Disable') { Set-RdpEnabled -Enabled $false }
    Install-WindowsUpdates
    Write-Host ''
    Show-MediaFileScan -RootPath $ScanRoot
    Write-Host 'Review browsers and third-party toolbars manually. Update Flash/Reader/Java plugins and remove unauthorized toolbars.'
    Write-Host 'Hardening finished.' -ForegroundColor Green
}

# Read startup items from registry and startup folders
function Get-StartupItems {
    $items = @()
    foreach ($path in @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
            'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
            'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce'
        )) {
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $props = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue
        if (-not $props) { continue }
        foreach ($prop in $props.PSObject.Properties) {
            if ($prop.Name -match '^PS(Path|ParentPath|ChildName|Drive|Provider)$') { continue }
            $items += [PSCustomObject]@{ Source = $path; Name = $prop.Name; Value = [string]$prop.Value; Type = 'RegistryRunKey' }
        }
    }
    foreach ($folderName in @('CommonStartup', 'Startup')) {
        $startupFolder = [System.Environment]::GetFolderPath($folderName)
        if ($startupFolder -and (Test-Path -LiteralPath $startupFolder)) {
            foreach ($file in @(Get-ChildItem -LiteralPath $startupFolder -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
                $items += [PSCustomObject]@{ Source = $startupFolder; Name = $file.Name; Value = $file.FullName; Type = 'StartupFolder' }
            }
        }
    }
    try {
        foreach ($task in @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskPath -notlike '\Microsoft\*' })) {
            $items += [PSCustomObject]@{
                Source = $task.TaskPath
                Name   = $task.TaskName
                Value  = (@($task.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)".Trim() }) -join '; ')
                Type   = 'ScheduledTask'
            }
        }
    }
    catch { Write-Log "Scheduled task enumeration failed: $($_.Exception.Message)" }
    return @($items | Sort-Object Type, Name)
}

function Show-CyberMenu {
    $options = @(
        'harden', 'load approved users', 'new group', 'new user', 'add to group', 'add to RDP',
        'remove from group', 'list users', 'list groups', 'reset all user passwords',
        'scan media files', 'toggle RDP', 'enable automatic updates', 'delete app'
    )
    Write-Host ''
    Write-Host 'Menu'
    for ($i = 0; $i -lt $options.Count; $i++) { Write-Host "$($i + 1): $($options[$i])" }
    Write-Host '0: exit'
    Write-Host ''
}

function Invoke-CyberToolMenu {
    Initialize-ConsoleTheme
    Show-AsciiLogo
    do {
        Show-CyberMenu
        $choice = Read-Host 'Select an option'
        try {
            switch ($choice) {
                '1' { Invoke-CyberHardening }
                '2' {
                    $parsedUsers = Import-ApprovedUserList -FormattedText (Read-MultilineText)
                    Write-Host ''
                    Write-Host 'Approved users loaded:'
                    foreach ($u in $parsedUsers) {
                        $roleLabel = if ($u.IsAdmin) { 'Admin' } else { 'User' }
                        Write-Host "  - $($u.UserName) ($roleLabel)"
                    }
                }
                '3' {
                    New-CyberGroup -Name (Read-Host 'Enter group name') -Description (Read-Host 'Enter group description (optional)') | Out-Null
                }
                '4' {
                    $uName = Read-Host 'Enter username'; $uPass = Get-ScriptPassword 'Enter password'
                    New-CyberUser -UserName $uName -SecurePassword $uPass -FullName (Read-Host 'Enter full name (optional)') `
                        -Description (Read-Host 'Enter description (optional)') | Out-Null
                }
                '5' {
                    Add-CyberUserToGroup -UserName ((Read-Host 'Enter usernames (commas or spaces between them)') -split '[,\s]+') `
                        -GroupName (Read-Host 'Enter group name')
                }
                '6' { Add-CyberUserToRdpGroup -UserName (Read-Host 'Enter username to add to Remote Desktop Users') }
                '7' {
                    Remove-CyberUserFromGroup -UserName (Read-Host 'Enter username to remove') -GroupName (Read-Host 'Enter group name')
                }
                '8'  { Get-LocalUser | Select-Object Name, Enabled, PrincipalSource | Format-Table -AutoSize }
                '9'  { Get-LocalGroup | Select-Object Name, Description | Format-Table -AutoSize }
                '10' { Set-AllUserPasswords }
                '11' { Show-MediaFileScan -RootPath $ScanRoot }
                '12' { Invoke-RdpToggle }
                '13' { Enable-AutomaticUpdates }
                '14' { Remove-ApplicationByName -Name (Read-Host 'Enter app names to delete (comma-separated)') }
                '0'  { }
                default { Write-Host 'Invalid option.' -ForegroundColor Yellow }
            }
        }
        catch { Write-Log $_.Exception.Message }
        Write-Host ''
    } while ($choice -ne '0')
}

try {
    Confirm-Admin

    if ($UserListPath) {
        $null = Import-ApprovedUserList -FormattedText (Get-Content -LiteralPath $UserListPath -Raw)
        Write-Host "Loaded $(@($script:ApprovedUsers).Count) approved users from '$UserListPath'."
    }

    if ($Action) {
        switch ($Action.ToLowerInvariant()) {
            'create-group' {
                if (-not $GroupName) { throw 'GroupName is required when Action is create-group.' }
                $null = New-CyberGroup -Name $GroupName
            }
            'create-user' {
                if (-not $UserName) { throw 'UserName is required when Action is create-user.' }
                $secure = Get-ScriptPassword "Enter password for user '$UserName'"
                $null = New-CyberUser -UserName $UserName -SecurePassword $secure
            }
            'add-to-group' {
                if (-not $UserName -or -not $GroupName) { throw 'UserName and GroupName are required when Action is add-to-group.' }
                Add-CyberUserToGroup -UserName ($UserName -split '[,\s]+') -GroupName $GroupName
            }
            'remove-from-group' {
                if (-not $UserName -or -not $GroupName) { throw 'UserName and GroupName are required when Action is remove-from-group.' }
                Remove-CyberUserFromGroup -UserName $UserName -GroupName $GroupName
            }
            'add-to-rdp' {
                if (-not $UserName) { throw 'UserName is required when Action is add-to-rdp.' }
                Add-CyberUserToRdpGroup -UserName $UserName
            }
            'harden' { Invoke-CyberHardening }
            'reset-passwords' { Set-AllUserPasswords }
            'scan-media' { Show-MediaFileScan -RootPath $ScanRoot }
            'rdp-on' { Set-RdpEnabled -Enabled $true }
            'rdp-off' { Set-RdpEnabled -Enabled $false }
            'enable-auto-updates' { Enable-AutomaticUpdates }
            'delete-app' {
                if (-not $AppName) { throw 'AppName is required when Action is delete-app.' }
                Remove-ApplicationByName -Name $AppName
            }
            default {
                throw "Unknown action '$Action'. Valid actions: create-group, create-user, add-to-group, remove-from-group, add-to-rdp, harden, reset-passwords, scan-media, rdp-on, rdp-off, enable-auto-updates, delete-app."
            }
        }
        exit 0
    }

    Invoke-CyberToolMenu
}
catch {
    Write-Log $_.Exception.Message
    exit 1
}
