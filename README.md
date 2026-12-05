# <img src="assets/icons/journal-code.svg" width="26" height="26" align="absmiddle" alt=""> Mi bitácora de afinamiento de llama.cpp en RTX 3060

![Estado](https://img.shields.io/badge/Estado-Notas_en_desarrollo_constante-d97706?style=flat-square)
![GPU](https://img.shields.io/badge/GPU-RTX_3060_12GB-198754?style=flat-square)
![Backend](https://img.shields.io/badge/Backend-llama.cpp_CUDA-0d6efd?style=flat-square)

> [!WARNING]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="16" height="16" align="absmiddle" alt=""> **Modo notas en desarrollo constante:** Este repositorio funciona como una bitácora de pruebas en curso. Los comandos, parámetros, métricas y observaciones aquí documentados pueden cambiar de un momento a otro a medida que se realicen nuevas mediciones y ajustes.

Aquí registro los ajustes con los que busco sacar el máximo provecho de cada modelo en mi RTX 3060 de 12 GB. Cada guía incluye comandos listos para pegar en Windows, los resultados que registré y las decisiones que tomé para equilibrar rendimiento, calidad de las respuestas y estabilidad. Iré agregando scripts y configuraciones reutilizables a medida que avance la bitácora.

## Perfiles por modelo

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Resumen actual de perfiles y mediciones registradas:

| Estado | Modelo | Perfil documentado | Resultado registrado |
| :---: | --- | --- | --- |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3.5-35B-A3B · Q4_K_M](Qwen3.5-35B-A3B-CUDA.md) | CUDA `64K` (`q8_0`, `-ub 1024`) y `256K` (`q4_0`/`q8_0`, `-ub 512`), acceso LAN | 61,78 t/s pp y 21,34 t/s tg a 64K `q8_0` (`61,40 / 24,16 t/s` en `llama-server`); 38,65 t/s pp y 20,23 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3.6-35B-A3B · UD-Q4_K_XL](Qwen3.6-35B-A3B-CUDA.md) | CUDA `64K`/`256K`, multimodal (`--no-mmproj-offload`) y acceso LAN | 59,73 t/s pp y 21,09 t/s tg a 64K `q8_0` (`56,84 / 23,28 t/s` en `llama-server`); 38,93 t/s pp y 20,01 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Huihui-Qwen3.6-35B-A3B-abliterated · Q4_K](Huihui-Qwen3.6-35B-A3B-abliterated-CUDA.md) | CUDA `64K`/`256K` *uncensored*, multimodal (`--no-mmproj-offload`), `--spec-type none` y LAN | 58,12 t/s pp y 23,00 t/s tg a 64K `q8_0` (`54,66 / 25,72 t/s` en `llama-server`, hasta `24,81 t/s` tg en frío con `-ub 512`); 42,38 t/s pp y 23,10 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 128K verificado" alt="Verificado"> | [Qwen4-35B-A3B · UD-Q4_K_XL](Qwen4-35B-A3B-CUDA.md) | CUDA `64K`/`128K` (`q8_0`, `--load-mode none`, `--moe-cache-mib 2048/1024 --moe-cache-cpu-share 0.95`, `draft-mtp n=1`, `--no-mmproj-offload`) y LAN | **`365,92 / 45,01–47,83 t/s`** en `llama-server` `64K` (`4,68–5,22 GiB` RAM libres; o `522,05 / 31,76 t/s` sin MTP); **`357,02 / 38,63–44,13 t/s`** a `128K` `q8_0` (`4,44 GiB` RAM libres, **32 GB RAM / 12 GB VRAM**). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3-Coder-30B-A3B-Instruct · Q4_K_M](Qwen3-Coder-30B-A3B-CUDA.md) | CUDA `64K` (`q4_0`/`q8_0`, `-ub 1024`) y `256K` (`q4_0`, `-ub 512`), acceso LAN | Hasta 84,90 t/s pp y 18,24 t/s tg en frío (`215,36 / 20,14 t/s` en `llama-server` caliente) a 64K `q4_0`; 41,37 t/s pp y 10,59 t/s tg a 256K (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Inkling-2-Mini · Q4_K_M](Inkling-2-Mini-CUDA.md) | CUDA `64K` (`q8_0`/`q4_0`) y `256K` (`q4_0`) con bloques en bucle fijados en GPU, acceso LAN | Hasta 51,62 t/s pp y 16,97 t/s tg en `llama-server` a 64K `q8_0`; 27,35 t/s pp y 12,62 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Nemotron-3-Nano-30B-A3B · UD-Q4_K_XL](Nemotron-3-Nano-30B-A3B-CUDA.md) | CUDA `64K` (`q8_0`, `-ub 1024`) y `256K` (`q4_0`/`q8_0`), `--cache-ram 512`, acceso LAN | 38,98 t/s pp y 18,29 t/s tg a 64K `q8_0` (`37,94 / 12,25 t/s` en `llama-server`); 34,69 t/s pp y 12,02 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento Full-GPU 64K/160K y 256K verificado" alt="Verificado"> | [Ternary-Bonsai-2-27B · Q2_0 (Denso Ternario)](Ternary-Bonsai-2-27B-CUDA.md) | CUDA `64K` Full-GPU (`q8_0` + `mmproj` en GPU), `160K` 100 % VRAM (`q4_0`), `256K` y LAN | **65/65 capas en GPU:** `572,69 t/s` pp y `32,55–33,41 t/s` tg en `llama-server` `64K`; `566,58 / 32,33–33,37 t/s` a `160K` (`578,58 / 33,01 t/s` a `128K`); `6,48–8,09 t/s` tg a `256K` `q4_0`. |

