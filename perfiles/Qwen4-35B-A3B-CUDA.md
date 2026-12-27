<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 — Windows 11 (128K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Perfil Windows 11 verificado el **26 de diciembre de 2026** exclusivamente a **`128K` de contexto (`--ctx-size 128000`)** con **32 GB de RAM (`31,93 GiB` física) + 32 GB de archivo de paginación en Windows**, **12 GB de VRAM (NVIDIA RTX 3060 `sm_86` sobre PCIe 3.0 x16)**, Ryzen 5 5600XT (6 núcleos / 12 hilos) y compilación híbrida de `llama.cpp` (`1.2.0-dev`, commit `9835ebd`: `llama-server.exe` + `ggml-cuda.dll` en CUDA 13.5 y `ggml-cpu.dll` + `ggml-base.dll` con **LLVM Clang 23 `-O3 -march=znver3` + LLVM OpenMP 5.1**), alcanzando **`387,17 t/s` de prompt, `46,03–49,61 t/s` sostenidos y ráfagas de hasta `55,62 t/s` en `128K`**. Se conservan como base comparativa `128K` las mediciones previas con `b12977` (`1579b0254`). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

`Qwen4-35B-A3B-UD-Q4_K_XL` (`33,75 GiB` en 2 shards: **`23,02 GiB`** residente + **`10,73 GiB`** de tabla n-gram PLE *Engram* en `IQ4_NL`, más `mmproj-F16.gguf` de `857,62 MiB`, arquitectura **`qwen4exp`**) combina **30 capas lineales Gated DeltaNet + 10 capas Qwen Sparse Attention (QSA)** (`blk.0..39` + `blk.40` de MTP; `256` expertos con `8` activos + `1` compartido, contexto nativo `1 048 576`). Con la compilación híbrida CUDA + Clang `znver3`, **`--load-mode dio`** (Direct I/O sobre **32 GB de paginación en Windows**), **`--moe-cache-mib 4480 --moe-cache-cpu-share 0.90`**, **`LLAMA_MOE_CACHE_WARMUP=0`**, **`KMP_BLOCKTIME=200`** y **MTP `draft-mtp` (`n=3`, KV del borrador en `q8_0`)**, el modelo salta de `38,63–44,13 t/s` a **`46,03–49,61 t/s` sostenidos (ráfagas `tg_3s` hasta `55,62 t/s`) en `128K` `q8_0`** sobre Windows 11 con visión activa y **`857 MiB` de VRAM libres**.

## Hallazgos clave del afinamiento (`128K` · `32 GB RAM + 32 GB paginación` / `12 GB VRAM` / `PCIe 3.0 x16`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Pilares verificados en **`128K`** (`32 GB RAM + archivo de paginación de 32 GB en Windows 11`):

1. **`--load-mode none` vs `--load-mode dio` frente a `mmap`:** En 32 GB de RAM, `mmap` dispara el consumo de páginas; `--load-mode none` + `--lazy-mode auto` deja `per_layer_token_embd.weight` (`10 986 MiB`) bajo demanda desde NVMe y alcanza **`492,59 t/s` de prompt** a `128K` sin MTP (`8,35 GiB` libres), mientras que **`--load-mode dio`** (Direct I/O) en el perfil Turbo actual evita la caché de páginas del SO y requiere mantener el **archivo de paginación de Windows en `32 GB`**.
2. **Caché de expertos calientes adaptada a PCIe 3.0 (`--moe-cache-mib` + `--moe-cache-cpu-share`):** Con el valor por defecto `0.00`, cada fallo expulsa y sube expertos por PCIe 3.0 hundiendo la generación. En `b12977` (`128K` con `--load-mode none`), fijar `--moe-cache-mib 1024 --moe-cache-cpu-share 0.95` evitó saturar el bus; con el build híbrido `9835ebd` + `--load-mode dio` + `--fit-target 768` se amplía a **`--moe-cache-mib 4480 --moe-cache-cpu-share 0.90`**.
3. **Especulación MTP en `128K` (`--spec-type draft-mtp`):** Con `b12977` (`--load-mode none`), `--spec-draft-n-max 1` alcanzó **`88,9 %`** de aceptación (`38,63–44,13 t/s` a `128K` `q8_0`). Con la compilación híbrida Clang `znver3` + `--load-mode dio` + KV del borrador en `q8_0` (`--spec-draft-type-k q8_0 --spec-draft-type-v q8_0`), **`--spec-draft-n-max 3`** logra **`63,8 %` de aceptación** y eleva la velocidad media a **`46,03–49,61 t/s`** (picos **`55,62 t/s`**).
4. **Control exacto de RAM (`--cache-ram 512`) + archivo de paginación de `32 GB`:** Con `mmproj` en CPU (`--no-mmproj-offload`) + cabeza MTP activa a `128K`, ajustar `--cache-ram 512` mantenía **`4,44 GiB` libres** en `b12977` (`MoeCache=1024`), y con `--load-mode dio` (`MoeCache=4480`, `22,20 GiB` de *working set*) el **archivo de paginación de `32 GB` en Windows 11** aporta el colchón estable necesario para sesiones continuas con VS Code y agentes.

5. **Salto en Windows 11 a `128K` hasta `55 t/s` (compilación híbrida Clang 23 `znver3` + `--load-mode dio` + `moe-cache-mib 4480` + MTP KV `q8_0`):**
   - **Backend CPU compilado con LLVM Clang 23 (`-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp`):** Sustituir `ggml-cpu.dll` y `ggml-base.dll` de MSVC por la compilación específica Zen 3 + LLVM OpenMP 5.1 (`libomp.dll`) permite escalar a **`--threads 8 --threads-batch 8 --prio 1`**, manteniendo `KMP_BLOCKTIME=200` (hilos despiertos `200 ms` sin bloquear el driver CUDA WDDM; sin definir `KMP_AFFINITY`).
   - **`--load-mode dio` + `LLAMA_MOE_CACHE_WARMUP=0`:** Direct I/O (`FILE_FLAG_NO_BUFFERING` en Windows) evita duplicar pesos en la caché de páginas del SO, mientras `LLAMA_MOE_CACHE_WARMUP=0` impide prellenar la VRAM con expertos fríos al arrancar para reservar los **`4 480 MiB`** (`--moe-cache-cpu-share 0.90`) a los expertos calientes reales de la sesión. *(Nota medida: en `32 GB` de RAM, `--load-mode dio` eleva el *working set* hasta `22,20 GiB` y reduce `MinAvailRAM` a `1,15 GiB`; conviene cerrar apps pesadas y mantener configurado el **archivo de paginación de Windows en `32 GB`**.)*
   - **`--fit-target 768` + `--spec-draft-n-max 3` con KV `q8_0` (`--spec-draft-type-k q8_0 --spec-draft-type-v q8_0`):** Subir el margen WDDM a `768 MiB` (`857 MiB` libres tras `REQ4`) y cuantizar a `q8_0` la caché KV propia del borrador MTP libera VRAM suficiente para sostener `4 480 MiB` de caché MoE a `128K` y proponer hasta `3` tokens (`63,8 %` de aceptación en código + Thinking, `mean len = 2,91`), logrando **`46,03–49,61 t/s` de media y ráfagas de hasta `55,62 t/s`**.

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda los tres archivos en el **SSD NVMe** (ruta activa actual en Windows 11: `C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos\`, o `C:\IA\Modelos\Qwen4-35B-A3B-UD-Q4_K_XL\` en la configuración previa):

- Shard 1 (pesos residentes + MTP `blk.40`): `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` (`23,02 GiB` / `24 719 106 144` bytes). [Shard 1 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf)
- Shard 2 (tabla Engram PLE): `Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf` (`10,73 GiB` / `11 520 258 240` bytes). [Shard 2 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf)
- Proyector multimodal: `mmproj-F16.gguf` (`857,62 MiB` / `899 283 200` bytes; opcionalmente `mmproj-BF16.gguf` de `861,00 MiB`). [Proyector F16 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/mmproj-F16.gguf)

> [!TIP]
> **Muestreo recomendado para `Qwen4-35B-A3B`:**
> - **Modo Thinking (`enable_thinking: true`, `reasoning_effort: high/xhigh/low`):** `temperature = 1.0`, `top_p = 0.95`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 0.0`.
> - **Modo Non-thinking (`enable_thinking: false` / `off`):** `temperature = 0.7`, `top_p = 0.80`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 1.5`.

Los comandos escuchan en `--host 0.0.0.0:8080` (ver [acceso desde la LAN](#acceso-desde-la-lan)). El perfil `128K` Turbo usa `C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\build\bin\llama-server.exe` (compilación híbrida CUDA 13.5 + Clang 23 `znver3`). [Requisitos comunes](../README.md#entorno-de-pruebas-y-requisitos)

## Comandos recomendados (`llama-server.exe` con LAN, Multimodal, Caché MoE y MTP)

### 128K Turbo Windows 11 (`dio` + Clang `znver3` + MoE `4480 MiB` + MTP `n=3`, hasta 55,6 t/s)

Perfil principal verificado en **Windows 11** (`128 000` tokens, KV `q8_0` completo, visión en CPU con `--no-mmproj-offload`): carga en `30,13 s`, deja **`857 MiB` de VRAM libres** y alcanza **`387,17 t/s` de prompt, `46,03–49,61 t/s` sostenidos y ráfagas `tg_3s` de hasta `55,62 t/s`** (`63,8 %` de aceptación MTP en código + Thinking):

```cmd
set "BIN_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\build\bin"
set "MODEL_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos"
set "MODEL_FILE=%MODEL_DIR%\Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
set "MMPROJ_FILE=%MODEL_DIR%\mmproj-F16.gguf"
set "TEMPLATE_FILE=C:\Users\WALTHER\Aplicaciones\IA_Local\qwen4_tool_ref.jinja"

set "PATH=%BIN_DIR%;C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5\bin;C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.5\bin\x64;C:\Program Files\LLVM\bin;%PATH%"
set "LLAMA_MOE_CACHE_WARMUP=0"
set "KMP_BLOCKTIME=200"
set "KMP_AFFINITY="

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
  --alias "claude-sonnet-4-5"
```

> [!IMPORTANT]
> **Requisitos y recomendaciones operativas del perfil `128K` Turbo en Windows 11 (`iniciar_llama_turbo.bat`):**
> - **Compilación híbrida obligatoria:** `llama-server.exe` + `ggml-cuda.dll` (`CUDA 13.5 sm_86`, FlashAttention + CUDA Graphs) combinados con `ggml-cpu.dll` + `ggml-base.dll` compilados aparte con **LLVM Clang 23 (`-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp`)** y `libomp.dll` en `build\bin` (ver [`Scripts/llama.cpp/Windows/actualizar_y_compilar_llama.bat`](../Scripts/llama.cpp/Windows/actualizar_y_compilar_llama.bat) y [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat)).
> - **Soporte `tool_reference` para Claude Code (`--chat-template-file qwen4_tool_ref.jinja`):** el template incrustado del GGUF de `Qwen4` lanza error `500` (`Unexpected content part type tool_reference`) cuando Claude Code Desktop envía resultados de `ToolSearch` / herramientas diferidas. Usar [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) resuelve el error (`200 OK`) permitiendo invocar la herramienta al instante.
> - **Alias en `/v1/models` (`--alias "claude-sonnet-4-5"`):** permite descubrimiento automático en **Claude Code Desktop / CLI** (que descarta el `id` si no empieza por un modelo Claude reconocido); si además compartes el servidor con Continue, recuerda alinear `model:` en `config.yaml` o añadir el segundo alias detrás de `claude-sonnet-4-5`.
> - **RAM y archivo de paginación (`32 GB` en Windows, `MinAvailRAM = 1,15 GiB`):** `--load-mode dio` fija ~`19,8 GB` en `CUDA_Host` (`22,20 GiB` de *working set* total). En esta estación con **32 GB de RAM**, el **archivo de paginación de Windows está fijado en `32 GB`** para garantizar estabilidad con apps abiertas; si necesitas ~`384 MiB` extra libres en RAM con VS Code abierto, baja `--moe-cache-mib` a `4096`.
> - **Caché de prompts y razonamiento en agentes:** `--cache-ram 512` prioriza ahorro de RAM (expulsando entradas KV > ~`300 MiB` entre turnos); si tienes holgura, súbelo a `1024` para conservar prefijos largos en VS Code/API. En `9835ebd`, `--reasoning-preserve` viene activo por defecto: para sesiones agénticas muy largas donde `<think>` sature la ventana, añade `--no-reasoning-preserve` o `--reasoning-budget 4096`.
> - **Firewall LAN (`Private` y `Public`):** si tu adaptador Ethernet está en perfil `Pública` (p. ej. `10.10.10.106`), usa `netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet`.
> - *(Perfil `128K` anterior con `b12977` estándar sin Clang/`dio`: `--threads 6 --threads-batch 6 --fit-target 512 --moe-cache-mib 1024 --moe-cache-cpu-share 0.95 --load-mode none --spec-draft-n-max 1`, que entregaba `357,02 pp` / `38,63–44,13 tg` con `4,44 GiB` de RAM libres; o sin MTP ni caché MoE con `--spec-type none --cache-ram 2048` para `492,59 pp` / `29,19–30,21 tg` y `8,35 GiB` libres).*

## Registro comparativo de experimentos (`128K` · `32 GB RAM + 32 GB paginación` / `12 GB VRAM`)

### 1. Validación verificada en `llama-server.exe` a `128K` (`9835ebd` híbrido Clang `znver3` vs histórico `b12977`)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> La corrida de validación en **`9835ebd`** (`26/12/2026`, `LLAMA_MOE_CACHE_WARMUP=0`, `KMP_BLOCKTIME=200`, `--threads 8 --prio 1`, **32 GB de RAM + 32 GB de paginación en Windows**) ejecutó la misma batería de cuatro peticiones (`REQ1` fría, `REQ2` resumen `1 540` tok, `REQ3` PNG rojo 64×64 vía base64 con respuesta exacta `"The image is a solid red color."`, y `REQ4` Python `O(n log n)` en `enable_thinking: true` de `1 580` tokens generados):

| Configuración en `llama-server` (`128K`) | VRAM libre tras REQ4 | MinAvailRAM / MaxProcWS | REQ1 fría | REQ2 (`1 296–1 540` tok) | REQ4 Python + Thinking (`acept. MTP`) | Resultado |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| **`128K` `q8_0` (`9835ebd` Clang, `dio`, `mc 4480/0.90`, `mtp n=3` KV `q8_0`)** | **`857 MiB`** | `1,15 / 22,20 GiB` | **31,74 / 38,18** | **387,17 / 46,03** (`48,81` pico) | **67,66 / 49,61** (picos **`55,62`**, **`63,8 %`**) | **Recomendado `128K` Turbo Win11 (`REQ3`: `46,57 / 43,74`)** |
| `128K` `q8_0` (`ub 1024`, `none`, `cram 2048`, `none`, `b12977`) | `644 MiB` | **`8,35 / 17,24 GiB`** | 39,29 / 29,22 | **492,59** / 29,19 | 70,11 / 30,21 (`—`) | Base `128K` máxima ingesta de prompt |
| `128K` `q8_0` (`ub 512`, `none`, `mc 1536/0.95`, `mtp n=3`, `b12977`) | `491 MiB` | `4,06 / 19,30 GiB` | 33,29 / 28,96 | 282,54 / 36,16 | 60,63 / 37,78 (`43,9 %`) | En `b12977` sin KV `q8_0`, `n=1` rendía mejor |
| `128K` `q4_0` (`ub 512`, `none`, `mc 2048/0.95`, `mtp n=3`, `b12977`) | `439 MiB` | `4,13 / 19,25 GiB` | 32,07 / 32,41 | 287,22 / 37,09 | 61,18 / 41,61 (`47,9 %`) | Alternativa `q4_0` con `n=3` |
| `128K` `q8_0` (`ub 1024`, `none`, `mc 1024/0.95`, `mtp n=1`, `b12977`) | `433 MiB` | **`4,44 / 19,22 GiB`** | **30,34 / 36,37** | **357,02 / 38,63** | **60,18 / 44,13** (**`88,9 %`**) | Referencia `128K` previa en `b12977` |

### 2. Pruebas base en `llama-completion.exe` a `128K` (`1 285` tokens deterministas, sin MTP)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Resumen de las pruebas base a `128K` (`-t 6 -tb 6 -fa on -b 2048 --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`):

| Prueba | Contexto / KV | Estrategia de carga y MoE | Libre CUDA0 | MinAvailRAM / MaxWS | Prompt (t/s) | Gen (t/s) | Hallazgo |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `128K-q8-ub1024-t512-nommap` | 128K / `q8_0` | `none`, `--fit-target 512` | 417 MiB | `8,79 / 15,81 GiB` | **468,86** | 30,26 | Base `128K` KV `q8_0` sin caché MoE |
| `128K-q4-ub512-t512-nommap` | 128K / `q4_0` | `none`, `--fit-target 512`, `-ub 512` | 545 MiB | `10,67 / 14,56 GiB` | 388,25 | 32,19 | Base `128K` KV `q4_0` |

## Acceso desde la LAN

<img src="../assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> Todos los perfiles escuchan en todas las interfaces IPv4 (`--host 0.0.0.0`). Usa una red privada de confianza. Desde **CMD o PowerShell como Administrador**, aplica una vez esta regla de entrada para TCP `8080` en la subred local (cubre perfiles `Privada` y `Pública`):

```cmd
netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet
```

En el equipo servidor, consulta tu IPv4 LAN con `ipconfig` y accede desde otros equipos en `http://IP-DEL-SERVIDOR:8080` (`http://IP-DEL-SERVIDOR:8080/v1` para clientes OpenAI, o `http://IP-DEL-SERVIDOR:8080` para `/v1/messages`).
