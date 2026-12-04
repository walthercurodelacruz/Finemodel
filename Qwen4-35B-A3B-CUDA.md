<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 (64K y 128K)

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones ejecutadas el 4 de diciembre de 2026 con **20 GB de RAM (`19,93 GiB` física)** (objetivo operativo de **64K y 128K** dejando ~1 GB para el sistema básico) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` **`b12977`** (`1579b0254`, CUDA 13.5). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

`Qwen4-35B-A3B-UD-Q4_K_XL` (`33,75 GiB` en 2 shards: **`23,02 GiB`** residente + **`10,73 GiB`** de tabla n-gram PLE *Engram* en `IQ4_NL`, más `mmproj-F16.gguf` de `857,62 MiB`, arquitectura **`qwen4exp`**) combina **30 capas lineales Gated DeltaNet + 10 capas Qwen Sparse Attention (QSA)** (`blk.0..39` + `blk.40` de MTP; `256` expertos con `8` activos + `1` compartido, contexto nativo `1 048 576`). Bajo `--lazy-mode auto`, `llama.cpp` mantiene los `10 986 MiB` de `per_layer_token_embd.weight` en lectura bajo demanda desde SSD NVMe (`C:`), permitiendo correr **`64K` y `128K` con caché KV `q8_0` completa** (`898 MiB` a `64K` y `1 728 MiB` a `128K` incluyendo el *Indexer* QSA) en 12 GB de VRAM + 20 GB de RAM.

## Hallazgos clave del afinamiento (`20 GB RAM / 12 GB VRAM`, `64K` y `128K`)

<img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Optimizaciones críticas verificadas:

- **`llama.cpp b12977` y `SSD NVMe` obligatorios:** La compilación anterior `b12621` falla al cargar con `unknown pre-tokenizer type: 'qwen4'`; **`b12977`** (o superior) resuelve `qwen4` y `qwen4exp`. Asimismo, como `per_layer_token_embd.weight` (`10,73 GiB`) y ~`14–16 GiB` de expertos mapeados usan disco bajo demanda, el modelo **debe residir en SSD NVMe (`C:`)** y usar **`--load-mode mmap`** (`--load-mode none` falla con `unable to allocate CUDA_Host buffer` en 20 GB RAM).
- **Evitar el desborde silencioso WDDM en 12 GB VRAM (`--fit-target 1536` / `1280`):** Con procesos de escritorio/VRAM base ocupados (`~1,7–2,0 GiB`), usar `--fit-target 384` con `-ub 1024` empuja memoria compartida WDDM y cae a `6,40 t/s` de generación. Ajustar **`--fit-target 1536`** (con `-ub 1024`) o **`--fit-target 1280`** (con `-ub 512`) triplica el rendimiento:
  - En **`64K` (`q8_0`)**: **`47,66 t/s` pp y `18,31 t/s` tg** con `-ub 1024 --fit-target 1536` (**`44,75 / 17,50–19,40 t/s`** validados en `llama-server` con `618 MiB` libres); o **`31,13 t/s` pp y `20,59 t/s` tg** priorizando generación con `-ub 512 --fit-target 1536`.
  - En **`128K` (`q8_0` completo)**: **`57,71 t/s` pp y `17,59 t/s` tg** con `-ub 1024 --fit-target 1536` (**`44,55 / 16,95–17,91 t/s`** validados en `llama-server` con `523 MiB` libres); con KV `q4_0` y `-ub 512 --fit-target 1280` llega a **`34,67 / 19,13 t/s`**. *(Si tu GPU arranca totalmente libre con `~11,2 GiB` disponibles, puedes bajar `--fit-target` a `512–768`).*
- **`--cache-ram 256` en 20 GB RAM:** Con `~14–16 GiB` de expertos mapeados en host más `857,62 MiB` de `mmproj` en CPU (`--no-mmproj-offload`), limitar `--cache-ram` a `256` MiB preserva ~`18–19 GB` efectivos para paginación `mmap` y el sistema básico (~1 GB), elevando el servidor de `10,73–11,76 t/s` (`--cache-ram 1024`) a **`17,50–19,40 t/s`**.
- **Comparativa MTP (`--spec-type none` vs `draft-mtp`):** Aunque `--spec-type draft-mtp --spec-draft-n-max 3` logró ~`44–45 %` de aceptación (`147/324` en resumen y `785/1779` en código), penalizó la generación en `llama-server` `64K` bajando de **`17,50` a `15,43 t/s`** en resumen y de **`19,40` a `16,54 t/s`** en código, además de consumir ~185 MiB extra de VRAM (`433 MiB` libres vs `618 MiB`). Se recomienda **`--spec-type none`**.

## Archivos y shell

<img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda los tres archivos en el **SSD NVMe (`C:\IA\Modelos\Qwen4-35B-A3B-UD-Q4_K_XL\`)**:

- Shard 1 (pesos residentes): `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` (`23,02 GiB` / `24 719 106 144` bytes). [Shard 1 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf)
- Shard 2 (tabla Engram PLE): `Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf` (`10,73 GiB` / `11 520 258 240` bytes). [Shard 2 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf)
- Proyector multimodal: `mmproj-F16.gguf` (`857,62 MiB` / `899 283 200` bytes). [Proyector F16 en HF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/blob/main/mmproj-F16.gguf)

> [!TIP]
> **Muestreo recomendado para `Qwen4-35B-A3B`:**
> - **Modo Thinking (`enable_thinking: true`, `reasoning_effort: high/xhigh/low`):** `temperature = 1.0`, `top_p = 0.95`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 0.0`.
> - **Modo Non-thinking (`enable_thinking: false` / `off`):** `temperature = 0.7`, `top_p = 0.80`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 1.5`.

Todos los perfiles usan `C:\IA\llama-b12977\llama-server.exe` (`--host 0.0.0.0:8080`, ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN y Multimodal)

### 1. Perfil 64K Equilibrado Multimodal LAN (KV `q8_0`, `-ub 1024`, `--fit-target 1536`, `--cache-ram 256`)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`), visión activa en CPU (`--no-mmproj-offload`) y disponibilidad LAN (`47,66 / 18,31 t/s` en frío y **`44,75 / 17,50–19,40 t/s`** validados en `llama-server`):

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
  --fit-target 1536 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 256 ^
  --load-mode mmap ^
  --spec-type none
