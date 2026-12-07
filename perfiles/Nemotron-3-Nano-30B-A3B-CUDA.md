<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Nemotron-3-Nano-30B-A3B UD-Q4_K_XL en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Resultados medidos el 1 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (~8,37 GiB libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Nemotron-3-Nano-30B-A3B-GGUF)

`Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf` (`21,27 GiB` en disco, arquitectura `nemotron_h_moe`) combina **Mamba-2 SSM + GQA + MoE** a lo largo de `52` bloques físicos (`context_length = 1 048 576`, `128` expertos con `6` activos + `1` experto compartido). Su gran ventaja para GPUs de 12 GB es que **solo `6` de los 52 bloques tienen atención con caché KV** (`head_count_kv = 2`, bloques `5, 12, 19, 26, 33, 42`), por lo que la caché KV + estado recurrente SSM en `q8_0` ocupa apenas **`247 MiB` a `64K`** y **`844 MiB` a `256K`**.

## Hallazgos clave del afinamiento (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Desglose arquitectónico y observaciones experimentales:

- **Pesos por bloque (`837–875 MiB` por capa MoE):** Las `52` capas densas (`1 083,61 MiB`) más `output.weight` (`357,00 MiB`) suman `1 440,6 MiB`, quedando siempre en GPU junto con todo el estado SSM y la caché KV. Las `23` capas con expertos MoE (`20 097 MiB` en total) promedian `~837 MiB` cada una, por lo que `10` capas MoE caben en GPU (`9 263 MiB` de pesos en `CUDA0`) y `13` quedan en host vía `mmap` (`Host = 12 672 MiB`).
- **Punto óptimo en `64K` (`--ubatch-size 1024`, `--fit-target 384`, KV `q8_0`):**
  - Frente al baseline `--fit-target 1024` / `-ub 512` (`28,85 t/s` pp y `15,81 t/s` tg), pasar a `-ub 1024` y `--fit-target 384` mantiene los mismos `9 263 MiB` en GPU (`415 MiB` libres) y sube a **`38,98 t/s` de prompt** (+35 %) y **`18,29 t/s` de generación** (+15,7 %).
  - Probar `-ub 2048` (`--fit-target 256`) aceleró el `prompt eval` hasta **`73,58 t/s`**, pero dejó solo `155 MiB` libres y redujo la generación a `9,27 t/s`, por lo que se conserva `-ub 1024` como punto equilibrado.
- **256K real (`256 000` tokens) en 12 GB VRAM (`q8_0` vs `q4_0`):**
  - Con **KV `q8_0` completo** (`844 MiB` de contexto) y `-ub 512 --fit-target 384`: **`18,89 t/s`** de prompt y **`12,53 t/s`** de generación (`8 814 MiB` en GPU, `191 MiB` libres). Subir a `-ub 1024` en `q8_0` elevó `compute` a `1 471 MiB` y bajó la generación a `7,73 t/s`.
  - Con **KV `q4_0`** (`469 MiB` de contexto), `-ub 1024` y `--fit-target 256`: libera VRAM suficiente para sostener `-ub 1024` con `8 814 MiB` de pesos en GPU (`281 MiB` libres), logrando **`34,69 t/s` de prompt** y **`12,02 t/s` de generación** a `256 000` tokens.
- **`--cache-ram 512` en `llama-server` sobre `16 GB RAM`:** Como la caché KV de `Nemotron-3-Nano` solo ocupa `247 MiB` a `64K`, bajar `--cache-ram` de `2048` a `512` deja más RAM física disponible para la paginación `mmap` de los `12,67 GiB` mapeados en host, mejorando el servidor HTTP de `34,99 / 11,03 t/s` a **`37,94 / 12,25 t/s`**.

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda el GGUF de Unsloth en `C:\IA\Modelos\Nemotron-3-Nano-30B-A3B\Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf` (`21,27 GiB` en disco; menor huella que `Q4_K_M` de `22,89 GiB`). [GGUF UD-Q4_K_XL en Hugging Face](https://huggingface.co/unsloth/Nemotron-3-Nano-30B-A3B-GGUF/blob/main/Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf)

Todos los comandos escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con acceso LAN)

### 1. Perfil 64K Equilibrado LAN (KV `q8_0`, `--ubatch-size 1024`, `--fit-target 384`)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`) y `415 MiB` libres en `CUDA0` (`38,98 / 18,29 t/s` en `llama-completion` y `37,94 / 12,25 t/s` en `llama-server` sobre 16 GB RAM):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Nemotron-3-Nano-30B-A3B\Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf" ^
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
  --cache-ram 512 ^
  --load-mode mmap
