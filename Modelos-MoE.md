<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Catálogo de modelos MoE disponibles y candidatos (7B–35B)

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Criterio de evaluación en Finemodel (`Windows_Testing`):** Este registro reúne los modelos Mixture-of-Experts (MoE) entre `7B` y `35B` evaluando sus características técnicas, prestaciones y viabilidad real en `llama.cpp` CUDA bajo la configuración activa de pruebas (**16 GB de RAM y 12 GB de VRAM** en RTX 3060, con meta de **64 000 a 256 000 tokens** de contexto y disponibilidad LAN `--host 0.0.0.0`). Los parámetros activos son aproximados según cada fabricante.

## Resumen por arquitectura en 12 GB VRAM + 16 GB RAM

<img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> En una RTX 3060 de 12 GB, la capacidad de sostener **64K–256K** depende menos del tamaño total del modelo y más de **cómo crece su caché KV**:

| Familia / Patrón de atención | Ejemplos | Impacto de KV a 64K–256K en 12 GB VRAM | Viabilidad en 16 GB RAM + 12 GB VRAM |
| --- | --- | --- | --- |
| **Híbrida SSM / ShortConv + GQA** | `Qwen3.5-35B-A3B`, `Qwen3.6-35B-A3B`, `Granite 4 H`, `LFM2 / 2.5`, `Nemotron 3 Nano` | Muy bajo (~`0,7 GiB` a `64K` y `~2,7 GiB` a `256K` en `q8_0` para 10 capas GQA). | **Óptima para 256K** incluso con KV `q8_0`; los `7B–8B` caben 100 % en VRAM. |
| **Híbrida SWA + Global (o Looped)** | `Inkling-2-Mini`, `Gemma 4 26B-A4B` | Bajo–medio; las capas SWA mantienen ventana fija y solo unas pocas globales escalan con `--ctx-size`. | Viable hasta `256K` controlando `--ubatch-size` y fijando capas clave en VRAM. |
| **MLA (Latent Attention)** | `DeepSeek-V2-Lite`, `DeepSeek-Coder-V2-Lite`, `GLM-4.7-Flash` | Comprimido en latente (~4–8× menos KV que MHA estándar), manteniendo gran calidad en contextos largos. | Muy favorable en `64K–200K`; los `16B` (`~9–10 GiB` Q4) pueden entrar casi completos en VRAM. |
| **GQA completo (todas las capas)** | `Qwen3-30B-A3B`, `Qwen3-Coder-30B-A3B` | Lineal en todas las capas (`~3,1 GiB` en `q8_0` a `64K`; `~6,6 GiB` en `q4_0` a `256K`). | `64K` con `q8_0` o `q4_0`; **`256K` requiere KV `q4_0`** para dejar margen a capas MoE en VRAM. |
| **Contexto corto (< 64K nativo)** | `OLMoE-1B-7B`, `JetMoE-8B`, `MiniCPM-MoE-8x2B`, `DeepSeekMoE-16B` | Mínimo dentro de su límite nativo (`2K–4K`). | Útiles solo para investigación/pruebas rápidas; no alcanzan el mínimo de `64K`. |

---

## Catálogo ampliado: modelos MoE entre 7B y 35B

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Incluye los modelos de referencia del listado base más **6 modelos MoE relevantes agregados** (marcados con `Agregado`) para cubrir huecos clave en razonamiento, visión, MLA y modelos ya probados en este hardware.

