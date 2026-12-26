<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Perfil Windows 11 Qwen4](../perfiles/Qwen4-35B-A3B-CUDA.md) · [Guía de clientes y agentes](../guias/clientes_agentes.md)

# <img src="../assets/icons/terminal.svg" width="24" height="24" align="absmiddle" alt=""> Scripts de compilación, arranque y benchmark (Windows 11)

Esta carpeta reúne los scripts de automatización construidos y afinados en el laboratorio para **Windows 11** (`RTX 3060 12 GB + Ryzen 5 5600XT + 32 GB RAM`) sobre `C:\Users\WALTHER\Aplicaciones\IA_Local` (con autodetección desde la carpeta de `Scripts/` o desde la raíz de `IA_Local`).

## Inventario de scripts

| Script | Propósito | Notas clave |
| --- | --- | --- |
| **[`actualizar_y_compilar_llama.bat`](actualizar_y_compilar_llama.bat)** | Actualiza `ggml-org/llama.cpp` y compila el binario híbrido (`CUDA 13.5 sm_86` + `LLVM Clang 23 znver3`). | Genera `llama-server.exe` + `ggml-cuda.dll` con MSVC/CUDA (`FlashAttention`, `CUDA Graphs`) y `ggml-cpu.dll` + `ggml-base.dll` con Clang `-O3 -march=znver3 -fopenmp=libomp`, copiando `libomp.dll` y DLLs de CUDA a `build\bin`. |
| **[`iniciar_llama_turbo.bat`](iniciar_llama_turbo.bat)** | Lanzador CMD principal del perfil **`128K` Turbo** para `Qwen4-35B-A3B-UD-Q4_K_XL` (**`46–50 t/s`** sostenidos, picos **`55,6 t/s`**). | Define `LLAMA_MOE_CACHE_WARMUP=0`, `KMP_BLOCKTIME=200`, `--load-mode dio`, `--moe-cache-mib 4480`, `draft-mtp n=3` KV `q8_0` y `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`. |
| **[`iniciar_llama_turbo.ps1`](iniciar_llama_turbo.ps1)** | Equivalente en PowerShell de `iniciar_llama_turbo.bat`. | Útil para automatización o invocación con `powershell -NoProfile -ExecutionPolicy Bypass -File .\iniciar_llama_turbo.ps1`. |
| **[`bench_qwen4_win11.ps1`](bench_qwen4_win11.ps1)** | Batería de validación reproducible `REQ1`–`REQ4` (fría, resumen ~1,5K tok, visión base64 y Python + Thinking). | Arranca `llama-server.exe`, mide tiempos de carga, `pp`/`tg`, aceptación MTP, `nvidia-smi` y `MinAvailRAM`/`MaxProcWS`, guardando logs en `%TEMP%\finemodel_bench`. |

## Requisitos previos

- **Compilación (`actualizar_y_compilar_llama.bat`):** Visual Studio 2026 (`vcvars64.bat`), CUDA Toolkit `13.5`, LLVM/Clang 23 (`libomp`), CMake y Ninja.
- **Ejecución (`iniciar_llama_turbo.*`):** Modelos `Qwen4-35B-A3B-UD-Q4_K_XL` (`00001` + `00002` + `mmproj-F16.gguf`) en `C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos\` y archivo de paginación de Windows en `16–24 GB` (debido a los ~`19,8 GB` fijados en `CUDA_Host` por `--load-mode dio`).
- **Acceso LAN (VS Code / API / Web):** Abrir TCP `8080` en el firewall de Windows desde una consola con permisos de administrador:
  ```cmd
  netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet
  ```
