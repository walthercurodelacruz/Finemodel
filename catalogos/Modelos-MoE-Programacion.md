<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Catálogo Oficial MoE](Modelos-MoE.md) · [Catálogo MoE Sin Censura](Modelos-MoE-Uncensored.md)

# <img src="../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Mejores modelos MoE para programar (3B–30B)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Guía especializada de programación (`3B–30B` MoE):** Selección técnica actualizada orientada a generación de código, *Fill-in-the-Middle (FIM)*, depuración, *tool-calling* y agentes locales en `llama.cpp` CUDA sobre **16 GB de RAM y 12 GB de VRAM (RTX 3060)** con objetivo de contexto **`64K–256K`**.

## Realidad del rango `3B–30B` en MoE para código

En arquitecturas **Mixture-of-Experts (MoE)**, el tamaño en disco/VRAM depende de los **parámetros totales**, mientras que la velocidad de cálculo por token depende de los **parámetros activos** y del ancho de banda de memoria:

- **De `3B` a `10B` totales (ultraligeros / 100 % VRAM):** existen pocos MoE nativos dedicados exclusivamente a código; destacan micro-MoEs destilados (`Phi-tiny-MoE` `3,8B`) y modelos híbridos modernos pensados para agentes, *FIM* y *tool-calling* en borde (`Granite-4.0-H-Tiny` `7B` y `LFM2.5-8B-A1B` `8,3B`). Entran completos en **12 GB de VRAM** sin desbordar a RAM.
- **De `14B` a `17B` totales (compactos rápidos):** punto dulce para **entrar completo (o casi completo) en 12 GB VRAM** manteniendo `64K–128K` de contexto (`DeepSeek-Coder-V2-Lite` `16B`, `Ring-mini-2.0` `16,8B`).
- **De `20B` a `30B` totales (nivel agente / ingeniería multi-archivo):** aquí viven los mejores MoE locales para programación real en `64K–256K` (`Qwen3-Coder-30B-A3B`, `GLM-4.7-Flash`, `Nemotron-3-Nano-30B-A3B`, `Gemma 4 26B-A4B`, `LFM2.5-24B-A2B`, `Inkling-2-Mini`, `GPT-OSS-20B`). Con 12 GB de VRAM operan en modo híbrido GPU+CPU (`mmap` preferiblemente desde **SSD NVMe**; en HDD SATA la paginación reduce el throughput).

---

## Tabla comparativa general (`3B–30B` MoE para programar)

