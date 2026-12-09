$ErrorActionPreference = 'Stop'

$practiceRoot = Split-Path -Parent $PSScriptRoot
$repositoryRoot = Split-Path -Parent $practiceRoot
$source = Join-Path $practiceRoot 'dist'
$target = Join-Path $repositoryRoot 'docs\Practica04'

if (-not (Test-Path -LiteralPath (Join-Path $source 'index.html'))) {
    throw "No se encontró el build en $source. Ejecuta npm run build primero."
}
if (-not (Test-Path -LiteralPath (Join-Path $source 'casos-de-prueba.html'))) {
    throw 'El build debe incluir casos-de-prueba.html.'
}

New-Item -ItemType Directory -Path $target -Force | Out-Null
Copy-Item -Path (Join-Path $source '*') -Destination $target -Recurse -Force
Write-Output "GitPage de Practica04 preparado en $target"
