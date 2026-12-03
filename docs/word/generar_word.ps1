# Genera los documentos Word de Find It a partir de los Markdown de docs/.
# Uso: powershell -ExecutionPolicy Bypass -File docs\word\generar_word.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$pandoc = "$env:LOCALAPPDATA\Programs\pandoc\pandoc-3.14\pandoc.exe"
$docs = Split-Path $PSScriptRoot -Parent
$out = Join-Path (Split-Path $docs -Parent) 'entregables\documentacion'
New-Item -ItemType Directory -Force $out | Out-Null

$names = [ordered]@{
  '01_ficha_anexo_A'          = '01_Ficha_Anexo_A_FindIt'
  '02_informe_tecnico'        = '02_Informe_Tecnico_FindIt'
  '03_manual_usuario'         = '03_Manual_de_Usuario_FindIt'
  '04_evidencia_y_validacion' = '04_Evidencia_y_Validacion_FindIt'
  '05_guion_demo'             = '05_Guion_Demo_FindIt'
  '06_formato_entrevista'     = '06_Formato_Entrevista_FindIt'
}

Push-Location $docs
try {
  foreach ($k in $names.Keys) {
    $file = Join-Path $out "$($names[$k]).docx"
    & $pandoc "$k.md" -f markdown-implicit_figures -t docx --reference-doc word\referencia.docx `
      --lua-filter word\findit.lua --resource-path $docs -M lang=es-PE -o $file

    # Ninguna fila de tabla se parte entre dos páginas (título y captura quedan juntos).
    $zip = [IO.Compression.ZipFile]::Open($file, 'Update')
    try {
      $entry = $zip.GetEntry('word/document.xml')
      $reader = New-Object IO.StreamReader($entry.Open())
      $xml = $reader.ReadToEnd(); $reader.Close()
      $xml = $xml -replace '<w:tr>', '<w:tr><w:trPr><w:cantSplit/></w:trPr>'
      $xml = $xml -replace '<w:tr>(<w:trPr><w:cantSplit/></w:trPr>)<w:trPr>', '<w:tr><w:trPr><w:cantSplit/>'
      $entry.Delete()
      $new = $zip.CreateEntry('word/document.xml')
      $writer = New-Object IO.StreamWriter($new.Open(), (New-Object Text.UTF8Encoding $false))
      $writer.Write($xml); $writer.Close()
    } finally { $zip.Dispose() }
    Write-Output "$($names[$k]).docx"
  }
} finally { Pop-Location }