| Modelo | Total | Activos | Arquitectura / Atención | Contexto nativo | Modalidad y uso recomendado | Encaje en 16 GB RAM / 12 GB VRAM | Estado en Finemodel |
| --- | --- | --- | --- | ---: | --- | --- | --- |
| **OLMoE-1B-7B** | 7B | 1B | Transformer MoE estándar | 4K | Texto · Investigación | Cabe 100 % en VRAM (`~4,5 GiB` Q4) | Fuera de rango `<64K` |
| **Granite 4 Tiny-H** | 7B | 1B | Híbrida Mamba-2 + Atención | 128K | Texto · RAG y agentes ligeros | Cabe 100 % en VRAM con amplio margen a `64K–128K` | Candidato prioritario |
| **LFM2-8B-A1B** | ~8,3B | ~1–1,5B | Híbrida ShortConv + 6 GQA | 32K | Texto · IA ligera en borde | Cabe 100 % en VRAM (`~5 GiB` Q4) | Contexto `<64K` |
| **LFM2.5-8B-A1B** | ~8,3B | ~1–1,5B | Híbrida ShortConv + 6 GQA | 128K | Texto · Agentes locales rápidos | Cabe 100 % en VRAM incluso a `64K–128K` | Candidato prioritario |
| **JetMoE-8B** | 8B | ~2B | Transformer MoE estándar | 2K–4K | Texto · Experimentación | Cabe 100 % en VRAM (`~5 GiB` Q4) | Fuera de rango `<64K` |
| **MiniCPM-MoE-8x2B** | ~13–14B | ~4B | Transformer MoE | 2K | Texto · Investigación | Cabe en VRAM o con mínimo desborde | Fuera de rango `<64K` |
| **Qwen1.5-MoE-A2.7B** | ~14B | 2,7B | GQA Transformer MoE | 32K | Texto · Uso general ligero | ~8–9 GiB Q4; cabe casi todo en VRAM | Contexto `<64K` |
| **DeepSeekMoE-16B** | 16B | ~2,8B | MHA Transformer MoE | 4K | Texto · Investigación base | ~9–10 GiB Q4; cabe en VRAM a `4K` | Fuera de rango `<64K` |
| **DeepSeek-V2-Lite** | 16B | 2,4B | MLA + MoE | 32K | Texto · Razonamiento ligero | ~9–10 GiB Q4; MLA deja margen en VRAM | Contexto `<64K` |
| **DeepSeek-Coder-V2-Lite** | 16B | 2,4B | MLA + MoE | 128K–160K | Texto · Programación | ~9–10 GiB Q4; viable `64K–128K` casi todo en VRAM | Candidato prioritario |
| **Ling-mini-2.0** *(Agregado)* | 16B | ~1,4B | MoE disperso de baja activación | 32K | Texto · Inferencia CPU+GPU ultrarrápida | ~9–10 GiB Q4; muy rápido en hardware modesto | Contexto `<64K` |
| **GPT-OSS-20B** | ~21B | 3,6B | GMA + atención alterna + MXFP4 | 128K | Texto · Razonamiento y herramientas | ~12–13 GiB MXFP4/Q4; híbrido VRAM + poca RAM | Candidato prioritario |
| **GPT-OSS-Safeguard-20B** | ~21B | 3,6B | GMA + atención alterna + MXFP4 | 128K | Texto · Moderación y clasificación por políticas | ~12–13 GiB; ideal como clasificador | Candidato especializado |
| **ERNIE-4.5-21B-A3B** *(Agregado)* | 21B | 3B | MoE (variantes PT / Thinking) | 128K | Texto · Razonamiento y propósito general | ~12–13 GiB Q4; híbrido cómodo en 16 GB RAM | Candidato a probar |
| **LFM2-24B-A2B** | 24B | ~2–2,4B | Híbrida ShortConv + 10 GQA | 32K | Texto · Agentes | ~14 GiB Q4; KV mínimo, híbrido rápido | Contexto `<64K` |
| **LFM2.5-24B-A2B** | 24B | ~2–2,4B | Híbrida ShortConv + 10 GQA | 128K–131K | Texto · Agentes y razonamiento | ~14 GiB Q4; ideal para `64K–128K` en 16 GB RAM | Candidato prioritario |
| **Gemma 4 26B-A4B** | ~25–26B | ~3,8–4B | Híbrida SWA + Global p-RoPE + Visión | 256K | Multimodal · General y razonamiento | ~15–16 GiB Q4; viable `64K–256K` con `mmproj` en CPU | Candidato prioritario |
| **Inkling-2-Mini** *(Agregado)* | ~26,4B | ~3,4–5,4B | `inkling2_loop` (bucle 24→48) + SWA + ShortConv | 1M | Multimodal · Razonamiento profundo | `16,28 GiB` Q4_K_M; **verificado `64K` y `256K`** | **[Probado](Inkling-2-Mini-CUDA.md)** |
| **Qwen3-30B-A3B** | 30B | 3B | GQA completo (48 capas) | 32K (128K YaRN) | Texto · Razonamiento | `~16,8 GiB` Q4; híbrido GPU+CPU vía `mmap` | Superado por `2507` |
| **Qwen3-30B-A3B-Instruct-2507** | 30B | 3B | GQA completo (48 capas) | 256K | Texto · Instrucciones | `~16,8 GiB` Q4; perfil equivalente a Coder `64K/256K` | Candidato directo |
| **Qwen3-30B-A3B-Thinking-2507** *(Agregado)* | 30B | 3B | GQA completo (48 capas) | 256K | Texto · Razonamiento largo | `~16,8 GiB` Q4; requiere KV `q4_0` para `256K` | Candidato directo |
| **Qwen3-Coder-30B-A3B** | 30B | ~3B | GQA completo (48 capas) | 256K | Texto · Programación | `16,75 GiB` Q4_K_M; **verificado `64K` y `256K`** | **[Probado](Qwen3-Coder-30B-A3B-CUDA.md)** |
| **Qwen3-VL-30B-A3B** *(Agregado)* | ~30–31B | ~3B | MoE Visión-Lenguaje (`Instruct`/`Thinking`) | 256K | Multimodal · Visión y documentos | Requiere `--no-mmproj-offload` en 12 GB VRAM | Candidato multimodal |
| **Qwen3-Omni-30B-A3B** | ~30B | ~3B* | Thinker-Talker multimodal | 128K | Audio/Visión/Texto · Interacción omni | Soporte parcial en `llama.cpp` (revisar proyector audio) | Verificar soporte GGUF |
| **GLM-4.7-Flash** *(Agregado)* | 30B | ~3B | **MLA** (`Glm4MoeLite`) | ~200K | Texto · Código, agentes y razonamiento | ~17 GiB Q4; KV comprimido MLA ideal para 12 GB VRAM | Candidato prioritario |
| **Nemotron 3 Nano 30B-A3B** | ~30–31,6B | ~3–3,5B | Híbrida Mamba-2 + 6 GQA (`nemotron_h_moe`, 128 exp, top-6) | 1M | Texto · Agentes, código y contexto largo | `21,27 GiB` UD-Q4_K_XL; KV mínimo (`844 MiB` a `256K q8_0`), **verificado `64K` y `256K`** | **[Probado](Nemotron-3-Nano-30B-A3B-CUDA.md)** |
| **Granite 4 Small-H** | 32B | 9B | Híbrida Mamba-2 + Atención | 128K | Texto · Empresarial, RAG y tool-calling | `9B` activos exigirán más CPU en `mmap` que los `3B` | Candidato a medir `tg` |
| **Qwen3.5-35B-A3B** | ~35B | ~3B | Híbrida 30 SSM + 10 GQA (40 bloques) | 256K | Multimodal/Texto · Uso general | `20,50 GiB` Q4_K_M; **verificado `64K` y `256K`** | **[Probado](Qwen3.5-35B-A3B-CUDA.md)** |
| **Qwen3.6-35B-A3B** | ~35B | ~3B | Híbrida 30 SSM + 10 GQA + MTP + Visión | 256K | Multimodal · Razonamiento y visión | `21,28 GiB` UD-Q4_K_XL; **verificado `64K` y `256K`** | **[Probado](Qwen3.6-35B-A3B-CUDA.md)** |
| **MiniCPM-V 4.7 35B-A3B** | ~35B | ~3B* | MoE multimodal (familia Qwen3.5/híbrida) | 256K | Multimodal · Visión de alta resolución | ~20–21 GiB Q4; usar `--no-mmproj-offload` | Candidato multimodal |
| **Ornith-1.5-35B-A3B** | ~35B | ~3B | MoE 256 exp (top-8) + MTP / Visión | 256K | Multimodal · Variante derivada | Similar a Qwen3.6 (`~21 GiB` Q4); desactivar MTP si aplica | Variante derivada |

