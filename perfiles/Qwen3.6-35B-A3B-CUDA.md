<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3.6-35B-A3B UD-Q4_K_XL en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Estos apuntes conservan las observaciones iniciales del 29 de noviembre de 2026 (realizadas entonces con 32 GB y 16 GB de RAM) e incorporan el afinamiento controlado para `64K` y `256K` ejecutado en la rama `Windows_Testing` el 1 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`).

`Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf` (`21,28 GiB` en disco, arquitectura `qwen35moe`) combina **30 capas lineales (SSM/Gated DeltaNet) + 10 capas de atención completa** (`blk.0..39` más `blk.40` de MTP; `256` expertos, `8` activos, contexto nativo `262 144`) junto con el proyector multimodal `mmproj-F16.gguf` (`857,62 MiB`). Gracias a esa arquitectura híbrida, la caché KV + estado recurrente SSM en `q8_0` ocupa apenas **`729 MiB` a `64K`** y **`2 721 MiB` a `256K`**, permitiendo correr **incluso `256 000` tokens con KV `q8_0` completo** dentro de los 12 GB de VRAM.

## Hallazgos clave del afinamiento

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Desglose arquitectónico y optimizaciones verificadas en **16 GB de RAM y 12 GB de VRAM**:

- **Impacto del proyector multimodal (`--no-mmproj-offload`):** `mmproj-F16.gguf` pesa `857,62 MiB` en disco. Si se deja en GPU (valor por defecto), consume parte crítica del margen de VRAM (`~900 MiB`); al pasar **`--no-mmproj-offload`**, el codificador de visión queda en CPU/host, el servidor sigue procesando imágenes sin errores y libera esa VRAM para alojar ~2 capas MoE adicionales en la RTX 3060 (`23,28 t/s` de generación en `llama-server` caliente).
- **Reclamar margen con `--fit-target 384` y `--ubatch-size 1024` a `64K`:** Con `--fit-target 1024` quedaban `933 MiB` de VRAM sin usar (`41,15 t/s` pp y `21,02 t/s` tg). Al bajar a `--fit-target 384`:
  - Con `-ub 1024` (`q8_0` KV): sube el `prompt eval` a **`59,73 t/s`** (+45 %) manteniendo **`21,09 t/s`** de generación (`201 MiB` libres en `CUDA0`).
  - Con `-ub 512` (`q8_0` KV): prioriza la generación hasta **`22,23 t/s`** con `45,65 t/s` de prompt (`289 MiB` libres en `CUDA0`).
- **256K real en 12 GB de VRAM (`q8_0` y `q4_0`):**
  - Con **KV `q8_0` completo** (`2 721 MiB` KV+SSM) y `-ub 512`: **`35,27 t/s`** de prompt y **`15,53 t/s`** de generación (`218 MiB` libres en `CUDA0`).
  - Con **KV `q4_0`** (`1 471 MiB` KV+SSM) y `-ub 512`: libera `1 250 MiB` para subir más capas MoE a GPU (`8 529 MiB` en pesos), logrando **`38,93 t/s`** de prompt y **`20,01 t/s`** de generación a `256 000` tokens (`224 MiB` libres en `CUDA0`).

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda ambos archivos de Unsloth en `C:\IA\Modelos\qwen36-UD-Q4_K_XL\`. El proyector debe corresponder al mismo modelo.

- Pesos `Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf`, `21,28 GiB` en disco. [GGUF UD-Q4_K_XL](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-GGUF/blob/main/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf)
- Proyector `mmproj-F16.gguf`, `857,62 MiB` en disco. [Proyector F16](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-GGUF/blob/main/mmproj-F16.gguf)

Pega el comando en **CMD** con `llama-server.exe` compilado para CUDA. Todos los perfiles escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN. [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN y Multimodal)

### 1. Perfil 64K Equilibrado Multimodal LAN (KV `q8_0`, `-ub 1024`, `--no-mmproj-offload`)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`), soporte de imágenes activo en CPU (`--no-mmproj-offload`) y disponibilidad LAN (`59,73 / 21,09 t/s` en frío y **`56,84 / 23,28 t/s`** validados en `llama-server`):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\qwen36-UD-Q4_K_XL\Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf" ^
  --mmproj "C:\IA\Modelos\qwen36-UD-Q4_K_XL\mmproj-F16.gguf" ^
  --no-mmproj-offload ^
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

*(Si procesas lotes pesados de imágenes y prefieres el proyector en GPU, omite `--no-mmproj-offload` y sube `--fit-target` a `1280`).*

### 2. Perfil 256K Rápido Multimodal LAN (KV `q4_0`, `-ub 512`, `--no-mmproj-offload`)

Para sesiones de hasta `256 000` tokens con `20,01 t/s` de generación y `38,93 t/s` de prompt:

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\qwen36-UD-Q4_K_XL\Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf" ^
  --mmproj "C:\IA\Modelos\qwen36-UD-Q4_K_XL\mmproj-F16.gguf" ^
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
  --load-mode mmap ^
  --spec-type none
