<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3-Coder-30B-A3B-Instruct Q4_K_M en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Este registro conserva la corrida inicial del 30 de noviembre de 2026 e incorpora el afinamiento controlado para `64K` y `256K` ejecutado en la rama `Windows_Testing` el 1 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (~8,20 GiB libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`). [Ficha del modelo base](https://huggingface.co/Qwen/Qwen3-Coder-30B-A3B-Instruct)

`Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf` (`16,75 GiB` en disco, arquitectura `qwen3moe`) tiene **48 bloques uniformes sin bucle** (`20,14 MiB` densos y `324,00 MiB` de expertos MoE por bloque; `128` expertos, `8` activos, contexto nativo de `262 144` tokens). A diferencia de arquitecturas híbridas SWA, sus 48 capas usan atención completa GQA (`32` cabezas Q / `4` KV), por lo que la caché KV crece de forma lineal con `--ctx-size` (`3 191 MiB` en `q8_0` a `64K` y `6 753 MiB` en `q4_0` a `256K`). Gracias a que FlashAttention (`--flash-attn on`) opera con un buffer `compute` compacto (`375–810 MiB`), es posible escalar `--ubatch-size` a `1024` en `64K` y correr **`256 000` tokens** íntegramente con la caché KV y todas las capas de atención en VRAM.

## Hallazgos clave del afinamiento

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Desglose arquitectónico y decisiones técnicas observadas:

- **Pesos por dispositivo:** Las `48` capas densas de atención (`966,80 MiB`) más `output.weight` (`315,30 MiB`) suman **`1 282,10 MiB`**, cabiendo siempre en GPU tanto a `64K` como a `256K`. Los `15 552 MiB` de expertos MoE (`324 MiB` × 48) se reparten automáticamente con `--fit on` según `--fit-target`.
- **`--fit-target 1024` dejaba ~893 MiB sin usar:** En `64K` con KV `q8_0`, el perfil heredado dejaba `893 MiB` libres en `CUDA0`. Reducir `--fit-target` a `256–384` sube más capas MoE a VRAM y mejora la generación sin desbordar.
- **KV `q4_0` + `--ubatch-size 1024` en `64K`:** Pasar la caché KV a `q4_0` libera **`1 500 MiB`** de VRAM (`3 191 -> 1 691 MiB`), permitiendo alojar ~23 capas MoE en GPU (`8 409 MiB` de pesos con `--fit-target 384`) y elevar `--ubatch-size` a `1024`. En `llama-completion` alcanzó **84,90 t/s de prompt** y **18,24 t/s de generación** (`199 MiB` libres en `CUDA0`); en `llama-server` ya caliente llegó a **215,36 t/s de prompt** y **20,14 t/s de generación**.
- **`--moe-cache-mib` descartado frente al reparto estático:** Aunque `--cpu-moe --moe-cache-mib 5400` alcanzó un `90,58 %` de aciertos en caché (`44 813` hits / `4 662` misses), tuvo que subir `11 800,69 MiB` por PCIe con `splits = 146/50`, cayendo a `29,21 t/s` de prompt y `14,60 t/s` de generación.
- **Viabilidad real a `256K` (`256 000` tokens):** Con KV `q8_0` (`12 753 MiB`) no cabe en 12 GB; con KV **`q4_0`** (`6 753 MiB`), `--ubatch-size 512` y `--fit-target 384`, todas las `48` capas de atención + toda la caché KV de `256K` + `6` capas MoE (`3 225 MiB` de pesos) caben en VRAM con `245 MiB` libres, marcando **41,37 t/s de prompt** y **10,59 t/s de generación**. Subir a `-ub 1024` en `256K` redujo el rendimiento (`36,70 / 10,36 t/s`) al quitar una capa MoE de VRAM.

## Comandos recomendados (`llama-server.exe`)

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Todos los comandos escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [acceso desde la LAN](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)).

### 1. Perfil 64K Rápido (KV `q4_0`, `--ubatch-size 1024`, `--fit-target 384`)

Recomendado para repositorios y sesiones largas de código con máxima velocidad de ingesta y generación (`84,90 / 18,24 t/s` en frío y hasta **`215,36 / 20,14 t/s`** en `llama-server` caliente):

```cmd
cd /d "C:\IA\llama.cpp\build-cuda\bin\Release"

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3-Coder-30B-A3B\Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf" ^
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
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap ^
  --spec-type none
```

### 2. Perfil 64K Calidad KV (KV `q8_0`, `--ubatch-size 1024`, `--fit-target 384`)

Recomendado cuando se prioriza máxima precisión en la caché KV a `64K` (`65,93 t/s` de prompt, `15,93 t/s` de generación, `211 MiB` libres en `CUDA0`):

```cmd
cd /d "C:\IA\llama.cpp\build-cuda\bin\Release"

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3-Coder-30B-A3B\Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf" ^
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
  --load-mode mmap ^
  --spec-type none
```

### 3. Perfil 256K Contexto Largo (KV `q4_0`, `--ubatch-size 512`, `--fit-target 384`)

Para analizar bases de código completas dentro de la ventana nativa de `256 000` tokens en una RTX 3060 de 12 GB (`41,37 t/s` de prompt, `10,59 t/s` de generación, `245 MiB` libres en `CUDA0`):

```cmd
cd /d "C:\IA\llama.cpp\build-cuda\bin\Release"

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3-Coder-30B-A3B\Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf" ^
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
  --load-mode mmap ^
  --spec-type none
```

## Registro comparativo de experimentos (`llama-completion` + `llama-server`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Todas las corridas controladas de `llama-completion.exe` usaron el mismo prompt determinista de **1 263 tokens** (tokenizador Qwen3), `-t 6 -tb 6 --temp 0 --seed 42 --ignore-eos -no-cnv` y `127` pasos de generación:

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-Base-fit1024` | 64K / `q8_0` | 512 / 1024 | 10 139 (6573+3191+375) | 893 MiB | 10 654 | 52,06 | 16,00 | Baseline inicial conservador |
| `64K-q8-fit256` | 64K / `q8_0` | 512 / 256 | 10 896 (7330+3191+375) | 137 MiB | 9 897 | 47,94 | 16,62 | +2 capas MoE en GPU vs baseline |
| `64K-moeCache5400` | 64K / `q8_0` | 512 / `--cpu-moe` | 10 247 (1282+8590*+375) | 801 MiB | 15 945 | 29,21 | 14,60 | Descartada (`11,8 GiB` por PCIe, 90,58 % hits) |
| **`64K-Calidad-q8`** | **64K / `q8_0`** | **1024 / 384** | **10 838** (6897+3191+750) | **211 MiB** | **10 409** | **65,93** | **15,93** | **Recomendado 64K precisión KV** |
| `64K-q4-fit256` | 64K / `q4_0` | 512 / 256 | 10 907 (8841+1691+375) | 153 MiB | 8 386 | 67,92 | **19,25** | Mayor `tg` en frío, buen margen |
| `64K-q4-ub1024-t256` | 64K / `q4_0` | 1024 / 256 | 10 958 (8517+1691+750) | 65 MiB | 8 789 | 79,04 | 18,52 | Margen VRAM muy justo (`65 MiB`) |
| **`64K-Rapido-q4`** | **64K / `q4_0`** | **1024 / 384** | **10 850** (8409+1691+750) | **199 MiB** | **8 897** | **84,90** | **18,24** | **Recomendado 64K velocidad máx.** |
| **`256K-ub512-q4`** | **256K / `q4_0`** | **512 / 384** | **10 788** (3225+6753+810) | **245 MiB** | **14 190** | **41,37** | **10,59** | **Recomendado 256K** |
| `256K-ub1024-q4` | 256K / `q4_0` | 1024 / 384 | 10 780 (2901+6753+1125) | 245 MiB | 14 780 | 36,70 | 10,36 | Pierde 1 capa MoE frente a `-ub 512` |

<sub>*En `64K-moeCache5400`, la columna KV incluye los `5 399,16 MiB` reservados para la caché dinámica de expertos MoE junto con los `3 187,50 MiB` de KV y rotación.</sub>

### Validación de extremo a extremo en `llama-server.exe` (Perfil 64K Rápido)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Se probó el servidor HTTP (`/health` y `/v1/chat/completions`) con dos peticiones consecutivas:

1. **Petición 1 (en frío con `mmap` sobre 15,93 GiB RAM, 38 tokens de prompt):** `4,21 t/s` de prompt por lectura inicial desde disco y `12,77 t/s` de generación (`tg_3s` subiendo de `9,75` a `17,42 t/s`), generando código C válido de CRC-32.
2. **Petición 2 (servidor ya caliente, 1 268 tokens de prompt, `3` cacheados):** **`215,36 tokens/s` de prompt** (`5,89 s`) y **`20,14 tokens/s` de generación** (`190` tokens en `9,38 s`, `finish_reason = stop`), con **`11 651 MiB` ocupados y `465 MiB` libres** en `nvidia-smi`.

## Registro histórico inicial (30 de noviembre de 2026)

<img src="../assets/icons/clock-history.svg" width="15" height="15" align="absmiddle" alt=""> Primera corrida de partida heredando el perfil CUDA F LAN de Qwen3.6 (`--ctx-size 64000`, `--ubatch-size 512`, `--fit-target 1024`, KV `q8_0`) desde sesión SSH:

| Solicitud | Procesamiento del prompt | Generación | Alcance |
| --- | --- | --- | --- |
| `task 0` | 63,34 tokens/s, 1 498 tokens en 23,65 s | 15,84 tokens/s según el servidor, con 24 tokens contabilizados en 1,45 s | Resumen final. 1 522 tokens contabilizados en 25,10 s. |
| `task 25` | Slot seleccionado por similitud de prefijo de 0,939 | 17,17 tokens/s a los 100 tokens y 16,74 tokens/s a los 452 | Lecturas parciales de `tg`. |

- **Pendiente para siguientes pruebas:** Medir ocupación real de `32K–64K` y `128K–256K` tokens efectivos en contexto (especialmente con 32 GB de RAM o en `Linux_Testing`), y validar si `q4_0` en KV degrada recuperación precisa de código largo frente a `q8_0` a `64K`.