<sub>*En modelos multimodales/omni, los ~3B activos corresponden al módulo de lenguaje por token; los codificadores de visión o audio añaden cómputo por parche o trama.</sub>

---

## Modelos MoE Uncensored / Abliterated (verificados y seguros)

<img src="assets/icons/exclamation-triangle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Todas las opciones de esta lista conservan arquitectura **MoE** (`16B–35B`) y han sido filtradas con criterios de **seguridad técnica y trazabilidad comunitaria** para uso local en `llama.cpp`:

- **Solo formato GGUF (sin ejecución arbitraria):** descarga únicamente archivos `.gguf` (pesos y metadatos estáticos). Evita formatos heredados basados en `pickle` (`.bin`/`.pt`) o repositorios que exijan ejecutar código remoto (`trust_remote_code`).
- **Trazabilidad y autores/cuantizadores conocidos:** variantes derivadas de modelos base oficiales mediante técnicas documentadas (*abliteration* direccional, **Heretic** de `p-e-w/heretic` o **PRISM**), publicadas o cuantizadas por perfiles habituales de Hugging Face (`huihui-ai`, `mradermacher`, `DavidAU`, `Ex0bit`, `HauhauCS`, `HeYujie`, `Olafangensan`, `ThalisAI`, `arhamania`).
- **Misma huella y perfil que su modelo base:** la *abliteration* modifica proyecciones internas sin cambiar el número de capas ni la arquitectura KV; por ello aplican las mismas reglas de `VRAM / RAM` (`12 GB VRAM + 16 GB RAM`) y los mismos perfiles `64K–256K` ya afinados en este repositorio.
- **Uso responsable:** *uncensored / abliterated* elimina la capa de rechazo (*refusal tuning*) para investigación, *red-teaming* y flujos sin falsos positivos; **no** garantiza veracidad factual y requiere *guardrails* en la aplicación si el servidor se expone más allá de la LAN de confianza.