```

*(Si priorizas máxima generación en frío a `64K`, cambia `--ubatch-size` a `512`: alcanza **`20,59 t/s`** con `31,13 t/s` de prompt).*

### 2. Perfil 128K Equilibrado Multimodal LAN (KV `q8_0` completo, `-ub 1024`, `--fit-target 1536`, `--cache-ram 256`)

Recomendado para sesiones largas de **`128 000` tokens** conservando precisión KV `q8_0` completa (`57,71 / 17,59 t/s` en frío y **`44,55 / 16,95–17,91 t/s`** validados en `llama-server`):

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
  --fit-target 1536 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 256 ^
  --load-mode mmap ^
  --spec-type none
```

*(Si prefieres priorizar `tg` en `128K` a costa de cuantizar KV a `q4_0`, usa `-ctk q4_0 -ctv q4_0 --ubatch-size 512 --fit-target 1280`: marca `34,67 t/s` pp y **`19,13 t/s`** tg).*

## Registro comparativo de experimentos (`20 GB RAM / 12 GB VRAM`, `64K` y `128K`)

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Pruebas controladas en `llama-completion.exe` (`b12977`) con el prompt determinista de **1 285 tokens** (`-t 6 -tb 6 -fa on -b 2048 --fit on --load-mode mmap --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`, `lazy read` activo sobre los `10 986 MiB` Engram):

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV/SSM/Idx + Compute) | Host (Residente + Engram + Comp) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | --- |
| `64K-Eq-ub1024-t384` | 64K / `q8_0` | 1024 / 384 | 10 762 (8815+898+1048) | 25 241 | 20,45 | 6,40 | Desborde WDDM penaliza `tg` |
| `64K-q8-ub512-t384` | 64K / `q8_0` | 512 / 384 | 10 847 (9424+898+525) | 24 596 | 26,44 | 11,32 | `-ub 512` duplica `tg` |
| `64K-q8-ub512-t768` | 64K / `q8_0` | 512 / 768 | 10 383 (8960+898+525) | 25 060 | 24,27 | 12,10 | Menos overflow no compensa WDDM aún |
| `64K-q4-ub512-t512` | 64K / `q4_0` | 512 / 512 | 10 604 (9571+507+525) | 24 449 | 26,45 | 12,07 | `KV q4_0` ocupa `507 MiB` |
| `64K-q8-ub512-t1280` | 64K / `q8_0` | 512 / 1280 | 9 919 (8496+898+525) | 25 524 | 32,30 | 20,20 | Evita WDDM -> gran salto `tg` |
| `64K-q4-ub512-t1280` | 64K / `q4_0` | 512 / 1280 | 9 848 (8815+507+525) | 25 205 | 35,86 | 20,28 | Más rápido en `pp` con `q4_0` |
| `64K-q8-ub512-t1536` | 64K / `q8_0` | 512 / 1536 | 9 603 (8179+898+525) | 25 841 | 31,13 | **20,59** | **Máximo `tg` en `64K`** |
| **`64K-q8-ub1024-t1536`** | **64K / `q8_0`** | **1024 / 1536** | **9 662** (7715+898+1048) | **26 340** | **47,66** | **18,31** | **Recomendado `64K` (+53 % pp)** |
| `128K-q8-ub512-t1280` | 128K / `q8_0` | 512 / 1280 | 9 856 (7568+1728+559) | 26 468 | 30,51 | 17,19 | `128K` sólido con KV `q8_0` |
| **`128K-q8-ub1024-t1536`** | **128K / `q8_0`** | **1024 / 1536** | **9 597** (6787+1728+1082) | **27 301** | **57,71** | **17,59** | **Recomendado `128K` (`pp` pico)** |
| `128K-q4-ub512-t1280` | 128K / `q4_0` | 512 / 1280 | 9 857 (8351+947+559) | 25 685 | 34,67 | **19,13** | **Máximo `tg` en `128K`** |
| `128K-q4-ub1024-t1536` | 128K / `q4_0` | 1024 / 1536 | 9 597 (7568+947+1082) | 26 520 | 37,05 | 17,39 | `q8_0 -ub 1024` rinde mejor aquí |

