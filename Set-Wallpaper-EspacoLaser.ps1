<#
  Papel de parede corporativo - Espaco Laser (Windows 10/11 Pro, Enterprise)
  Distribuicao: App Catalog do IBM MaaS360 (aplicativo corporativo Windows, script .ps1)

  O que faz:
    1. Baixa a imagem por HTTPS para C:\ProgramData\EspacoLaser\wallpaper.png
    2. Define a imagem como papel de parede (estilo "Preencher")
    3. Opcionalmente impede o usuario de trocar o papel de parede

  Contexto de execucao:
    - Como usuario logado: aplica na hora.
    - Como SYSTEM: grava a configuracao nos perfis de usuario carregados; o usuario
      ve o papel de parede ao entrar novamente na sessao.
#>

$ErrorActionPreference = 'Stop'

# ---------- Parametros ----------
$ImageUrl          = 'https://raw.githubusercontent.com/LHOliveira10/maas360-scripts/main/espacolaser_wallpaper_1920x1080.png'
$DestFolder        = Join-Path $env:ProgramData 'EspacoLaser'
$DestFile          = Join-Path $DestFolder 'wallpaper.png'
$LogFile           = Join-Path $DestFolder 'wallpaper.log'
$BloquearAlteracao = $false   # $true = o usuario nao consegue trocar o papel de parede
# --------------------------------

function Write-Log($msg) {
    $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    try { Add-Content -Path $LogFile -Value $line } catch {}
}

function Set-WallpaperKeys($base, $file, $lock) {
    $desktop = "$base\Control Panel\Desktop"
    Set-ItemProperty -Path $desktop -Name 'Wallpaper'      -Value $file
    Set-ItemProperty -Path $desktop -Name 'WallpaperStyle' -Value '10'   # 10 = Preencher
    Set-ItemProperty -Path $desktop -Name 'TileWallpaper'  -Value '0'

    $policy = "$base\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop"
    if ($lock) {
        if (-not (Test-Path $policy)) { New-Item -Path $policy -Force | Out-Null }
        New-ItemProperty -Path $policy -Name 'NoChangingWallPaper' -Value 1 -PropertyType DWord -Force | Out-Null
    }
    else {
        if (Test-Path $policy) {
            Remove-ItemProperty -Path $policy -Name 'NoChangingWallPaper' -ErrorAction SilentlyContinue
        }
    }
}

try {
    if (-not (Test-Path $DestFolder)) { New-Item -Path $DestFolder -ItemType Directory -Force | Out-Null }
    Write-Log 'Inicio'

    # 1. Download da imagem
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $ImageUrl -OutFile $DestFile -UseBasicParsing
    if (-not (Test-Path $DestFile) -or (Get-Item $DestFile).Length -eq 0) {
        throw 'Download da imagem falhou ou arquivo vazio.'
    }
    Write-Log "Imagem salva em $DestFile"

    # 2. Aplicacao
    $isSystem = ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -eq 'S-1-5-18')

    if ($isSystem) {
        $profiles = Get-ChildItem 'Registry::HKEY_USERS' |
            Where-Object { $_.PSChildName -match '^S-1-5-21-\d+-\d+-\d+-\d+$' }
        foreach ($p in $profiles) {
            Set-WallpaperKeys ("Registry::HKEY_USERS\" + $p.PSChildName) $DestFile $BloquearAlteracao
            Write-Log "Configurado para o perfil $($p.PSChildName)"
        }
        if (-not $profiles) { Write-Log 'Nenhum perfil de usuario carregado.' }
    }
    else {
        Set-WallpaperKeys 'Registry::HKEY_CURRENT_USER' $DestFile $BloquearAlteracao

        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public class WallpaperApi {
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
'@
        # 20 = SPI_SETDESKWALLPAPER; 3 = grava no perfil e notifica a sessao
        [void][WallpaperApi]::SystemParametersInfo(20, 0, $DestFile, 3)
        Write-Log 'Papel de parede aplicado na sessao atual.'
    }

    Write-Log 'Fim - sucesso'
    exit 0
}
catch {
    Write-Log "ERRO: $($_.Exception.Message)"
    exit 1
}
