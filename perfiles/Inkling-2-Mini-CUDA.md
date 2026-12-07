<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Inkling-2-Mini Q4_K_M en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Resultados medidos en la rama `Windows_Testing` el 30 de noviembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (~7,24 GiB libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060, driver `621.40`)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`).

`Inkling-2-Mini-Q4_K_M.gguf` (`16,28 GiB` en disco, arquitectura `inkling2_loop`) es un modelo MoE híbrido con bucle de capas (`128` expertos por bloque, `8` activos por token, `24` bloques físicos que se ejecutan como `48` capas virtuales). Con los parámetros estándar de otros modelos (`--fit on --flash-attn auto --ubatch-size 512`), `llama.cpp` desborda el buffer de cómputo a `14 349 MiB` y cae a `-ngl 0`. Al fijar `--flash-attn on`, controlar `--ubatch-size` y anclar en VRAM los **12 bloques del bucle (`blk.6..17`, ejecutados 3 veces por token)** mediante `--override-tensor`, se logra correr de forma estable y coherente tanto a **64 000 tokens** como a **256 000 tokens** en la RTX 3060 de 12 GB.

## Hallazgos de arquitectura (`inkling2_loop`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Metadatos y desglose exacto inspeccionados en `C:\IA\Modelos\Inkling-2-Mini-Q4_K_M.gguf`:

- **Bucle de capas (`loop.start = 6`, `loop.end = 18`, `loop.count = 3`):** Solo existen `24` bloques físicos (`blk.0` a `blk.23`). Los bloques `blk.6..17` (`587,25 MiB` de expertos cada uno, `7 047 MiB` en total) se ejecutan **3 veces por cada token** (`36` de los `48` pasos virtuales = **75 % del cómputo MoE**).
- **Atención híbrida SWA + Global:** `20` bloques físicos usan *Sliding Window Attention* (`sliding_window = 1024`) y solo `4` bloques (`blk.5, 11, 17, 23`) usan atención global completa (`8` capas virtuales globales y `40` SWA). Por ello, a `64 000` tokens con `q8_0`, la caché KV global ocupa `1 062,50 MiB` y la SWA solo `106,25 MiB` (constante).
- **Pesos densos y estado recurrente:** Todos los pesos densos de los 24 bloques (`494,17 MiB`), `output.weight` (`362,33 MiB`) y el estado recurrente ShortConv (`3,66 MiB`) caben por completo en VRAM (`856,57 MiB` en `CUDA0`), mientras `token_embd.weight` (`248,46 MiB`) y los expertos no en bucle permanecen en host vía `mmap`.
- **Buffer `compute` sensible a `--ubatch-size` y `--flash-attn on`:** En `inkling2_loop`, el buffer de cómputo escala linealmente con `--ubatch-size` y con `--ctx-size`. Con `--flash-attn auto` y `-ub 512`, `llama-fit-params` proyectó `6 375 MiB` (subiendo a `14 349 MiB` al mover MoE a CPU), colapsando a `-ngl 0`. Con `--flash-attn on` y `-ub 64` a `64K`, `compute` baja a `1 121,74 MiB`.

## Comandos recomendados (`llama-server.exe` con acceso LAN)

<img src="../assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> Todos los perfiles escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [configuración de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)).

### 1. Perfil 64K Calidad (KV `q8_0`, 12 bloques del bucle en GPU)

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Equilibrio recomendado para uso diario a `64 000` tokens manteniendo precisión `q8_0` en caché KV y `202 MiB` de margen libre en asignación `CUDA0` (`557 MiB` libres reportados por `nvidia-smi`).

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Inkling-2-Mini-Q4_K_M.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 64000 ^
  --batch-size 2048 ^
  --ubatch-size 64 ^
  --fit off ^
  --n-gpu-layers 99 ^
  --override-tensor "blk\.(0|1|2|3|4|5|18|19|20|21|22|23)\.ffn_.*exps=CPU" ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

### 2. Perfil 64K Prompt Rápido (KV `q4_0`, `--ubatch-size 96`)

<img src="../assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Prioriza velocidad de ingesta de prompt (**41,96 t/s**) manteniendo los `12` bloques del bucle en GPU y `358 MiB` de margen `CUDA0` gracias al ahorro de KV en `q4_0` (`626 MiB` frente a `1 176 MiB`).

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Inkling-2-Mini-Q4_K_M.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 64000 ^
  --batch-size 2048 ^
  --ubatch-size 96 ^
  --fit off ^
  --n-gpu-layers 99 ^
  --override-tensor "blk\.(0|1|2|3|4|5|18|19|20|21|22|23)\.ffn_.*exps=CPU" ^
  --flash-attn on ^
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

### 3. Perfil 256K Contexto Largo (KV `q4_0`, `--ubatch-size 16`, 10 bloques del bucle en GPU)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Permite abrir una ventana de **256 000 tokens** dentro de los 12 GB de VRAM sin desbordar a memoria compartida WDDM (`304 MiB` libres en `CUDA0`, `0` reallocs de grafo).

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Inkling-2-Mini-Q4_K_M.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 256000 ^
  --batch-size 2048 ^
  --ubatch-size 16 ^
  --fit off ^
  --n-gpu-layers 99 ^
  --override-tensor "blk\.(0|1|2|3|4|5|16|17|18|19|20|21|22|23)\.ffn_.*exps=CPU" ^
  --flash-attn on ^
  --cache-type-k q4_0 ^
  --cache-type-v q4_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

## Registro comparativo de experimentos (`llama-completion` + `llama-server`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Todas las corridas controladas de `llama-completion.exe` usaron el mismo prompt determinista de **1 417 tokens**, `--temp 0 --seed 42 --ignore-eos -no-cnv` y `127` pasos de generación contabilizados:

| Prueba | Contexto / KV | Batch / Ubatch | Hilos (`t/tb`) | Bloques expertos en GPU | CUDA0 (Model + KV + Compute) | Libre CUDA0 | Prompt (t/s) | Gen (t/s) | Estado / Coherencia |
| --- | --- | --- | --- | --- | --- | ---: | ---: | ---: | --- |
| Baseline auto (`--fit`) | 64K / `q8_0` | 2048 / 512 | 6 / 6 | `0` (`-ngl 0`) | `compute` ~14 349 MiB | <0 | — | — | Descartada (`--fit` colapsa) |
| `64K-ub64-b512` | 64K / `q8_0` | 512 / 64 | 6 / 6 | `blk.6..17` (12) | 10 683 MiB | ~206 MiB | 35,70 | 16,92 | Coherente |
| **`64K-Calidad`** | **64K / `q8_0`** | **2048 / 64** | **6 / 6** | **`blk.6..17` (12)** | **10 687** (8389+1176+1121) | **202 MiB** | **36,15** | **17,14** | **Recomendado 64K (`q8_0`)** |
| `64K-tb12` | 64K / `q8_0` | 2048 / 64 | 6 / 12 | `blk.6..17` (12) | ~10 687 MiB | ~202 MiB | 34,60 | 16,55 | SMT degradó `pp` y `tg` |
| `64K-ub128` | 64K / `q8_0` | 2048 / 128 | 6 / 6 | `blk.6..15` (10) | Desborde VRAM | <0 | 62,17 | 11,54 | **Corrupta** (`GGG...ÓÓÓ`) |
| `64K-ub32-13GPU` | 64K / `q8_0` | 2048 / 32 | 6 / 6 | `blk.5..17` (13) | 10 997 (9098+1176+722) | 0 MiB | 28,78 | 17,57 | Coherente, sin margen libre |
| `64K-moeCache` | 64K / `q8_0` | 2048 / 64 | 6 / 6 | Caché `7200 MiB` | 856 + 7190 + 8432 | <0 | — | — | Descartada (`splits = 98`, >90 s) |
| **`64K-Rapido-q4`** | **64K / `q4_0`** | **2048 / 96** | **6 / 6** | **`blk.6..17` (12)** | **10 527** (8389+626+1511) | **358 MiB** | **41,96** | **17,04** | **Recomendado 64K (`pp` máx.)** |
| `64K-13GPU-q4` | 64K / `q4_0` | 2048 / 64 | 6 / 6 | `blk.5..17` (13) | 10 846 (9098+626+1121) | 58 MiB | 39,17 | **17,59** | Coherente, margen muy justo |
| `256K-ub32-9GPU` | 256K / `q4_0` | 2048 / 32 | 6 / 6 | `blk.6..14` (9) | 12 373 (6506+2313+3553) | -86 MiB | 33,02 | 9,77 | **Corrupta** (desborde WDDM) |
| `256K-ub16-8GPU` | 256K / `q4_0` | 2048 / 16 | 6 / 6 | `blk.6..13` (8) | 9 325 (5797+2313+1214) | 1 544 MiB | 21,92 | 9,55 | Coherente |
| **`256K-ub16-10GPU`** | **256K / `q4_0`** | **2048 / 16** | **6 / 6** | **`blk.6..15` (10)** | **10 621** (7093+2313+1214) | **304 MiB** | **27,35** | **12,62** | **Recomendado 256K** |

### Validación de extremo a extremo en `llama-server.exe` (Perfil 64K Calidad)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Se validó el servidor HTTP (`/health` y `/v1/chat/completions`) con dos peticiones consecutivas:

1. **Petición 1 (arranque en frío con `mmap` sobre 16 GB RAM, 38 tokens de prompt, `reasoning_effort: "low"`):** `3,73 t/s` de prompt por fallos de página iniciales desde disco, `13,47 t/s` de generación y salida final limpia (`finish_reason = stop`). En un arranque previo similar, las lecturas `tg_3s` alcanzaron `17,59 t/s` tras paginar los expertos activos.
2. **Petición 2 (servidor ya caliente, 1 431 tokens de prompt):** **`51,62 tokens/s` de prompt** (`27,72 s`) y **`16,97 tokens/s` de generación** (`256` tokens en `15,03 s`), con **`11 559 MiB` ocupados y `557 MiB` libres** según `nvidia-smi`.

## Notas operativas y pendientes

- **Modelo de razonamiento:** La plantilla de chat de `Inkling-2-Mini` emite `reasoning_content` antes de `content` (`effort_map`: `none`, `minimal`, `low`, `medium`, `high`, `xhigh`, `max`). En clientes OpenAI con límite bajo de `max_tokens` (p. ej. 256), el modelo puede consumir todo el presupuesto pensando antes de emitir la respuesta final. Si no deseas conservar el razonamiento entre turnos, `llama-server` sugiere `--no-reasoning-preserve`.
- **Calentamiento inicial en 16 GB RAM (`mmap`):** La primera consulta tras iniciar el servidor lee páginas mapeadas desde disco en los bloques asignados a CPU (`Host = 7 583–9 589 MiB` según perfil); a partir de la segunda consulta, el `prompt eval` sube por encima de `50 t/s` en 64K.
- **Pendiente de medir:** Ocupación real con prompts de `32K–64K` y `128K–256K` tokens efectivos en contexto (hasta ahora validado con ventana reservada completa y prompt de ~1,4K tokens) y comportamiento con 32 GB de RAM o en `Linux_Testing`.
