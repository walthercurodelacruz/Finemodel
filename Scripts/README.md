<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Perfil Windows 11 Qwen4](../perfiles/Qwen4-35B-A3B-CUDA.md) · [Guía de clientes y agentes](../guias/clientes_agentes.md)

# <img src="../assets/icons/terminal.svg" width="24" height="24" align="absmiddle" alt=""> Scripts por modelo y sistema operativo

Esta carpeta organiza los scripts de compilación, arranque y plantillas Jinja del laboratorio agrupados por **motor / modelo** y **sistema operativo** (`C:\Users\WALTHER\Aplicaciones\IA_Local` con autodetección cuando se ejecutan desde el repositorio).

```text
Scripts/
├── README.md
├── llama.cpp/
│   └── Windows/
│       └── actualizar_y_compilar_llama.bat
└── Qwen4-35B-A3B/
    ├── qwen4_tool_ref.jinja
    └── Windows/
        ├── iniciar_llama_turbo.bat
        └── iniciar_llama_turbo.ps1
```

## Inventario de scripts

### Motor `llama.cpp` — Windows 11
| Script | Propósito | Notas clave |
| --- | --- | --- |
| **[`llama.cpp/Windows/actualizar_y_compilar_llama.bat`](llama.cpp/Windows/actualizar_y_compilar_llama.bat)** | Actualiza `ggml-org/llama.cpp` y compila el binario híbrido (`CUDA 13.5 sm_86` + `LLVM Clang 23 znver3`). | Genera `llama-server.exe` + `ggml-cuda.dll` con MSVC/CUDA (`FlashAttention`, `CUDA Graphs`) y `ggml-cpu.dll` + `ggml-base.dll` con Clang `-O3 -march=znver3 -fopenmp=libomp`, copiando `libomp.dll` y DLLs de CUDA a `build\bin`. |

### Modelo `Qwen4-35B-A3B` — Compartido y Windows 11
| Archivo / Script | SO | Propósito | Notas clave |
| --- | :---: | --- | --- |
| **[`Qwen4-35B-A3B/qwen4_tool_ref.jinja`](Qwen4-35B-A3B/qwen4_tool_ref.jinja)** | Multi-OS | Plantilla Jinja parcheada de `Qwen4-35B-A3B` para soportar bloques `tool_reference` en `/v1/messages`. | Evita el error `500` (`Unexpected content part type tool_reference`) al usar `ToolSearch` / herramientas diferidas desde Claude Code Desktop sin ocultar herramientas ni *skills*. |
| **[`Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat)** | Windows 11 | Lanzador CMD principal del perfil **`128K` Turbo** (`46–50 t/s` sostenidos, picos `55,6 t/s`). | Define `LLAMA_MOE_CACHE_WARMUP=0`, `KMP_BLOCKTIME=200`, `--load-mode dio`, `--moe-cache-mib 4480`, `draft-mtp n=3` KV `q8_0`, `--chat-template-file qwen4_tool_ref.jinja` y `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"` (compatible simultáneamente con Claude Desktop y VS Code Continue). |
| **[`Qwen4-35B-A3B/Windows/iniciar_llama_turbo.ps1`](Qwen4-35B-A3B/Windows/iniciar_llama_turbo.ps1)** | Windows 11 | Equivalente en PowerShell de `iniciar_llama_turbo.bat`. | Ejecución directa: `powershell -NoProfile -ExecutionPolicy Bypass -File .\iniciar_llama_turbo.ps1`. |

## Requisitos previos

- **Compilación (`actualizar_y_compilar_llama.bat`):** Visual Studio 2026 (`vcvars64.bat`), CUDA Toolkit `13.5`, LLVM/Clang 23 (`libomp`), CMake y Ninja.
- **Ejecución (`iniciar_llama_turbo.*`):** Modelos `Qwen4-35B-A3B-UD-Q4_K_XL` (`00001` + `00002` + `mmproj-F16.gguf`) en `C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos\` configurados a **`128K`**, con **archivo de paginación de Windows en `32 GB`** (para respaldar los ~`19,8 GB` fijados en `CUDA_Host` por `--load-mode dio`).
- **Acceso LAN (VS Code / API / Web):** Abrir TCP `8080` en el firewall de Windows desde una consola con permisos de administrador:
  ```cmd
  netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet
  ```
