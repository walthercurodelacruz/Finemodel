# ============================================================================
#   BENCHMARK CONTROLADO WINDOWS 11 (128K) - Qwen4-35B-A3B (llama-server)
#   Ejecucion: powershell -NoProfile -ExecutionPolicy Bypass -File .\bench_qwen4_win11.ps1
# ============================================================================

param(
  [string]$BaseDir = "C:\Users\WALTHER\Aplicaciones\IA_Local",
  [int]$Port = 8080
)

$ErrorActionPreference = "Stop"

$BinDir    = Join-Path $BaseDir "llama.cpp\build\bin"
$ModelDir  = Join-Path $BaseDir "Modelos"
$ModelFile = Join-Path $ModelDir "Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
$Mmproj    = Join-Path $ModelDir "mmproj-F16.gguf"
$CudaPath  = "C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5"

$LogDir    = Join-Path $env:TEMP "finemodel_bench"
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
$StdOutLog = Join-Path $LogDir "llama_server_stdout.log"
$StdErrLog = Join-Path $LogDir "llama_server_stderr.log"
Remove-Item $StdOutLog, $StdErrLog -ErrorAction SilentlyContinue

$env:PATH = "$BinDir;$CudaPath\bin;$CudaPath\bin\x64;C:\Program Files\LLVM\bin;$env:PATH"
$env:LLAMA_MOE_CACHE_WARMUP = "0"
$env:KMP_BLOCKTIME = "200"
Remove-Item Env:\KMP_AFFINITY -ErrorAction SilentlyContinue

# Genera imagen PNG solida roja 64x64 en base64 para REQ3 (vision)
Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap(64, 64)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Red)
$g.Dispose()
$ms = New-Object System.IO.MemoryStream
$bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
$redPngBase64 = [Convert]::ToBase64String($ms.ToArray())
$ms.Dispose()

