# <img src="assets/icons/fa-flask.svg" width="24" height="24" align="absmiddle" alt=""> Laboratorio de IA Local, Agentes y *Skills* · RTX 3060 (12 GB VRAM / 32 GB RAM)

![Estado](https://img.shields.io/badge/Estado-Laboratorio_en_desarrollo_constante-d97706?style=flat-square)
![Hardware](https://img.shields.io/badge/Hardware-RTX_3060_12GB_%2B_32GB_RAM-198754?style=flat-square)
![Backend](https://img.shields.io/badge/Motor-llama.cpp_CUDA-0d6efd?style=flat-square)
![Agentes](https://img.shields.io/badge/Agentes_%26_Skills-Antigravity_%7C_Claude_%7C_VS_Code-6f42c1?style=flat-square)
![OS](https://img.shields.io/badge/Sistemas-Windows_11_%2B_Ubuntu_26.04_LTS-77216F?style=flat-square)

> [!WARNING]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="16" height="16" align="absmiddle" alt=""> **Modo laboratorio y bitácora en evolución constante:** Este repositorio documenta pruebas reales en curso. Los perfiles de inferencia, parámetros de `llama.cpp`, configuraciones de agentes, métricas y *skills* aquí reunidos se actualizan continuamente conforme realizo nuevas mediciones y desarrollos.

Este repositorio es mi **laboratorio integral de Inteligencia Artificial local y flujo agéntico** sobre una estación con **NVIDIA RTX 3060 de 12 GB de VRAM y 32 GB de RAM**. Lo que nació como una bitácora para exprimir modelos GGUF con **`llama.cpp` CUDA** en **Windows 11** y **Ubuntu 26.04 LTS** hoy abarca todo el ecosistema de trabajo diario:

1. **Inferencia local de alto rendimiento (`64K`–`256K` en LAN):** afinamiento de arquitecturas MoE (`30B–35B` como `Qwen4-35B-A3B`) y densas ternarias en `12 GB` de VRAM + `32 GB` de RAM, exponiendo `llama-server` para toda la red local.
2. **Conexión de agentes y entornos de código:** integración directa de **Claude Code Desktop / CLI** (`/v1/messages`), **Antigravity** y **VS Code** (**`Copilot`** para flujos con *skills*, y **`Continue`** exclusivamente para chat/edición directa sin *skills*) contra modelos locales y flujos híbridos.
3. **Construcción de *Skills* propias + colección oficial de Claude:** desarrollo de nuestras propias *skills* especializadas a partir de casos reales y adopción curada de las *skills* abiertas de **Claude (Anthropic)** bajo una única fuente de verdad compartida entre todos los agentes.

> [!TIP]
> <img src="assets/icons/speedometer2.svg" width="15" height="15" align="absmiddle" alt=""> **Comparativa Windows 11 vs Ubuntu 26.04 LTS en el mismo hardware:** En las mediciones comparativas iniciales con `llama.cpp b12977` (`MSVC`) sobre Windows 11 frente a **Ubuntu 26.04.1 LTS** (`nvidia-driver-620-open`, `b13035` con `GGML_NATIVE=ON` + `SM_86`, gobernador CPU `performance` y planificador nativo EEVDF), Linux escaló hasta `5120 MiB` (`64K`) y `4096 MiB` (`128K`), saltando de `45–48 t/s` (`64K`) / `39–44 t/s` (`128K`) a **`60,68–62,55 t/s` en `64K`** y **`57,39–59,13 t/s` en `128K` `q8_0`**. Posteriormente (26 de dic.), la compilación híbrida en **Windows 11** (`9835ebd`, `CUDA 13.5` + **LLVM Clang 23 `znver3`** + `libomp`, `--load-mode dio`, `--moe-cache-mib 4480`, `LLAMA_MOE_CACHE_WARMUP=0` y `KMP_BLOCKTIME=200`) cerró gran parte de la brecha en `128K`, alcanzando **`387,17 pp` / `46,03–49,61 t/s` de media y ráfagas de hasta `55,62 t/s`**.

---

## Estructura del laboratorio

| Carpeta | Contenido | Acceso rápido |
| --- | --- | --- |
| **[`perfiles/`](perfiles/)** | Benchmarks verificados y comandos listos para pegar (`llama-server` / `llama-bench`) en Windows 11 y Ubuntu 26.04 LTS. | [Ver tabla de perfiles](#perfiles-por-modelo) |
| **[`Scripts/`](Scripts/README.md)** | Scripts de compilación híbrida (`CUDA + Clang znver3`), lanzadores Windows 11 (`iniciar_llama_turbo.*`) y benchmark reproducible (`REQ1`–`REQ4`). | [Ver `Scripts/`](Scripts/README.md) |
| **[`catalogos/`](catalogos/)** | Comparativas técnicas de arquitecturas MoE (`3,8B–35B`), selección para programación e inventario *uncensored*. | [Modelos MoE](catalogos/Modelos-MoE.md) · [Programación](catalogos/Modelos-MoE-Programacion.md) · [Sin censura](catalogos/Modelos-MoE-Uncensored.md) |
| **[`guias/`](guias/)** | Conexión de clientes y agentes de código contra `llama-server` en local o LAN (`--alias claude-sonnet-4-5`, `netsh portproxy` para Claude Desktop y `config.yaml` de Continue). | [Clientes y agentes](guias/clientes_agentes.md) · [Claude Desktop](guias/claude_code_desktop_lan.md) · [VS Code Continue](guias/vscode_continue_lan.md) |
| **[`skills/`](skills/README.md)** | Biblioteca centralizada de **18 *skills*** (desarrollos propios + colección oficial Apache 2.0 de Claude) y sincronizador sin *fork*. | [Catálogo de *Skills*](skills/README.md) · [`sync_upstream.py`](skills/sync_upstream.py) |

---

## Agentes y laboratorio de *Skills* (propias + Claude)

<img src="assets/icons/journal-code.svg" width="16" height="16" align="absmiddle" alt=""> En lugar de mantener instrucciones aisladas en cada editor, centralizamos en [`skills/`](skills/README.md) (y registramos automáticamente mediante [`.agents/skills.json`](.agents/skills.json)) todo el conocimiento procedimental que usan nuestros agentes compatibles (**Antigravity**, **Claude Code CLI / Desktop** y **VS Code con GitHub Copilot**):

- **Construcción de nuestras propias *Skills* (sufijo `-wc`):** diseñamos y refinamos *skills* nacidas de nuestros propios proyectos y sesiones de depuración — empezando por [`games-puzle-wc`](skills/games-puzle-wc/SKILL.md) (arquitectura desacoplada, contrato de coordenadas absolutas, renderizado con `set_clip` y pruebas *headless* para juegos de puzle con Python y `pygame`), usando el sufijo `-wc` para distinguirlas sin colisiones frente a catálogos oficiales, e iremos sumando nuevas *skills* conforme avancen los experimentos del laboratorio.
- **Adopción curada de *Skills* oficiales de Claude (Anthropic):** integramos las mejores *skills* abiertas (Apache 2.0) tanto extraídas de **Claude Desktop** como del repositorio oficial [`anthropics/skills`](https://github.com/anthropics/skills) — incluyendo creación y evaluación de *skills* ([`skill-creator`](skills/skill-creator/SKILL.md)), servidores MCP ([`mcp-builder`](skills/mcp-builder/SKILL.md)), API de Claude ([`claude-api`](skills/claude-api/SKILL.md)), automatización con Playwright ([`webapp-testing`](skills/webapp-testing/SKILL.md)), diseño de interfaces ([`frontend-design`](skills/frontend-design/SKILL.md), [`web-artifacts-builder`](skills/web-artifacts-builder/SKILL.md)) y procesamiento avanzado de documentos ([`pdf`](skills/pdf/SKILL.md), [`docx`](skills/docx/SKILL.md), [`pptx`](skills/pptx/SKILL.md), [`xlsx`](skills/xlsx/SKILL.md)).
- **Verificación periódica sin *fork*:** con [`python skills/sync_upstream.py`](skills/sync_upstream.py) comprobamos cada cierto tiempo si salieron mejoras en el repositorio oficial de Anthropic o si creamos nuevas *skills* locales junto a Claude Desktop, incorporándolas sin degradar versiones locales más recientes.
- **Clientes conectados a IA local:** en [`guias/clientes_agentes.md`](guias/clientes_agentes.md) está el índice general, con guías dedicadas paso a paso para **[Claude Code Desktop en Windows 11 LAN](guias/claude_code_desktop_lan.md)** (`netsh portproxy` a `127.0.0.1:8080`, `--alias claude-sonnet-4-5`, `x-api-key`, `sk-ant-api03-...` y timeout `600` s) y **[VS Code + Continue](guias/vscode_continue_lan.md)** (reservado para chat y edición directa sin *skills*, tras verificar que no gestiona de forma fiable la carga progresiva ni los scripts adjuntos de `SKILL.md`), además de **Claude Code CLI** (`settings.json`) directamente contra `Qwen4-35B-A3B` en `llama-server`.

---

## Perfiles por modelo

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Resumen actual de perfiles y mediciones registradas en la **RTX 3060 (12 GB VRAM)**:

| Estado | Modelo | Perfil documentado | Resultado registrado |
| :---: | --- | --- | --- |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3.5-35B-A3B · Q4_K_M](perfiles/Qwen3.5-35B-A3B-CUDA.md) | CUDA `64K` (`q8_0`, `-ub 1024`) y `256K` (`q4_0`/`q8_0`, `-ub 512`), acceso LAN | 61,78 t/s pp y 21,34 t/s tg a 64K `q8_0` (`61,40 / 24,16 t/s` en `llama-server`); 38,65 t/s pp y 20,23 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3.6-35B-A3B · UD-Q4_K_XL](perfiles/Qwen3.6-35B-A3B-CUDA.md) | CUDA `64K`/`256K`, multimodal (`--no-mmproj-offload`) y acceso LAN | 59,73 t/s pp y 21,09 t/s tg a 64K `q8_0` (`56,84 / 23,28 t/s` en `llama-server`); 38,93 t/s pp y 20,01 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Huihui-Qwen3.6-35B-A3B-abliterated · Q4_K](perfiles/Huihui-Qwen3.6-35B-A3B-abliterated-CUDA.md) | CUDA `64K`/`256K` *uncensored*, multimodal (`--no-mmproj-offload`), `--spec-type none` y LAN | 58,12 t/s pp y 23,00 t/s tg a 64K `q8_0` (`54,66 / 25,72 t/s` en `llama-server`, hasta `24,81 t/s` tg en frío con `-ub 512`); 42,38 t/s pp y 23,10 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 128K verificado" alt="Verificado"> | [Qwen4-35B-A3B · UD-Q4_K_XL](perfiles/Qwen4-35B-A3B-CUDA.md) | CUDA `128K` Turbo híbrido (`Clang znver3`, `--load-mode dio`, `--moe-cache-mib 4480 --moe-cache-cpu-share 0.90`, `draft-mtp n=3` KV `q8_0`, `-t 8 --prio 1`) y `64K` `b12977` | **`387,17 / 46,03–49,61 t/s`** (ráfagas hasta **`55,62 t/s`**, `857 MiB` VRAM libres) a `128K` `q8_0` en Windows 11; **`365,92 / 45,01–47,83 t/s`** en `64K` (`b12977`, **32 GB RAM / 12 GB VRAM**). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento Linux 64K y 128K verificado" alt="Verificado"> | [Qwen4-35B-A3B · UD-Q4_K_XL (Linux)](perfiles/Qwen4-35B-A3B-CUDA-Linux.md) | Ubuntu 26.04 LTS (`performance`, `b13035` nativo), CUDA `64K`/`128K` (`q8_0`, `--fit-target 768`, `--moe-cache-mib 5120/4096 --moe-cache-cpu-share 0.90`, `draft-mtp n=1`) y LAN | **`439,17 / 60,68–62,55 t/s`** en `llama-server` `64K` (`4,84–5,05 GiB` RAM libres, `427–571 MiB` VRAM libres); **`419,00 / 57,39–59,13 t/s`** a `128K` `q8_0` (`4,66 GiB` RAM libres, **+31–49 % vs Windows**). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3-Coder-30B-A3B-Instruct · Q4_K_M](perfiles/Qwen3-Coder-30B-A3B-CUDA.md) | CUDA `64K` (`q4_0`/`q8_0`, `-ub 1024`) y `256K` (`q4_0`, `-ub 512`), acceso LAN | Hasta 84,90 t/s pp y 18,24 t/s tg en frío (`215,36 / 20,14 t/s` en `llama-server` caliente) a 64K `q4_0`; 41,37 t/s pp y 10,59 t/s tg a 256K (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Inkling-2-Mini · Q4_K_M](perfiles/Inkling-2-Mini-CUDA.md) | CUDA `64K` (`q8_0`/`q4_0`) y `256K` (`q4_0`) con bloques en bucle fijados en GPU, acceso LAN | Hasta 51,62 t/s pp y 16,97 t/s tg en `llama-server` a 64K `q8_0`; 27,35 t/s pp y 12,62 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Nemotron-3-Nano-30B-A3B · UD-Q4_K_XL](perfiles/Nemotron-3-Nano-30B-A3B-CUDA.md) | CUDA `64K` (`q8_0`, `-ub 1024`) y `256K` (`q4_0`/`q8_0`), `--cache-ram 512`, acceso LAN | 38,98 t/s pp y 18,29 t/s tg a 64K `q8_0` (`37,94 / 12,25 t/s` en `llama-server`); 34,69 t/s pp y 12,02 t/s tg a 256K `q4_0` (16 GB RAM / 12 GB VRAM). |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento Full-GPU 64K/160K y 256K verificado" alt="Verificado"> | [Ternary-Bonsai-2-27B · Q2_0 (Denso Ternario)](perfiles/Ternary-Bonsai-2-27B-CUDA.md) | CUDA `64K` Full-GPU (`q8_0` + `mmproj` en GPU), `160K` 100 % VRAM (`q4_0`), `256K` y LAN | **65/65 capas en GPU:** `572,69 t/s` pp y `32,55–33,41 t/s` tg en `llama-server` `64K`; `566,58 / 32,33–33,37 t/s` a `160K` (`578,58 / 33,01 t/s` a `128K`); `6,48–8,09 t/s` tg a `256K` `q4_0`. |

---

## Antes de pegar un comando

- <img src="assets/icons/gpu-card.svg" width="16" height="16" align="absmiddle" alt=""> **Entornos de referencia (Windows 11 + Ubuntu 26.04 LTS):**
  - **Windows 11:** NVIDIA RTX 3060 de 12 GB de VRAM, Ryzen 5 5600XT de 6 núcleos y builds `b12621` (`e50c254a2`), **`b12977`** (`1579b0254`, CUDA 13.5) y compilación local híbrida **`9835ebd`** (`CUDA 13.5 sm_86` + `LLVM Clang 23 znver3` + `libomp` para el perfil `128K` Turbo de `Qwen4-35B-A3B`). [Versión de referencia b12621](https://github.com/ggml-org/llama.cpp/releases/tag/b12621) · [Release b12977](https://github.com/ggml-org/llama.cpp/releases/tag/b12977)
  - **Linux (Ubuntu 26.04.1 LTS `resolute`):** mismo Ryzen 5 5600XT + RTX 3060 12 GB con kernel `7.0.0-44-generic`, driver `nvidia-driver-620-open` (`620.73.04`, CUDA 13.5), gobernador CPU en `performance` (`sudo cpupower frequency-set -g performance`) y `llama.cpp` **`b13035`** (`8e821c7292`) compilado nativamente (`GGML_NATIVE=ON`, `SM_86`, `LLAMA_BUILD_UI=ON` para incluir el chat web en `llama-server`). La migración de pruebas a Linux arrancó con [Qwen4-35B-A3B (Linux)](perfiles/Qwen4-35B-A3B-CUDA-Linux.md) y seguirá incorporando nuevos modelos próximamente.
- <img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> **Evolución de memoria del equipo:** las pruebas iniciales en Windows (`Qwen3.5`, `Qwen3.6`, `Huihui-Qwen3.6`, `Qwen3-Coder`, `Inkling-2-Mini`, `Nemotron-3-Nano` y `Ternary-Bonsai-2-27B`) se ejecutaron con **16 GB de RAM (`15,93 GiB`) y 12 GB de VRAM**; desde el 4 de diciembre (`Qwen4-35B-A3B` a `64K` y `128K` en Windows y Ubuntu) el laboratorio opera con **32 GB de RAM (`31,93 GiB` física / `30,27 GiB` visibles en Linux) y 12 GB de VRAM**.
- <img src="assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> **Disponibilidad LAN:** todos los perfiles de `llama-server` escuchan en `--host 0.0.0.0:8080`. [Regla de firewall e IPv4 en Windows](perfiles/Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan) (en Ubuntu con `ufw`: `sudo ufw allow 8080/tcp`).
- <img src="assets/icons/journal-code.svg" width="16" height="16" align="absmiddle" alt=""> **Catálogos MoE, *skills* y guías de agentes:**
  - [guias/clientes_agentes.md](guias/clientes_agentes.md) — Índice de clientes y agentes (**Claude Code CLI**, **Claude Code Desktop** y **VS Code + Continue**) en local o LAN (`10.10.10.106:8080`).
    - [guias/claude_code_desktop_lan.md](guias/claude_code_desktop_lan.md) — Guía paso a paso verificada para **Claude Code Desktop (Windows 11)** con `netsh portproxy`, `--alias claude-sonnet-4-5`, `x-api-key` y *troubleshooting*.
    - [guias/vscode_continue_lan.md](guias/vscode_continue_lan.md) — Configuración `config.yaml` (*Thinking* + *Directo / Edit*, `128K` LAN) y compatibilidad de alias para **VS Code + Continue**.
  - [skills/README.md](skills/README.md) — Biblioteca centralizada de **18 *skills*** (desarrollo propio + colección oficial Apache 2.0 de Claude) y verificador periódico `sync_upstream.py`.
  - [catalogos/Modelos-MoE.md](catalogos/Modelos-MoE.md) — Catálogo técnico oficial actualizado (`3,8B–35B` MoE), arquitecturas KV e inventario en `D:\3 Modelos`.
  - [catalogos/Modelos-MoE-Programacion.md](catalogos/Modelos-MoE-Programacion.md) — Guía detallada de los mejores MoE para programar (`3B–30B`).
  - [catalogos/Modelos-MoE-Uncensored.md](catalogos/Modelos-MoE-Uncensored.md) — Listado verificado de los mejores MoE sin censura (*abliterated / Heretic / PRISM*).
- <img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> **Ejecución:** en **Windows**, pega los bloques completos en **CMD** o **Visual Studio Developer Command Prompt (x64)** manteniendo `^` al final de cada línea; en **Linux / Ubuntu**, pega los bloques `bash` manteniendo `\` al final de cada línea y ajusta las rutas de tus binarios (`/home/wcuro/IA/Llama/build/bin`) y GGUF (`/home/wcuro/IA/Modelos`) si usas otra carpeta.
- <img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Arranca un perfil a la vez. Todos usan el puerto `8080` y comparten los recursos de la RTX 3060. Si vas a cambiar de perfil, detén el servidor anterior con `Ctrl+C`.

---

<sub>Iconos de interfaz provenientes de [Bootstrap Icons](https://icons.getbootstrap.com/) (MIT) y [Font Awesome Free](https://fontawesome.com/) (CC BY 4.0).</sub>