| Modelo MoE | Total / Activos | Arquitectura / Atención | Contexto nativo | Fortaleza principal en código | Encaje en `16 GB RAM / 12 GB VRAM` | Repositorio GGUF recomendado | Estado en Finemodel |
| --- | --- | --- | ---: | --- | --- | --- | --- |
| **Phi-tiny-MoE-instruct** | ~3,8B / ~1,1B | SlimMoE Transformer (16 exp, top-2) | 4K | Autocompletado y scripts breves | Cabe 100 % en VRAM (`<3 GiB` Q4); revisar soporte `phimoe` en `llama.cpp` | `tripathyShaswata/Phi-tiny-MoE-instruct-GGUF` | Contexto `<64K` |
| **Granite-4.0-H-Tiny** | ~7B / ~1B | Híbrida Mamba-2 + Atención | 128K | **FIM nativo + *tool-calling* empresarial** | Cabe 100 % en VRAM con amplio margen para `64K–128K` | `ibm-granite/granite-4.0-h-tiny-GGUF` / `unsloth` | Candidato prioritario `<10B` |
| **Phi-mini-MoE-instruct** | ~7,6B / ~2,4B | SlimMoE Transformer | 4K | Lógica corta y scripts | Cabe 100 % en VRAM; limitado por ventana `4K` | `gabriellarson/Phi-mini-MoE-instruct-GGUF` | Contexto `<64K` |
| **OLMoE-1B-7B** | 7B / 1B | Transformer MoE estándar | 4K | Investigación abierta y sintaxis básica | Cabe 100 % en VRAM (`~4,5 GiB` Q4) | `allenai/OLMoE-1B-7B-0924-Instruct-GGUF` | Fuera de rango `<64K` |
| **LFM2.5-8B-A1B** | ~8,3B / ~1,5B | Híbrida ShortConv + 6 GQA | 128K–131K | **Agentes rápidos y llamadas a herramientas** | Cabe 100 % en VRAM incluso a `64K–128K` | `LiquidAI/LFM2.5-8B-A1B-GGUF` | Candidato prioritario `<10B` |
| **DeepSeek-Coder-V2-Lite** | 16B / 2,4B | **MLA** + DeepSeekMoE | 128K | **FIM en 300+ lenguajes, generación clásica rápida** | En `Q4_K_M` entra completo o casi completo en `12 GB VRAM` a `64K` | `bartowski/DeepSeek-Coder-V2-Lite-Instruct-GGUF` | Candidato prioritario `16B` |
| **Ring-mini-2.0** | ~16,8B / 1,4B | `BailingMoeV2` (1/32 activo + MTP) | 32K (`128K` YaRN) | **Algoritmos, código competitivo y Long-CoT (`RLVR`)** | Solo `1,4B` activos; altísima velocidad en CPU+GPU | `bartowski/inclusionAI_Ring-mini-2.0-GGUF` | Candidato `16B` YaRN |
| **GPT-OSS-20B** | ~21B / 3,6B | GMA + atención alterna + MXFP4 | 128K | Razonamiento ajustable y *tool-calling* | ~12–13 GiB; desborde mínimo en RAM | `unsloth/gpt-oss-20b-GGUF` | Candidato `20B` |
| **ERNIE-4.5-21B-A3B** | 21B / 3B | MoE (`PT` / `Thinking`) | 128K | Razonamiento estructurado y código general | Híbrido cómodo en 16 GB RAM | `unsloth` / `bartowski` | Candidato `21B` |
| **LFM2.5-24B-A2B** | 24B / 2,45B | Híbrida ShortConv + GQA (40 capas, 64 exp top-4) | 131K | **Agentes con `<think>` previo a *tool-use*, código y lógica** | Híbrido ligero (`~14 GiB` Q4) y KV diminuto a `64K–128K` | `LiquidAI/LFM2.5-24B-A2B-GGUF` / `unsloth` | Candidato prioritario `24B` |
| **Gemma 4 26B-A4B** | ~25,2B / ~3,8B | Híbrida SWA + Global p-RoPE + Visión | 256K | Razonamiento general, código y **capturas de UI/errores** | Viable `64K–256K` dejando `mmproj` en CPU | `unsloth/gemma-4-26B-A4B-it-GGUF` | Candidato multimodal `26B` |
| **Inkling-2-Mini** | ~26,4B / ~3,4–5,4B | `inkling2_loop` (24→48) + SWA + ShortConv | 1M | Razonamiento profundo en código largo | `16,28 GiB` Q4_K_M; **`51,62 / 16,97 t/s`** en `llama-server` `64K` | `unsloth/Inkling-2-Mini-GGUF` | **[Probado](../perfiles/Inkling-2-Mini-CUDA.md)** |
| **Qwen3-Coder-30B-A3B** | ~30,5B / ~3B | GQA completo (48 capas, 128 exp top-8) | 256K | **Ingeniería de software, multi-lenguaje y frontend/UI** | `16,75 GiB` Q4_K_M; hasta **`215,36 / 20,14 t/s`** en `llama-server` `64K` | `unsloth/Qwen3-Coder-30B-A3B-Instruct-GGUF` | **[Probado](../perfiles/Qwen3-Coder-30B-A3B-CUDA.md)** |
| **GLM-4.7-Flash** | ~30B / ~3B | **MLA** (`Glm4MoeLite`) + MTP | ~200K | **Agentes tipo SWE-bench, edición multi-archivo y *preserved thinking*** | KV comprimido MLA ideal para `64K–200K` en `12 GB VRAM` | `unsloth/GLM-4.7-Flash-GGUF` | Candidato prioritario `30B` |
| **Nemotron-3-Nano-30B-A3B** | ~31,6B / ~3,2–3,6B | Híbrida Mamba-2 + 6 GQA (`nemotron_h_moe`) | 1M | **Contextos masivos (`256K+`), agentes y alto throughput** | `21,27 GiB` UD-Q4_K_XL; solo `844 MiB` KV+SSM a `256K q8_0` | `unsloth/Nemotron-3-Nano-30B-A3B-GGUF` | **[Probado](../perfiles/Nemotron-3-Nano-30B-A3B-CUDA.md)** |

---

## Análisis detallado por tramo de tamaño (`3B` a `30B`)

### 1. Tramo ultraligero (`3.8B – 8.3B` totales): 100 % en VRAM
<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Ideales si buscas **cero paginación a RAM/disco**, latencia instantánea para autocompletado o bots locales ligeros:

1. **`ibm-granite/granite-4.0-h-tiny` (~7B totales / ~1B activos, híbrido Mamba-2 + Atención, `128K`):**
   - **Por qué destaca:** A diferencia de `Phi-tiny-MoE` u `OLMoE`, ofrece **128K de contexto real**, soporte nativo de **Fill-in-the-Middle (FIM)** mediante tokens especiales y fuerte adherencia a esquemas JSON y **llamadas a funciones (*tool calling*)**.
   - **Uso ideal:** Extensión local de IDE para completar funciones y agentes de escritorio ligeros en `64K–128K` cabiendo íntegramente en 12 GB de VRAM.
