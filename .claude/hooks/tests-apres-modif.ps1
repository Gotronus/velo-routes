# Hook PostToolUse de Claude Code : relance les tests quand Claude modifie
# un fichier Python de src/ ou de tests/. Si les tests ne passent plus, la fin
# de leur sortie est renvoyee a Claude (code de sortie 2) pour qu'il corrige.
# Fichier en ASCII volontairement : PowerShell 5 lit les .ps1 sans BOM en ANSI.

try {
    $entree = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $fichier = [string]$entree.tool_input.file_path
} catch {
    exit 0
}
if (-not $fichier) { exit 0 }

$fichier = $fichier -replace '/', '\'
if ($fichier -notmatch '\\(src|tests)\\[^\\]+\.py$') { exit 0 }

# Racine du depot ou du worktree qui contient le fichier modifie
$racine = git -C (Split-Path $fichier) rev-parse --show-toplevel 2>$null
if (-not $racine) { exit 0 }
$racine = ([string]$racine).Trim() -replace '/', '\'
if (-not (Test-Path (Join-Path $racine 'py.bat'))) { exit 0 }

$sortie = & (Join-Path $racine 'py.bat') 'tests\test_stretches.py' 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
$echec = ($code -ne 0) -or ($sortie -match 'ECHOUENT')
if (-not $echec) { exit 0 }

$nom = [IO.Path]::GetFileName($fichier)
[Console]::Error.WriteLine("Les tests ne passent plus apres la modification de $nom (code $code). Corrige avant de continuer. Fin de la sortie :")
$sortie | Select-Object -Last 30 | ForEach-Object { [Console]::Error.WriteLine($_) }
exit 2
