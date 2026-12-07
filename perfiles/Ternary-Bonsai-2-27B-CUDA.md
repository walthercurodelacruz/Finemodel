<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Ternary-Bonsai-2 27B Q2_0 en RTX 3060 (64K, 160K Full-GPU y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones ejecutadas el 2 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (`~7,71 GiB` libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`). [Repositorio GGUF en Hugging Face](https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf)

`Ternary-Bonsai-2-27B-Q2_0.gguf` (`7,10 GiB` en disco, `general.file_type = 41` / `Q2_0`, `26,90 B` / `27,36 B` totales con visión, arquitectura **`qwen35`** derivada de `Qwen3.8-27B`) es un **modelo denso ternario (~2,26 bpw con rotación Hadamard en bloque 1024)** de **64 bloques híbridos** (~75 % atención lineal SSM + ~25 % atención completa en 16 capas, contexto nativo `262 144`) acompañado del proyector multimodal `Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf` (`600,09 MiB`). A diferencia de `PTQ1_0` / `PQ2_0` (que exigen el fork de PrismML), el paquete **`Q2_0`** corre de forma nativa en `llama.cpp` estándar desde `b11556` (`load_tensors_hadamard: 402 matrices`) y permite alojar **el 100 % del modelo (`65/65` capas) dentro de los 12 GB de VRAM** hasta `160 000` tokens.

## Hallazgos clave del afinamiento (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Descubrimientos experimentales al exprimir la RTX 3060:

- **100 % en GPU (`65/65` capas) en `64K` con Visión también en GPU:**
  - Con `KV q8_0` (`2 278 MiB` KV+SSM) y `-ub 1024 --fit-target 384`, todas las capas de lenguaje caben en VRAM (`6 925 MiB` en pesos `CUDA0`) cargando en apenas **`3,6–3,7 s`**, alcanzando **`566,81 t/s` de prompt y `32,91 t/s` de generación** (`683 MiB` libres en `CUDA0`, `Host = 546 MiB`).
  - Como sobra margen en VRAM (`1 722 MiB` libres en `nvidia-smi` sin proyector en GPU), en `llama-server` se validó cargar también `mmproj-Q8_0` (`600,09 MiB`) **directamente en la GPU** (sin `--no-mmproj-offload`): deja **`859–910 MiB` libres** en `nvidia-smi` y logra **`572,69 t/s` pp y `32,55–33,41 t/s` tg**.
- **Techo exacto 100 %-GPU en `160K` (`160 000` tokens):**
  - Con **`KV q4_0`** y `-ub 512 --fit-target 384`, el modelo mantiene **`65/65` capas en GPU** hasta **`160K`** (`2 966 MiB` KV+SSM, `333 MiB` libres en `CUDA0`), sosteniendo **`567,97 t/s` pp y `32,98 t/s` tg** (validado en `llama-server` con **`566,58 / 32,33–33,37 t/s`** y `744–760 MiB` libres en `nvidia-smi`).
  - En **`128K` `q4_0`** admite `-ub 1024` manteniendo `65/65` capas y sube hasta **`578,58 t/s` pp y `33,01 t/s` tg** (`467 MiB` libres).
  - Al cruzar a `192K` salen 6 capas al host (`59/65` en GPU) y al ser un modelo **denso** (no MoE) el decode cae de `32,98` a `13,78 t/s`.
- **Comportamiento a `256K` (`256 000` tokens):**
  - En `256K`, la caché KV+SSM consume `~4 652 MiB` en `q4_0` (`3 771 MiB` GPU + `881 MiB` host) y obliga a sacar `~1,58–1,89 GiB` de pesos densos al host: marca **`393,62 t/s` pp y `6,48 t/s` tg** con `--fit-target 384` (o `383,67 / 8,09 t/s` con `--fit-target 128`, dejando `0 MiB` libres). Con `KV q8_0` a `256K` baja a `263,50 / 3,45 t/s`.
- **Ventaja operativa frente al disco HDD (`D:\3 Modelos`):** Mientras se use en `64K` o `128K–160K` (`65/65` capas en VRAM), el modelo prácticamente no depende del almacenamiento tras los ~3,7 s iniciales de carga.

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda ambos archivos oficiales de PrismML en `C:\IA\Modelos\Ternary-Bonsai-2-27B\` (o en `D:\3 Modelos\Ternary-Bonsai-2-27B\`):

- Pesos `Ternary-Bonsai-2-27B-Q2_0.gguf` (`7,10 GiB` / `7 626 008 928` bytes). [GGUF Q2_0 en Hugging Face](https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf/blob/main/Ternary-Bonsai-2-27B-Q2_0.gguf)
- Proyector `Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf` (`600,09 MiB` / `629 246 976` bytes). [Proyector Q8_0 en Hugging Face](https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf/blob/main/Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf)

> [!IMPORTANT]
> **Parámetros de muestreo recomendados por PrismML:**
> - **Modo Thinking (`enable_thinking: true`):** `--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.05 --presence-penalty 0.0 --repeat-penalty 1.0` *(usa esfuerzo `xhigh` por defecto; reserva `max_tokens >= 1536–2048` en peticiones API para no truncar la respuesta tras `<think>`).*
> - **Modo Instruct (`enable_thinking: false`):** `temperature = 0.7`, `top_p = 0.80`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 1.5`, `repeat_penalty = 1.0`.

Todos los perfiles escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN y Multimodal)

### 1. Perfil 64K Full-GPU Multimodal LAN (KV `q8_0`, `-ub 1024`, modelo + visión en GPU)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`), **tanto el modelo 27B (`65/65` capas) como `mmproj-Q8_0` cargados en la RTX 3060** y **`572,69 t/s` pp / `32,55–33,41 t/s` tg** validados en `llama-server`:

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-Q2_0.gguf" ^
  --mmproj "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 64000 ^
  --batch-size 2048 ^
  --ubatch-size 1024 ^
  --fit on ^
  --fit-target 384 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

*(Si prefieres liberar ~800 MiB extra de VRAM para otras aplicaciones gráficas sin perder velocidad en texto, añade `--no-mmproj-offload`: deja `1 722–1 733 MiB` libres en `nvidia-smi` con `556,39 / 32,04–33,21 t/s`).*

### 2. Perfil 160K Techo 100 %-GPU Multimodal LAN (KV `q4_0`, `-ub 512`, `--no-mmproj-offload`)

Máxima ventana de contexto que entra **100 % en VRAM (`65/65` capas)** sin caída a RAM (`567,97 / 32,98 t/s` en frío y **`566,58 / 32,33–33,37 t/s`** validados en `llama-server`):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-Q2_0.gguf" ^
  --mmproj "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf" ^
  --no-mmproj-offload ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 160000 ^
  --batch-size 2048 ^
  --ubatch-size 512 ^
  --fit on ^
  --fit-target 384 ^
  --flash-attn on ^
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

*(Si con `128 000` tokens te basta, cambia `--ctx-size 128000 --ubatch-size 1024`: sigue `65/65` en GPU con **`578,58 t/s` pp y `33,01 t/s` tg**).*

### 3. Perfil 256K Extremo LAN (KV `q4_0`, `-ub 512`, offloading parcial a RAM)

Úsalo solo cuando necesites estrictamente la ventana nativa completa de `256 000` tokens (`393,62 t/s` pp y `6,48 t/s` tg; con `--fit-target 128` sube a `8,09 t/s` tg ajustando al límite de VRAM):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-Q2_0.gguf" ^
  --mmproj "C:\IA\Modelos\Ternary-Bonsai-2-27B\Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf" ^
  --no-mmproj-offload ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 256000 ^
  --batch-size 2048 ^
  --ubatch-size 512 ^
  --fit on ^
  --fit-target 384 ^
  --flash-attn on ^
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

## Registro comparativo de experimentos (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Pruebas controladas en `llama-completion.exe` con el prompt determinista de **1 285 tokens** (`-t 6 -tb 6 -fa on -b 2048 --fit on --load-mode mmap --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`):

| Prueba | Contexto / KV | Ubatch / Fit-target | Capas GPU | CUDA0 (Model + KV/SSM + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | :---: | --- | ---: | ---: | ---: | ---: | --- |
| `64K-q8-ub512-t384` | 64K / `q8_0` | 512 / 384 | **65/65** | 9 791 (6925+2278+587) | 1 200 MiB | 443 | 543,51 | 32,56 | Gran margen VRAM libre |
| **`64K-q8-ub1024-t384`** | **64K / `q8_0`** | **1024 / 384** | **65/65** | **10 379** (6925+2278+1175) | **683 MiB** | **546** | **566,81** | **32,91** | **Recomendado 64K `q8_0`** |
| `64K-q8-ub1024-t128` | 64K / `q8_0` | 1024 / 128 | **65/65** | 10 379 (6925+2278+1175) | 683 MiB | 546 | 566,83 | 32,97 | Misma ubicación que `t384` |
| `64K-q4-ub1024-t384` | 64K / `q4_0` | 1024 / 384 | **65/65** | 9 379 (6925+1278+1175) | 1 677 MiB | 546 | 569,12 | 32,83 | Máximo margen libre en `64K` |
| `64K-q4-ub2048-t256` | 64K / `q4_0` | 2048 / 256 | **65/65** | 10 554 (6925+1278+2350) | 501 MiB | 751 | 559,07 | 32,90 | Sin mejora frente a `-ub 1024` |
| `96K-q8-ub512-t384` | 96K / `q8_0` | 512 / 384 | 64/65 | 10 736 (6821+3338+576) | 335 MiB | 585 | 551,11 | 26,27 | 1 capa sale al host (`448 MiB`) |
| **`128K-q4-ub1024-t384`** | **128K / `q4_0`** | **1024 / 384** | **65/65** | **10 629** (6925+2403+1300) | **467 MiB** | **671** | **578,58** | **33,01** | **Máximo `pp` y `tg` 100 % GPU** |
| **`160K-q4-ub512-t384`** | **160K / `q4_0`** | **512 / 384** | **65/65** | **10 772** (6925+2966+881) | **333 MiB** | **537** | **567,97** | **32,98** | **Techo exacto 100 % GPU** |
| `192K-q4-ub512-t384` | 192K / `q4_0` | 512 / 384 | 59/65 | 10 871 (6306+3302+1263) | 199 MiB | 1 418 | 480,41 | 13,78 | Empiezan a salir capas densas |
| `256K-q8-ub512-t384` | 256K / `q8_0` | 512 / 384 | ~38/65 | 11 079 (4046+4867+2165) | 0 MiB | 7 300 | 263,50 | 3,45 | `3,78 GiB` KV + `3,22 GiB` pesos en host |
| `256K-q4-ub512-t384` | 256K / `q4_0` | 512 / 384 | ~49/65 | 10 942 (5380+3771+1790) | 125 MiB | 3 062 | 393,62 | 6,48 | `256K` seguro en `llama-server` |
| `256K-q4-ub1024-t384` | 256K / `q4_0` | 1024 / 384 | ~47/65 | 10 688 (5176+3487+2025) | 383 MiB | 3 840 | 431,10 | 5,41 | `compute` alto desplaza capas |
| `256K-q4-ub512-t128` | 256K / `q4_0` | 512 / 128 | ~52/65 | 11 263 (5691+3781+1790) | 0 MiB | 2 741 | 383,67 | 8,09 | Máximo `tg` en `256K` sin margen |

### Validación de extremo a extremo en `llama-server.exe` (Multimodal + LAN + Instruct/Thinking)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Todas las corridas escucharon en `--host 0.0.0.0:8080` con `--fit-target 384`, `--cache-ram 2048` y cuatro peticiones (`REQ1` Instruct 24 tok, `REQ2` Instruct 1 297 tok, `REQ3` PNG rojo 64×64 vía base64, y `REQ4` algoritmo Python `O(n log n)` en modo `enable_thinking: true`):

| Validación en `llama-server` | VRAM idle / tras REQ4 | REQ1 (`24` tok) | REQ2 caliente (`1 297` tok) | REQ3 visión (`37` tok) | REQ4 Python + Thinking (`79` tok) | Resultado |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K` (`q8_0`, `-ub 1024`, `mmproj` CPU) | `10 394` -> `10 383 MiB` (`1 733 MiB` libres) | 72,85 / 32,26 t/s | 556,39 / 32,04 t/s | 80,62 / 32,21 t/s | 201,68 / 33,21 t/s (`512` tok `length`) | **Válido**, gran holgura de VRAM |
| **`64K` (`q8_0`, `-ub 1024`, `mmproj` GPU)** | `11 206` -> `11 257 MiB` (**`859 MiB` libres**) | 90,93 / 33,16 t/s | **572,69 / 32,55 t/s** | 85,54 / 32,17 t/s | **229,72 / 33,41 t/s** (`1 021` tok `stop`) | **Recomendado Full-GPU** |
| **`160K` (`q4_0`, `-ub 512`, `mmproj` CPU)** | `11 356` -> `11 372 MiB` (**`744 MiB` libres**) | 93,60 / 32,72 t/s | **566,58 / 32,33 t/s** | 89,02 / 32,55 t/s | **206,51 / 33,37 t/s** (`651` tok `stop`) | **Recomendado contexto largo `160K`** |

En las tres validaciones, `REQ3` identificó exactamente `"The image is a single solid color of red."` y las pruebas con `max_tokens = 1536` (`REQ4`) completaron la función Python y sus 2 `assert` válidos con `finish_reason = stop`.
