$explorerPolicy = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
$hideItems = @('appsfeatures', 'powersleep')

try {
    # ---- Maquina (HKLM) ----
    # Esconde no app Configurações: Aplicativos instalados e Energia e suspensão
    $machineExplorer = "HKLM:\$explorerPolicy"
    if (-not (Test-Path $machineExplorer)) { New-Item -Path $machineExplorer -Force | Out-Null }
    $current = (Get-ItemProperty -Path $machineExplorer -Name SettingsPageVisibility -ErrorAction SilentlyContinue).SettingsPageVisibility
    if (-not $current -or $current -like 'hide:*') {
        $items = @()
        if ($current) { $items = @($current.Substring(5).Split(';') | Where-Object { $_ }) }
        foreach ($i in $hideItems) { if ($items -notcontains $i) { $items += $i } }
        Set-ItemProperty -Path $machineExplorer -Name SettingsPageVisibility -Type String -Value ('hide:' + ($items -join ';')) -Force
    }

    # Remove a opção Desinstalar do menu Iniciar
    $startPolicy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'
    if (-not (Test-Path $startPolicy)) { New-Item -Path $startPolicy -Force | Out-Null }
    Set-ItemProperty -Path $startPolicy -Name NoUninstallFromStart -Type DWord -Value 1 -Force

    # ---- Usuarios com perfil carregado ----
    Get-ChildItem Registry::HKU | Where-Object Name -NotMatch 'S-1-5-18|S-1-5-19|S-1-5-20|_Classes' | ForEach-Object {
        $root = "Registry::$($_.Name)"

        # Esconde Programas e Recursos no Painel de Controle
        $progPath = "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Programs"
        if (-not (Test-Path $progPath)) { New-Item -Path $progPath -Force | Out-Null }
        Set-ItemProperty -Path $progPath -Name NoProgramsAndFeatures -Type DWord -Value 1 -Force -ErrorAction SilentlyContinue

        # Remove a opção Desinstalar do menu Iniciar (nivel usuario)
        $userStart = "$root\SOFTWARE\Policies\Microsoft\Windows\Explorer"
        if (-not (Test-Path $userStart)) { New-Item -Path $userStart -Force | Out-Null }
        Set-ItemProperty -Path $userStart -Name NoUninstallFromStart -Type DWord -Value 1 -Force -ErrorAction SilentlyContinue

        # Bloqueia o item Opções de Energia do Painel de Controle
        $userExplorer = "$root\$explorerPolicy"
        if (-not (Test-Path $userExplorer)) { New-Item -Path $userExplorer -Force | Out-Null }
        Set-ItemProperty -Path $userExplorer -Name DisallowCpl -Type DWord -Value 1 -Force -ErrorAction SilentlyContinue
        $cplList = "$userExplorer\DisallowCpl"
        if (-not (Test-Path $cplList)) { New-Item -Path $cplList -Force | Out-Null }
        Set-ItemProperty -Path $cplList -Name 'Microsoft.PowerOptions' -Type String -Value 'Microsoft.PowerOptions' -Force -ErrorAction SilentlyContinue
    }

    RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters
    Exit 0
}
catch { Exit 1 }
