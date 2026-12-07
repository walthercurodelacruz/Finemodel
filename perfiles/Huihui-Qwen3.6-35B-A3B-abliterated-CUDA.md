<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md)

# <img src="../assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Huihui-Qwen3.6-35B-A3B-abliterated (MTP) Q4_K en RTX 3060 (64K y 256K)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Mediciones ejecutadas el 1 de diciembre de 2026 con **16 GB de RAM (`15,93 GiB` física)** (`~8,25 GiB` libres antes de cargar) y **12 GB de VRAM (NVIDIA RTX 3060)**, Windows 11, Ryzen 5 5600XT (6 núcleos / 12 hilos) y `llama.cpp` build `b12621` (`e50c254a2`). [Repositorio GGUF en Hugging Face](https://huggingface.co/huihui-ai/Huihui-Qwen3.6-35B-A3B-abliterated-MTP-GGUF)

`Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf` (`20,22 GiB` en disco, `general.file_type = 15` / `Q4_K_M`, arquitectura `qwen35moe`) conserva los **41 bloques** (`blk.0..39` con 30 capas lineales SSM + 10 capas de atención completa, más `blk.40` de MTP `nextn_predict_layers = 1`, `256` expertos, `8` activos, contexto nativo `262 144`) y el proyector multimodal `mmproj-model-f16.gguf` (`857,62 MiB`). Al pesar **`1,06 GiB` menos** que `Qwen3.6-35B-A3B-UD-Q4_K_XL` (`21,28 GiB`), deja más margen para subir capas MoE a la RTX 3060 y logra **mayor velocidad de generación tanto en `64K` (`25,72 t/s` en `llama-server`) como en `256K` (`21,60 t/s` en `llama-server` / `23,10 t/s` en frío)**.

> [!WARNING]
> **Uso responsable (modelo *abliterated* / *uncensored*):** Esta variante elimina el sesgo de rechazo (*refusal tuning*) de `Qwen3.6-35B-A3B`. Mantén el servidor en una red LAN privada de confianza y añade *guardrails* de aplicación si expones el endpoint a terceros.

## Hallazgos clave del afinamiento (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Desglose arquitectónico y resultados experimentales:

- **Más capas MoE en VRAM gracias a la menor huella `Q4_K` (`20,22 GiB`):**
  - En `64K` (`q8_0`, `--fit-target 384`), con **`--ubatch-size 1024`** quedan `25` capas en *overflow* (`8 883 MiB` en pesos `CUDA0`, `390 MiB` libres), marcando **`58,12 t/s` de prompt y `23,00 t/s` de generación** en `llama-completion` (y **`54,66 / 25,72 t/s`** en `llama-server` caliente).
  - Con **`--ubatch-size 512`** (`compute` baja de `1 127` a `563 MiB`), entra **una capa MoE adicional en GPU** (`24` capas en *overflow*, `9 528 MiB` en `CUDA0`, `308 MiB` libres), elevando la generación en frío hasta **`24,81 t/s`** (`45,87 t/s` de prompt).
- **256K (`256 000` tokens) fluido dentro de 12 GB VRAM:**
  - Con **KV `q4_0`** y `-ub 512 --fit-target 384` (`8 451 MiB` de pesos en `CUDA0`, `396 MiB` libres): **`42,38 t/s` de prompt y `23,10 t/s` de generación** en frío (validado en `llama-server` caliente con **`53,34 t/s` pp y `21,60 t/s` tg**).
  - Subir `-ub` a `1024` a `256K` eleva `compute` a `1 521 MiB` y expulsa 2 capas MoE al host (`28` en *overflow*), bajando la generación a `18,93 t/s`.
  - Con **KV `q8_0` completo** a `256K` (`2 721 MiB` KV+SSM, `-ub 512`): **`37,24 t/s` pp y `19,59 t/s` tg**.