$argsList = @(
  "-m", "`"$ModelFile`"",
  "--mmproj", "`"$Mmproj`"",
  "--no-mmproj-offload",
  "--host", "0.0.0.0",
  "--port", "$Port",
  "--prio", "1",
  "--threads", "8",
  "--threads-batch", "8",
  "--ctx-size", "128000",
  "--batch-size", "2048",
  "--ubatch-size", "1024",
  "--fit", "on",
  "--fit-target", "768",
  "--moe-cache-mib", "4480",
  "--moe-cache-cpu-share", "0.90",
  "--flash-attn", "on",
  "--cache-type-k", "q8_0",
  "--cache-type-v", "q8_0",
  "--parallel", "1",
  "--cache-ram", "512",
  "--load-mode", "dio",
  "--spec-type", "draft-mtp",
  "--spec-draft-n-max", "3",
  "--spec-draft-n-ubatch", "64",
  "--spec-draft-type-k", "q8_0",
  "--spec-draft-type-v", "q8_0",
  "--alias", "`"claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL`""
)

$swLoad = [System.Diagnostics.Stopwatch]::StartNew()
$proc = Start-Process -FilePath (Join-Path $BinDir "llama-server.exe") `
  -ArgumentList $argsList `
  -WorkingDirectory $BinDir `
  -RedirectStandardOutput $StdOutLog `
  -RedirectStandardError $StdErrLog `
  -PassThru -WindowStyle Hidden

$minAvailBytes = [double]::MaxValue
$maxWsBytes = [double]0

function Sample-Mem($pidVal) {
  $os = Get-CimInstance Win32_OperatingSystem
  $avail = [double]$os.FreePhysicalMemory * 1024
  if ($avail -lt $script:minAvailBytes) { $script:minAvailBytes = $avail }
  $p = Get-Process -Id $pidVal -ErrorAction SilentlyContinue
  if ($p -and $p.WorkingSet64 -gt $script:maxWsBytes) { $script:maxWsBytes = [double]$p.WorkingSet64 }
}

try {
  $ready = $false
  for ($i = 0; $i -lt 180; $i++) {
    if ($proc.HasExited) {
      throw "llama-server termino prematuramente con codigo $($proc.ExitCode)"
    }
    Sample-Mem $proc.Id
    try {
      $resp = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 2
      if ($resp.StatusCode -eq 200) {
        $ready = $true
        break
      }
    } catch { }
    Start-Sleep -Seconds 1
  }
  $swLoad.Stop()
  if (-not $ready) { throw "Tiempo de espera agotado para /health" }

  Write-Output ("LOAD_TIME_S={0:N2}" -f $swLoad.Elapsed.TotalSeconds)
  $vramIdle = nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader,nounits
  Write-Output "VRAM_IDLE=$vramIdle"

  function Invoke-Chat($name, $bodyObj) {
    $json = $bodyObj | ConvertTo-Json -Depth 10 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $res = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/v1/chat/completions" `
      -Method Post -ContentType "application/json; charset=utf-8" -Body $bytes -TimeoutSec 300
    Sample-Mem $proc.Id
    $t = $res.timings
    $msg = $res.choices[0].message
    $fin = $res.choices[0].finish_reason
    $contentPreview = ""
    if ($msg.content) {
      $clean = ($msg.content -replace "\r|\n", " ").Trim()
      $contentPreview = $clean.Substring(0, [Math]::Min(120, $clean.Length))
    }
    Write-Output ("{0}: finish={1} prompt_n={2} pp={3:N2} pred_n={4} tg={5:N2} draft_n={6} draft_acc={7} preview={8}" -f `
      $name, $fin, $t.prompt_n, $t.prompt_per_second, $t.predicted_n, $t.predicted_per_second, $t.draft_n, $t.draft_n_accepted, $contentPreview)
  }

  # REQ1: Peticion fria corta en español
  Invoke-Chat "REQ1" @{
    model = "Qwen4-35B-A3B-UD-Q4_K_XL"
    temperature = 0.7
    top_p = 0.80
    top_k = 20
    presence_penalty = 1.5
    max_tokens = 256
    chat_template_kwargs = @{ enable_thinking = $false }
    messages = @(@{ role = "user"; content = "Explica brevemente en español qué es una memoria caché KV en modelos de lenguaje y por qué cuantizarla a q8_0 ahorra VRAM." })
  }

  # REQ2: Resumen tecnico (~1540 tokens)
  $para = "La arquitectura híbrida de Qwen4-35B-A3B combina 30 capas lineales Gated DeltaNet con 10 capas de atención dispersa QSA y una tabla PLE Engram leída bajo demanda desde almacenamiento NVMe. En estaciones con 12 GB de VRAM sobre PCIe 3.0 x16, mantener una caché de expertos calientes en GPU combinada con Direct I/O y backend CPU compilado con LLVM Clang znver3 reduce drásticamente las transferencias repetidas por el bus y mejora la velocidad sostenida de generación de tokens en contextos largos de hasta 128000 tokens. "
  $longText = ($para * 11).Trim()
  Invoke-Chat "REQ2" @{
    model = "Qwen4-35B-A3B-UD-Q4_K_XL"
    temperature = 0.7
    top_p = 0.80
    top_k = 20
    presence_penalty = 1.5
    max_tokens = 256
    chat_template_kwargs = @{ enable_thinking = $false }
    messages = @(@{ role = "user"; content = "Resume en tres puntos técnicos concisos el siguiente texto:`n`n$longText" })
  }

  # REQ3: Vision multimodal PNG solida roja 64x64
  Invoke-Chat "REQ3" @{
    model = "Qwen4-35B-A3B-UD-Q4_K_XL"
    temperature = 0.7
    top_p = 0.80
    top_k = 20
    max_tokens = 128
    chat_template_kwargs = @{ enable_thinking = $false }
    messages = @(
      @{
        role = "user"
        content = @(
          @{ type = "text"; text = "What single solid color is this image? Answer in one short sentence." },
          @{ type = "image_url"; image_url = @{ url = "data:image/png;base64,$redPngBase64" } }
        )
      }
    )
  }

  # REQ4: Python O(n log n) con enable_thinking: true
  Invoke-Chat "REQ4" @{
    model = "Qwen4-35B-A3B-UD-Q4_K_XL"
    temperature = 1.0
    top_p = 0.95
    top_k = 20
    min_p = 0.0
    presence_penalty = 0.0
    max_tokens = 2048
    chat_template_kwargs = @{ enable_thinking = $true }
    messages = @(@{ role = "user"; content = "Escribe una función en Python llamada longest_increasing_subsequence(nums) en O(n log n) que devuelva la longitud de la subsecuencia estrictamente creciente más larga, junto con 2 assert de prueba." })
  }

  $vramPost = nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader,nounits
  Write-Output "VRAM_POST_REQ4=$vramPost"
  Write-Output ("MIN_AVAIL_RAM_GIB={0:N2}" -f ($minAvailBytes / 1GB))
  Write-Output ("MAX_PROC_WS_GIB={0:N2}" -f ($maxWsBytes / 1GB))
  Write-Output "LOG_STDERR=$StdErrLog"
}
finally {
  if ($proc -and -not $proc.HasExited) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
  }
}