2. **`LiquidAI/LFM2.5-8B-A1B` (~8,3B totales / ~1,5B activos, ShortConv + 6 GQA, `128K–131K`):**
   - **Por qué destaca:** Diseñado para inferencia de baja latencia y encadenamiento de herramientas multi-turno; su caché KV es diminuta al combinar convoluciones dobles con solo 6 capas GQA.
   - **Uso ideal:** Orquestación rápida de *tools*, scripts Bash/Python y flujos iterativos donde prime la velocidad bruta en GPU.
3. **`microsoft/Phi-tiny-MoE-instruct` (~3,8B totales / ~1,1B activos, 16 expertos top-2, `4K`) y `Phi-mini-MoE-instruct` (~7,6B / ~2,4B, `4K`):**
   - **Por qué están en la lista:** Son los únicos MoE genuinos en el umbral exacto de **3B–4B totales** (familia `SlimMoE`).
   - **Limitaciones:** Ventana nativa de solo **4 096 tokens** (no aptos para bases de código completas ni `64K`) y menor compatibilidad nativa en versiones antiguas o builds estándar de `llama.cpp` frente a arquitecturas `qwen3moe` / `granite`.

### 2. Tramo compacto (`16B – 16.8B` totales): el límite que cabe en 12 GB VRAM
1. **`deepseek-ai/DeepSeek-Coder-V2-Lite-Instruct` (`16B` totales / `2,4B` activos, MLA + MoE, `128K`):**
   - **Por qué destaca:** Fue el pionero MoE específico para programación en tamaño compacto, entrenado en **más de 300 lenguajes** con excelente soporte **FIM** y caché KV comprimida mediante **MLA (*Multi-Head Latent Attention*)**.
   - **Encaje y matiz:** En `Q4_K_M` cabe casi entero dentro de los 12 GB de la RTX 3060, por lo que no sufre penalización fuerte de RAM/disco. Eso sí, en razonamiento agéntico complejo queda por detrás de modelos 2025/2026 como `Qwen3-Coder-30B-A3B` o `GLM-4.7-Flash`.
2. **`inclusionAI/Ring-mini-2.0` (`~16,8B` totales / `1,4B` activos, `BailingMoeV2` + MTP, `32K` nativo / `128K` YaRN):**
   - **Por qué destaca:** Ajustado con *Long-CoT SFT* y *RLVR* específicamente para razonamiento algorítmico y lógico (*LiveCodeBench*, *CodeForces*). Activar apenas `1,4B` por token lo vuelve sorprendentemente rápido.
   - **Precaución:** Verifica la versión de `llama.cpp` y habilita YaRN si vas a superar los `32K` nativos.

### 3. Tramo intermedio (`20B – 26.4B` totales): razonamiento y multimodalidad
1. **`LiquidAI/LFM2.5-24B-A2B` (`24B` totales / `2,45B` activos, 40 capas, 64 exp top-4, `131K`):**
   - Entrenado con fuerte proporción de **código, matemáticas y trayectorias agénticas** en *mid-training*, incluyendo razonamiento explícito antes de invocar herramientas. Su huella menor que los `30B–35B` permite alojar mayor fracción en VRAM.
2. **`google/gemma-4-26B-A4B-it` (`~25,2B` totales / `~3,8B` activos, SWA + Global p-RoPE + Visión, `256K`):**
   - Excelente opción si depuras interfaces web, capturas de consola o diagramas de arquitectura junto con código (`--no-mmproj-offload` en 12 GB VRAM) hasta `256K`.
3. **`OpenAI gpt-oss-20b` (`~21B` / `3,6B`, `128K`) y `Inkling-2-Mini` (`~26,4B` / `~3,4–5,4B`, `1M`):**
   - `GPT-OSS-20B` brilla por su licencia Apache 2.0, cuantización nativa `MXFP4` compacta y niveles de razonamiento ajustables.
   - `Inkling-2-Mini` ya está [afinado en este repositorio](../perfiles/Inkling-2-Mini-CUDA.md) y mantiene `~17 t/s` en `llama-server` a `64K`.

### 4. Tramo élite `30B` (`30B – 31.6B` totales / `3B – 3.6B` activos): mejores resultados globales
1. **`Qwen/Qwen3-Coder-30B-A3B-Instruct` (`~30,5B` / `~3B`, 48 capas GQA, 128 exp top-8, `256K`):**
   - **Especialidad:** Generación directa de código limpio, refactorización multi-lenguaje, desarrollo web/UI y excelente adherencia a herramientas de agentes (Cline, Roo Code, Continue, OpenCode).
   - **Rendimiento real verificado en Finemodel ([Qwen3-Coder-30B-A3B-CUDA.md](../perfiles/Qwen3-Coder-30B-A3B-CUDA.md)):** Con `16,75 GiB` (`Q4_K_M`) en `llama-server` caliente a `64K` marcó **`215,36 t/s` de prompt y `20,14 t/s` de generación** (`KV q4_0`, `-ub 1024`), y soporta `256K` (`41,37 / 10,59 t/s`).
