# Instala Tonatiuh dentro de esta misma carpeta. Descarga solo de los sitios oficiales y comprueba cada archivo.
param([switch]$SinAcceso)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$R = $PSScriptRoot; $M = Join-Path $R 'voz\modelos'; $K = Join-Path $M 'kokoro'; $H = Join-Path $R 'herramientas'
New-Item -ItemType Directory -Force $K, $H, (Join-Path $R 'voz\cola') | Out-Null
function Get-Pieza($url, $destino, $sha) {
  if ((Test-Path -LiteralPath $destino) -and (Get-FileHash -LiteralPath $destino).Hash -eq $sha) { Write-Host "  ya estaba: $(Split-Path $destino -Leaf)"; return }
  Write-Host "  bajando: $(Split-Path $destino -Leaf)"; $t = "$destino.parte"
  & curl.exe -fL --retry 3 --silent --show-error -o $t $url
  if ($LASTEXITCODE -ne 0) { throw "No se pudo bajar $url" }
  if ((Get-FileHash -LiteralPath $t).Hash -ne $sha) { Remove-Item -LiteralPath $t; throw "El archivo bajado no coincide: $url" }
  Move-Item -Force -LiteralPath $t -Destination $destino
}
function Find-Python {
  $c = @("$env:LOCALAPPDATA\Programs\Python\Python312\python.exe", "$env:ProgramFiles\Python312\python.exe")
  foreach ($p in $c) { if (Test-Path -LiteralPath $p) { return $p } }
  if (Get-Command py.exe -ErrorAction SilentlyContinue) { $p = & py.exe -3.12 -c 'import sys; print(sys.executable)'; if ($LASTEXITCODE -eq 0 -and $p) { return $p } }
}
try {
  Write-Host "`n1 de 5  Python 3.12"; $py = Find-Python
  if (-not $py) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw 'Falta Python 3.12: instálalo desde https://www.python.org/downloads/ y vuelve a correr INSTALAR.bat' }
    & winget.exe install --id Python.Python.3.12 --exact --scope user --accept-package-agreements --accept-source-agreements; $py = Find-Python
    if (-not $py) { throw 'Python se instaló pero no lo encuentro; cierra esta ventana y corre otra vez INSTALAR.bat' }
  }
  Write-Host "  $py"
  Write-Host "`n2 de 5  Programas de cámara y de voz"
  foreach ($v in @(@('venv', 'requisitos.txt'), @('voz\venv', 'requisitos-voz.txt'))) {
    $e = Join-Path $R $v[0]; if (-not (Test-Path -LiteralPath "$e\Scripts\python.exe")) { & $py -m venv $e; if ($LASTEXITCODE -ne 0) { throw "No se pudo crear $e" } }
    & "$e\Scripts\python.exe" -m pip install --quiet --disable-pip-version-check -r (Join-Path $R $v[1]); if ($LASTEXITCODE -ne 0) { throw "No se pudieron instalar los programas de $($v[1])" }
  }
  Write-Host "`n3 de 5  Motor 3D (Godot 4.8)"
  $g = Join-Path $H 'Godot_v4.8-stable_win64.exe'; $gs = '8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c'
  if (-not ((Test-Path -LiteralPath $g) -and (Get-FileHash -LiteralPath $g).Hash -eq $gs)) {
    $z = Join-Path $H 'godot.zip'; Write-Host '  bajando: Godot'; & curl.exe -fL --retry 3 --silent --show-error -o $z 'https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip'; if ($LASTEXITCODE -ne 0) { throw 'No se pudo bajar Godot' }
    Expand-Archive -Force -LiteralPath $z -DestinationPath $H; Remove-Item -LiteralPath $z
    if ((Get-FileHash -LiteralPath $g).Hash -ne $gs) { throw 'Godot no coincide con el original' }
  } else { Write-Host '  ya estaba' }
  Write-Host "`n4 de 5  Voz y detector de caras (unos 390 MB)"
  $o = 'https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX/resolve/main/voices'; $d = 'https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_ES/davefx/medium/es_ES-davefx-medium.onnx'
  Get-Pieza 'https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX-timestamped/resolve/main/onnx/model.onnx' "$K\con_tiempos.onnx" '651ea8291843a92276a4a003581a215cb07d15e47dde6fcfb1b768f9a1682054'
  Get-Pieza "$o/em_alex.bin" "$K\em_alex.bin" '27809e9eafdcbcfff90a3016c697568676531de2a2c39cee29c96c7bd6b83e95'
  Get-Pieza "$o/am_onyx.bin" "$K\am_onyx.bin" 'da5d135b424164916d75a68ffb4c2abce3d7d5ccc82dd1ee6cf447ce286145e6'
  Get-Pieza 'https://huggingface.co/hexgrad/Kokoro-82M/resolve/main/config.json' "$K\config.json" '5abb01e2403b072bf03d04fde160443e209d7a0dad49a423be15196b9b43c17f'
  Get-Pieza $d "$M\es_ES-davefx-medium.onnx" 'd2c9224e122321aac3c33343957fff4d0f465226cb74c66b0f520ca3f8c0dd07'
  Get-Pieza "$d.json" "$M\es_ES-davefx-medium.onnx.json" '7d82d069eccca0f87963bd23c33166fe1ef6d24a6b231543931bfe692397f256'
  Get-Pieza 'https://media.githubusercontent.com/media/opencv/opencv_zoo/main/models/face_detection_yunet/face_detection_yunet_2023mar.onnx' "$M\yunet.onnx" '8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4'
  Write-Host "`n5 de 5  Acceso directo"
  if (-not $SinAcceso) { $l = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Tonatiuh.lnk')); $l.TargetPath = $g; $l.Arguments = "--path `"$R\godot`" -- --platica"; $l.WorkingDirectory = $R; $l.Save() }
  if (-not (Get-Command claude -ErrorAction SilentlyContinue) -and -not (Test-Path -LiteralPath "$HOME\.local\bin\claude.exe")) { Write-Host "`nFALTA Claude Code: instálalo desde https://claude.com/claude-code e inicia sesión." -ForegroundColor Yellow }
  Write-Host "`nLISTO. Abre 'Tonatiuh' desde el escritorio.`n" -ForegroundColor Green; exit 0
} catch { Write-Host "`nNO SE TERMINÓ: $($_.Exception.Message)`nPuedes correr INSTALAR.bat otra vez: sigue donde se quedó.`n" -ForegroundColor Red; exit 1 }