## Antes de pegar un comando

- <img src="assets/icons/gpu-card.svg" width="16" height="16" align="absmiddle" alt=""> Los perfiles parten de **Windows 11, NVIDIA RTX 3060 de 12 GB de VRAM y `llama.cpp` con CUDA ya operativo**. El equipo de referencia usa un Ryzen 5 5600XT de 6 núcleos y el build `b12621` (`e50c254a2`), más **`b12977`** (`1579b0254`, CUDA 13.5) requerido para **`Qwen4-35B-A3B`**. [Versión de referencia b12621](https://github.com/ggml-org/llama.cpp/releases/tag/b12621) · [Release b12977](https://github.com/ggml-org/llama.cpp/releases/tag/b12977)
- <img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> **Equipo activo en pruebas:** las pruebas de los 7 modelos anteriores (`Qwen3.5`, `Qwen3.6`, `Huihui-Qwen3.6`, `Qwen3-Coder`, `Inkling-2-Mini`, `Nemotron-3-Nano` y `Ternary-Bonsai-2-27B`) se ejecutaron con **16 GB de RAM (`15,93 GiB`) y 12 GB de VRAM**; desde el 4 de diciembre (`Qwen4-35B-A3B` a `64K` y `128K`) el equipo se actualizó a **32 GB de RAM (`31,93 GiB` física) y 12 GB de VRAM** (con mediciones intermedias en 20 GB RAM). Las mediciones iniciales del 29 de noviembre de `Qwen3.5` y `Qwen3.6` también se hicieron con **32 GB de RAM**.
- <img src="assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> **Disponibilidad LAN:** todos los perfiles de `llama-server.exe` escuchan en `--host 0.0.0.0:8080`. [Regla de firewall e IPv4](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan)
- <img src="assets/icons/journal-code.svg" width="16" height="16" align="absmiddle" alt=""> **Catálogos MoE dedicados:**
  - [Modelos-MoE.md](Modelos-MoE.md) — Catálogo técnico oficial actualizado (`3,8B–35B` MoE), arquitecturas KV e inventario en `D:\3 Modelos`.
  - [Modelos-MoE-Programacion.md](Modelos-MoE-Programacion.md) — Guía detallada de los mejores MoE para programar (`3B–30B`).
  - [Modelos-MoE-Uncensored.md](Modelos-MoE-Uncensored.md) — Listado verificado de los mejores MoE sin censura (*abliterated / Heretic / PRISM*).
- <img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Ejecuta los bloques en **CMD** o en **Visual Studio Developer Command Prompt (x64)**. Pega el bloque completo y deja `^` como último carácter de cada línea continuada. Ajusta `C:\IA\llama.cpp\build-cuda\bin\Release` y las rutas de los GGUF si tus archivos están en otra carpeta. Cada guía indica la cuantización utilizada.
- <img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Arranca un perfil a la vez. Todos usan el puerto `8080` y comparten los recursos de la RTX 3060. Si vas a cambiar de perfil, detén el servidor anterior con `Ctrl+C`.

---

<sub>Iconos de interfaz provenientes de [Bootstrap Icons](https://icons.getbootstrap.com/) (MIT) y [Font Awesome Free](https://fontawesome.com/) (CC BY 4.0).</sub>
