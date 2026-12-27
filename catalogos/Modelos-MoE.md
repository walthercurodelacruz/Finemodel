<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Mejores MoE Programación (3B–35B)](Modelos-MoE-Programacion.md) · [Catálogo MoE Sin Censura](Modelos-MoE-Uncensored.md)

# <img src="../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Catálogo oficial de modelos MoE (3.8B–35B + Qwen4 PLE)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Registro técnico oficial actualizado (`27 de diciembre de 2026`):** Reúne los lanzamientos **MoE oficiales** entre `3,8B` y `35B` de backbone (incluyendo `Qwen4-35B-A3B`, `Poolside Laguna XS 2.1`, `GigaChat3.1-10B-A1.8B` y `Gemma 4 26B-A4B`) evaluados para `llama.cpp` CUDA bajo **32 GB de RAM (`32 GB` de paginación en Windows 11) y 12 GB de VRAM (RTX 3060)** con objetivo base de **`128K` de contexto** (escalable hasta `256K` según arquitectura) y acceso LAN (`--host 0.0.0.0`).
> - Para variantes **uncensored / abliterated**, consulta el catálogo dedicado en [Modelos-MoE-Uncensored.md](Modelos-MoE-Uncensored.md).
> - Para comparativa detallada enfocada en **programación (`3B–30B`)**, consulta [Modelos-MoE-Programacion.md](Modelos-MoE-Programacion.md).

## Resumen por arquitectura en 12 GB VRAM + 32 GB RAM

<img src="../assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> En una RTX 3060 de 12 GB, sostener **`128K–256K`** depende principalmente de cómo escala la caché KV de cada familia arquitectónica:

| Familia / Patrón de atención | Modelos representativos | Crecimiento de caché KV (`128K–256K`) | Viabilidad en `32 GB RAM + 12 GB VRAM` |
| --- | --- | --- | --- |
| **Híbrida Gated DeltaNet + QSA + PLE (`Qwen4`)** | `Qwen4-35B-A3B` (`qwen4exp`) | Caché KV mínima en `10` capas QSA (`1M` nativo) + tabla n-gram PLE de `20B` leída bajo demanda (`--lazy-mode`) desde SSD. | Viable en `UD-IQ4_XS` / `UD-IQ4_NL` / `UD-Q4_K_XL` **solo desde SSD NVMe** (con `32 GB` de paginación en Windows 11). |
| **Híbrida Mamba-2 / ShortConv + GQA** | `Qwen3.5-35B-A3B`, `Qwen3.6-35B-A3B`, `Nemotron-3-Nano`, `Granite 4.0 H`, `LFM2 / 2.5` | Muy bajo incluso a `128K` (`~844–2 721 MiB` a `256K` en `q8_0`). | **Óptima para `128K–256K`** con KV `q8_0`; los `7B–8,3B` entran 100 % en VRAM. |
| **Híbrida SWA + Global (o Looped)** | `Laguna XS 2.1`, `Gemma 4 26B-A4B`, `Inkling-2-Mini` | Bajo–medio; solo unas pocas capas globales escalan con `--ctx-size` (`30` SWA + `10` Global en `Laguna XS 2.1`). | Viable hasta `256K–1M` controlando `-ub` y soportando **DFlash** (`--spec-type draft-dflash`). |
| **MLA (*Multi-Head Latent Attention*)** | `GigaChat3.1-10B-A1.8B`, `DeepSeek-Coder-V2-Lite`, `GLM-4.7-Flash` | Comprimido en espacio latente (~4–8× menos KV que MHA estándar). | Muy favorable en `128K–256K`; los `10B–16B` entran prácticamente completos en `12 GB VRAM`. |
| **GQA completo (todas las capas)** | `Qwen3-30B-A3B`, `Qwen3-Coder-30B-A3B`, `Qwen3-VL-30B-A3B` | Lineal en las 48 capas (`~6,6 GiB` en `q4_0` a `256K`). | En `128K–256K` conviene **`KV q4_0`** para dejar margen a capas MoE. |
| **Bailing / SlimMoE / Estándar corto** | `Ring-mini-2.0`, `Ling-mini-2.0`, `Phi-tiny-MoE`, `OLMoE-1B-7B` | Muy bajo (`16B-A1.4B` con YaRN o `3,8B–8B` de ventana `2K–4K`). | `4K` queda fuera de meta `128K`; `Ring/Ling-mini-2.0` escalan a `128K` con YaRN. |

