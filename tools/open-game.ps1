# Abre o jogo no Roblox Studio. É o alvo do atalho "Abandoned Store" da Área de Trabalho.
# Remonta o arquivo antes: salvar no Studio grava a versão daquela janela por cima da nova.
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$place = Join-Path $root 'build\AbandonedStore.rbxl'
$rojo = Join-Path $root '.tools\rojo\rojo.exe'

function Show-Problem([string]$text) {
	Add-Type -AssemblyName System.Windows.Forms
	[void][System.Windows.Forms.MessageBox]::Show($text, 'Abandoned Store')
	exit 1
}

$isOpen = Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue |
	Where-Object { $_.MainWindowTitle -like '*\build\AbandonedStore.rbxl*' }
if ($isOpen) {
	Show-Problem "O jogo já está aberto em outra janela, que pode ser de uma versão antiga.`n`nFeche-a, escolha não salvar, e abra de novo por este atalho."
}

# O Studio muda de pasta a cada atualização; por isso o caminho é procurado na hora.
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $studio) { Show-Problem 'Não encontrei o Roblox Studio neste computador.' }

if (Test-Path $rojo) {
	# Aparece no canto da tela do jogo, para saber qual versão está aberta (ver HudController).
	[IO.File]::WriteAllText((Join-Path $root 'build\version.txt'), (Get-Date).ToString('dd/MM HH:mm', [Globalization.CultureInfo]::InvariantCulture))
	& $rojo build (Join-Path $root 'default.project.json') -o $place | Out-Null
	if ($LASTEXITCODE -ne 0) { Show-Problem 'Não consegui montar a versão nova do jogo.' }
}
if (-not (Test-Path $place)) { Show-Problem "Não encontrei o arquivo do jogo:`n$place" }

Start-Process $studio.FullName -ArgumentList "`"$place`""
