<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 (64K y 128K)

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones actualizadas el 4 de diciembre de 2026 con **32 GB de RAM (`31,93 GiB` física)** (objetivo operativo de **64K y 128K** manteniendo **`>= 4 GiB`** libres para el sistema, `--threads 6`) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` **`b12977`** (`1579b0254`, CUDA 13.5). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

`Qwen4-35B-A3B-UD-Q4_K_XL` (`33,75 GiB` en 2 shards: **`23,02 GiB`** residente + **`10,73 GiB`** de tabla n-gram PLE *Engram* en `IQ4_NL`, más `mmproj-F16.gguf` de `857,62 MiB`, arquitectura **`qwen4exp`**) combina **30 capas lineales Gated DeltaNet + 10 capas Qwen Sparse Attention (QSA)** (`blk.0..39` + `blk.40` de MTP; `256` expertos con `8` activos + `1` compartido, contexto nativo `1 048 576`). Bajo `--lazy-mode auto`, `llama.cpp` mantiene los `10 986 MiB` de `per_layer_token_embd.weight` en lectura bajo demanda desde SSD NVMe (`C:`), permitiendo correr **`64K` y `128K` con caché KV `q8_0` completa** (`898 MiB` a `64K` y `1 728 MiB` a `128K` incluyendo el *Indexer* QSA) a **~`492–522 t/s` de prompt y `29–32 t/s` de generación** dejando **`8,35–9,07 GiB` de RAM libres** en 32 GB de RAM + 12 GB de VRAM.

## Hallazgos clave del afinamiento (`32 GB RAM / 12 GB VRAM`, `64K` y `128K`)

<img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Optimizaciones críticas verificadas manteniendo `--threads 6` (`-tb 6`) y `>= 4 GiB` libres para el SO:

- **`--load-mode none` + `--lazy-mode auto` es el punto óptimo en 32 GB RAM (4× más rápido en prompt y > 8 GiB libres):** A diferencia de `--load-mode mmap` —que en `llama-server` `64K` va acumulando páginas hasta un *working set* de `24,22 GiB`, deja apenas **`1,48 GiB`** de RAM libre y rinde `130,73 / 29,74 t/s`—, **`--load-mode none`** precarga directamente en RAM los `~14,4–15,8 GiB` de pesos activos del host mientras conserva `lazy read` en NVMe para la tabla *Engram* (`10 986 MiB`). El resultado en `llama-server` salta a **`522,05 t/s` de *prompt* y `31,02–31,76 t/s` de generación** (`64K`) con **`9,07 GiB` de RAM libre**, y **`492,59 / 29,19–30,21 t/s`** (`128K` `q8_0`) con **`8,35 GiB` de RAM libre**.
- **Por qué no usar `--lazy-mode off`, `--moe-cache-mib` ni `--prio 2`:** Forzar `--lazy-mode off` cargando toda la tabla *Engram* al arranque eleva la carga a `22,5 s`, reduce la RAM libre a `4,18 GiB` y desploma el *prompt eval* a `42,90 t/s`. Activar `--moe-cache-mib 512` solo logra un `34,06 %` de aciertos y frena `tg` de `31,55` a `23,49 t/s`. Subir prioridad/polling (`--prio 2 --poll 100`) tampoco ayuda (`204,04 / 30,27 t/s` frente a `242,18 / 31,93 t/s` con valores por defecto).
- **`--fit-target 512` y `--ubatch-size 1024` con GPU limpia (`~11,8 GiB` libres):** Sin procesos previos ocupando VRAM, `--fit-target 512` evita el desborde WDDM dejando `~644–727 MiB` libres en `nvidia-smi` y rinde mejor que `384`, `640` o `768`. En `llama-server`, `-ub 1024` supera a `-ub 512` tanto en *prompt* (`522,05` vs `408,23 t/s`) como en `REQ2` (`31,02` vs `30,85 t/s`).
- **`--cache-ram 2048` seguro en 32 GB RAM:** Con `--load-mode none` el servidor (`MaxProcWS = 16,12 GiB` en `64K` y `17,24 GiB` en `128K` incluyendo `mmproj` en CPU) habilita `--cache-ram 2048` sin sacrificar velocidad ni bajar de `8,35 GiB` libres para el sistema.
- **`llama.cpp b12977` y `SSD NVMe` obligatorios + `--spec-type none`:** La compilación anterior `b12621` falla con `unknown pre-tokenizer type: 'qwen4'`; **`b12977`** (o superior) da soporte a `qwen4`/`qwen4exp`. Aunque `--spec-type draft-mtp` alcanzó `44–45 %` de aceptación, redujo `tg` en un `12–15 %` en pruebas anteriores, por lo que se mantiene **`--spec-type none`**. *(Nota histórica: con **20 GB de RAM** y ~1,5 GiB de VRAM ocupada por otro proceso, el techo era `44,75 / 17,50–19,40 t/s` a `64K` y `44,55 / 16,95–17,91 t/s` a `128K` usando `--load-mode mmap --fit-target 1536 --cache-ram 256`).*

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

### 1. Perfil 64K Equilibrado Multimodal LAN (KV `q8_0`, `-ub 1024`, `--fit-target 512`, `--load-mode none`)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`), visión activa en CPU (`--no-mmproj-offload`), `--cache-ram 2048` y **`9,07 GiB` de RAM libres** (`483,98 / 31,55 t/s` en frío y **`522,05 / 31,02–31,76 t/s`** validados en `llama-server`):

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
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode none ^
  --spec-type none