---

## Catálogo técnico completo: modelos MoE oficiales (`3.8B–35B`)

| Modelo oficial | Creador | Total / Activos | Expertos / Enrutado | Arquitectura / Atención | Contexto nativo | Modalidad y capacidades clave | Repo oficial / GGUF recomendado | Estado en Finemodel |
| --- | --- | ---: | --- | --- | ---: | --- | --- | --- |
| **Phi-tiny-MoE-instruct** | Microsoft | ~3,8B / ~1,1B | 16 exp, top-2 | `phimoe` SlimMoE Transformer | 4K | Texto · Ultraligero destilado de Phi-3.5-MoE | `microsoft/Phi-tiny-MoE-instruct` (`tripathyShaswata` GGUF) | Fuera de rango `<128K` |
| **OLMoE-1B-7B** | AllenAI | 7B / 1B | 64 exp, top-8 | Transformer MoE estándar | 4K | Texto · Investigación 100 % abierta | `allenai/OLMoE-1B-7B-0924-Instruct-GGUF` | Fuera de rango `<128K` |
| **Granite-4.0-H-Tiny** | IBM | ~7B / ~1B | MoE disperso híbrido | **Mamba-2 + Atención** | 128K | Texto · **FIM, RAG y *tool-calling***; cabe 100 % en VRAM | `ibm-granite/granite-4.0-h-tiny-GGUF` / `unsloth` | Candidato prioritario |
| **Phi-mini-MoE-instruct** | Microsoft | ~7,6B / ~2,4B | SlimMoE Transformer | Decoder MoE compacto | 4K | Texto · Razonamiento ligero en ventana corta | `microsoft/Phi-mini-MoE-instruct` (`gabriellarson` GGUF) | Fuera de rango `<128K` |
| **LFM2-8B-A1B** | Liquid AI | ~8,3B / ~1–1,5B | MoE híbrido | **ShortConv + 6 GQA** | 32K | Texto · Borde y baja latencia | `LiquidAI/LFM2-8B-A1B-GGUF` | Superado por `LFM2.5` |
| **LFM2.5-8B-A1B** | Liquid AI | ~8,3B / ~1,5B | MoE híbrido | **Double-gated ShortConv + 6 GQA** | 128K–131K | Texto · **Agentes locales y *tool-use*** 100 % en VRAM | `LiquidAI/LFM2.5-8B-A1B-GGUF` / `unsloth` | Candidato prioritario |
| **GigaChat3.1-10B-A1.8B** *(Nuevo)* | AI-Sage | ~10B / 1,8B | MoE + MTP | **MLA (*Multi-head Latent Attention*)** | 256K | Texto · **Multilingüe ligero con KV comprimido MLA + MTP**; cabe completo en `12 GB VRAM` | `ai-sage/GigaChat3.1-10B-A1.8B` (GGUF / `llama.cpp`) | Candidato prioritario |
| **JetMoE-8B** | JetMoE | 8B / ~2B | 8 exp, top-2 | Transformer MoE estándar | 2K–4K | Texto · Experimentación académica | `jetmoe/jetmoe-8b-chat` | Fuera de rango `<128K` |
| **MiniCPM-MoE-8x2B** | OpenBMB | ~13–14B / ~4B | 8 exp, top-2 | Transformer MoE | 2K | Texto · Investigación | `openbmb/MiniCPM-2B-dpo-bf16` (derivado MoE) | Fuera de rango `<128K` |
| **Qwen1.5-MoE-A2.7B** | Alibaba Qwen | 14,3B / 2,7B | 60 exp + 4 comp., top-4 | GQA Transformer MoE | 32K | Texto · Primer MoE ligero Qwen | `Qwen/Qwen1.5-MoE-A2.7B-Chat-GGUF` | Contexto `<128K` |
| **DeepSeekMoE-16B** | DeepSeek | 16B / ~2,8B | 64 exp + 2 comp., top-6 | MHA Transformer MoE | 4K | Texto · Investigación base DeepSeekMoE | `deepseek-ai/deepseek-moe-16b-chat` | Fuera de rango `<128K` |
| **DeepSeek-V2-Lite** | DeepSeek | 16B / 2,4B | 64 exp + 2 comp., top-6 | **MLA** + DeepSeekMoE | 32K | Texto · Razonamiento ligero con KV comprimido | `deepseek-ai/DeepSeek-V2-Lite-Chat` | Contexto `<128K` |
| **DeepSeek-Coder-V2-Lite** | DeepSeek | 16B / 2,4B | 64 exp + 2 comp., top-6 | **MLA** + DeepSeekMoE | 128K | Texto · **Programación y FIM** (cabe casi entero en VRAM) | `bartowski/DeepSeek-Coder-V2-Lite-Instruct-GGUF` | Candidato prioritario |
| **Ling-mini-2.0** | InclusionAI | ~16–16,8B / 1,4B | 1/32 activo + MTP | `BailingMoeV2` | 32K (`128K` YaRN) | Texto · Alta velocidad con baja activación (`1,4B`) | `inclusionAI/Ling-mini-2.0-GGUF` | Candidato YaRN |
| **Ring-mini-2.0** | InclusionAI | ~16,8B / 1,4B | 1/32 activo + MTP | `BailingMoeV2` + RLVR | 32K (`128K` YaRN) | Texto · **Razonamiento Long-CoT, matemáticas y código** | `bartowski/inclusionAI_Ring-mini-2.0-GGUF` | Candidato YaRN |
| **GPT-OSS-20B** | OpenAI | ~21B / 3,6B | MoE (MXFP4) | **GMA + atención alterna** | 128K | Texto · Razonamiento configurable y herramientas (Apache 2.0) | `unsloth/gpt-oss-20b-GGUF` | Candidato prioritario |
| **GPT-OSS-Safeguard-20B** | OpenAI | ~21B / 3,6B | MoE (MXFP4) | **GMA + atención alterna** | 128K | Texto · Moderación y clasificación por políticas | `openai/gpt-oss-safeguard-20b` | Candidato especializado |
| **ERNIE-4.5-21B-A3B** | Baidu | 21B / 3B | MoE (`PT` / `Thinking`) | Transformer MoE | 131K (128K) | Texto · Razonamiento paso a paso y uso general | `baidu/ERNIE-4.5-21B-A3B-Thinking` | Candidato a probar |
| **LFM2-24B-A2B** | Liquid AI | 24B / ~2–2,4B | 64 exp, top-4 | ShortConv + 10 GQA | 32K | Texto · Agentes en borde | `LiquidAI/LFM2-24B-A2B` | Superado por `LFM2.5` |
| **LFM2.5-24B-A2B** | Liquid AI | 24B / 2,45B | 64 exp, top-4 (40 capas) | **ShortConv + GQA** | 131K | Texto · **Agentes con `<think>`, código y matemáticas** | `LiquidAI/LFM2.5-24B-A2B-GGUF` / `unsloth` | Candidato prioritario |
| **Gemma 4 26B-A4B** | Google | ~25,2B / ~3,8B | 128 exp, top-8 | **SWA + Global p-RoPE** + Visión | 256K | Multimodal · **Razonamiento, visión, herramientas y DFlash** | `ggml-org/gemma-4-26B-A4B-it-GGUF` / `unsloth` / `bartowski` | Candidato prioritario |
| **Inkling-2-Mini** | Inkling | ~26,4B / ~3,4–5,4B | Bucle + MoE | **`inkling2_loop` (24→48) + SWA + ShortConv** | 1M | Multimodal · Razonamiento profundo; bloques en bucle en GPU | `unsloth/Inkling-2-Mini-GGUF` | Archivado (solo perfiles Qwen) |
| **Qwen3-30B-A3B** | Alibaba Qwen | 30,5B / 3,3B | 128 exp, top-8 | GQA completo (48 capas) | 32K (`128K` YaRN) | Texto · Razonamiento híbrido (primera serie Qwen3) | `Qwen/Qwen3-30B-A3B-GGUF` | Superado por `2507` |
| **Qwen3-30B-A3B-Instruct-2507** | Alibaba Qwen | 30,5B / 3,3B | 128 exp, top-8 | GQA completo (48 capas) | 256K | Texto · Instrucciones directas sin bloque `<think>` | `unsloth/Qwen3-30B-A3B-Instruct-2507-GGUF` | Candidato directo |
| **Qwen3-30B-A3B-Thinking-2507** | Alibaba Qwen | 30,5B / 3,3B | 128 exp, top-8 | GQA completo (48 capas) | 256K | Texto · Razonamiento largo nativo (exige KV `q4_0` a 256K) | `unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF` | Candidato directo |
| **Qwen3-Coder-30B-A3B** | Alibaba Qwen | 30,5B / ~3,3B | 128 exp, top-8 | GQA completo (48 capas) | 256K | Texto · **Programación, sintaxis y agentes IDE** | `unsloth/Qwen3-Coder-30B-A3B-Instruct-GGUF` | Archivado (pruebas 16 GB retiradas) |
| **Qwen3-VL-30B-A3B** | Alibaba Qwen | ~30–31B / ~3B | 128 exp, top-8 | GQA + Visión (`Instruct`/`Thinking`) | 256K | Multimodal · Visión de documentos y pantallas (`--no-mmproj-offload`) | `Qwen/Qwen3-VL-30B-A3B-Instruct` | Candidato multimodal |
| **Qwen3-Omni-30B-A3B** | Alibaba Qwen | ~30B / ~3B* | Thinker-Talker MoE | GQA + Audio/Visión | 128K | Multimodal · Audio, visión y texto (soporte parcial en `llama.cpp`) | `Qwen/Qwen3-Omni-30B-A3B-Instruct` | Verificar proyector |
| **GLM-4.7-Flash** | Z.ai (Zhipu) | ~30B / ~3B | MoE + MTP | **MLA (`Glm4MoeLite`)** | ~200K | Texto · **Agentes SWE-bench, *preserved thinking* y código** | `unsloth/GLM-4.7-Flash-GGUF` | Candidato prioritario |
| **Nemotron-3-Nano-30B-A3B** | NVIDIA | ~31,6B / ~3,2–3,6B | 128 exp + 1 comp., top-6 | **Mamba-2 + 6 GQA (`nemotron_h_moe`, 52 blks)** | 1M | Texto · **Contexto masivo (`256K–1M`), agentes y código** | `unsloth/Nemotron-3-Nano-30B-A3B-GGUF` | Archivado (solo perfiles Qwen) |
| **Granite-4.0-H-Small** | IBM | 32B / 9B | MoE híbrido | **Mamba-2 + Atención** | 128K | Texto · Empresarial, RAG y *tool-calling* (`9B` activos exigen más CPU) | `ibm-granite/granite-4.0-h-small-GGUF` / `unsloth` | Candidato a medir `tg` |
| **Laguna XS 2.1** *(Nuevo)* | Poolside | 33B / 3B | 256 exp + 1 comp., sigmoid | **30 SWA (`512`) + 10 Global YaRN (`laguna`, 40 blks)** | 256K | Texto · **Agentes de código, terminal y largo horizonte** (`llama.cpp` PR `#25165`) | `poolside/Laguna-XS-2.1-GGUF` | Candidato prioritario |
| **Qwen3.5-35B-A3B** | Alibaba Qwen | ~35B / ~3B | 256 exp, top-8 | **Híbrida 30 SSM + 10 GQA** (`qwen35moe`, 40 blks) | 256K | Multimodal · Uso general y multimodal equilibrado | `unsloth/Qwen3.5-35B-A3B-GGUF` | Archivado (pruebas 16 GB retiradas) |
| **Qwen3.6-35B-A3B** | Alibaba Qwen | ~35B / ~3B | 256 exp, top-8 | **Híbrida 30 SSM + 10 GQA + MTP + Visión** (`41` blks) | 256K | Multimodal · Razonamiento, agentes y visión (`--spec-type none`) | `unsloth/Qwen3.6-35B-A3B-GGUF` | Archivado (pruebas 16 GB retiradas) |
| **Qwen4-35B-A3B** *(Nuevo)* | Alibaba Qwen | ~35B backbone + 20B PLE + 2B MTP (~56B tot.) / ~3–3,8B | 256 exp + 1 comp., top-8 | **30 Gated DeltaNet + 10 QSA (`qwen4exp`, 40 blks)** + Engram PLE | 1M (`1 048 576`) | Multimodal (texto/imagen/vídeo) · Agentes largos, frontend, 3D y `reasoning_effort` | `unsloth/Qwen4-35B-A3B-GGUF` / `ggml-org/Qwen4-35B-A3B-GGUF` | **[Probado `128K`](../perfiles/Qwen4-35B-A3B-CUDA.md)** |
| **MiniCPM-V 4.7 35B-A3B** | OpenBMB | ~35B / ~3B* | 256 exp, top-8 | Híbrida familia Qwen3.5 + Visión HD | 256K | Multimodal · OCR y visión de alta resolución (`--no-mmproj-offload`) | `openbmb/MiniCPM-V-4_7` | Candidato multimodal |
| **Ornith-1.5-35B-A3B** | Comunidad / Derivado | ~35B / ~3B | 256 exp, top-8 | Híbrida 30 SSM + 10 GQA + MTP / Visión | 256K | Multimodal · Variante derivada compatible con perfil `Qwen3.6` | Hugging Face GGUF | Variante derivada |

