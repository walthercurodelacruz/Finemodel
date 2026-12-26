<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Ver versión Windows 11](Qwen4-35B-A3B-CUDA.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 — Ubuntu 26.04 LTS (64K y 128K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones verificadas el 6 de diciembre de 2026 en **Ubuntu 26.04.1 LTS** (`resolute`, kernel `7.0.0-44-generic`, Wayland), **NVIDIA RTX 3060 12 GB sobre PCIe 3.0 x16** (`nvidia-driver-620-open` `620.73.04`, CUDA 13.5), **32 GB de RAM (`30,27 GiB` visibles por el kernel)** manteniendo **`>= 4 GiB` libres**, **AMD Ryzen 5 5600XT (6 núcleos / 12 hilos)** con gobernador **`performance`** (`amd-pstate-epp`, techo nominal `3,70 GHz`, `boost=0`) y `llama.cpp` **`b13035`** (`8e821c7292`) compilado nativamente (`GNU 15.2.0`, `GGML_NATIVE=ON`, `SM_86`, `GGML_CUDA_FA=ON`, `GGML_CUDA_GRAPHS=ON`, `GGML_CPU_REPACK=ON`). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

Sobre el mismo hardware que en Windows 11, Ubuntu 26.04 LTS elimina la sobrecarga de VRAM de WDDM y libera ~`3–4 GiB` adicionales de RAM base del sistema. Eso permite escalar la **caché GPU de expertos calientes** hasta **`--moe-cache-mib 5120` en `64K`** y **`4096` en `128K`** con **`--fit-target 768`**, **`--moe-cache-cpu-share 0.90`** y **MTP de 1 token (`draft-mtp n=1`)**, llevando a `Qwen4-35B-A3B-UD-Q4_K_XL` hasta **`60,68–62,55 t/s` de generación a `64K`** (`439,17 t/s` de prompt) y **`57,39–59,13 t/s` a `128K` `q8_0`** (`419,00 t/s` de prompt) en `llama-server` con visión activa (`mmproj-F16`), **`4,66–5,05 GiB` de RAM libres** y **`427–571 MiB` de VRAM libres**.

## Comparativa directa: Windows 11 vs Ubuntu 26.04 LTS (mismo PC)

| Perfil en `llama-server` (`KV q8_0`, Multimodal + LAN) | Windows 11 (`b12977` base) | Ubuntu 26.04 LTS (`b13035`, `performance`) | Ganancia en Linux vs `b12977` |
| --- | :---: | :---: | :---: |
| **`64K` Turbo MoE+MTP** | `365,92 pp` / **`45,01–47,83 tg`** (`4,68 GiB` RAM, `362 MiB` VRAM) | **`439,17 pp`** / **`60,68–62,55 tg`** (`5,05 GiB` RAM, `427 MiB` VRAM) | **+20,0 % `pp` / +30,8 % a +34,8 % `tg`** |
| **`128K` Turbo MoE+MTP** | `357,02 pp` / **`38,63–44,13 tg`** *(actualizado a **`46,03–49,61 tg`**, picos **`55,62 tg`** con Clang `znver3` + `dio`)* | **`419,00 pp`** / **`57,39–59,13 tg`** (`4,66 GiB` RAM, `439 MiB` VRAM) | **+17,4 % `pp` / +34,0 % a +48,6 % `tg`** *(vs `b12977`)* |
| **`64K` Base sin MTP ni caché MoE** | `522,05 pp` / `31,02–31,76 tg` (`9,07 GiB` RAM) | **`552,78 pp`** / **`32,03–33,88 tg`** (`11,30 GiB` RAM) | **+5,9 % `pp` / +6,7 % `tg` / +2,2 GiB RAM** |
| **`128K` Base sin MTP ni caché MoE** | `492,59 pp` / `29,19–30,21 tg` (`8,35 GiB` RAM) | **`534,76 pp`** / **`33,39–33,71 tg`** (`10,22 GiB` RAM) | **+8,6 % `pp` / +11,6 % `tg` / +1,9 GiB RAM** |

## Hallazgos clave del afinamiento en Linux (`32 GB RAM / 12 GB VRAM / PCIe 3.0 x16`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Cinco pilares técnicos verificados manteniendo `--threads 6 --threads-batch 6` y `>= 4 GiB` libres para el sistema:

1. **Caché MoE masiva bajo `--fit on --fit-target 768` (`5120 MiB` en `64K` / `4096 MiB` en `128K`):** A diferencia de Windows (limitado por RAM a `2048 MiB` en `64K` y `1024 MiB` en `128K`), en Ubuntu `--fit on --fit-target 768` intercambia capas MoE fijas en VRAM por una caché dinámica mucho mayor de expertos calientes que acelera todas las capas en CPU, reservando automáticamente espacio suficiente para la cabeza MTP (`blk.40`) y Wayland (`427–571 MiB` de VRAM libres tras `REQ4`). *(Bajar `--fit-target` a `384` con cachés `>= 3072 MiB` o usar `--n-cpu-moe` fijo sin dejar holgura para `blk.40` provoca OOM al inicializar o ejecutar MTP).*
2. **`--moe-cache-cpu-share 0.90` supera a `0.95`, `0.85` y `1.00`:** En `64K` (`mc 2048`), pasar de `0.95` a `0.90` subió `REQ2` de `49,52` a `55,22 t/s` porque calienta antes los expertos frecuentes sin saturar PCIe 3.0. Sobre `mc 5120`, `0.90` (`60,68 / 62,55 t/s`) superó ligeramente a `0.85` (`59,75 / 61,97 t/s`), mientras que `1.00` congela demasiado pronto la caché y cayó a `40,55 t/s` en `llama-completion`.
3. **`--load-mode none` + compilación nativa (`GGML_NATIVE=ON`, `SM_86`):** También en Linux `--load-mode none` aplasta a `--load-mode mmap` (`562,81 / 44,41 t/s` vs `244,55 / 34,57 t/s` en `llama-completion`), aprovechando `GGML_CPU_REPACK` en RAM contigua mientras mantiene la tabla Engram PLE (`10,73 GiB`) en lectura diferida desde el NVMe (`ext4`).
4. **Planificador Linux nativo + gobernador `performance` (`-t 6 -tb 6`, `--poll 50` por defecto):** Fijar `cpupower frequency-set -g performance` activa gobernador y EPP en `performance` para evitar caídas a `~2,9 GHz` entre ráfagas (manteniendo el Ryzen 5 5600XT pegado a su techo nominal de `~3,70 GHz` con `boost=0`). En el planificador EEVDF de Linux, dejar `-t 6 -tb 6` con `--poll 50` por defecto (`562,81 / 44,41 t/s`) rindió mejor que fijar núcleos físicos con `--cpu-range 0-5 --cpu-strict 1` (`523,20 / 43,12`), desactivar polling `--poll 0` (`554,27 / 40,93`), forzar `--poll 100` (`535,25 / 41,15`), subir batch a `-tb 12` (`553,49 / 40,60`) o usar `-t 8 -tb 8` (`563,59 / 43,47`).
5. **MTP de 1 token (`--spec-type draft-mtp --spec-draft-n-max 1 --spec-draft-n-ubatch 64`):** Logra **`76,6–85,2 %` de aceptación** y eleva la generación hasta **`62,55 t/s` en `64K`** y **`59,13 t/s` en `128K`**. Proponer `2` tokens (`mtp n=2`, `68,7 %` acept.) solo empató el pico de `REQ4` (`56,43` vs `55,84 t/s` en `mc 2048`) y perdió en `REQ1` (`45,90` vs `49,20`) y `REQ2` (`50,68` vs `55,22`).

## Preparación previa en Ubuntu 26.04 LTS (CPU `performance` y rutas)

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Antes de arrancar el servidor, fija el gobernador de CPU en `performance` en los 12 hilos:

```bash
sudo cpupower frequency-set -g performance
```

Puedes comprobar que tanto el gobernador como el EPP (`amd-pstate-epp`) quedaron en `performance`:

```bash
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference
```

> [!TIP]
> **Notas útiles en Ubuntu 26.04 LTS:**
> - Con `cpufreq/boost=0` (techo nominal de `3,70 GHz`), `powerprofilesctl set performance` puede devolver `Error writing .../boost: Argumento inválido`; usa directamente `sudo cpupower frequency-set -g performance`.
> - **Rutas utilizadas:** binarios compilados en `/home/wcuro/IA/Llama/build/bin` y modelo en el NVMe `/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/` (`Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf`, `00002-of-00002.gguf` y `mmproj-F16.gguf`).
> - **Acceso LAN:** todos los perfiles escuchan en `--host 0.0.0.0 --port 8080`. Si tienes `ufw` activo, abre el puerto con `sudo ufw allow 8080/tcp`.
> - **Muestreo recomendado para `Qwen4-35B-A3B`:**
>   - **Modo Thinking (`enable_thinking: true`, `reasoning_effort: high/xhigh/low`):** `temperature = 1.0`, `top_p = 0.95`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 0.0`.
>   - **Modo Non-thinking (`enable_thinking: false` / `off`):** `temperature = 0.7`, `top_p = 0.80`, `top_k = 20`, `min_p = 0.0`, `presence_penalty = 1.5`.

## Comandos recomendados (`llama-server` con LAN, Multimodal, Caché MoE y MTP)

### 64K Turbo MoE+MTP (60–63 t/s)

Perfil Multimodal LAN (`KV q8_0`, **`4,84–5,05 GiB` RAM libres**, **`427–571 MiB` VRAM libres**) recomendado para uso diario e integración con VS Code / Continue a `64 000` tokens: combina `--fit-target 768` + caché GPU de expertos de **`5120 MiB`** (`cpu-share 0.90`) + MTP de 1 token (`78,7–81,5 %` aceptación), alcanzando **`439,17 t/s` de prompt y `60,68–62,55 t/s` de generación**:

```bash
cd /home/wcuro/IA/Llama/build/bin

./llama-server \
  -m "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" \
  --mmproj "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/mmproj-F16.gguf" \
  --no-mmproj-offload \
  --host 0.0.0.0 \
  --port 8080 \
  --threads 6 \
  --threads-batch 6 \
  --ctx-size 64000 \
  --batch-size 2048 \
  --ubatch-size 1024 \
  --fit on \
  --fit-target 768 \
  --moe-cache-mib 5120 \
  --moe-cache-cpu-share 0.90 \
  --flash-attn on \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --parallel 1 \
  --cache-ram 512 \
  --load-mode none \
  --spec-type draft-mtp \
  --spec-draft-n-max 1 \
  --spec-draft-n-ubatch 64
```

*(Si tienes muchas aplicaciones pesadas abiertas y quieres subir el colchón libre a **`6,19 GiB`**, cambia `--moe-cache-mib 5120` por `4096`: mantiene **`57,82–59,99 t/s`**. Si prefieres priorizar ingesta masiva de prompts a **`552,78 t/s`** con **`11,30 GiB` libres** y `32,03–33,88 t/s` de generación, quita `--moe-cache-*` y usa `--fit-target 512 --spec-type none --cache-ram 2048`).*

### 128K Turbo MoE+MTP (57–59 t/s)

Perfil Multimodal LAN (`KV q8_0` completo, **`4,66 GiB` RAM libres**, **`439 MiB` VRAM libres**) recomendado para sesiones largas de **`128 000` tokens** (`419,00 t/s` de prompt, **`57,39 t/s`** en resumen y **`59,13 t/s`** en código Python + Thinking con `85,2 %` de aceptación MTP):

```bash
cd /home/wcuro/IA/Llama/build/bin

./llama-server \
  -m "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" \
  --mmproj "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/mmproj-F16.gguf" \
  --no-mmproj-offload \
  --host 0.0.0.0 \
  --port 8080 \
  --threads 6 \
  --threads-batch 6 \
  --ctx-size 128000 \
  --batch-size 2048 \
  --ubatch-size 1024 \
  --fit on \
  --fit-target 768 \
  --moe-cache-mib 4096 \
  --moe-cache-cpu-share 0.90 \
  --flash-attn on \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --parallel 1 \
  --cache-ram 512 \
  --load-mode none \
  --spec-type draft-mtp \
  --spec-draft-n-max 1 \
  --spec-draft-n-ubatch 64
```

*(Si quieres superar **`5,17 GiB` libres** en `128K`, cambia `--moe-cache-mib 4096` por `3584`: mantiene **`54,05–56,88 t/s`** con `483 MiB` VRAM libres. Sin MTP ni caché MoE a `128K` `q8_0`, usando `--fit-target 512 --spec-type none --cache-ram 2048`, alcanza **`534,76 t/s`** de prompt y `33,39–33,71 t/s` de generación con **`10,22 GiB` libres**).*

## Registro comparativo de experimentos (`Ubuntu 26.04 LTS`, `performance`, `--threads 6`)

### 1. Validación de extremo a extremo en `llama-server` (Multimodal + LAN + Thinking + Caché MoE + MTP)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Corridas completas con `--host 0.0.0.0`, `--threads 6 --threads-batch 6`, `--mmproj ... --no-mmproj-offload` y `--load-mode none` sobre cuatro peticiones reales (`REQ1` fría de 53 tok en español, `REQ2` resumen técnico de 1 294 tok, `REQ3` PNG rojo 64×64 vía base64 con detección correcta `"red"` / `"The image is a solid red color."` en todas las corridas, y `REQ4` Python `O(n log n)` en modo `enable_thinking: true`):

| Configuración en `llama-server` | VRAM libre tras REQ4 | MinAvailRAM / MaxRSS | REQ1 fría | REQ2 (`1 294` tok) | REQ4 Python + Thinking (`acept. MTP`) | Resultado |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `64K` `q8_0` (`fit 512`, `cram 2048`, `spec none`) | `471 MiB` | **`11,30 / 16,06 GiB`** | 54,73 / 32,82 | **552,78** / 32,03 | 79,28 / 33,88 (`—`) | Máximo *prefill* (`553 t/s`) y holgura RAM |
| `64K` `q8_0` (`fit 512`, `mc 2048/0.95`, `mtp n=1`) | `113 MiB` | `8,65 / 18,72 GiB` | 48,71 / 48,07 | 436,53 / 49,52 | 78,46 / 54,83 (`75,8 %`) | Port directo Windows; VRAM justa (`fit 512`) |
| `64K` `q8_0` (`fit 512`, `mc 2048/0.95`, `cram 2048`, `mtp n=1`) | `117 MiB` | `8,43 / 18,93 GiB` | 47,57 / 47,43 | 436,62 / 49,46 | 79,06 / 54,67 (`75,8 %`) | `cram 2048` viable si necesitas caché de diálogo |
| `64K` `q8_0` (`fit 512`, `mc 2048/0.95`, `mtp n=2`) | `115 MiB` | `8,63 / 18,75 GiB` | 48,69 / 45,90 | 434,06 / 50,68 | 78,16 / 56,43 (`68,7 %`) | `n=2` cede en `REQ1`/`REQ2` frente a `n=1` + `cs 0.90` |
| `64K` `q8_0` (`fit 512`, `mc 2048/0.90`, `mtp n=1`) | `114 MiB` | `8,56 / 18,71 GiB` | 45,98 / 49,20 | 431,22 / 55,22 | 75,54 / 55,84 (`77,7 %`) | `cs 0.90` suma **+5,7 t/s** en `REQ2` vs `0.95` |
| `64K` `q8_0` (`fit 768`, `mc 2048/0.90`, `mtp n=1`) | `403 MiB` | `8,24 / 19,01 GiB` | 48,02 / 50,22 | 430,30 / 53,81 | 78,79 / 54,75 (`80,2 %`) | `fit 768` asegura `~400 MiB` libres en VRAM |
| `64K` `q8_0` (`fit 768`, `mc 3072/0.90`, `mtp n=1`) | `483 MiB` | `7,10 / 20,08 GiB` | 45,87 / 50,30 | 432,12 / 56,36 | 77,72 / 58,38 (`82,4 %`) | Escala limpio +3,6 t/s con `7,1 GiB` libres |
| **`64K` `q8_0` (`fit 768`, `mc 4096/0.90`, `mtp n=1`)** | `383 MiB` | **`6,19 / 20,99 GiB`** | **44,29 / 53,17** | **437,06 / 57,82** | **79,78 / 59,99** (**`82,4 %`**) | **Recomendado mayor holgura RAM (`6,2 GiB`)** |
| `64K` `q8_0` (`fit 768`, `mc 4608/0.90`, `mtp n=1`) | `445 MiB` | `5,55 / 21,59 GiB` | 42,16 / 52,30 | 435,55 / 56,21 | 77,27 / 59,44 (`72,9 %`) | Intermedio sólido |
| `64K` `q8_0` (`fit 768`, `mc 5120/0.85`, `mtp n=1`) | `427 MiB` | `5,00 / 22,07 GiB` | 42,40 / 53,33 | 437,48 / 59,75 | 80,47 / 61,97 (`85,3 %`) | `cs 0.85` queda levemente detrás de `0.90` |
| **`64K` `q8_0` (`fit 768`, `mc 5120/0.90`, `mtp n=1`)** | **`427–571 MiB`** | **`4,84–5,05 / 22,06 GiB`** | **43,23 / 53,08** | **439,17 / 60,68** | **79,06 / 62,55** (**`81,5 %`**) | **Recomendado `64K` Turbo (`62,55 t/s`)** |
| `64K` `q8_0` (`fit 768`, `mc 5632/0.90`, `mtp n=1`) | `370 MiB` | `4,51 / 22,49 GiB` | 41,10 / 53,97 | 440,85 / 60,27 | 79,57 / 60,69 (`81,1 %`) | Empata sin superar a `mc 5120` |
| `64K` `q8_0` (`-cmoe`, `mc 6144/0.95`, `mtp n=1`) | `865 MiB` | `3,67 / 23,53 GiB` | 40,86 / 54,41 | 429,71 / 59,02 | 77,19 / 60,05 (`83,0 %`) | Descartado: baja de `4 GiB` RAM libres |
| `128K` `q8_0` (`fit 512`, `cram 2048`, `spec none`) | `365 MiB` | **`10,22 / 17,14 GiB`** | 57,15 / 33,71 | **534,76** / 33,39 | 79,86 / 33,54 (`—`) | Base `128K` máxima ingesta de prompt |
| `128K` `q8_0` (`fit 512`, `mc 1536/0.90`, `mtp n=1`) | `221 MiB` | `7,47 / 19,67 GiB` | 47,74 / 48,29 | 414,70 / 49,82 | 74,57 / 50,30 (`79,2 %`) | Ya supera `50 t/s` con `7,5 GiB` libres |
| `128K` `q8_0` (`fit 768`, `mc 2560/0.90`, `mtp n=1`) | `580 MiB` | `6,13 / 21,02 GiB` | 44,37 / 49,06 | 412,61 / 53,44 | 73,25 / 57,09 (`92,3 %`) | Excelente margen RAM + VRAM |
| **`128K` `q8_0` (`fit 768`, `mc 3584/0.90`, `mtp n=1`)** | `483 MiB` | **`5,17 / 21,94 GiB`** | **41,80 / 51,05** | **415,90 / 54,05** | **74,90 / 56,88** (**`84,8 %`**) | **Recomendado `128K` mayor holgura (`> 5 GiB`)** |
| **`128K` `q8_0` (`fit 768`, `mc 4096/0.90`, `mtp n=1`)** | **`439 MiB`** | **`4,66 / 22,41 GiB`** | **41,39 / 51,86** | **419,00 / 57,39** | **74,37 / 59,13** (**`85,2 %`**) | **Recomendado `128K` Turbo (`59,13 t/s`)** |
| `128K` `q8_0` (`fit 768`, `mc 4608/0.90`, `mtp n=1`) | `518 MiB` | `4,00 / 22,98 GiB` | 39,85 / 54,12 | 417,69 / 56,41 | 73,18 / 58,62 (`86,3 %`) | Justo en el borde de `4,00 GiB` libres |

### 2. Pruebas base de aislamiento en `llama-completion` (`1 283` tokens deterministas, sin MTP)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Resumen de aislamiento de CPU, planificador, modo de carga y caché MoE (`-fa on -b 2048 -ub 1024 -ctk q8_0 -ctv q8_0 --temp 0 --seed 42 --ignore-eos -no-cnv -n 127 --perf`):

| Prueba | Contexto | Estrategia CPU / Memoria / MoE | Libre VRAM | MinAvailRAM / MaxRSS | Prompt (t/s) | Gen (t/s) | Hallazgo |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `powersave-64K-mc2048-cs095` | 64K | `powersave`, `-t 6`, `none`, `mc 2048/0.95` | 495 MiB | `7,68 / 17,07 GiB` | 566,20 | 44,26 | Ya +33 % `pp` / +8 % `tg` sobre Windows |
| **`perf-64K-fit-mc2048-cs095`** | **64K** | **`performance`, `-t 6 -tb 6`, `none`, `mc 2048/0.95`** | **354 MiB** | **`7,75 / 16,93 GiB`** | **562,81** | **44,41** | **Mejor combinación CPU/hilos en `64K`** |
| `perf-64K-none-nomc` | 64K | `performance`, `-t 6`, `none`, sin caché MoE | 420 MiB | **`9,87 / 14,94 GiB`** | **591,15** | 33,56 | Máximo *prefill* puro en Linux |
| `perf-64K-mmap-mc2048-cs095` | 64K | `performance`, `-t 6`, **`mmap`**, `mc 2048/0.95` | 498 MiB | `24,49* / 19,99 GiB` | 244,55 | 34,57 | `mmap` pierde -57 % `pp` y -22 % `tg` vs `none` |
| `perf-64K-mc2048-pin05` | 64K | `--cpu-range 0-5 --cpu-strict 1` | 444 MiB | `10,78 / 16,63 GiB` | 523,20 | 43,12 | Fijar núcleos compite con hilos CUDA/sistema |
| `perf-64K-mc2048-poll0` | 64K | `--poll 0` (sin spin-wait) | 466 MiB | `10,41 / 16,92 GiB` | 554,27 | 40,93 | Latencia de despertar penaliza `tg` |
| `perf-64K-mc2048-poll100` | 64K | `--poll 100` (spin-wait agresivo) | 465 MiB | `11,03 / 16,70 GiB` | 535,25 | 41,15 | Quema CPU que necesitan CUDA/NVMe |
| `perf-64K-mc2048-t6-tb12` | 64K | `-t 6 -tb 12` (SMT en batch) | 466 MiB | `10,73 / 16,90 GiB` | 553,49 | 40,60 | SMT en batch empeora `tg` |
| `perf-64K-mc2048-t8-tb8` | 64K | `-t 8 -tb 8` | 430 MiB | `10,44 / 16,92 GiB` | 563,59 | 43,47 | `-t 6 -tb 6` sigue siendo el punto óptimo |
| `perf-64K-mc2560-cs090` | 64K | `fit 384`, `mc 2560`, **`cs 0.90`** | 261 MiB | `10,17 / 17,21 GiB` | 549,27 | **44,36** | `0.90` supera a `0.95` (`43,22`) y `1.00` (`40,55`) |
| `perf-64K-cmoe-mc6144-cs095` | 64K | `-cmoe`, `mc 6144`, `cs 0.95` | 847 MiB | `6,02 / 21,28 GiB` | 473,79 | 44,17 | Alto hit rate, pero menos `pp` que `--fit on` |
| `perf-128K-mc1536-cs095` | 128K | `fit 384`, `mc 1536`, `cs 0.95` | 275 MiB | `10,32 / 17,10 GiB` | **560,03** | 39,43 | Base `128K` con holgura sobrada |
| **`perf-128K-mc2048-cs095`** | **128K** | **`fit 384`, `mc 2048`, `cs 0.95`** | **225 MiB** | **`9,83 / 17,55 GiB`** | **547,59** | **42,02** | **+39 % `tg` sin MTP vs Windows `128K` (`30,26`)** |
