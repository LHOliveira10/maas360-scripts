$imageUrl = "https://raw.githubusercontent.com/LHOliveira10/maas360-scripts/main/espacolaser_wallpaper_1920x1080.png"
$localFolder = "$env:ProgramData\WallpaperCorporativo"
$targetPath = Join-Path $localFolder "wallpaper.png"

try {
    if (-not (Test-Path $localFolder)) {
        New-Item -ItemType Directory -Path $localFolder -Force | Out-Null
    }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $imageUrl -OutFile $targetPath -TimeoutSec 30 -UseBasicParsing

    $policyPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'
    if (-not (Test-Path $policyPath)) { New-Item -Path $policyPath -Force | Out-Null }
    Set-ItemProperty -Path $policyPath -Name DesktopImagePath -Value $targetPath -Force
    Set-ItemProperty -Path $policyPath -Name DesktopImageUrl -Value $targetPath -Force
    Set-ItemProperty -Path $policyPath -Name NoChangingWallPaper -Type DWord -Value 1 -Force

    $systemPolicyPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    if (-not (Test-Path $systemPolicyPath)) { New-Item -Path $systemPolicyPath -Force | Out-Null }
    Set-ItemProperty -Path $systemPolicyPath -Name Wallpaper -Value $targetPath -Force
    Set-ItemProperty -Path $systemPolicyPath -Name WallpaperStyle -Value '4' -Force

    $activeDesktopPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop'
    if (-not (Test-Path $activeDesktopPath)) { New-Item -Path $activeDesktopPath -Force | Out-Null }
    Set-ItemProperty -Path $activeDesktopPath -Name NoChangingWallPaper -Type DWord -Value 1 -Force

    $cspPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'
    if (-not (Test-Path $cspPath)) { New-Item -Path $cspPath -Force | Out-Null }
    Set-ItemProperty -Path $cspPath -Name DesktopImagePath -Value $targetPath -Force
    Set-ItemProperty -Path $cspPath -Name DesktopImageUrl -Value $targetPath -Force
    Set-ItemProperty -Path $cspPath -Name DesktopImageStatus -Type DWord -Value 1 -Force

    Get-ChildItem Registry::HKU | Where-Object Name -NotMatch 'S-1-5-18|S-1-5-19|S-1-5-20|_Classes' | ForEach-Object {
        $userDesktopPath = "Registry::$($_.Name)\Control Panel\Desktop"
        if (Test-Path $userDesktopPath) {
            Set-ItemProperty -Path $userDesktopPath -Name Wallpaper -Value $targetPath -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $userDesktopPath -Name WallpaperStyle -Value '4' -ErrorAction SilentlyContinue
        }
    }

    RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters
    Exit 0
}
catch { Exit 1 }