<sub>*En modelos multimodales/omni, los parámetros activos indicados corresponden al módulo de lenguaje por token; los codificadores de visión o audio añaden cómputo por parche o trama.</sub>

---

## Detalle de versiones Q4 de `Qwen4-35B-A3B` (`qwen4exp`)

A diferencia de `Qwen3.5/3.6`, **`Qwen4-35B-A3B`** añade una tabla de *embeddings* n-grama por capa de **~20B parámetros (`per_layer_token_embd` / Engram)**. Por defecto en `llama.cpp` (`--lazy-mode auto`, ya presente junto con la arquitectura `qwen4exp` en `b12621`), esa tabla se lee bajo demanda desde SSD sin consumir RAM/VRAM; por ello las variantes **Unsloth** vienen divididas en **Shard 1** (pesos residentes del modelo ~35B MoE) + **Shard 2** (`10,73 GiB`, tabla Engram en `IQ4_NL`):

| Variante Q4 | Proveedor / Repo | Tamaño total en disco | Residente (Shard 1 / Backbone) | Engram PLE (Shard 2 / en disco) | Encaje en `32 GB RAM + 12 GB VRAM` (`NVMe`) |
| --- | --- | ---: | ---: | ---: | --- |
| **`UD-IQ4_XS`** | `unsloth/Qwen4-35B-A3B-GGUF` | **29,84 GiB** (`32,04 GB`) | **19,11 GiB** | 10,73 GiB (`IQ4_NL`) | Huella mínima residente (`~19,1 GiB`) |
| **`UD-IQ4_NL`** | `unsloth/Qwen4-35B-A3B-GGUF` | 30,83 GiB (`33,10 GB`) | 20,10 GiB | 10,73 GiB (`IQ4_NL`) | Híbrido GPU+RAM holgado (`~20,1 GiB`) |
| **`UD-Q4_K_S`** | `unsloth/Qwen4-35B-A3B-GGUF` | 31,83 GiB (`34,18 GB`) | 21,10 GiB | 10,73 GiB (`IQ4_NL`) | Similar en huella residente a `Q4_K_M` |
| **`UD-Q4_K_M`** | `unsloth/Qwen4-35B-A3B-GGUF` | 32,77 GiB (`35,18 GB`) | 22,04 GiB | 10,73 GiB (`IQ4_NL`) | Cómodo en `32 GB RAM` (`22,04 GiB` GPU+RAM) |
| **`UD-Q4_K_XL`** | `unsloth/Qwen4-35B-A3B-GGUF` | 33,75 GiB (`36,24 GB`) | 23,02 GiB | 10,73 GiB (`IQ4_NL`) | **Perfil recomendado en 32 GB RAM** (máxima precisión Q4 dinámica) |
| **`Q4_K_M` (`imatrix`)** | `ggml-org/Qwen4-35B-A3B-GGUF` | 33,53 GiB (`36,0 GB`) | ~20,4 GiB (`21,9 GB`) | ~13,1 GiB (`14,1 GB` en `Q5_0`) | Archivo único; `hc_*`, `ssm_beta/alpha` y `ple_conv1d` en `BF16` |
| **`IQ4_XS` / `Q4_K_S` / `Q4_K_M`** | `mradermacher/Qwen4-35B-A3B-GGUF` (y `i1-GGUF`) / `lmstudio-community` | 29,04 / 32,31 / 33,60 GiB | ~19–22 GiB | Integrado en archivo único | `IQ4_XS` (`29,04 GiB`) ofrece la menor huella en archivo único |

