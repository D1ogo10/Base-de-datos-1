param(
    [ValidatePattern('^BD1_Web(_[A-Za-z0-9_]{1,100})?$')]
    [string]$Base = 'BD1_Web',

    [string]$Instancia = '(localdb)\MSSQLLocalDB',

    [string]$Entregables = (Join-Path $PSScriptRoot 'entrega4')
)

$ErrorActionPreference = 'Stop'
$sqlcmd = (Get-Command sqlcmd -CommandType Application).Source
$archivos = '00a_Esquema_Base.sql', '00b_Datos_Base.sql', '01_Auditoria_Envio.sql', '02_Procedimientos.sql'
$lotes = foreach ($archivo in $archivos) {
    $sql = Get-Content -LiteralPath (Join-Path $Entregables $archivo) -Raw -Encoding UTF8
    $sql -creplace '\bBD1\b', $Base
}
foreach ($archivo in '04_Procedimientos_Web.sql', '05_Datos_Demo_Posta.sql', '06_Horas_Demo_Posta.sql') {
    $lotes += Get-Content -LiteralPath (Join-Path $PSScriptRoot $archivo) -Raw -Encoding UTF8
}

$temporal = New-TemporaryFile
try {
    Set-Content -LiteralPath $temporal.FullName -Value ($lotes -join "`r`n") -Encoding UTF8
    & $sqlcmd -S $Instancia -E -b -l 15 -f 65001 -i $temporal.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "La preparación de $Base se interrumpió. Revisa el error de sqlcmd."
    }
    Write-Host "Base de demostración preparada: $Base"
}
finally {
    Remove-Item -LiteralPath $temporal.FullName
}
