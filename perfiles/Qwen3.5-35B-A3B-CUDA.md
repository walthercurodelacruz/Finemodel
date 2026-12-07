<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3.5-35B-A3B Q4_K_M en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Este registro conserva la bitácora inicial del 29 de noviembre de 2026 (con 32 GB y 16 GB de RAM) e incorpora el afinamiento controlado para `64K` y `256K` ejecutado en la rama `Windows_Testing` el 1 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (~9,46 GiB libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`).

`Qwen3.5-35B-A3B-Q4_K_M.gguf` (`20,50 GiB` en disco, arquitectura `qwen35moe`) usa **40 bloques físicos** (`blk.0..39`, sin capa `blk.40` de MTP; `256` expertos, `8` activos por token, contexto nativo `262 144`) con atención híbrida (10 capas de atención completa + 30 capas lineales SSM). Esa estructura mantiene la caché KV + estado recurrente SSM en apenas **`729 MiB` a `64K`** y **`2 721 MiB` a `256K`** en `q8_0`, permitiendo ejecutar tanto `64K` como `256K` en 12 GB de VRAM con disponibilidad LAN (`--host 0.0.0.0`).

## Hallazgos clave del afinamiento (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Mejoras observadas sobre el perfil inicial (`--fit-target 1024`, `-ub 512`):

- **Reclamar VRAM con `--fit-target 384` en `64K`:** El ajuste anterior con `--fit-target 1024` dejaba **`898 MiB` libres** en `CUDA0` (`8 865 MiB` en pesos). Al bajar el margen a `384 MiB`:
  - Con **`--ubatch-size 1024`** (`q8_0` KV): sube el `prompt eval` de `43,82` a **`61,78 t/s`** (+41 %) manteniendo **`21,34 t/s`** de generación en `llama-completion` (`9 010 MiB` en pesos `CUDA0`, `157 MiB` libres); en `llama-server` caliente alcanzó **`61,40 t/s` pp y `24,16 t/s` tg** (`465 MiB` libres en `nvidia-smi`).
  - Con **`--ubatch-size 512`** (`q8_0` KV): sube más pesos MoE a VRAM (`9 474 MiB`, `267 MiB` libres) y eleva la generación hasta **`22,67 t/s`** (`43,08 t/s` de prompt).
- **Soporte verificado de `256 000` tokens (`256K`) en 12 GB VRAM:**
  - Con **KV `q8_0` completo** (`2 721 MiB` KV+SSM) y `-ub 512`: **`36,65 t/s`** de prompt y **`13,03 t/s`** de generación (`7 301 MiB` en pesos `CUDA0`, `201 MiB` libres).
  - Con **KV `q4_0`** (`1 471 MiB` KV+SSM) y `-ub 512`: libera `1 250 MiB` para subir más capas MoE a GPU (`8 546 MiB` en pesos `CUDA0`, `173 MiB` libres), alcanzando **`38,65 t/s`** de prompt y **`20,23 t/s`** de generación a `256 000` tokens.

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda el GGUF en `C:\IA\Modelos\Qwen3.5-35B-A3B-Q4_K_M.gguf`. El archivo es de Unsloth y ocupa `20,50 GiB` en disco. [GGUF Q4_K_M en Hugging Face](https://huggingface.co/unsloth/Qwen3.5-35B-A3B-GGUF/blob/main/Qwen3.5-35B-A3B-Q4_K_M.gguf)

Pega el comando de arranque en **CMD** con `llama-server.exe` compilado para CUDA. Todos los perfiles escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con acceso LAN)

### 1. Perfil 64K Equilibrado LAN (KV `q8_0`, `--ubatch-size 1024`, `--fit-target 384`)

Recomendado para uso diario en `64 000` tokens con máxima precisión KV (`q8_0`) y gran velocidad tanto de ingesta como de respuesta (`61,78 / 21,34 t/s` en frío y **`61,40 / 24,16 t/s`** validados en `llama-server`):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3.5-35B-A3B-Q4_K_M.gguf" ^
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

*(Si prefieres priorizar unos megabytes extra de margen VRAM y la máxima generación en frío a `64K`, cambia `--ubatch-size` a `512`: marca `43,08 t/s` pp y `22,67 t/s` tg con `267 MiB` libres en `CUDA0`).*

### 2. Perfil 256K Rápido LAN (KV `q4_0`, `--ubatch-size 512`, `--fit-target 384`)

Para sesiones de hasta `256 000` tokens manteniendo **`20,23 t/s` de generación** y `38,65 t/s` de prompt:

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3.5-35B-A3B-Q4_K_M.gguf" ^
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

*(Si prefieres máxima precisión KV `q8_0` a `256K`, cambia `--cache-type-k` y `--cache-type-v` a `q8_0`: marca `36,65 t/s` pp y `13,03 t/s` tg con `201 MiB` libres en `CUDA0`).*

## Registro comparativo de experimentos (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Todas las corridas controladas de `llama-completion.exe` usaron el mismo prompt determinista de **1 285 tokens**, `-t 6 -tb 6 -fa on --temp 0 --seed 42 --ignore-eos -no-cnv` y `127` pasos de generación:

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV/SSM + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-Base-t1024` | 64K / `q8_0` | 512 / 1024 | 10 158 (8865+729+563) | 898 MiB | 12 199 | 43,82 | 21,28 | Baseline inicial conservador |
| **`64K-Eq-ub1024`** | **64K / `q8_0`** | **1024 / 384** | **10 866** (9010+729+1127) | **157 MiB** | **12 132** | **61,78** | **21,34** | **Recomendado 64K (+41 % pp)** |
| `64K-MaxTG-ub512` | 64K / `q8_0` | 512 / 384 | 10 767 (9474+729+563) | 267 MiB | 11 589 | 43,08 | **22,67** | Máximo `tg` en frío a `64K` |
| `256K-q8-ub512` | 256K / `q8_0` | 512 / 384 | 10 832 (7301+2721+810) | 201 MiB | 13 950 | 36,65 | 13,03 | **256K con KV `q8_0` completo** |
| **`256K-q4-ub512`** | **256K / `q4_0`** | **512 / 384** | **10 859** (8546+1471+842) | **173 MiB** | **12 705** | **38,65** | **20,23** | **Recomendado 256K (`20+ t/s`)** |

### Validación de extremo a extremo en `llama-server.exe` (LAN)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Se validó el Perfil `64K Equilibrado` (`--host 0.0.0.0:8080`, `-ub 1024`, `--fit-target 384`, KV `q8_0`) con dos peticiones consecutivas:

1. **Petición 1 (en frío con `mmap`, 27 tokens):** `4,17 t/s` de prompt y `9,63 t/s` de generación (`finish_reason = stop`).
2. **Petición 2 (servidor caliente, 1 297 tokens de prompt):** **`61,40 tokens/s` de prompt** (`21,12 s`) y **`24,16 tokens/s` de generación** (`221` tokens en `9,11 s`, `finish_reason = stop`), con **`11 651 MiB` ocupados y `465 MiB` libres** en `nvidia-smi`.

## Qué aporta cada ajuste

<img src="../assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Desglose de los parámetros clave:

| Ajuste | Función en el perfil |
| --- | --- |
| `--threads 6` y `--threads-batch 6` | Seis hilos físicos de CPU para generación y lotes. Los ensayos con 4 y 8 hilos quedaron por debajo. |
| `--batch-size 2048` y `--ubatch-size 1024 / 512` | Límite lógico de 2 048 y microlote físico de 1 024 (máximo `pp`) o 512 (máximo `tg` / `256K`). |
| `--fit on` y `--fit-target 384` | Ajustan la ubicación automática dejando `384 MiB` de margen objetivo en VRAM frente a los `1 024 MiB` originales. |
| `--ctx-size 64000 / 256000` y `--parallel 1` | Ventana de 64K o 256K tokens con un solo slot de inferencia. |
| `--cache-type-k/v` y `--flash-attn on` | `q8_0` a `64K` (y opcional en `256K`) o `q4_0` en `256K` para maximizar capas MoE en VRAM con FlashAttention activo. |
| `--cache-ram 2048` y `--load-mode mmap` | Límite de 2 048 MiB para caché de prompts en RAM y mapeo del GGUF desde disco. |

Consulta el manual para ver más opciones del servidor. [Manual de llama-server](https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md)

## Historial inicial de ajustes CUDA (29 de noviembre de 2026)

<img src="../assets/icons/clock-history.svg" width="15" height="15" align="absmiddle" alt=""> Primera serie de pruebas (`32 GB de RAM`, chat de 7 780 tokens en `F`, también verificado en `16 GB de RAM`):

| Prueba | Cambio | Prompt (tokens/s) | Generación (tokens/s) | Resultado |
| --- | --- | ---: | ---: | --- |
| A | Microlote 256, hilos 6/6 | 42,59 | 24,02 | Respuesta de 317 tokens. |
| B | `--load-mode none` | — | — | Fallo de inicialización CUDA (`CUDA error: shared object initialization failed`). |
| C | `--n-cpu-moe 99` | ~14,09 | ~8,15 | Lectura parcial a 192 tokens. |
| D | Hilos 4/6, microlote 256 | ~39,89 | ~23,45 | Lectura parcial a 321 tokens. |
| E | Hilos 8/6, microlote 256 | ~38,14 | ~22,38 | Lectura parcial a 470 tokens. |
| F | Microlote 512, hilos 6/6 (`--fit-target 1024`) | **46,31** | **24,63** | Respuesta completa de 7 780 tokens (1 364 tokens de entrada). |

### Qué mostró el registro de memoria inicial

El diagnóstico detallado inicial con **CUDA A (`--ubatch-size 256`)** y `-lv 4` indicó `offloaded 41/41 layers to GPU` y `26 overflowing`, reportando `9 157,26 MiB` en pesos CUDA, `~11 828 MiB` mapeados en anfitrión, `664,06 MiB` de caché KV, `62,81 MiB` de estado recurrente y `245,26 MiB` de cómputo. Con `--load-mode none` falló la inicialización CUDA, por lo que se conserva `mmap` y reparto automático `--fit`. Queda pendiente medir sesiones reales con `32K–256K` tokens ocupados en contexto.
