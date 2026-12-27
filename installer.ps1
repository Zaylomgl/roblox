# Installe sur DESKTOP-IVCOBID le travail local Roblox venu d'« ofc » (27/12/2026).
# Ne remplace jamais un fichier existant. Ne lance ni Roblox Studio ni publication.
# Usage : powershell -NoProfile -ExecutionPolicy Bypass -File installer.ps1
$attendu = 'DESKTOP-IVCOBID'
if ($env:COMPUTERNAME -ne $attendu) { Write-Output "ARRET : ce PC s'appelle $env:COMPUTERNAME, pas $attendu. Rien n'est copie."; exit 1 }
$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
$racines = @{
  'roblox-mondes'    = Join-Path $HOME 'Documents\roblox-mondes'
  'images-astra-D85' = Join-Path $HOME 'Documents\roblox-images-astra\D85'
  'images-astra-D89' = Join-Path $HOME 'Documents\roblox-images-astra\D89'
  'essai-studio'     = Join-Path $HOME '.duo\essais\avion-papier'
}
$copies = 0; $deja = 0; $differents = 0; $manquants = 0; $erreurs = 0
foreach ($ligne in Get-Content (Join-Path $ici 'MANIFESTE.txt') -Encoding UTF8) {
  if (-not $ligne.Trim()) { continue }
  $p = $ligne.Split(' ', 3); $hash = $p[0]; $rel = $p[2]
  $cle = $rel.Split('/')[0]; $reste = $rel.Substring($cle.Length + 1).Replace('/', '\')
  $src = Join-Path (Join-Path $ici 'fichiers') ($rel.Replace('/', '\'))
  $dst = Join-Path $racines[$cle] $reste
  if (-not (Test-Path -LiteralPath $src)) { $manquants++; Write-Output "MANQUE dans le paquet : $rel"; continue }
  if (Test-Path -LiteralPath $dst) {
    if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToLower() -eq $hash) { $deja++ } else { $differents++; Write-Output "DIFFERENT, garde tel quel : $dst" }
    continue
  }
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
  Copy-Item -LiteralPath $src -Destination $dst
  if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToLower() -eq $hash) { $copies++ } else { $erreurs++; Write-Output "ERREUR de copie : $dst" }
}
Write-Output "PC : $env:COMPUTERNAME | copies et verifies : $copies | deja presents et identiques : $deja | differents, non ecrases : $differents | manquants : $manquants | erreurs : $erreurs"