2. **`zai-org/GLM-4.7-Flash` (`~30B` / `~3B`, MLA `Glm4MoeLite`, `~200K`):**
   - **Especialidad:** **Programación agéntica de largo horizonte (estilo SWE-bench)** y edición multi-archivo gracias a su *preserved thinking* entre turnos (conserva el hilo lógico de depuración) y a la compresión **MLA** de la caché KV, que ahorra VRAM frente al GQA tradicional de 48 capas.
   - **Perfil sugerido en 12 GB VRAM:** `unsloth/GLM-4.7-Flash-GGUF` (`Q4_K_M` o `UD-Q4_K_XL`) con `--cache-type-k q8_0 --cache-type-v q8_0`.
3. **`nvidia/NVIDIA-Nemotron-3-Nano-30B-A3B` (`~31,6B` / `~3,2–3,6B`, Mamba-2 + 6 GQA, `1M`):**
   - **Especialidad:** **Repositorios enormes (`128K–256K+`)** donde un Transformer GQA estándar agota la VRAM por caché KV. Solo 6 de sus 52 capas guardan caché KV (`844 MiB` totales a `256K q8_0`), manteniendo `~12–18 t/s` estables según contexto ([Nemotron-3-Nano-30B-A3B-CUDA.md](../perfiles/Nemotron-3-Nano-30B-A3B-CUDA.md)).

---

## Recomendación rápida según tu escenario

| Escenario de programación | Mejor elección MoE (`3B–30B`) | Alternativa directa |
| --- | --- | --- |
| **Agente de código en IDE (`64K`, máxima calidad de sintaxis y UI)** | **`Qwen3-Coder-30B-A3B-Instruct`** (`Q4_K_M`) | `GLM-4.7-Flash` (`Q4_K_M`) |
| **Debugging agéntico multi-paso / arquitectura SWE-bench** | **`GLM-4.7-Flash`** (`Q4_K_M` / `UD-Q4_K_XL`) | `Qwen3-Coder-30B-A3B-Instruct` |
| **Contextos muy largos (`128K–256K+` de código y logs)** | **`Nemotron-3-Nano-30B-A3B`** (`UD-Q4_K_XL`) | `Qwen3-Coder-30B-A3B` (`KV q4_0`) |
| **Máxima velocidad local sin tocar RAM (`100 %` VRAM + FIM)** | **`DeepSeek-Coder-V2-Lite`** (`16B`, `Q4_K_M`) | `Granite-4.0-H-Tiny` (`7B`) o `LFM2.5-8B-A1B` |
| **Código + capturas de error/interfaz (multimodal)** | **`Gemma 4 26B-A4B`** (`--no-mmproj-offload`) | `Inkling-2-Mini` (`1M`) |

> [!TIP]
> **Reglas de oro en `llama.cpp` para programar (`16 GB RAM + 12 GB VRAM`):**
> 1. **Cuantización `imatrix` o `UD-Q4_K_XL` / `Q4_K_M`:** preserva sintaxis, llaves y tipado estricto mucho mejor que `Q3` o `Q2`.
> 2. **Plantilla exacta (`--jinja`):** indispensable en agentes y *tool-calling* (`Qwen3-Coder`, `GLM-4.7-Flash`, `LFM2.5`, `Granite 4`).
> 3. **Almacenamiento NVMe para el modelo activo:** si ejecutas un `30B` desde **HDD SATA** (`D:\3 Modelos`), la paginación `mmap` de los expertos en CPU recorta drásticamente los tokens/s; copia al **NVMe (`C:`)** el modelo de trabajo de la sesión.

> [!NOTE]
> **Mención fuera del tope `30B` (`Qwen4-35B-A3B`, recién lanzado):** Si puedes subir un escalón desde `30B` hacia `35B` (~3–3,8B activos, `1M` de contexto, arquitectura `qwen4exp` con tabla PLE de ~20B leída desde NVMe mediante `--lazy-mode`), **`Qwen4-35B-A3B`** aporta mejoras notables en *Terminal Bench*, *FrontierCode*, frontend, 3D y desarrollo de videojuegos. Consulta el desglose de versiones `Q4` y requisitos en [Modelos-MoE.md](Modelos-MoE.md#detalle-de-versiones-q4-de-qwen4-35b-a3b-qwen4exp).