| Modelo base (MoE) | Repositorio GGUF de referencia | Técnica / Variante | Total / Activos | Contexto nativo | Encaje en `16 GB RAM / 12 GB VRAM` (`64K–256K`) | Uso recomendado |
| --- | --- | --- | --- | --- | --- | --- |
| **Qwen3.6-35B-A3B** | `huihui-ai/Huihui-Qwen3.6-35B-A3B-abliterated-MTP-GGUF` | Abliterated + MTP (`qwen35moe`) | ~35B / ~3B | 256K | [Afinado `64K` y `256K`](Huihui-Qwen3.6-35B-A3B-abliterated-CUDA.md) (`Q4_K` `20,22 GiB`; `--spec-type none` recomendado frente a `draft-mtp`) | Razonamiento, agentes y visión sin rechazos |
| **Qwen3.5-35B-A3B** | `mradermacher/Huihui-Qwen3.5-35B-A3B-abliterated-GGUF`<br>`HeYujie/Qwen3.5-35B-A3B-abliterated-GGUF`<br>`HauhauCS/Qwen3.5-35B-A3B-Uncensored-HauhauCS-Aggressive`<br>`jiaojjjjje/Qwen3.5-35B-A3B-abliterated-GGUF` | Abliterated (`huihui-ai`, `HauhauCS` agresivo o *tapering* asimétrico) | ~35B / ~3B | 256K | Mismo ajuste que [Qwen3.5-35B-A3B-CUDA.md](Qwen3.5-35B-A3B-CUDA.md) (`Q4_K_M` ~20,5 GiB; admite `64K` y `256K` con offloading híbrido) | Uso general y multimodal sin rechazos |
| **Qwen3-Coder-30B-A3B** | `mradermacher/Huihui-Qwen3-Coder-30B-A3B-Instruct-abliterated-GGUF` (y `i1-GGUF`) | Abliterated sobre `Instruct` (`qwen3moe`) | 30B / ~3B | 256K | Mismo ajuste que [Qwen3-Coder-30B-A3B-CUDA.md](Qwen3-Coder-30B-A3B-CUDA.md) (`Q4_K_M` / `i1-Q4_K_M` ~16,8 GiB) | Programación, auditoría defensiva y scripts |
| **Qwen3-30B-A3B** (`2507` / base) | `mradermacher/Huihui-Qwen3-30B-A3B-Instruct-2507-abliterated-GGUF` (y `i1-GGUF`)<br>`mradermacher/Huihui-Qwen3-30B-A3B-Thinking-2507-abliterated-GGUF` (y `i1-GGUF`)<br>`mradermacher/Qwen3-30B-A3B-Gemini-Pro-High-Reasoning-2507-ABLITERATED-UNCENSORED-GGUF`<br>`mradermacher/Qwen3-30B-A3B-abliterated-GGUF` | Abliterated (`Instruct-2507`, `Thinking-2507`, *High Reasoning* y base) | 30B / 3B | 256K (`2507`) / 32K–128K (`base`) | Muy buen encaje en `12 GB VRAM + 16 GB RAM` con `Q4_K_M` / `i1-Q4_K_M` y KV cuantizado (`q8_0`) para `64K–256K` | Instrucciones directas y razonamiento largo sin censura |
| **Nemotron 3 Nano 30B-A3B** | `Ex0bit/Elbaz-NVIDIA-Nemotron-3-Nano-30B-A3B-PRISM` (`Q8_0`, `Q6_K`, `IQ4_XS`)<br>`mlasli/Nemotron-3.5-Lightning-30B-A3B-Heretic-Uncensored-Q4_K_M-GGUF` | **PRISM** (*Projected Refusal Isolation via Subspace Modification*) y **Heretic** | ~30–31.6B / ~3–3.5B | 1M | Mismo perfil híbrido Mamba-2 + MoE que [Nemotron-3-Nano-30B-A3B-CUDA.md](Nemotron-3-Nano-30B-A3B-CUDA.md) (estado recurrente constante en contexto largo) | Agentes, código y contexto largo (`64K–256K+`) |
| **GPT-OSS-20B** | `mradermacher/gpt-oss-20b-heretic-GGUF` (base `p-e-w/gpt-oss-20b-heretic`)<br>`DavidAU/OpenAi-GPT-oss-20b-HERETIC-uncensored-NEO-Imatrix-gguf`<br>`DavidAU/OpenAi-GPT-oss-20b-abliterated-uncensored-NEO-Imatrix-gguf` | **Heretic** (`p-e-w`) y **NEO Imatrix** | ~21B / 3.6B | 128K | Menor huella total (~21B); en cuantización de 4 bits cabe prácticamente entero en `12 GB VRAM` a `64K–128K` | Razonamiento rápido y alta velocidad local |
| **GLM-4.7-Flash** | `Olafangensan/GLM-4.7-Flash-heretic-GGUF`<br>`ThalisAI/GLM-4.7-Flash-heretic`<br>`DavidAU/GLM-4.7-Flash-Uncensored-Heretic-NEO-CODE-Imatrix-MAX-GGUF` | **Heretic** (v1.1.0 y `NEO-CODE-Imatrix`) sobre MLA (`Glm4MoeLite`) | 30B / ~3B | ~200K | MLA comprime drásticamente la caché KV, ideal para sostener `64K–200K` en `12 GB VRAM + 16 GB RAM` | Redacción técnica, código y contexto largo eficiente |
| **DeepSeek-Coder-V2-Lite** | `arhamania/DeepSeek-Coder-V2-Lite-Instruct-abliterated-GGUF` | Abliterated sobre MLA + MoE ligero | 16B / 2.4B | 128K–160K | Su peso total de `16B` en `Q4_K_M` entra completo dentro de `12 GB VRAM` dejando margen amplio para caché KV de `64K–128K` | Código ultraligero a máxima velocidad en VRAM |