```

### 2. Perfil 256K Rápido LAN (KV `q4_0`, `--ubatch-size 1024`, `--fit-target 256`)

Para sesiones de hasta `256 000` tokens con ingesta rápida (**34,69 t/s**) y `12,02 t/s` de generación (`281 MiB` libres en `CUDA0`):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Nemotron-3-Nano-30B-A3B\Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 256000 ^
  --batch-size 2048 ^
  --ubatch-size 1024 ^
  --fit on ^
  --fit-target 256 ^
  --flash-attn on ^
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 512 ^
  --load-mode mmap
```

*(Si prefieres máxima precisión KV `q8_0` a `256K`, usa `--cache-type-k q8_0 --cache-type-v q8_0 --ubatch-size 512 --fit-target 384`: marca `18,89 t/s` pp y `12,53 t/s` tg con `191 MiB` libres en `CUDA0`).*

## Registro comparativo de experimentos (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Todas las corridas controladas de `llama-completion.exe` usaron el mismo prompt determinista de **1 311 tokens** (tokenizador Nemotron), `-t 6 -tb 6 -fa on --temp 0 --seed 42 --ignore-eos -no-cnv` y `127` pasos de generación:

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV/SSM + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-Base-t1024` | 64K / `q8_0` | 512 / 1024 | 10 047 (8814+247+985) | 972 MiB | 13 037 | 28,85 | 15,81 | Baseline inicial conservador |
| `64K-q8-ub512-t384` | 64K / `q8_0` | 512 / 384 | 10 496 (9263+247+985) | 551 MiB | 12 588 | 28,08 | 15,40 | Bloque MoE adicional de ~837 MiB no cabe completo |
| **`64K-Eq-ub1024`** | **64K / `q8_0`** | **1024 / 384** | **10 607** (9263+247+1096) | **415 MiB** | **12 672** | **38,98** | **18,29** | **Recomendado 64K (+35 % pp, +15,7 % tg)** |
| `64K-ub2048-t256` | 64K / `q8_0` | 2048 / 256 | 10 868 (9263+247+1358) | 155 MiB | 12 839 | **73,58** | 9,27 | Máximo `pp`, pero penaliza `tg` |
| `256K-q8-ub1024` | 256K / `q8_0` | 1024 / 384 | 10 704 (8388+844+1471) | 317 MiB | 13 922 | 29,10 | 7,73 | `compute` alto reduce 1 capa MoE en GPU |
| `256K-q8-ub512` | 256K / `q8_0` | 512 / 384 | 10 833 (8814+844+1173) | 191 MiB | 13 225 | 18,89 | **12,53** | Mejor `tg` con KV `q8_0` completo a `256K` |
| `256K-q4-ub512` | 256K / `q4_0` | 512 / 384 | 10 458 (8814+469+1173) | 567 MiB | 13 225 | 20,64 | 11,10 | A `53 MiB` de subir `blk.22` con `t384` |
| **`256K-q4-ub1024`** | **256K / `q4_0`** | **1024 / 256** | **10 756** (8814+469+1471) | **281 MiB** | **13 496** | **34,69** | **12,02** | **Recomendado 256K equilibrado** |

### Validación de extremo a extremo en `llama-server.exe` (LAN)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Se validó el Perfil `64K Equilibrado` (`--host 0.0.0.0:8080`, `-ub 1024`, `--fit-target 384`, KV `q8_0`) con dos peticiones consecutivas (`enable_thinking: false`):

1. **Con `--cache-ram 2048`:** Petición 2 (`1 321` tokens) marcó `34,99 t/s` de prompt y `11,03 t/s` de generación (`tg_3s` hasta `13,57 t/s`), con `11 558 MiB` ocupados y `558 MiB` libres en `nvidia-smi`.
2. **Con `--cache-ram 512` (recomendado en 16 GB RAM):** Petición 2 (`1 321` tokens) mejoró a **`37,94 tokens/s` de prompt** (`34,81 s`) y **`12,25 tokens/s` de generación** (`212` tokens en `17,23 s`, `finish_reason = stop`), con **`11 563 MiB` ocupados y `553 MiB` libres** en `nvidia-smi`.

## Notas operativas y pendientes

- **Razonamiento y control de thinking:** `Nemotron-3-Nano` soporta modo de razonamiento controlado por `chat_template_kwargs` (`enable_thinking: false/true`). Si no deseas conservar razonamiento entre turnos en `llama-server`, puedes añadir `--no-reasoning-preserve`.
- **Pendiente de medir:** Comportamiento con **32 GB de RAM** o en **`Linux_Testing`** (donde la mayor RAM libre evitará el intercambio `mmap` de los `12,67 GiB` mapeados en host) y pruebas de ocupación real a `64K–256K` tokens efectivos en KV.
