<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 (64K y 128K)

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones actualizadas el 5 de diciembre de 2026 con **32 GB de RAM (`31,93 GiB` física)** (objetivo operativo de **64K y 128K** manteniendo **`>= 4 GiB`** libres para el sistema, `--threads 6`), **12 GB de VRAM (NVIDIA RTX 3060 sobre PCIe 3.0 x16)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` **`b12977`** (`1579b0254`, CUDA 13.5). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

`Qwen4-35B-A3B-UD-Q4_K_XL` (`33,75 GiB` en 2 shards: **`23,02 GiB`** residente + **`10,73 GiB`** de tabla n-gram PLE *Engram* en `IQ4_NL`, más `mmproj-F16.gguf` de `857,62 MiB`, arquitectura **`qwen4exp`**) combina **30 capas lineales Gated DeltaNet + 10 capas Qwen Sparse Attention (QSA)** (`blk.0..39` + `blk.40` de MTP; `256` expertos con `8` activos + `1` compartido, contexto nativo `1 048 576`). Combinando `--load-mode none` con **caché GPU de expertos calientes sin saturar PCIe 3.0 (`--moe-cache-mib` + `--moe-cache-cpu-share 0.95`)** y **MTP de 1 token (`--spec-type draft-mtp --spec-draft-n-max 1`)**, el modelo alcanza **`45,01–47,83 t/s` de generación a `64K`** y **`38,63–44,13 t/s` a `128K` `q8_0`** en `llama-server` conservando toda la fidelidad `UD-Q4_K_XL`, visión activa y **`4,44–5,22 GiB` de RAM libres**.

## Hallazgos clave del afinamiento (`32 GB RAM / 12 GB VRAM / PCIe 3.0 x16`)

<img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Cuatro pilares técnicos verificados manteniendo `--threads 6` (`-tb 6`) y `>= 4 GiB` libres para el sistema:

1. **`--load-mode none` + `--lazy-mode auto` (frente a `mmap`):** En 32 GB de RAM, `--load-mode mmap` va inflando el *working set* hasta `24,22 GiB` y deja apenas `1,48 GiB` libres (`130,73 / 29,74 t/s`). En cambio, **`--load-mode none`** precarga en RAM solo los pesos activos del host mientras mantiene `per_layer_token_embd.weight` (`10 986 MiB`) en *lazy read* desde el SSD NVMe, multiplicando **4× el procesamiento por lotes (`522,05 t/s` sin MTP / `356–366 t/s` con MTP)** y estabilizando el consumo de RAM. *(Desactivar lazy read con `--lazy-mode off` sube la carga a `22,5 s` y hunde el prompt a `42,90 t/s`).*
2. **Caché de expertos calientes estilo Strata adaptada a PCIe 3.0 (`--moe-cache-mib` + `--moe-cache-cpu-share 0.95`):** La RTX 3060 opera aquí sobre **PCIe 3.0 x16** (`pcie.link.gen.max = 3`). Con el valor por defecto `--moe-cache-cpu-share 0.00`, cada fallo de caché expulsa y sube expertos por PCIe (`39 GiB` transferidos), hundiendo `tg` a `23,49 t/s`. Al fijar **`--moe-cache-cpu-share 0.95`** junto con `--fit on` y **`--moe-cache-mib 2048`** (`1536` para más holgura de RAM o `1024` en `128K`), la GPU retiene los expertos más frecuentes (~`60 %` de aciertos en las capas CPU) y el `95 %` de los fallos fríos una vez llena la caché los resuelve la CPU sin saturar PCIe 3.0, subiendo `tg` sin MTP de **`31,76` a `42,64–43,62 t/s`** (+35 %). *(Nota: `--cpu-moe` puro llegó a `40,84 t/s` pero redujo la RAM libre a `2,61 GiB`).*
3. **MTP de 1 token (`--spec-type draft-mtp --spec-draft-n-max 1 --spec-draft-n-ubatch 64` -> `83–89 %` de aceptación):** Aunque MTP penalizaba en 20 GB RAM + `mmap` (`44 t/s` de lote), sobre `--load-mode none` + caché MoE la verificación en lote es tan rápida que **`--spec-draft-n-max 1`** logra **`82,9–88,9 %` de aceptación** y eleva `llama-server` hasta **`45,01–47,83 t/s` en `64K`** y **`38,63–44,13 t/s` en `128K` `q8_0`**. Proponer `2` tokens (`60–65 %` acept.) empata en pico (`43,69–47,79 t/s`), mientras que `3` o `4` tokens caen a `35–41 %` de aceptación y frenan a `33,48–40,28 t/s`. `--spec-type ngram-mod` no aportó mejora neta (`39,78 / 42,17 t/s`).
4. **Control exacto de RAM (`--cache-ram 512`):** Con `mmproj` en CPU (`--no-mmproj-offload`) + cabeza MTP activa, ajustar `--cache-ram 512` mantiene **`4,68 GiB` libres** en `64K` (`MoeCache=2048`, o **`5,22 GiB` libres** con `MoeCache=1536`) y **`4,44 GiB` libres** en `128K` (`MoeCache=1024`).

## Archivos y shell

<img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda los tres archivos en el **SSD NVMe (`C:\IA\Modelos\Qwen4-35B-A3B-UD-Q4_K_XL\`)**:

- Shard 1 (pesos residentes + MTP `blk.40`): `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` (`23,02 GiB` / `24 719 106 144` bytes). [Shard 1 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf)
- Shard 2 (tabla Engram PLE): `Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf` (`10,73 GiB` / `11 520 258 240` bytes). [Shard 2 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf)
- Proyector multimodal: `mmproj-F16.gguf` (`857,62 MiB` / `899 283 200` bytes). [Proyector F16 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/mmproj-F16.gguf)

> [!TIP]
> **Muestreo recomendado para `Qwen4-35B-A3B`:**
> - **Modo Thinking (`enable_thinking: true`, `reasoning_effort: high/xhigh/low`):** `temperature = 1.0`, `top_p = 0.95`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 0.0`.
> - **Modo Non-thinking (`enable_thinking: false` / `off`):** `temperature = 0.7`, `top_p = 0.80`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 1.5`.

Todos los perfiles usan `C:\IA\llama-b12977\llama-server.exe` (`--host 0.0.0.0:8080`, ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN, Multimodal, Caché MoE y MTP)

### 1. Perfil 64K Turbo MoE+MTP Multimodal LAN (**`45,01–47,83 t/s`**, KV `q8_0`, `4,68 GiB` RAM libres)

Recomendado para uso diario e integración con VS Code / Continue a `64 000` tokens: combina caché GPU de expertos (`2048 MiB`, `cpu-share 0.95`) + MTP de 1 token (`83–84 %` aceptación), alcanzando **`365,92 t/s` de prompt y `45,01–47,83 t/s` de generación**:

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

### 2. Perfil 128K Turbo MoE+MTP Multimodal LAN (**`38,63–44,13 t/s`**, KV `q8_0` completo, `4,44 GiB` RAM libres)

Recomendado para sesiones largas de **`128 000` tokens** conservando precisión KV `q8_0` completa (`357,02 t/s` de prompt, **`38,63 t/s`** en resumen y **`44,13 t/s`** en código Python + Thinking con `88,9 %` de aceptación MTP):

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
  --ctx-size 128000 ^
  --batch-size 2048 ^
  --ubatch-size 1024 ^
  --fit on ^
  --fit-target 512 ^
  --moe-cache-mib 1024 ^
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

*(Sin MTP ni caché MoE a `128K` `q8_0`, usando `--spec-type none --cache-ram 2048`, alcanza **`492,59 t/s`** de prompt y `29,19–30,21 t/s` de generación con `8,35 GiB` de RAM libres).*

## Registro comparativo de experimentos (`32 GB RAM / 12 GB VRAM`, `--threads 6`)

### 1. Validación de extremo a extremo en `llama-server.exe` (Multimodal + LAN + Thinking + Caché MoE + MTP)

<img src="assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Corridas completas con `--host 0.0.0.0`, `--threads 6 --threads-batch 6`, `--mmproj ... --no-mmproj-offload` y `--fit-target 512` sobre cuatro peticiones reales (`REQ1` fría de 35 tok en español, `REQ2` resumen técnico de 1 296 tok, `REQ3` PNG rojo 64×64 vía base64, y `REQ4` Python `O(n log n)` en modo `enable_thinking: true`):

| Configuración en `llama-server` | VRAM libre tras REQ4 | MinAvailRAM / MaxProcWS | REQ1 fría | REQ2 (`1 296` tok) | REQ4 Python + Thinking (`acept. MTP`) | Resultado |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `64K` `q8_0` (`ub 1024`, `mmap`, `cram 2048`, `none`) | `728 MiB` | `1,48 / 24,22 GiB` | 22,84 / 23,08 | 130,73 / 29,74 | 31,73 / 30,12 (`—`) | Descartado: invade `< 4 GiB` RAM |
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

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Resumen de las pruebas de aislamiento de subsistema de memoria y caché MoE (`-t 6 -tb 6 -fa on -b 2048 --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`):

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
