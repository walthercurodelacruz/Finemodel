<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 (64K y 128K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Perfil Windows 11 verificado el **26 de diciembre de 2026** con **32 GB de RAM (`31,93 GiB` física)**, **12 GB de VRAM (NVIDIA RTX 3060 `sm_86` sobre PCIe 3.0 x16)**, Ryzen 5 5600XT (6 núcleos / 12 hilos) y compilación híbrida de `llama.cpp` (`1.2.0-dev`, commit `9835ebd`: `llama-server.exe` + `ggml-cuda.dll` en CUDA 13.5 y `ggml-cpu.dll` + `ggml-base.dll` con **LLVM Clang 23 `-O3 -march=znver3` + LLVM OpenMP 5.1**), alcanzando **`387,17 t/s` de prompt, `46,03–49,61 t/s` sostenidos y ráfagas de hasta `55,62 t/s` en `128K`**. Se conservan como referencia histórica las mediciones previas del 5 de diciembre de 2026 con `b12977` (`1579b0254`). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

`Qwen4-35B-A3B-UD-Q4_K_XL` (`33,75 GiB` en 2 shards: **`23,02 GiB`** residente + **`10,73 GiB`** de tabla n-gram PLE *Engram* en `IQ4_NL`, más `mmproj-F16.gguf` de `857,62 MiB`, arquitectura **`qwen4exp`**) combina **30 capas lineales Gated DeltaNet + 10 capas Qwen Sparse Attention (QSA)** (`blk.0..39` + `blk.40` de MTP; `256` expertos con `8` activos + `1` compartido, contexto nativo `1 048 576`). Con la compilación híbrida CUDA + Clang `znver3`, **`--load-mode dio`** (Direct I/O), **`--moe-cache-mib 4480 --moe-cache-cpu-share 0.90`**, **`LLAMA_MOE_CACHE_WARMUP=0`**, **`KMP_BLOCKTIME=200`** y **MTP `draft-mtp` (`n=3`, KV del borrador en `q8_0`)**, el modelo salta de `38,63–44,13 t/s` a **`46,03–49,61 t/s` sostenidos (ráfagas `tg_3s` hasta `55,62 t/s`) en `128K` `q8_0`** sobre Windows 11 con visión activa y **`857 MiB` de VRAM libres**.

## Hallazgos clave del afinamiento (`32 GB RAM / 12 GB VRAM / PCIe 3.0 x16`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Cuatro pilares base verificados en `b12977` (`--threads 6`, `>= 4 GiB` libres) más la optimización híbrida actual en Windows 11 (`9835ebd`, `--threads 8`):

1. **`--load-mode none` + `--lazy-mode auto` (frente a `mmap`):** En 32 GB de RAM, `--load-mode mmap` va inflando el *working set* hasta `24,22 GiB` y deja apenas `1,48 GiB` libres (`130,73 / 29,74 t/s`). En cambio, **`--load-mode none`** precarga en RAM solo los pesos activos del host mientras mantiene `per_layer_token_embd.weight` (`10 986 MiB`) en *lazy read* desde el SSD NVMe, multiplicando **4× el procesamiento por lotes (`522,05 t/s` sin MTP / `356–366 t/s` con MTP)** y estabilizando el consumo de RAM. *(Desactivar lazy read con `--lazy-mode off` sube la carga a `22,5 s` y hunde el prompt a `42,90 t/s`).*
2. **Caché de expertos calientes estilo Strata adaptada a PCIe 3.0 (`--moe-cache-mib` + `--moe-cache-cpu-share 0.95`):** La RTX 3060 opera aquí sobre **PCIe 3.0 x16** (`pcie.link.gen.max = 3`). Con el valor por defecto `--moe-cache-cpu-share 0.00`, cada fallo de caché expulsa y sube expertos por PCIe (`39 GiB` transferidos), hundiendo `tg` a `23,49 t/s`. Al fijar **`--moe-cache-cpu-share 0.95`** junto con `--fit on` y **`--moe-cache-mib 2048`** (`1536` para más holgura de RAM o `1024` en `128K`), la GPU retiene los expertos más frecuentes (~`60 %` de aciertos en las capas CPU) y el `95 %` de los fallos fríos una vez llena la caché los resuelve la CPU sin saturar PCIe 3.0, subiendo `tg` sin MTP de **`31,76` a `42,64–43,62 t/s`** (+35 %). *(Nota: `--cpu-moe` puro llegó a `40,84 t/s` pero redujo la RAM libre a `2,61 GiB`).*
3. **MTP de 1 token (`--spec-type draft-mtp --spec-draft-n-max 1 --spec-draft-n-ubatch 64` -> `83–89 %` de aceptación):** Aunque MTP penalizaba en 20 GB RAM + `mmap` (`44 t/s` de lote), sobre `--load-mode none` + caché MoE la verificación en lote es tan rápida que **`--spec-draft-n-max 1`** logra **`82,9–88,9 %` de aceptación** y eleva `llama-server` hasta **`45,01–47,83 t/s` en `64K`** y **`38,63–44,13 t/s` en `128K` `q8_0`**. Proponer `2` tokens (`60–65 %` acept.) empata en pico (`43,69–47,79 t/s`), mientras que `3` o `4` tokens caen a `35–41 %` de aceptación y frenan a `33,48–40,28 t/s`. `--spec-type ngram-mod` no aportó mejora neta (`39,78 / 42,17 t/s`).
4. **Control exacto de RAM (`--cache-ram 512`):** Con `mmproj` en CPU (`--no-mmproj-offload`) + cabeza MTP activa, ajustar `--cache-ram 512` mantiene **`4,68 GiB` libres** en `64K` (`MoeCache=2048`, o **`5,22 GiB` libres** con `MoeCache=1536`) y **`4,44 GiB` libres** en `128K` (`MoeCache=1024`).

5. **Salto en Windows 11 a `128K` hasta `55 t/s` (compilación híbrida Clang 23 `znver3` + `--load-mode dio` + `moe-cache-mib 4480` + MTP KV `q8_0`):**
   - **Backend CPU compilado con LLVM Clang 23 (`-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp`):** Sustituir `ggml-cpu.dll` y `ggml-base.dll` de MSVC por la compilación específica Zen 3 + LLVM OpenMP 5.1 (`libomp.dll`) permite escalar a **`--threads 8 --threads-batch 8 --prio 1`**, manteniendo `KMP_BLOCKTIME=200` (hilos despiertos `200 ms` sin bloquear el driver CUDA WDDM; sin definir `KMP_AFFINITY`).
   - **`--load-mode dio` + `LLAMA_MOE_CACHE_WARMUP=0`:** Direct I/O (`FILE_FLAG_NO_BUFFERING` en Windows) evita duplicar pesos en la caché de páginas del SO, mientras `LLAMA_MOE_CACHE_WARMUP=0` impide prellenar la VRAM con expertos fríos al arrancar para reservar los **`4 480 MiB`** (`--moe-cache-cpu-share 0.90`) a los expertos calientes reales de la sesión. *(Nota medida: en 32 GB de RAM, `--load-mode dio` eleva el *working set* hasta `22,20 GiB` y reduce `MinAvailRAM` a `1,15 GiB`; conviene cerrar apps pesadas o configurar el archivo de paginación de Windows en `16–24 GB`.)*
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

Los comandos escuchan en `--host 0.0.0.0:8080` (ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). El perfil `128K` actual usa `C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\build\bin\llama-server.exe` (compilación híbrida CUDA 13.5 + Clang 23 `znver3`); la alternativa `64K` de referencia proviene de `C:\IA\llama-b12977\llama-server.exe`. [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN, Multimodal, Caché MoE y MTP)

### 128K Turbo Windows 11 (`dio` + Clang `znver3` + MoE `4480 MiB` + MTP `n=3`, hasta 55,6 t/s)

Perfil principal verificado en **Windows 11** (`128 000` tokens, KV `q8_0` completo, visión en CPU con `--no-mmproj-offload`): carga en `30,13 s`, deja **`857 MiB` de VRAM libres** y alcanza **`387,17 t/s` de prompt, `46,03–49,61 t/s` sostenidos y ráfagas `tg_3s` de hasta `55,62 t/s`** (`63,8 %` de aceptación MTP en código + Thinking):

```cmd
set "BIN_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\llama.cpp\build\bin"
set "MODEL_DIR=C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos"
set "MODEL_FILE=%MODEL_DIR%\Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
set "MMPROJ_FILE=%MODEL_DIR%\mmproj-F16.gguf"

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
  --alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"
```

> [!IMPORTANT]
> **Requisitos y recomendaciones operativas del perfil `128K` Turbo en Windows 11 (`iniciar_llama_turbo.bat`):**
> - **Compilación híbrida obligatoria:** `llama-server.exe` + `ggml-cuda.dll` (`CUDA 13.5 sm_86`, FlashAttention + CUDA Graphs) combinados con `ggml-cpu.dll` + `ggml-base.dll` compilados aparte con **LLVM Clang 23 (`-O3 -march=znver3 -mtune=znver3 -fopenmp=libomp`)** y `libomp.dll` en `build\bin` (ver [`Scripts/actualizar_y_compilar_llama.bat`](../Scripts/actualizar_y_compilar_llama.bat), [`Scripts/iniciar_llama_turbo.bat`](../Scripts/iniciar_llama_turbo.bat) y [`Scripts/bench_qwen4_win11.ps1`](../Scripts/bench_qwen4_win11.ps1)).
> - **Alias multi-cliente en red (`--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`):** expone ambos nombres en `/v1/models` para que **VS Code + Continue**, **Claude Code Desktop / CLI**, clientes OpenAI/Anthropic y la Web UI funcionen sin editar plantillas ni fallar el descubrimiento.
> - **RAM y archivo de paginación (`MinAvailRAM = 1,15 GiB`):** `--load-mode dio` fija ~`19,8 GB` en `CUDA_Host` (`22,20 GiB` de *working set* total). Mantén el archivo de paginación de Windows en `16–24 GB` y cierra apps pesadas; si necesitas ~`384 MiB` extra libres en RAM con VS Code abierto, baja `--moe-cache-mib` a `4096`.
> - **Caché de prompts y razonamiento en agentes:** `--cache-ram 512` prioriza ahorro de RAM (expulsando entradas KV > ~`300 MiB` entre turnos); si tienes holgura, súbelo a `1024` para conservar prefijos largos en VS Code/API. En `9835ebd`, `--reasoning-preserve` viene activo por defecto: para sesiones agénticas muy largas donde `<think>` sature la ventana, añade `--no-reasoning-preserve` o `--reasoning-budget 4096`.
> - **Firewall LAN (`Private` y `Public`):** si tu adaptador Ethernet está en perfil `Pública` (p. ej. `10.10.10.106`), usa `netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet`.
> - *(Perfil `128K` anterior con `b12977` estándar sin Clang/`dio`: `--threads 6 --threads-batch 6 --fit-target 512 --moe-cache-mib 1024 --moe-cache-cpu-share 0.95 --load-mode none --spec-draft-n-max 1`, que entregaba `357,02 pp` / `38,63–44,13 tg` con `4,44 GiB` de RAM libres; o sin MTP ni caché MoE con `--spec-type none --cache-ram 2048` para `492,59 pp` / `29,19–30,21 tg` y `8,35 GiB` libres).*

### 64K Turbo MoE+MTP (`b12977` referencia, 45–48 t/s)

Perfil Multimodal LAN (`KV q8_0`, `4,68 GiB` RAM libres) medido en `b12977` para `64 000` tokens: combina caché GPU de expertos (`2048 MiB`, `cpu-share 0.95`) + MTP de 1 token (`83–84 %` aceptación), alcanzando **`365,92 t/s` de prompt y `45,01–47,83 t/s` de generación**:

```cmd
cd /d C:\IA\llama-b12977

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen4-35B-A3B-UD-Q4_K_XL\Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" ^
  --mmproj "C:\IA\Modelos\Qwen4-35B-A3B-UD-Q4_K_XL\mmproj-F16.gguf" ^
  --no-mmproj-offload ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 64000 ^
  --batch-size 2048 ^
  --ubatch-size 1024 ^
  --fit on ^
  --fit-target 512 ^
  --moe-cache-mib 2048 ^
  --moe-cache-cpu-share 0.95 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 512 ^
  --load-mode none ^
  --spec-type draft-mtp ^
  --spec-draft-n-max 1 ^
  --spec-draft-n-ubatch 64
```

*(Si tienes muchas aplicaciones abiertas y quieres subir el colchón libre a **`5,22 GiB`**, cambia `--moe-cache-mib 2048` por `1536`: mantiene **`45,35–46,45 t/s`**. Si prefieres priorizar ingesta masiva de prompts a **`522,05 t/s`** con `9,07 GiB` libres y `31,02–31,76 t/s` de generación, quita `--moe-cache-*` y usa `--spec-type none --cache-ram 2048`).*

## Registro comparativo de experimentos (`32 GB RAM / 12 GB VRAM`)

### 1. Validación verificada en `llama-server.exe` (`9835ebd` híbrido Clang `znver3` vs histórico `b12977`)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> La corrida de validación en **`9835ebd`** (`26/12/2026`, `LLAMA_MOE_CACHE_WARMUP=0`, `KMP_BLOCKTIME=200`, `--threads 8 --prio 1`) ejecutó la misma batería de cuatro peticiones (`REQ1` fría, `REQ2` resumen `1 540` tok, `REQ3` PNG rojo 64×64 vía base64 con respuesta exacta `"The image is a solid red color."`, y `REQ4` Python `O(n log n)` en `enable_thinking: true` de `1 580` tokens generados):

| Configuración en `llama-server` | VRAM libre tras REQ4 | MinAvailRAM / MaxProcWS | REQ1 fría | REQ2 (`1 296–1 540` tok) | REQ4 Python + Thinking (`acept. MTP`) | Resultado |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| **`128K` `q8_0` (`9835ebd` Clang, `dio`, `mc 4480/0.90`, `mtp n=3` KV `q8_0`)** | **`857 MiB`** | `1,15 / 22,20 GiB` | **31,74 / 38,18** | **387,17 / 46,03** (`48,81` pico) | **67,66 / 49,61** (picos **`55,62`**, **`63,8 %`**) | **Recomendado `128K` Turbo Win11 (`REQ3`: `46,57 / 43,74`)** |
| `64K` `q8_0` (`ub 1024`, `mmap`, `cram 2048`, `none`) | `728 MiB` | `1,48 / 24,22 GiB` | 22,84 / 23,08 | 130,73 / 29,74 | 31,73 / 30,12 (`—`) | Descartado (`b12977`): invade `< 4 GiB` RAM |
| `64K` `q8_0` (`ub 1024`, `none`, `cram 2048`, `none`) | `727 MiB` | **`9,07 / 16,12 GiB`** | 40,78 / 29,47 | **522,05** / 31,02 | 74,16 / 31,76 (`—`) | Máximo *prefill* (`522 t/s`) y holgura RAM |
| `64K` `q8_0` (`ub 1024`, `none`, `mc 0`, `mtp n=2`) | `375 MiB` | `5,56 / 17,06 GiB` | 35,01 / 27,93 | 395,75 / 34,65 | 65,86 / 37,57 (`68,9 %`) | MTP solo aporta +18 % sin caché MoE |
| `64K` `q8_0` (`ub 1024`, `none`, `mc 2560/0.95`, `none`) | `444 MiB` | `3,80 / 18,59 GiB` | 38,07 / 36,19 | 457,96 / 40,89 | 70,21 / 42,64 (`—`) | Caché MoE sola aporta +34 % (`cram 1024`) |
| `64K` `q8_0` (`ub 1024`, `none`, `mc 2560/0.95`, `ngram-mod`) | `430 MiB` | `3,90 / 18,74 GiB` | 38,77 / 37,35 | 453,92 / 39,78 | 72,63 / 42,17 (`26,0 %`) | `ngram-mod` no supera a `none` aquí |
| `64K` `q8_0` (`ub 512`, `none`, `mc 2048/0.95`, `mtp n=3`) | `358 MiB` | `4,12 / 18,59 GiB` | 29,79 / 31,80 | 283,92 / 36,36 | 62,54 / 38,49 (`41,1 %`) | `n=3` baja aceptación y frena `tg` |
| `64K` `q8_0` (`ub 512`, `none`, `mc 2048/0.95`, `mtp n=4`) | `324 MiB` | `4,72 / 18,53 GiB` | 30,36 / 28,61 | 292,93 / 33,48 | 61,03 / 36,21 (`35,0 %`) | `n=4` penaliza aún más (`35 %` acept.) |
| `64K` `q8_0` (`ub 1024`, `none`, `mc 1536/0.95`, `mtp n=2`) | `343 MiB` | `5,01 / 18,38 GiB` | 31,06 / 37,92 | 342,42 / 43,95 | 64,06 / 44,94 (`62,8 %`) | Muy sólido con > 5 GiB libres |
| **`64K` `q8_0` (`ub 1024`, `none`, `mc 1536/0.95`, `mtp n=1`)** | `308 MiB` | **`5,22 / 18,28 GiB`** | **31,79 / 42,85** | **356,02 / 45,35** | **62,82 / 46,45** (**`84,3 %`**) | **Recomendado mayor holgura RAM (`5,2 GiB`)** |
| **`64K` `q8_0` (`ub 1024`, `none`, `mc 2048/0.95`, `mtp n=1`)** | `362 MiB` | **`4,68 / 18,88 GiB`** | **31,74 / 38,31** | **365,92 / 45,01** | **61,23 / 47,83** (**`82,9 %`**) | **Recomendado `64K` Turbo (`47,83 t/s`)** |
| `128K` `q8_0` (`ub 1024`, `none`, `cram 2048`, `none`) | `644 MiB` | **`8,35 / 17,24 GiB`** | 39,29 / 29,22 | **492,59** / 29,19 | 70,11 / 30,21 (`—`) | Base `128K` máxima ingesta de prompt |
| `128K` `q8_0` (`ub 512`, `none`, `mc 1536/0.95`, `mtp n=3`) | `491 MiB` | `4,06 / 19,30 GiB` | 33,29 / 28,96 | 282,54 / 36,16 | 60,63 / 37,78 (`43,9 %`) | `n=1` rinde mucho mejor en `128K` |
| `128K` `q4_0` (`ub 512`, `none`, `mc 2048/0.95`, `mtp n=3`) | `439 MiB` | `4,13 / 19,25 GiB` | 32,07 / 32,41 | 287,22 / 37,09 | 61,18 / 41,61 (`47,9 %`) | Alternativa `q4_0` con `n=3` |
| **`128K` `q8_0` (`ub 1024`, `none`, `mc 1024/0.95`, `mtp n=1`)** | `433 MiB` | **`4,44 / 19,22 GiB`** | **30,34 / 36,37** | **357,02 / 38,63** | **60,18 / 44,13** (**`88,9 %`**) | **Recomendado `128K` Turbo `q8_0`** |

### 2. Pruebas base en `llama-completion.exe` (`1 285` tokens deterministas, sin MTP)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Resumen de las pruebas de aislamiento de subsistema de memoria y caché MoE (`-t 6 -tb 6 -fa on -b 2048 --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`):

| Prueba | Contexto / KV | Estrategia de carga y MoE | Libre CUDA0 | MinAvailRAM / MaxWS | Prompt (t/s) | Gen (t/s) | Hallazgo |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-q8-ub1024-t512-mmap` | 64K / `q8_0` | `mmap`, `--fit-target 512` | 525 MiB | `~4,1 / 20,5 GiB` | 242,18 | 31,93 | Mejor `mmap` en frío |
| `64K-q8-ub1024-t512-lzoff` | 64K / `q8_0` | `mmap --lazy-mode off` | 525 MiB | `4,18 / 20,46 GiB` | 42,90 | 26,39 | Cargar Engram entero hunde `pp` |
| `64K-q8-ub1024-t512-nommap` | 64K / `q8_0` | `none`, `--fit-target 512` | 525 MiB | **`9,55 / 15,03 GiB`** | **483,98** | 31,55 | `2× pp` y `9,5 GiB` libres |
| `64K-q8-ub1024-t1024-moec` | 64K / `q8_0` | `none`, `mc 512`, `cpu-share 0.00` | 941 MiB | `8,65 / 15,94 GiB` | 466,96 | 23,49 | `cpu-share 0.00` ahoga PCIe 3.0 (`39 GiB` subidos) |
| `cmoe-mc5632-cs100` | 64K / `q8_0` | `none`, `-cmoe`, `mc 5632`, `cs 1.00` | 1 176 MiB | `2,61 / 21,21 GiB` | 351,55 | 40,84 | `76,7 %` hit rate, pero baja de 4 GiB RAM |
| **`fit-mc2048-cs095`** | **64K / `q8_0`** | **`none`, `--fit on`, `mc 2048`, `cs 0.95`** | **441 MiB** | **`6,87 / 17,00 GiB`** | **424,06** | **41,01** | **`59,5 %` hit rate + 10 capas GPU fijas** |
| `128K-q8-ub1024-t512-nommap` | 128K / `q8_0` | `none`, `--fit-target 512` | 417 MiB | `8,79 / 15,81 GiB` | 468,86 | 30,26 | Base `128K` sin caché MoE |
| `128K-q4-ub512-t512-nommap` | 128K / `q4_0` | `none`, `--fit-target 512`, `-ub 512` | 545 MiB | `10,67 / 14,56 GiB` | 388,25 | 32,19 | Base `128K` KV `q4_0` |