```

*(Si priorizas máxima generación en frío a `64K` en `llama-completion`, cambia `--ubatch-size` a `512`: alcanza **`32,33 t/s`** con `393,27 t/s` de prompt, o `32,70 t/s` con `--load-mode mmap` manteniendo `4,06+ GiB` en sesiones cortas).*

### 2. Perfil 128K Equilibrado Multimodal LAN (KV `q8_0` completo, `-ub 1024`, `--fit-target 512`, `--load-mode none`)

Recomendado para sesiones largas de **`128 000` tokens** conservando precisión KV `q8_0` completa y **`8,35 GiB` de RAM libres** (`468,86 / 30,26 t/s` en frío y **`492,59 / 29,19–30,21 t/s`** validados en `llama-server`):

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
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode none ^
  --spec-type none
```

*(Si prefieres ganar ~`1 t/s` y ~`0,8 GiB` extra de RAM a `128K` usando KV `q4_0`, cambia `-ctk q8_0 -ctv q8_0` por `-ctk q4_0 -ctv q4_0`: marca **`510,53 / 30,46–31,20 t/s`** en `llama-server` dejando `9,17 GiB` de RAM libres, aunque `q8_0` cerró el pensamiento más limpio a `874` tokens).*

## Registro comparativo de experimentos (`32 GB RAM / 12 GB VRAM`, `--threads 6`)

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Pruebas controladas en `llama-completion.exe` (`b12977`) con el prompt determinista de **1 285 tokens** (`-t 6 -tb 6 -fa on -b 2048 --fit on --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`), midiendo la RAM mínima disponible del sistema (`MinAvailRAM`) durante toda la corrida:

| Prueba | Contexto / KV | Ubatch / Fit / Carga | CUDA0 (Model + KV/SSM/Idx + Comp) | Libre CUDA0 | MinAvailRAM / MaxWS | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-q8-ub512-t384-mmap` | 64K / `q8_0` | 512 / 384 / `mmap` | 10 847 (9424+898+525) | 307 MiB | — | 187,35 | 32,36 | Arranque `mmap` lento (`24,6 s`) |
| `64K-q8-ub512-t512-mmap` | 64K / `q8_0` | 512 / 512 / `mmap` | 10 702 (9279+898+525) | 453 MiB | — | 212,21 | **32,70** | Máximo `tg` con `mmap` |
| `64K-q8-ub1024-t384-mmap` | 64K / `q8_0` | 1024 / 384 / `mmap` | 10 762 (8815+898+1048) | 353 MiB | — | 234,32 | 32,10 | Menor margen VRAM que `t512` |
| `64K-q8-ub1024-t512-mmap` | 64K / `q8_0` | 1024 / 512 / `mmap` | 10 590 (8643+898+1048) | 525 MiB | — | 242,18 | 31,93 | Mejor `mmap` equilibrado |
| `64K-q8-ub1024-t640-mmap` | 64K / `q8_0` | 1024 / 640 / `mmap` | 10 590 (8643+898+1048) | 525 MiB | `4,06 / 20,48 GiB` | 240,41 | 30,65 | Cerca del piso de 4 GiB |
| `64K-q8-ub1024-t768-mmap` | 64K / `q8_0` | 1024 / 768 / `mmap` | 10 443 (8496+898+1048) | 671 MiB | `4,10 / 20,46 GiB` | 239,19 | 31,31 | Más `Host`, mismo consumo WS |
| `64K-q8-ub1024-t512-lzoff` | 64K / `q8_0` | 1024 / 512 / `mmap --lazy-mode off` | 10 590 (8643+898+1048) | 525 MiB | `4,18 / 20,46 GiB` | 42,90 | 26,39 | Descartado: `22,5 s` carga y -82 % `pp` |
| `64K-q8-ub1024-t512-prio` | 64K / `q8_0` | 1024 / 512 / `mmap --prio 2 --poll 100` | 10 590 (8643+898+1048) | 525 MiB | `4,30 / 20,49 GiB` | 204,04 | 30,27 | Empeora frente a prioridad default |
| **`64K-q8-ub1024-t512-nommap`** | **64K / `q8_0`** | **1024 / 512 / `none`** | **10 590** (8643+898+1048) | **525 MiB** | **`9,55 / 15,03 GiB`** | **483,98** | **31,55** | **Recomendado `64K` (`2× pp`, `9,5 GiB` libres)** |
| `64K-q8-ub512-t512-nommap` | 64K / `q8_0` | 512 / 512 / `none` | 10 702 (9279+898+525) | 453 MiB | `10,21 / 14,37 GiB` | 393,27 | 32,33 | Prioriza `tg` en frío con 10+ GiB libres |
| `64K-q8-ub512-t384-nommap` | 64K / `q8_0` | 512 / 384 / `none` | 10 847 (9424+898+525) | 307 MiB | `10,35 / 14,23 GiB` | 397,02 | 32,11 | `t512` rinde ligeramente mejor |
| `64K-q4-ub1024-t512-nommap` | 64K / `q4_0` | 1024 / 512 / `none` | 10 663 (9107+507+1048) | 455 MiB | `10,00 / 14,58 GiB` | **490,94** | 32,01 | Máximo `pp` medido |
| `64K-q4-ub512-t512-nommap` | 64K / `q4_0` | 512 / 512 / `none` | 10 604 (9571+507+525) | 555 MiB | `10,48 / 14,09 GiB` | 375,34 | 31,74 | `q8_0` es más preciso a igual `tg` |
| `64K-q8-ub1024-t1024-moec` | 64K / `q8_0` | 1024 / 1024 / `none --moe-cache-mib 512` | 10 171 (7715+1407+1048) | 941 MiB | `8,65 / 15,94 GiB` | 466,96 | 23,49 | Descartado: solo 34 % hit rate MoE |
| `128K-q8-ub1024-t512-mmap` | 128K / `q8_0` | 1024 / 512 / `mmap` | 10 697 (7887+1728+1082) | 417 MiB | `4,28 / 20,41 GiB` | 218,64 | 29,74 | Mucho menor `pp` y margen RAM que `none` |
| **`128K-q8-ub1024-t512-nommap`** | **128K / `q8_0`** | **1024 / 512 / `none`** | **10 697** (7887+1728+1082) | **417 MiB** | **`8,79 / 15,81 GiB`** | **468,86** | **30,26** | **Recomendado `128K` KV `q8_0`** |
| `128K-q8-ub512-t512-nommap` | 128K / `q8_0` | 512 / 512 / `none` | 10 639 (8351+1728+559) | 517 MiB | `9,29 / 15,30 GiB` | 376,62 | 31,00 | Alternativa `tg` a `128K` `q8_0` |
| `128K-q8-ub1024-t384-nommap` | 128K / `q8_0` | 1024 / 384 / `none` | 10 842 (8032+1728+1082) | 271 MiB | `9,06 / 15,67 GiB` | 472,55 | 29,72 | `t512` da mejor `tg` y VRAM |
| `128K-q4-ub1024-t512-nommap` | 128K / `q4_0` | 1024 / 512 / `none` | 10 672 (8643+947+1082) | 445 MiB | `10,16 / 15,07 GiB` | 481,43 | 31,44 | Alternativa rápida KV `q4_0` |
| `128K-q4-ub512-t512-nommap` | 128K / `q4_0` | 512 / 512 / `none` | 10 613 (9107+947+559) | 545 MiB | `10,67 / 14,56 GiB` | 388,25 | **32,19** | Máximo `tg` en `128K` (`q4_0`) |

### Validación de extremo a extremo en `llama-server.exe` (`32 GB RAM`, Multimodal + LAN + Thinking)

<img src="assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Todas las corridas escucharon con `--host 0.0.0.0`, `--threads 6 --threads-batch 6`, `--mmproj ... --no-mmproj-offload`, `--cache-ram 2048` y `--spec-type none` sobre cuatro peticiones (`REQ1` fría de 35 tok en español, `REQ2` caliente de 1 296 tok, `REQ3` PNG rojo 64×64 vía base64, y `REQ4` Python `O(n log n)` en modo `enable_thinking: true`):

| Validación en `llama-server` | VRAM tras REQ4 | MinAvailRAM / MaxProcWS | REQ1 fría (`35` tok) | REQ2 caliente (`1 296` tok) | REQ3 visión (`35` tok) | REQ4 Python + Thinking (`49` tok) | Resultado |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| **`64K` `q8_0` (`-ub 1024`, `--load-mode none`)** | `11 389 MiB` (**`727` libres**) | **`9,07 / 16,12 GiB`** | 40,78 / 29,47 t/s | **522,05 / 31,02 t/s** | 55,82 / 28,76 t/s | 74,16 / **31,76 t/s** (`1 143` tok `stop`) | **Recomendado `64K`** |
| `64K` `q8_0` (`-ub 512`, `--load-mode none`) | `11 404 MiB` (`712` libres) | `9,38 / 15,96 GiB` | 41,26 / 29,18 t/s | 408,23 / 30,85 t/s | 52,81 / 29,14 t/s | 75,77 / 31,77 t/s (`1 209` tok `stop`) | `-ub 1024` gana en `pp` y `REQ2` |
| `64K` `q8_0` (`-ub 1024`, `--load-mode mmap`) | `11 388 MiB` (`728` libres) | **`1,48 / 24,22 GiB`** | 22,84 / 23,08 t/s | 130,73 / 29,74 t/s | 39,90 / 24,85 t/s | 31,73 / 30,12 t/s (`1 456` tok `stop`) | Descartado: invade RAM `< 4 GiB` |
| **`128K` `q8_0` (`-ub 1024`, `--load-mode none`)** | `11 472 MiB` (**`644` libres**) | **`8,35 / 17,24 GiB`** | 39,29 / 29,22 t/s | **492,59 / 29,19 t/s** | 52,46 / 27,27 t/s | 70,11 / **30,21 t/s** (`874` tok `stop`) | **Recomendado `128K` `q8_0`** |
| `128K` `q4_0` (`-ub 1024`, `--load-mode none`) | `11 465 MiB` (`651` libres) | `9,17 / 16,47 GiB` | 41,24 / 29,82 t/s | 510,53 / 30,46 t/s | 51,83 / 27,32 t/s | 71,65 / 31,20 t/s (`1 536` tok `length`) | Alternativa +1 t/s con KV `q4_0` |

En todas las validaciones, `REQ3` identificó exactamente `"The image is a solid red color."` y `REQ4` generó código Python `O(n log n)` con sus 2 `assert` válidos.
