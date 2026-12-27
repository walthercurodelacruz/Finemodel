<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Ver versión Windows 11](Qwen4-35B-A3B-CUDA.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen4-35B-A3B UD-Q4_K_XL en RTX 3060 — Ubuntu 26.04 LTS (128K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones verificadas el 6 de diciembre de 2026 a **`128K` de contexto (`--ctx-size 128000`)** en **Ubuntu 26.04.1 LTS** (`resolute`, kernel `7.0.0-44-generic`, Wayland), **NVIDIA RTX 3060 12 GB sobre PCIe 3.0 x16** (`nvidia-driver-620-open` `620.73.04`, CUDA 13.5), **32 GB de RAM (`30,27 GiB` visibles por el kernel)** manteniendo **`>= 4 GiB` libres**, **AMD Ryzen 5 5600XT (6 núcleos / 12 hilos)** con gobernador **`performance`** (`amd-pstate-epp`, techo nominal `3,70 GHz`, `boost=0`) y `llama.cpp` **`b13035`** (`8e821c7292`) compilado nativamente (`GNU 15.2.0`, `GGML_NATIVE=ON`, `SM_86`, `GGML_CUDA_FA=ON`, `GGML_CUDA_GRAPHS=ON`, `GGML_CPU_REPACK=ON`). [Repositorio GGUF en Hugging Face](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

Sobre el mismo hardware que en Windows 11, Ubuntu 26.04 LTS elimina la sobrecarga de VRAM de WDDM y libera ~`3–4 GiB` adicionales de RAM base del sistema (sin necesidad de depender de paginación adicional, frente a los **32 GB de archivo de paginación** usados en Windows 11). Eso permite escalar la **caché GPU de expertos calientes** a **`--moe-cache-mib 4096` en `128K`** con **`--fit-target 768`**, **`--moe-cache-cpu-share 0.90`** y **MTP de 1 token (`draft-mtp n=1`)**, llevando a `Qwen4-35B-A3B-UD-Q4_K_XL` hasta **`57,39–59,13 t/s` a `128K` `q8_0`** (`419,00 t/s` de prompt) en `llama-server` con visión activa (`mmproj-F16`), **`4,66 GiB` de RAM libres** y **`439 MiB` de VRAM libres**.

## Comparativa directa: Windows 11 vs Ubuntu 26.04 LTS (`128K`, mismo PC)

| Perfil `128K` en `llama-server` (`KV q8_0`, Multimodal + LAN) | Windows 11 (`32 GB` paginación) | Ubuntu 26.04 LTS (`b13035`, `performance`) | Ganancia en Linux vs `b12977` |
| --- | :---: | :---: | :---: |
| **`128K` Turbo MoE+MTP** | `357,02 pp` / **`38,63–44,13 tg`** en `b12977` *(actualizado en `9835ebd` a **`387,17 pp`** / **`46,03–49,61 tg`**, picos **`55,62 tg`** con Clang `znver3` + `dio`)* | **`419,00 pp`** / **`57,39–59,13 tg`** (`4,66 GiB` RAM, `439 MiB` VRAM) | **+17,4 % `pp` / +34,0 % a +48,6 % `tg`** *(vs `b12977`)* |
| **`128K` Base sin MTP ni caché MoE** | `492,59 pp` / `29,19–30,21 tg` (`8,35 GiB` RAM) | **`534,76 pp`** / **`33,39–33,71 tg`** (`10,22 GiB` RAM) | **+8,6 % `pp` / +11,6 % `tg` / +1,9 GiB RAM** |

## Hallazgos clave del afinamiento en Linux (`128K` · `32 GB RAM / 12 GB VRAM / PCIe 3.0 x16`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Cinco pilares técnicos verificados a **`128K`** manteniendo `--threads 6 --threads-batch 6` y `>= 4 GiB` libres para el sistema:

1. **Caché MoE masiva bajo `--fit on --fit-target 768` (`4096 MiB` en `128K`):** En Ubuntu `--fit on --fit-target 768` intercambia capas MoE fijas en VRAM por una caché dinámica de `4 096 MiB` de expertos calientes que acelera todas las capas en CPU, reservando automáticamente espacio suficiente para la cabeza MTP (`blk.40`) y Wayland (`439 MiB` de VRAM libres tras `REQ4`). *(Bajar `--fit-target` a `384` con cachés altas o usar `--n-cpu-moe` fijo sin dejar holgura para `blk.40` provoca OOM al inicializar o ejecutar MTP).*
2. **`--moe-cache-cpu-share 0.90` optimiza PCIe 3.0:** Usar `0.90` calienta los expertos frecuentes sin saturar el bus PCIe 3.0 ni congelar prematuramente la caché (como ocurre con `1.00`), maximizando el rendimiento sostenido en `128K`.
3. **`--load-mode none` + compilación nativa (`GGML_NATIVE=ON`, `SM_86`):** En Linux `--load-mode none` supera ampliamente a `--load-mode mmap`, aprovechando `GGML_CPU_REPACK` en RAM contigua mientras mantiene la tabla Engram PLE (`10,73 GiB`) en lectura diferida desde el NVMe (`ext4`).
4. **Planificador Linux nativo + gobernador `performance` (`-t 6 -tb 6`, `--poll 50` por defecto):** Fijar `cpupower frequency-set -g performance` activa gobernador y EPP en `performance` para evitar caídas a `~2,9 GHz` entre ráfagas (manteniendo el Ryzen 5 5600XT pegado a su techo nominal de `~3,70 GHz` con `boost=0`).
5. **MTP de 1 token (`--spec-type draft-mtp --spec-draft-n-max 1 --spec-draft-n-ubatch 64`):** Logra **`79,2–92,3 %` de aceptación** en las corridas `128K` y eleva la generación hasta **`57,39–59,13 t/s` en `128K` `q8_0`** (con `mc 4096`, `85,2 %` de aceptación).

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

## Comando recomendado (`llama-server` a `128K` con LAN, Multimodal, Caché MoE y MTP)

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

*(Para compartir este servidor simultáneamente con **Claude Code Desktop** — incluyendo *skills* y `ToolSearch` sin error `500` — y **VS Code + Continue**, añade `--chat-template-file "/ruta/a/Finemodel/Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja" --alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`. Si quieres superar **`5,17 GiB` libres** en `128K`, cambia `--moe-cache-mib 4096` por `3584`: mantiene **`54,05–56,88 t/s`** con `483 MiB` VRAM libres. Sin MTP ni caché MoE a `128K` `q8_0`, usando `--fit-target 512 --spec-type none --cache-ram 2048`, alcanza **`534,76 t/s`** de prompt y `33,39–33,71 t/s` de generación con **`10,22 GiB` libres**).*

## Registro comparativo de experimentos (`Ubuntu 26.04 LTS`, `performance`, `--threads 6`)

### 1. Validación de extremo a extremo en `llama-server` (Multimodal + LAN + Thinking + Caché MoE + MTP)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Corridas completas con `--host 0.0.0.0`, `--threads 6 --threads-batch 6`, `--mmproj ... --no-mmproj-offload` y `--load-mode none` sobre cuatro peticiones reales (`REQ1` fría de 53 tok en español, `REQ2` resumen técnico de 1 294 tok, `REQ3` PNG rojo 64×64 vía base64 con detección correcta `"red"` / `"The image is a solid red color."` en todas las corridas, y `REQ4` Python `O(n log n)` en modo `enable_thinking: true`):

| Configuración en `llama-server` | VRAM libre tras REQ4 | MinAvailRAM / MaxRSS | REQ1 fría | REQ2 (`1 294` tok) | REQ4 Python + Thinking (`acept. MTP`) | Resultado |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `128K` `q8_0` (`fit 512`, `cram 2048`, `spec none`) | `365 MiB` | **`10,22 / 17,14 GiB`** | 57,15 / 33,71 | **534,76** / 33,39 | 79,86 / 33,54 (`—`) | Base `128K` máxima ingesta de prompt |
| `128K` `q8_0` (`fit 512`, `mc 1536/0.90`, `mtp n=1`) | `221 MiB` | `7,47 / 19,67 GiB` | 47,74 / 48,29 | 414,70 / 49,82 | 74,57 / 50,30 (`79,2 %`) | Ya supera `50 t/s` con `7,5 GiB` libres |
| `128K` `q8_0` (`fit 768`, `mc 2560/0.90`, `mtp n=1`) | `580 MiB` | `6,13 / 21,02 GiB` | 44,37 / 49,06 | 412,61 / 53,44 | 73,25 / 57,09 (`92,3 %`) | Excelente margen RAM + VRAM |
| **`128K` `q8_0` (`fit 768`, `mc 3584/0.90`, `mtp n=1`)** | `483 MiB` | **`5,17 / 21,94 GiB`** | **41,80 / 51,05** | **415,90 / 54,05** | **74,90 / 56,88** (**`84,8 %`**) | **Recomendado `128K` mayor holgura (`> 5 GiB`)** |
| **`128K` `q8_0` (`fit 768`, `mc 4096/0.90`, `mtp n=1`)** | **`439 MiB`** | **`4,66 / 22,41 GiB`** | **41,39 / 51,86** | **419,00 / 57,39** | **74,37 / 59,13** (**`85,2 %`**) | **Recomendado `128K` Turbo (`59,13 t/s`)** |
| `128K` `q8_0` (`fit 768`, `mc 4608/0.90`, `mtp n=1`) | `518 MiB` | `4,00 / 22,98 GiB` | 39,85 / 54,12 | 417,69 / 56,41 | 73,18 / 58,62 (`86,3 %`) | Justo en el borde de `4,00 GiB` libres |

### 2. Pruebas base de aislamiento en `llama-completion` a `128K` (`1 283` tokens deterministas, sin MTP)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Resumen de pruebas base en `128K` (`-fa on -b 2048 -ub 1024 -ctk q8_0 -ctv q8_0 --temp 0 --seed 42 --ignore-eos -no-cnv -n 127 --perf`):

| Prueba | Contexto | Estrategia CPU / Memoria / MoE | Libre VRAM | MinAvailRAM / MaxRSS | Prompt (t/s) | Gen (t/s) | Hallazgo |
| --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `perf-128K-mc1536-cs095` | 128K | `fit 384`, `mc 1536`, `cs 0.95` | 275 MiB | `10,32 / 17,10 GiB` | **560,03** | 39,43 | Base `128K` con holgura sobrada |
| **`perf-128K-mc2048-cs095`** | **128K** | **`fit 384`, `mc 2048`, `cs 0.95`** | **225 MiB** | **`9,83 / 17,55 GiB`** | **547,59** | **42,02** | **+39 % `tg` sin MTP vs Windows `128K` (`30,26`)** |