> [!NOTE]
> **Verificación rápida antes de usar en `llama.cpp`:**
> 1. **Cuantización recomendada para `16 GB RAM + 12 GB VRAM`:** prioriza `Q4_K_M`, `i1-Q4_K_M`, `IQ4_XS` o `UD-Q4_K_XL` para no superar el margen de 16 GB de RAM del sistema cuando parte de los expertos MoE residen en CPU.
> 2. **Comprueba la tarjeta del repo y los metadatos GGUF:** confirma el enlace al modelo base oficial, que el archivo descargado sea exclusivamente `.gguf` (más `mmproj-*.gguf` solo si vas a usar visión, manteniendo `--no-mmproj-offload` para no consumir VRAM) y valida que `llama-server` reconozca la arquitectura esperada (`qwen35moe`, `qwen3moe`, `nemotron_h_moe`, etc.) con caché KV cuantizada (`--cache-type-k q8_0 --cache-type-v q8_0`).

---

## Modelos ya almacenados localmente (`C:\IA\Modelos`)

<img src="assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Inventario verificado en disco durante la sesión `Windows_Testing`:

| Archivo / Carpeta local | Tipo | Tamaño en disco | Estado |
| --- | --- | ---: | --- |
| `Qwen3.5-35B-A3B-Q4_K_M.gguf` | MoE híbrido (`qwen35moe`) | 20,50 GiB | [Afinado `64K` y `256K`](Qwen3.5-35B-A3B-CUDA.md) |
| `qwen36-UD-Q4_K_XL/` (`Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf` + `mmproj-F16.gguf`) | MoE híbrido multimodal | 21,28 GiB + 857,62 MiB | [Afinado `64K` y `256K`](Qwen3.6-35B-A3B-CUDA.md) |
| `Qwen3-Coder-30B-A3B/Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf` | MoE GQA (`qwen3moe`) | 16,75 GiB | [Afinado `64K` y `256K`](Qwen3-Coder-30B-A3B-CUDA.md) |
| `Inkling-2-Mini-Q4_K_M.gguf` | MoE bucle (`inkling2_loop`) | 16,28 GiB | [Afinado `64K` y `256K`](Inkling-2-Mini-CUDA.md) |
| `Nemotron-3-Nano-30B-A3B/Nemotron-3-Nano-30B-A3B-UD-Q4_K_XL.gguf` | MoE híbrido Mamba-2 + GQA (`nemotron_h_moe`) | 21,27 GiB | [Afinado `64K` y `256K`](Nemotron-3-Nano-30B-A3B-CUDA.md) |
| `Huihui-Qwen3.6-35B-A3B-abliterated-MTP/Huihui-Qwen3.6-35B-A3B-abliterated-ggml-model-Q4_K.gguf` (`+ mmproj-model-f16.gguf`) | MoE híbrido multimodal *uncensored* (`qwen35moe`) | 20,22 GiB + 857,62 MiB | [Afinado `64K` y `256K`](Huihui-Qwen3.6-35B-A3B-abliterated-CUDA.md) |
| `Qwen3-0.6B-Q4_K_M.gguf` | Modelo denso auxiliar (no MoE) | ~378 MiB | Auxiliar de pruebas rápidas / borrador |

## Siguientes candidatos recomendados para probar (`64K–256K`)

1. **`GLM-4.7-Flash` (`Q4_K_M`):** Para comparar MLA frente a GQA completo (`Qwen3-Coder`), híbrido Mamba-2 (`Nemotron-3-Nano`) e híbrido SSM (`Qwen3.5/3.6`) en `64K–200K`.
2. **`Gemma 4 26B-A4B` (`Q4_K_M`):** Arquitectura SWA+Global de 256K y menor huella total (~26B) para ganar más capas MoE residentes en VRAM.
3. **`LFM2.5-24B-A2B` / `LFM2.5-8B-A1B` y `Granite 4 Tiny-H`:** Para medir velocidad pura cuando la mayor parte (o el 100 %) del modelo cabe dentro de la RTX 3060 de 12 GB manteniendo `64K–128K` de contexto.
