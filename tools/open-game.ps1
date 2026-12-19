# Abre o jogo no Roblox Studio. É o alvo do atalho "Abandoned Store" da Área de Trabalho.
# O Studio muda de pasta a cada atualização; por isso o caminho é procurado na hora.
$place = Join-Path $PSScriptRoot '..\build\AbandonedStore.rbxl'
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1

$problem = if (-not (Test-Path $place)) { "Não encontrei o arquivo do jogo:`n$place" }
elseif (-not $studio) { 'Não encontrei o Roblox Studio neste computador.' }

if ($problem) {
	Add-Type -AssemblyName System.Windows.Forms
	[void][System.Windows.Forms.MessageBox]::Show($problem, 'Abandoned Store')
	exit 1
}

Start-Process $studio.FullName -ArgumentList "`"$((Resolve-Path $place).Path)`""