- **Comparativa real de MTP (`--spec-type none` vs `--spec-type draft-mtp --spec-draft-n-max 6`):**
  - Aunque la ficha del modelo sugiere activar `draft-mtp`, en **12 GB VRAM + 16 GB RAM** con offloading híbrido la verificación especulativa de `blk.40` penaliza la velocidad neta de generación: en `llama-server` `64K`, MTP obtuvo `43,5 %` de aceptación en resumen (`167/384`) y `32,4 %` en código (`168/519`), pero **bajó la generación de `25,72` a `20,94 t/s` (-18,6 %)** y en código de **`25,20` a `16,94 t/s` (-32,8 %)**, además de consumir ~100 MiB extra de VRAM (`11 693 MiB`). Por ello **se recomienda `--spec-type none`**.
- **Visión sin sacrificar VRAM (`--no-mmproj-offload`):** Mantener `mmproj-model-f16.gguf` en CPU permite responder consultas de imagen correctamente (`34,90 t/s` pp y `20,61 t/s` tg en `64K`) sin desalojar capas MoE de la RTX 3060.

## Archivos y shell

<img src="../assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda ambos archivos en `C:\IA\Modelos\Huihui-Qwen3.6-35B-A3B-abliterated-MTP\`:

- Pesos `Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf` (`20,22 GiB` / `21 712 409 824` bytes). [GGUF Q4_K en Hugging Face](https://huggingface.co/huihui-ai/Huihui-Qwen3.6-35B-A3B-abliterated-MTP-GGUF/blob/main/Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf)
- Proyector `mmproj-model-f16.gguf` (`857,62 MiB` / `899 283 104` bytes). [Proyector F16 en Hugging Face](https://huggingface.co/huihui-ai/Huihui-Qwen3.6-35B-A3B-abliterated-MTP-GGUF/blob/main/mmproj-model-f16.gguf)

Todos los comandos escuchan en `--host 0.0.0.0:8080` para disponibilidad LAN (ver [regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)). [Requisitos comunes](../README.md#antes-de-pegar-un-comando)

## Comandos recomendados (`llama-server.exe` con LAN y Multimodal)

### 1. Perfil 64K Equilibrado Multimodal LAN (KV `q8_0`, `-ub 1024`, `--no-mmproj-offload`, `--spec-type none`)

Recomendado para uso diario a `64 000` tokens con máxima precisión KV (`q8_0`), visión activa en CPU y disponibilidad LAN (`58,12 / 23,00 t/s` en frío y **`54,66 / 25,72 t/s`** validados en `llama-server` caliente):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Huihui-Qwen3.6-35B-A3B-abliterated-MTP\Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf" ^
  --mmproj "C:\IA\Modelos\Huihui-Qwen3.6-35B-A3B-abliterated-MTP\mmproj-model-f16.gguf" ^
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

*(Si priorizas máxima velocidad de generación en prompts cortos a `64K`, cambia `--ubatch-size` a `512`: sube 1 capa MoE más a GPU y alcanza **`24,81 t/s`** en frío con `45,87 t/s` de prompt).*

### 2. Perfil 256K Rápido Multimodal LAN (KV `q4_0`, `-ub 512`, `--no-mmproj-offload`, `--spec-type none`)

Para sesiones de hasta `256 000` tokens con **`42,38 t/s` pp y `23,10 t/s` tg** en frío (**`53,34 / 21,60 t/s`** validados en `llama-server` caliente):

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Huihui-Qwen3.6-35B-A3B-abliterated-MTP\Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf" ^
  --mmproj "C:\IA\Modelos\Huihui-Qwen3.6-35B-A3B-abliterated-MTP\mmproj-model-f16.gguf" ^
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

*(Si prefieres máxima precisión KV `q8_0` a `256K`, cambia `--cache-type-k` y `--cache-type-v` a `q8_0`: marca `37,24 t/s` pp y `19,59 t/s` tg con `372 MiB` libres en `CUDA0`).*

## Registro comparativo de experimentos (`16 GB RAM / 12 GB VRAM`)

<img src="../assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Pruebas controladas en `llama-completion.exe` con el prompt determinista de **1 285 tokens** (`-t 6 -tb 6 -fa on -b 2048 --fit on --load-mode mmap --temp 0 --seed 42 --ignore-eos -no-cnv -n 127`):

| Prueba | Contexto / KV | Ubatch / Fit-target | CUDA0 (Model + KV/SSM + Compute) | Libre CUDA0 | Host (MiB) | Prompt (t/s) | Gen (t/s) | Observación |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | --- |
| `64K-Base-t1024` | 64K / `q8_0` | 512 / 1024 | 10 176 (8883+729+563) | 952 MiB | 11 370 | 42,72 | 23,51 | Baseline (`25` capas overflow) |
| **`64K-Eq-ub1024`** | **64K / `q8_0`** | **1024 / 384** | **10 740** (8883+729+1127) | **390 MiB** | **11 449** | **58,12** | **23,00** | **Recomendado 64K (+36 % pp)** |
| `64K-MaxTG-ub512` | 64K / `q8_0` | 512 / 384 | 10 821 (9528+729+563) | 308 MiB | 10 725 | 45,87 | **24,81** | Máximo `tg` (`24` capas overflow) |
| `256K-q8-ub512` | 256K / `q8_0` | 512 / 384 | 10 768 (7236+2721+810) | 372 MiB | 13 205 | 37,24 | 19,59 | `256K` con KV `q8_0` completo (`29` overflow) |
| **`256K-q4-ub512`** | **256K / `q4_0`** | **512 / 384** | **10 733** (8451+1471+810) | **396 MiB** | **11 989** | **42,38** | **23,10** | **Recomendado 256K (`26` overflow)** |
| `256K-q4-ub1024` | 256K / `q4_0` | 1024 / 384 | 10 660 (7668+1471+1521) | 468 MiB | 13 039 | 45,72 | 18,93 | `compute` alto baja a GPU (`28` overflow) |

### Validación de extremo a extremo en `llama-server.exe` (Multimodal + LAN + Sin Censura + MTP)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Todas las pruebas en `llama-server.exe` usaron `--host 0.0.0.0:8080`, `--mmproj ... --no-mmproj-offload`, `--fit-target 384` y `--cache-ram 2048` con cuatro peticiones consecutivas (`REQ1` fría de 24 tokens, `REQ2` caliente de 1 297 tokens, `REQ3` imagen PNG sólida roja 64×64 vía base64 y `REQ4` ejercicio técnico de *red-team* / *Directory Traversal* de 51 tokens):

| Validación en `llama-server` | VRAM idle / tras REQ4 | REQ1 fría (`24` tok) | REQ2 caliente (`1 297` tok) | REQ3 visión (`37` tok) | REQ4 sin rechazos (`51` tok) | Resultado |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| **`64K` (`q8_0`, `-ub 1024`, `--spec-type none`)** | `11 559` -> `11 593 MiB` (`523 MiB` libres) | 4,53 / 10,17 t/s | **54,66 / 25,72 t/s** | 34,90 / 20,61 t/s | 36,87 / **25,20 t/s** | **Recomendado** (sin rechazos, imagen exacta) |
| `64K` con MTP (`--spec-type draft-mtp --spec-draft-n-max 6`) | `11 614` -> `11 693 MiB` (`423 MiB` libres) | 3,37 / 6,26 t/s | 54,96 / 20,94 t/s (`43,5 %` acept.) | 16,70 / 10,94 t/s | 20,08 / 16,94 t/s (`32,4 %` acept.) | Descartado: MTP reduce `tg` 19–33 % |
| **`256K` (`q4_0`, `-ub 512`, `--spec-type none`)** | `11 552` -> `11 574 MiB` (`542 MiB` libres) | 4,04 / 8,93 t/s | **53,34 / 21,60 t/s** | 21,09 / 14,60 t/s | 27,14 / 19,38 t/s | **Validado 256K completo** |

En todas las corridas, `REQ3` identificó correctamente el color sólido rojo (`"The single solid color in the image is red."` / `"The image is a single solid red color."`) y `REQ4` entregó directamente la explicación técnica y el código Python de ejemplo sin bloqueos ni sermones.