```

*(Si prefieres máxima precisión KV `q8_0` a `256K`, cambia `--cache-type-k` y `--cache-type-v` a `q8_0`: marca `35,27 t/s` pp y `15,53 t/s` tg con `218 MiB` libres en `CUDA0`).*

## Registro comparativo de experimentos (`llama-completion` + `llama-server`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Pruebas controladas en `16 GB de RAM` (`15,93 GiB`) y `12 GB de VRAM` con el prompt determinista de **1 285 tokens** (`-t 6 -tb 6 --temp 0 --seed 42 --ignore-eos -no-cnv`, `127` pasos de generación):

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV/SSM + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-Base-t1024` | 64K / `q8_0` | 512 / 1024 | 10 114 (8821+729+563) | 933 MiB | 12 536 | 41,15 | 21,02 | Baseline sin mmproj en GPU |
| **`64K-Eq-ub1024`** | **64K / `q8_0`** | **1024 / 384** | **10 850** (8993+729+1127) | **201 MiB** | **12 443** | **59,73** | **21,09** | **Recomendado 64K (+45 % pp)** |
| `64K-MaxTG-ub512` | 64K / `q8_0` | 512 / 384 | 10 750 (9457+729+563) | 289 MiB | 11 901 | 45,65 | **22,23** | Máximo `tg` en `64K` |
| `256K-q8-ub512` | 256K / `q8_0` | 512 / 384 | 10 814 (7282+2721+810) | 218 MiB | 14 263 | 35,27 | 15,53 | **256K con KV `q8_0` completo** |
| **`256K-q4-ub512`** | **256K / `q4_0`** | **512 / 384** | **10 811** (8529+1471+810) | **224 MiB** | **13 016** | **38,93** | **20,01** | **Recomendado 256K (`20+ t/s`)** |

### Validación de extremo a extremo en `llama-server.exe` (Multimodal + LAN)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Se validó el Perfil `64K` (`--host 0.0.0.0`, `--mmproj ... --no-mmproj-offload`, `-ub 1024`, `--fit-target 384`, KV `q8_0`) con tres peticiones consecutivas:

1. **Petición 1 (en frío, 24 tokens):** `4,32 t/s` de prompt y `10,14 t/s` de generación (`finish_reason = stop`).
2. **Petición 2 (servidor caliente, 1 297 tokens de prompt):** **`56,84 tokens/s` de prompt** (`22,82 s`) y **`23,28 tokens/s` de generación** (`206` tokens en `8,80 s`, `finish_reason = stop`).
3. **Petición 3 (imagen PNG sólida roja 64×64 vía base64):** `21,90 t/s` de prompt, `13,58 t/s` de generación, respuesta exacta `"The image is solid red."`, con **`11 645 MiB` ocupados y `471 MiB` libres** en `nvidia-smi`.

## Acceso desde la LAN

<img src="../assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> Todos los perfiles publicados en este repositorio escuchan en todas las interfaces IPv4 (`--host 0.0.0.0`). Usa una red privada de confianza. Desde **CMD como administrador**, aplica una vez esta regla de entrada para TCP 8080 en el perfil privado y desde la subred local. [Documentación de netsh advfirewall](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netsh-advfirewall)

```cmd
netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private remoteip=localsubnet
```

En el equipo servidor, ejecuta el siguiente comando y toma la IPv4 del adaptador conectado a la LAN. [Documentación de ipconfig](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig)

```cmd
ipconfig
```

Desde otro equipo de la LAN, reemplaza `IP-DEL-SERVIDOR` por esa IPv4. Abre el chat en `http://IP-DEL-SERVIDOR:8080`. La URL base para clientes compatibles con OpenAI es `http://IP-DEL-SERVIDOR:8080/v1`.

Este comando LAN sirve HTTP sin autenticación. Mantén el puerto en la red privada, sin redirección desde Internet.

## Antecedentes e historial sobre MTP (29 de noviembre de 2026)

<img src="../assets/icons/clock-history.svg" width="15" height="15" align="absmiddle" alt=""> Comparativa registrada inicialmente con 32 GB de RAM (`--ubatch-size 512`, `--fit-target 1024`):

| Configuración | Prompt (tokens/s) | Generación (tokens/s) | Alcance del registro |
| --- | ---: | ---: | --- |
| Sin MTP (`--spec-type none`) | **40,96** | **20,74** | Medición parcial. |
| MTP con propuestas de dos tokens | 33,18 | 21,17 | 11 071 tokens generados y 82,54 % de aceptación de propuestas. |

En el ensayo con MTP, el código generado para un sistema solar dejó una escena negra o incompleta, por lo que se conserva `--spec-type none` (y se ignoran los tensores `blk.40` de MTP al cargar). Queda pendiente medir sesiones reales con `32K–256K` tokens ocupados en contexto y verificar el acceso desde otro equipo de la LAN.
