# Roda uma variante de teste no Studio, sem precisar de cliques, e mostra o relatorio.
# Uso, depois de tools/check.sh: tools\studio-test.ps1 stage1|stage2|stage3|stage5|stage6|stage7|stage8|sustos|outside|perf|night|multi
# Com "multi", -Players define quantos jogadores abrir; com "night", qual noite jogar.
param([Parameter(Mandatory)][string]$Variant, [int]$Players = 2, [int]$TimeoutSeconds = 420)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$output = & "$root\.tools\lune\lune.exe" run "$root\tools\build-variant.luau" $Variant $Players
$place = Join-Path $root ([regex]::Match("$output", 'build/\S+\.rbxl').Value)
$log = [IO.Path]::ChangeExtension($place, '.log')
if (Test-Path $log) { Remove-Item $log }

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1
$arguments = "-task RunScript -localPlaceFile `"$place`" -runScriptFile `"$root\tools\studio-session.luau`" -outputFile `"$log`" -quitAfterExecution"
$process = Start-Process $studio.FullName -ArgumentList $arguments -PassThru
if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
	Write-Output "passou de $TimeoutSeconds s; encerrando"
	Stop-Process -Id $process.Id -Confirm:$false
}
if (Test-Path $log) { Get-Content $log -Encoding UTF8 | Select-String '^\[TESTE\]|^\[RESULTADO\]|^(Players|ServerScriptService|ReplicatedStorage)\.' | ForEach-Object { $_.Line } }
