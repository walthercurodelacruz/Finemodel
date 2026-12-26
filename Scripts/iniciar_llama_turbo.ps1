# ============================================================================
#   PERFIL TURBO WINDOWS 11 (PowerShell) - Qwen4-35B-A3B
#   Ejecucion: powershell -NoProfile -ExecutionPolicy Bypass -File .\iniciar_llama_turbo.ps1
# ============================================================================

$ErrorActionPreference = "Stop"
$BaseDir = Split-Path -Parent $MyInvocation.MyCommand.FullName
if (-not (Test-Path (Join-Path $BaseDir "llama.cpp\build\bin\llama-server.exe"))) {
  $FallbackDir = "C:\Users\WALTHER\Aplicaciones\IA_Local"
  if (Test-Path (Join-Path $FallbackDir "llama.cpp\build\bin\llama-server.exe")) {
    $BaseDir = $FallbackDir
  }
}

$BinDir    = Join-Path $BaseDir "llama.cpp\build\bin"
$ModelDir  = Join-Path $BaseDir "Modelos"
$ModelFile = Join-Path $ModelDir "Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
$Mmproj    = Join-Path $ModelDir "mmproj-F16.gguf"
$CudaPath  = "C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5"

$env:PATH = "$BinDir;$CudaPath\bin;$CudaPath\bin\x64;C:\Program Files\LLVM\bin;$env:PATH"
$env:LLAMA_MOE_CACHE_WARMUP = "0"
$env:KMP_BLOCKTIME = "200"
Remove-Item Env:\KMP_AFFINITY -ErrorAction SilentlyContinue

Set-Location $BinDir

& ".\llama-server.exe" `
  -m $ModelFile `
  --mmproj $Mmproj `
  --no-mmproj-offload `
  --host 0.0.0.0 `
  --port 8080 `
  --prio 1 `
  --threads 8 `
  --threads-batch 8 `
  --ctx-size 128000 `
  --batch-size 2048 `
  --ubatch-size 1024 `
  --fit on `
  --fit-target 768 `
  --moe-cache-mib 4480 `
  --moe-cache-cpu-share 0.90 `
  --flash-attn on `
  --cache-type-k q8_0 `
  --cache-type-v q8_0 `
  --parallel 1 `
  --cache-ram 512 `
  --load-mode dio `
  --spec-type draft-mtp `
  --spec-draft-n-max 3 `
  --spec-draft-n-ubatch 64 `
  --spec-draft-type-k q8_0 `
  --spec-draft-type-v q8_0 `
  --alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"