*(Nota: `--load-mode none` en `64K-q8-ub512-t768` falló al intentar reservar `2,04 GiB` de buffer `CUDA_Host`, por lo que `--load-mode mmap` es obligatorio).*

### Validación de extremo a extremo en `llama-server.exe` (Multimodal + LAN + Thinking + MTP)

<img src="assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Todas las corridas escucharon con `--host 0.0.0.0`, `--mmproj ... --no-mmproj-offload` y cuatro peticiones (`REQ1` fría de 35 tok en español, `REQ2` caliente de 1 296 tok, `REQ3` PNG rojo 64×64 vía base64, y `REQ4` Python `O(n log n)` en modo `enable_thinking: true`):

| Validación en `llama-server` | VRAM idle -> tras REQ4 | REQ1 fría (`35` tok) | REQ2 caliente (`1 296` tok) | REQ3 visión (`35` tok) | REQ4 Python + Thinking (`49` tok) | Resultado |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K` (`ub 512`, `t1280`, `--cache-ram 1024`) | `11 753` -> `11 811 MiB` (`305` libres) | 3,87 / 7,94 t/s | 30,32 / 10,73 t/s | 21,25 / 11,42 t/s | 13,19 / 11,76 t/s (`1 204` tok) | Válido, `--cache-ram 1024` frena `tg` |
| `64K` (`ub 512`, `t1536`, `--cache-ram 256`) | `11 732` -> `11 781 MiB` (`335` libres) | 3,93 / 8,20 t/s | 32,62 / 12,67 t/s | 21,91 / 9,24 t/s | 14,04 / 13,03 t/s (`1 390` tok) | Mejora al bajar `--cache-ram` |
| **`64K` (`ub 1024`, `t1536`, `--cache-ram 256`, `none`)** | `11 397` -> `11 498 MiB` (**`618` libres**) | 4,19 / 8,62 t/s | **44,75 / 17,50 t/s** | 15,17 / 13,32 t/s | 18,92 / **19,40 t/s** (`1 142` tok) | **Recomendado `64K`** |
| `64K` (`ub 1024`, `t1536`, `--spec-type draft-mtp`) | `11 508` -> `11 683 MiB` (`433` libres) | 3,71 / 6,57 t/s | 46,31 / 15,43 t/s (`45,4 %` acept.) | 14,27 / 13,74 t/s | 16,45 / 16,54 t/s (`44,1 %` acept.) | Descartado: MTP reduce `tg` 12–15 % |
| **`128K` (`ub 1024`, `t1536`, `--cache-ram 256`, `none`)** | `11 499` -> `11 593 MiB` (**`523` libres**) | 4,08 / 7,64 t/s | **44,55 / 16,95 t/s** | 16,41 / 12,90 t/s | 13,90 / **17,91 t/s** (`1 176` tok) | **Recomendado `128K` `q8_0`** |

En todas las validaciones, `REQ3` identificó exactamente `"The image is a solid red color."` y en los perfiles recomendados (`--spec-type none`) `REQ4` completó la función Python y sus 2 `assert` válidos con `finish_reason = stop`.
