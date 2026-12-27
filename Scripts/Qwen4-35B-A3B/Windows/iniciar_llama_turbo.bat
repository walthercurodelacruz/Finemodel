@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
title Llama.cpp TURBO Windows 11 - Qwen4-35B-A3B (RTX 3060 + Ryzen 5 5600XT)

:: ============================================================================
::   PERFIL TURBO WINDOWS 11 (CALIBRADO EN VIVO PARA RTX 3060 12GB + RYZEN 5600XT)
::   Arquitectura hibrida:
::     - GPU: ggml-cuda.dll (CUDA 13.5 sm_86 + FlashAttention + CUDA Graphs)
::     - CPU: ggml-cpu.dll  (LLVM Clang 23 -O3 -march=znver3 + LLVM OpenMP 5.1)
:: ============================================================================

set "BASE_DIR=%~dp0"
if not exist "%BASE_DIR%llama.cpp\build\bin\llama-server.exe" (
    if exist "C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\build\bin\llama-server.exe" (
        set "BASE_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\"
    )
)
set "BIN_DIR=%BASE_DIR%llama.cpp\build\bin"
set "MODEL_DIR=%BASE_DIR%Modelos"
set "MODEL_FILE=%MODEL_DIR%\Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
set "MMPROJ_FILE=%MODEL_DIR%\mmproj-F16.gguf"
set "TEMPLATE_FILE=%~dp0qwen4_tool_ref.jinja"
if not exist "%TEMPLATE_FILE%" set "TEMPLATE_FILE=%~dp0..\qwen4_tool_ref.jinja"
if not exist "%TEMPLATE_FILE%" set "TEMPLATE_FILE=%BASE_DIR%qwen4_tool_ref.jinja"
set "CUDA_PATH=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5"

if not exist "%BIN_DIR%\llama-server.exe" (
    echo [ERROR] No se encontro llama-server.exe en "%BIN_DIR%".
    echo Ejecuta primero actualizar_y_compilar_llama.bat
    pause
    exit /b 1
)

if not exist "%MODEL_FILE%" (
    echo [ERROR] No se encontro el modelo en "%MODEL_FILE%".
    pause
    exit /b 1
)

:: Asegurar DLLs de CUDA 13.5 y LLVM OpenMP en PATH
set "PATH=%BIN_DIR%;%CUDA_PATH%\bin;%CUDA_PATH%\bin\x64;C:\Program Files\LLVM\bin;%PATH%"

:: Variables criticas de entorno para MoE Cache + LLVM OpenMP en Windows 11:
:: - LLAMA_MOE_CACHE_WARMUP=0: evita prellenar los 4.4 GB (4480 MiB) de VRAM con expertos frios
::   secuenciales, permitiendo que el 100% de la cache se llene al instante con los
::   expertos calientes reales de tu conversacion.
:: - KMP_BLOCKTIME=200: mantiene despiertos 200 ms los hilos de LLVM OpenMP 5.1
::   (igual que en Linux) sin bloquear al hilo del driver CUDA WDDM (NO definir KMP_AFFINITY).
:: - Recomendaciones de ajuste fino segun uso:
::   * Con apps pesadas abiertas en 32 GB RAM, baja --moe-cache-mib a 4096 (~384 MiB extra libres).
::   * Si buscas mayor retencion de prefijos en sesiones multi-turno de VSC/API, sube --cache-ram a 1024.
::   * En agentes con contextos muy largos donde <think> sature la ventana, anade --no-reasoning-preserve o --reasoning-budget 4096.
set "LLAMA_MOE_CACHE_WARMUP=0"
set "KMP_BLOCKTIME=200"
set "KMP_AFFINITY="

echo ============================================================================
echo   INICIANDO LLAMA-SERVER TURBO (WINDOWS 11)
echo   URL Web UI / API OpenAI: http://localhost:8080 (LAN: port 8080)
echo   Alias /v1/models: claude-sonnet-4-5, Qwen4-35B-A3B-UD-Q4_K_XL
echo   Template Jinja: qwen4_tool_ref.jinja (soporte tool_reference)
echo   GPU: RTX 3060 12GB (sm_86, --fit-target 768 WDDM safe, MoE Cache 4480 MiB)
echo   CPU: Ryzen 5 5600XT (Clang 23 znver3 + LLVM OpenMP 8 hilos, Direct I/O)
echo   Contexto / RAM: 128K q8_0 (~32 GB RAM + 32 GB archivo de paginacion Windows)
echo   MTP: Speculative draft-mtp (n-max 3, ubatch 64, KV q8_0)
echo ============================================================================
echo.

cd /d "%BIN_DIR%"

.\llama-server.exe ^
  -m "%MODEL_FILE%" ^
  --mmproj "%MMPROJ_FILE%" ^
  --no-mmproj-offload ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --prio 1 ^
  --threads 8 ^
  --threads-batch 8 ^
  --ctx-size 128000 ^
  --batch-size 2048 ^
  --ubatch-size 1024 ^
  --fit on ^
  --fit-target 768 ^
  --moe-cache-mib 4480 ^
  --moe-cache-cpu-share 0.90 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 512 ^
  --load-mode dio ^
  --spec-type draft-mtp ^
  --spec-draft-n-max 3 ^
  --spec-draft-n-ubatch 64 ^
  --spec-draft-type-k q8_0 ^
  --spec-draft-type-v q8_0 ^
  --chat-template-file "%TEMPLATE_FILE%" ^
  --alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"

if errorlevel 1 (
    echo.
    echo [AVISO] llama-server termino con codigo de error %ERRORLEVEL%.
    echo Si tenias muchas apps abiertas consumiendo RAM, cierra navegadores/apps
    echo pesadas y verifica que el archivo de paginacion de Windows este en 32 GB, ya que
    echo --load-mode dio fija ~19.8 GB de expertos en memoria CUDA_Host.
    pause
)
