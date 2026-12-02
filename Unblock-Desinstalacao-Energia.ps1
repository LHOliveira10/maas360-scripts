$explorerPolicy = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
$hideItems = @('appsfeatures', 'powersleep')

try {
    # ---- Maquina (HKLM) ----
    $machineExplorer = "HKLM:\$explorerPolicy"
    if (Test-Path $machineExplorer) {
        $current = (Get-ItemProperty -Path $machineExplorer -Name SettingsPageVisibility -ErrorAction SilentlyContinue).SettingsPageVisibility
        if ($current -like 'hide:*') {
            $items = @($current.Substring(5).Split(';') | Where-Object { $_ -and ($hideItems -notcontains $_) })
            if ($items.Count -gt 0) {
                Set-ItemProperty -Path $machineExplorer -Name SettingsPageVisibility -Type String -Value ('hide:' + ($items -join ';')) -Force
            }
            else {
                Remove-ItemProperty -Path $machineExplorer -Name SettingsPageVisibility -Force -ErrorAction SilentlyContinue
            }
        }
    }

    $startPolicy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'
    if (Test-Path $startPolicy) {
        Remove-ItemProperty -Path $startPolicy -Name NoUninstallFromStart -Force -ErrorAction SilentlyContinue
    }

    # ---- Usuarios com perfil carregado ----
    Get-ChildItem Registry::HKU | Where-Object Name -NotMatch 'S-1-5-18|S-1-5-19|S-1-5-20|_Classes' | ForEach-Object {
        $root = "Registry::$($_.Name)"

        $progPath = "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Programs"
        if (Test-Path $progPath) {
            Remove-ItemProperty -Path $progPath -Name NoProgramsAndFeatures -Force -ErrorAction SilentlyContinue
        }

        $userStart = "$root\SOFTWARE\Policies\Microsoft\Windows\Explorer"
        if (Test-Path $userStart) {
            Remove-ItemProperty -Path $userStart -Name NoUninstallFromStart -Force -ErrorAction SilentlyContinue
        }

        $userExplorer = "$root\$explorerPolicy"
        $cplList = "$userExplorer\DisallowCpl"
        if (Test-Path $cplList) {
            Remove-ItemProperty -Path $cplList -Name 'Microsoft.PowerOptions' -Force -ErrorAction SilentlyContinue
            if ((Get-Item $cplList).ValueCount -eq 0) {
                Remove-Item -Path $cplList -Force -ErrorAction SilentlyContinue
                Remove-ItemProperty -Path $userExplorer -Name DisallowCpl -Force -ErrorAction SilentlyContinue
            }
        }
    }

    RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters
    Exit 0
}
catch { Exit 1 }