> [!TIP]
> **Complementos opcionales de `Qwen4-35B-A3B` y aceleración especulativa (`MTP` vs `DFlash`):** proyector multimodal `mmproj-F16.gguf` / `mmproj-BF16.gguf` (`0,84 GiB`, usar con `--no-mmproj-offload`), cabeza especulativa integrada `MTP` (`blk.40` con `--spec-type draft-mtp`, validado a `46–50 t/s` en Windows y `57–63 t/s` en Linux) y la nueva vía de difusión en bloques **DFlash** (`--spec-type draft-dflash` / `draft-dflash2` con modelo borrador `-md`). Usa siempre SSD **NVMe** para evitar cuellos de botella en `--load-mode dio` y `--lazy-mode`.

---

## Modelos almacenados localmente (`D:\3 Modelos` y SSD `C:\IA\Modelos`)

<img src="../assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Inventario verificado en disco (`D:\3 Modelos` almacén frío HDD SATA y `C:\IA\Modelos` SSD NVMe para modelos activos):

| Archivo / Carpeta local | Tipo | Tamaño exacto | Estado / Perfil Finemodel |
| --- | --- | ---: | --- |
| `C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos\` (`Qwen4-35B-A3B-UD-Q4_K_XL-00001/00002` + `mmproj-F16.gguf` / `mmproj-BF16.gguf`) | MoE híbrido `qwen4exp` + Engram (`NVMe`) | 23,02 + 10,73 GiB + 857,62 MiB | [Afinado `128K` (`46–50 t/s`, picos `55,6 t/s`)](../perfiles/Qwen4-35B-A3B-CUDA.md) |
| `C:\IA\Modelos\Ternary-Bonsai-2-27B\` (`Q2_0` + `mmproj-Q8_0.gguf`) | Denso ternario `qwen35` Hadamard (`NVMe`) | 7,10 GiB + 600,09 MiB | Archivado (solo perfiles Qwen) |
| `Qwen3.5-35B-A3B-Q4_K_M.gguf` | MoE híbrido oficial (`qwen35moe`) | 20,50 GiB | Archivado (pruebas 16 GB retiradas) |
| `qwen36-UD-Q4_K_XL/` (`Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf` + `mmproj-F16.gguf`) | MoE híbrido multimodal oficial | 21,28 GiB + 857,62 MiB | Archivado (pruebas 16 GB retiradas) |
| `Huihui-Qwen3.6-35B-A3B-abliterated-MTP/` (`...Q4_K.gguf` + `mmproj-model-f16.gguf`) | MoE híbrido multimodal *uncensored* | 20,22 GiB + 857,62 MiB | Archivado (pruebas 16 GB retiradas) |
| `Qwen3-Coder-30B-A3B/Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf` | MoE GQA oficial (`qwen3moe`) | 16,75 GiB | Archivado (pruebas 16 GB retiradas) |
| `Inkling-2-Mini-Q4_K_M.gguf` | MoE bucle oficial (`inkling2_loop`) | 16,28 GiB | Archivado (solo perfiles Qwen) |
| `Nemotron-3-Nano-30B-A3B/Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf` | MoE híbrido Mamba-2 oficial (`nemotron_h_moe`) | 21,27 GiB | Archivado (solo perfiles Qwen) |
| `Qwen3.8-27B-Q4_K_M.gguf` | Modelo en disco (`15,66 GiB`) | 15,66 GiB | Pendiente de clasificar/medir |

> [!TIP]
> **Almacenamiento recomendado (`NVMe` vs HDD SATA):** Usa `D:\3 Modelos` únicamente como biblioteca fría y mantén el modelo activo en **SSD NVMe** (p. ej. `C:\Users\WALTHER\Aplicaciones\IA_Local\Modelos\`) para evitar cuellos de botella en `--load-mode dio` y lecturas diferidas de la tabla Engram PLE.

## Siguientes candidatos recomendados para probar (`128K`, 32 GB RAM)

1. **`Poolside Laguna XS 2.1` (`Q4_K_M`):** Nuevo MoE `33B-A3B` específico para agentes de programación (`30` SWA + `10` Global, `256K`), soportado nativamente en tu `llama.cpp` `9835ebd` (`poolside/Laguna-XS-2.1-GGUF`).
2. **`Gemma 4 26B-A4B` (`ggml-org` / `unsloth`) + `DFlash`:** Arquitectura `SWA+Global` de `256K` y menor huella en disco (`25,2B`) para ganar más capas MoE residentes en VRAM y evaluar `--spec-type draft-dflash`.
3. **`GLM-4.7-Flash` (`Q4_K_M` / `UD-Q4_K_XL`):** Para medir caché **MLA** frente a `Qwen4` (`30` DeltaNet + `10` QSA) en `128K`.
4. **`GigaChat3.1-10B-A1.8B` y `LFM2.5-8B-A1B` / `24B-A2B`:** Para medir velocidad máxima cuando el `100 %` (o casi todo) del modelo cabe dentro de los 12 GB de la RTX 3060.

> [!NOTE]
> **Nota sobre otros lanzamientos recientes de finales de 2026 fuera de esta tabla:** `Meta Muse-Glimmer-1.5-30B` (`~29,6B` multimodal, `1M`), `IBM Granite 4.1` (`3B`/`8B`/`30B`) y `LiquidAI LFM3` (`1,7B`/`Omni-2B`) son arquitecturas **densas** (no MoE); mientras que `DeepSeek-V4-Flash` (`~284B-A13B`), `InclusionAI Ling-3.0-flash` (`~124–127B-A5.1B`), `Poolside Laguna-S-2.1` (`118B-A8B`) e `Inkling-2-Small` (`594B-A17B`) superan el presupuesto de `32 GB RAM + 12 GB VRAM`.
