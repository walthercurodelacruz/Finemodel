# <img src="assets/icons/fa-flask.svg" width="24" height="24" align="absmiddle" alt=""> Laboratorio de IA Local, Agentes y *Skills* · RTX 3060 (12 GB VRAM / 32 GB RAM)

![Estado](https://img.shields.io/badge/Estado-Laboratorio_en_desarrollo_constante-d97706?style=flat-square)
![Hardware](https://img.shields.io/badge/Hardware-RTX_3060_12GB_%2B_32GB_RAM-198754?style=flat-square)
![Backend](https://img.shields.io/badge/Motor-llama.cpp_CUDA-0d6efd?style=flat-square)
![Agentes](https://img.shields.io/badge/Agentes_%26_Skills-Antigravity_%7C_Claude_%7C_VS_Code-6f42c1?style=flat-square)
![OS](https://img.shields.io/badge/Sistemas-Windows_11_%2B_Ubuntu_26.04_LTS-77216F?style=flat-square)

> [!WARNING]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="16" height="16" align="absmiddle" alt=""> **Modo laboratorio y bitácora en evolución constante:** Este repositorio documenta pruebas reales en curso. Los perfiles de inferencia, parámetros de `llama.cpp`, configuraciones de agentes, métricas y *skills* aquí reunidos se actualizan continuamente conforme realizo nuevas mediciones y desarrollos.

Este repositorio es mi **laboratorio integral de Inteligencia Artificial local y flujo agéntico** sobre una estación con **NVIDIA RTX 3060 de 12 GB de VRAM y 32 GB de RAM**. Lo que nació como una bitácora para exprimir modelos GGUF con **`llama.cpp` CUDA** en **Windows 11** y **Ubuntu 26.04 LTS** hoy abarca todo el ecosistema de trabajo diario:

1. **Inferencia local de alto rendimiento (`128K` en LAN):** afinamiento centrado en **`128K` de contexto** sobre `Qwen4-35B-A3B` (`UD-Q4_K_XL` + visión) con `12 GB` de VRAM + `32 GB` de RAM (`32 GB` de paginación en Windows 11), exponiendo `llama-server` para toda la red local.
2. **Conexión de agentes y entornos de código:** integración directa de **Claude Code Desktop / CLI** (`/v1/messages`), **Antigravity** y **VS Code** (**`Copilot`** para flujos con *skills*, y **`Continue`** exclusivamente para chat/edición directa sin *skills*) en **Windows 11**, **Ubuntu** y **Fedora**.
3. **Construcción de *Skills* propias + colección oficial de Claude:** desarrollo de *skills* propias a partir de casos reales y adopción curada de *skills* abiertas de **Claude (Anthropic)** bajo una única fuente de verdad compartida entre todos los agentes.

---

## Estructura del laboratorio

| Carpeta | Contenido | Acceso rápido |
| --- | --- | --- |
| **[`perfiles/`](perfiles/)** | Benchmarks verificados a `128K` y comandos listos para pegar (`llama-server`) en Windows 11 y Ubuntu 26.04 LTS. | [Ver resultados `128K`](#resultados-verificados-a-128k-qwen4-35b-a3b) |
| **[`Scripts/`](Scripts/README.md)** | Scripts de compilación híbrida (`CUDA + Clang znver3`), lanzadores Windows 11 (`iniciar_llama_turbo.*`) y plantillas Jinja por modelo/SO. | [Ver `Scripts/`](Scripts/README.md) |
| **[`catalogos/`](catalogos/)** | Comparativas técnicas de arquitecturas MoE (`3,8B–35B`), selección para programación e inventario *uncensored*. | [Modelos MoE](catalogos/Modelos-MoE.md) · [Programación](catalogos/Modelos-MoE-Programacion.md) · [Sin censura](catalogos/Modelos-MoE-Uncensored.md) |
| **[`guias/`](guias/)** | Guías organizadas por SO (`Windows/`, `Linux/`, `Multiplataforma/`) para conectar clientes a `llama-server` e instalar *Skills*. | [Clientes y agentes](guias/clientes_agentes.md) · [Guías Windows](guias/Windows/claude_code_desktop_lan.md) · [Guías Linux](guias/Linux/claude_code_desktop_fedora_lan.md) · [VS Code Continue](guias/Multiplataforma/vscode_continue_lan.md) |
| **[`skills/`](skills/README.md)** | Biblioteca centralizada de **18 *skills*** (desarrollos propios + colección oficial Apache 2.0 de Claude) y sincronizador sin *fork*. | [Catálogo de *Skills*](skills/README.md) · [`sync_upstream.py`](skills/sync_upstream.py) |

---

## Agentes y laboratorio de *Skills* (propias + Claude)

<img src="assets/icons/journal-code.svg" width="16" height="16" align="absmiddle" alt=""> En lugar de mantener instrucciones aisladas en cada editor, centralizamos en [`skills/`](skills/README.md) (y registramos automáticamente mediante [`.agents/skills.json`](.agents/skills.json)) todo el conocimiento procedimental que usan nuestros agentes compatibles (**Antigravity**, **Claude Code CLI / Desktop** y **VS Code con GitHub Copilot**):

- **Construcción de nuestras propias *Skills* (sufijo `-wc`):** diseñamos y refinamos *skills* nacidas de nuestros propios proyectos y sesiones de depuración — empezando por [`games-puzle-wc`](skills/games-puzle-wc/SKILL.md) (arquitectura desacoplada, contrato de coordenadas absolutas, renderizado con `set_clip` y pruebas *headless* para juegos de puzle con Python y `pygame`), usando el sufijo `-wc` para distinguirlas sin colisiones frente a catálogos oficiales, e iremos sumando nuevas *skills* conforme avancen los experimentos del laboratorio.
- **Adopción curada de *Skills* oficiales de Claude (Anthropic):** integramos las mejores *skills* abiertas (Apache 2.0) tanto extraídas de **Claude Desktop** como del repositorio oficial [`anthropics/skills`](https://github.com/anthropics/skills) — incluyendo creación y evaluación de *skills* ([`skill-creator`](skills/skill-creator/SKILL.md)), servidores MCP ([`mcp-builder`](skills/mcp-builder/SKILL.md)), API de Claude ([`claude-api`](skills/claude-api/SKILL.md)), automatización con Playwright ([`webapp-testing`](skills/webapp-testing/SKILL.md)), diseño de interfaces ([`frontend-design`](skills/frontend-design/SKILL.md), [`web-artifacts-builder`](skills/web-artifacts-builder/SKILL.md)) y procesamiento avanzado de documentos ([`pdf`](skills/pdf/SKILL.md), [`docx`](skills/docx/SKILL.md), [`pptx`](skills/pptx/SKILL.md), [`xlsx`](skills/xlsx/SKILL.md)).
- **Verificación periódica sin *fork*:** con [`python skills/sync_upstream.py`](skills/sync_upstream.py) comprobamos cada cierto tiempo si salieron mejoras en el repositorio oficial de Anthropic o si creamos nuevas *skills* locales junto a Claude Desktop, incorporándolas sin degradar versiones locales más recientes.
- **Clientes conectados a IA local:** en [`guias/clientes_agentes.md`](guias/clientes_agentes.md) está el índice general, organizado por sistema operativo con guías dedicadas para **[Claude Code Desktop en Windows 11 LAN](guias/Windows/claude_code_desktop_lan.md)**, **[Instalar *Skills* en Windows 11](guias/Windows/instalar_skills.md)**, **[Claude Code Desktop en Linux (Fedora / Ubuntu)](guias/Linux/claude_code_desktop_fedora_lan.md)**, **[Instalar *Skills* en Linux](guias/Linux/instalar_skills.md)** y **[VS Code + Continue](guias/Multiplataforma/vscode_continue_lan.md)** (Windows 11 / Ubuntu / Fedora para chat y edición directa sin *skills*), además de **Claude Code CLI** (`settings.json`) directamente contra `Qwen4-35B-A3B` en `llama-server`.

---

## Resultados verificados a `128K` (`Qwen4-35B-A3B`)

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Modelo **`Qwen4-35B-A3B · UD-Q4_K_XL`** (`mmproj-F16` en CPU, `KV q8_0`, acceso LAN) sobre el mismo equipo (**Ryzen 5 5600XT + RTX 3060 12 GB + 32 GB RAM**):

### 1. Perfiles recomendados por sistema operativo

| Sistema / Perfil | Compilación `llama.cpp` | Carga y Caché MoE | MTP (Aceptación) | Prompt (`pp`) | Generación (`tg`) | Picos (`tg_3s`) | Memoria libre tras carga | Enlace |
| --- | --- | --- | :---: | ---: | ---: | ---: | --- | --- |
| <img src="assets/icons/check-circle-fill.svg" width="14" height="14" align="absmiddle" alt=""> **Windows 11 Turbo** *(Principal)* | `9835ebd` híbrido (`CUDA 13.5` + `Clang 23 znver3`) | `dio` · `4 480 MiB` (`cpu-share 0.90`) | `n=3` KV `q8_0` (`63,8 %`) | **`387,17 t/s`** | **`46,03–49,61 t/s`** | **`55,62 t/s`** | `857 MiB` VRAM · `1,15 GiB` RAM *(+ `32 GB` paginación)* | [Perfil Windows 11](perfiles/Qwen4-35B-A3B-CUDA.md) |
| <img src="assets/icons/clock-history.svg" width="14" height="14" align="absmiddle" alt=""> **Windows 11 Base** *(Histórico)* | `b12977` (`MSVC`) | `none` · `1 024 MiB` (`cpu-share 0.95`) | `n=1` (`88,9 %`) | `357,02 t/s` | `38,63–44,13 t/s` | — | `433 MiB` VRAM · `4,44 GiB` RAM | [Histórico `b12977`](perfiles/Qwen4-35B-A3B-CUDA.md#1-validación-verificada-en-llama-serverexe-a-128k-9835ebd-híbrido-clang-znver3-vs-histórico-b12977) |
| <img src="assets/icons/check-circle-fill.svg" width="14" height="14" align="absmiddle" alt=""> **Ubuntu 26.04 LTS Turbo** *(Máxima velocidad)* | `b13035` nativo (`GGML_NATIVE=ON`, `performance`) | `none` · `4 096 MiB` (`cpu-share 0.90`) | `n=1` (`85,2 %`) | **`419,00 t/s`** | **`57,39–59,13 t/s`** | — | `439 MiB` VRAM · `4,66 GiB` RAM | [Perfil Linux](perfiles/Qwen4-35B-A3B-CUDA-Linux.md) |
| <img src="assets/icons/check-circle-fill.svg" width="14" height="14" align="absmiddle" alt=""> **Ubuntu 26.04 LTS Holgura** *(> 5 GiB libres)* | `b13035` nativo (`GGML_NATIVE=ON`, `performance`) | `none` · `3 584 MiB` (`cpu-share 0.90`) | `n=1` (`84,8 %`) | `415,90 t/s` | `54,05–56,88 t/s` | — | `483 MiB` VRAM · `5,17 GiB` RAM | [Ver variantes Linux](perfiles/Qwen4-35B-A3B-CUDA-Linux.md#1-validación-de-extremo-a-extremo-en-llama-server-multimodal--lan--thinking--caché-moe--mtp) |

### 2. Resumen comparativo a `128K` (Windows 11 vs Ubuntu 26.04 LTS)

| Configuración comparada (`128K q8_0`) | Windows 11 | Ubuntu 26.04 LTS | Lectura práctica |
| --- | :---: | :---: | --- |
| **Sin caché MoE ni MTP** *(máxima ingesta y RAM libre)* | `492,59 pp` / `29,19–30,21 tg` (`8,35 GiB` RAM) | **`534,76 pp` / `33,39–33,71 tg`** (`10,22 GiB` RAM) | Útil para ingestas enormes de contexto cuando priorizas RAM libre |
| **Base MoE + MTP** (`b12977` vs `b13035`) | `357,02 pp` / `38,63–44,13 tg` | **`419,00 pp` / `57,39–59,13 tg`** | Linux logra **+34 % a +49 % `tg`** sin sobrecarga WDDM y con `~4,7 GiB` libres |
| **Turbo híbrido actual en Windows** (`9835ebd` Clang + `dio`) | **`387,17 pp` / `46,03–49,61 tg`** *(picos `55,62 t/s`)* | *Ref. nativa:* `57,39–59,13 tg` | `Clang znver3` + `dio` + **`32 GB` paginación** cierra gran parte de la brecha |

---

## Entorno de pruebas y requisitos

| Componente | Windows 11 | Ubuntu 26.04.1 LTS (`resolute`) |
| --- | --- | --- |
| **CPU / GPU** | AMD Ryzen 5 5600XT (6C/12T) · NVIDIA RTX 3060 `12 GB` VRAM | AMD Ryzen 5 5600XT (gobernador `performance`) · RTX 3060 `12 GB` |
| **RAM y paginación** | **32 GB RAM** (`31,93 GiB` física) + **archivo de paginación de `32 GB`** | **32 GB RAM** (`30,27 GiB` visibles por kernel `7.0.0-44-generic`) |
| **Compilación / Driver** | `9835ebd` híbrido (`CUDA 13.5 sm_86` + `LLVM Clang 23 znver3`) e histórico [`b12977`](https://github.com/ggml-org/llama.cpp/releases/tag/b12977) | `b13035` (`GGML_NATIVE=ON`, `SM_86`, `LLAMA_BUILD_UI=ON`) · `nvidia-driver-620-open` (`620.73.04`) |
| **Firewall LAN (`:8080`)** | [Regla `netsh` Windows](perfiles/Qwen4-35B-A3B-CUDA.md#acceso-desde-la-lan) (`--host 0.0.0.0:8080`) | `sudo ufw allow 8080/tcp` (`--host 0.0.0.0:8080`) |

- <img src="assets/icons/journal-code.svg" width="16" height="16" align="absmiddle" alt=""> **Catálogos MoE, *skills* y guías de agentes:**
  - [guias/clientes_agentes.md](guias/clientes_agentes.md) — Índice de clientes y agentes (**Claude Code CLI**, **Claude Code Desktop** y **VS Code + Continue**) en local o LAN (`10.10.10.106:8080`).
    - **Windows (`guias/Windows/`):** [Claude Code Desktop (Windows 11)](guias/Windows/claude_code_desktop_lan.md) · [Instalar *Skills* (Windows 11)](guias/Windows/instalar_skills.md)
    - **Linux (`guias/Linux/`):** [Claude Code Desktop (Fedora / Ubuntu)](guias/Linux/claude_code_desktop_fedora_lan.md) · [Instalar *Skills* (Linux)](guias/Linux/instalar_skills.md)
    - **Multiplataforma (`guias/Multiplataforma/`):** [VS Code + Continue (LAN)](guias/Multiplataforma/vscode_continue_lan.md)
  - [skills/README.md](skills/README.md) — Biblioteca centralizada de **18 *skills*** (desarrollo propio + colección oficial Apache 2.0 de Claude) y verificador periódico `sync_upstream.py`.
  - [catalogos/Modelos-MoE.md](catalogos/Modelos-MoE.md) — Catálogo técnico oficial actualizado (`3,8B–35B` MoE), arquitecturas KV e inventario en `D:\3 Modelos`.
  - [catalogos/Modelos-MoE-Programacion.md](catalogos/Modelos-MoE-Programacion.md) — Guía detallada de los mejores MoE para programar (`3B–35B`).
  - [catalogos/Modelos-MoE-Uncensored.md](catalogos/Modelos-MoE-Uncensored.md) — Listado verificado de los mejores MoE sin censura (*abliterated / Heretic / PRISM*).
- <img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> **Ejecución:** en **Windows**, pega los bloques completos en **CMD** o **Visual Studio Developer Command Prompt (x64)** manteniendo `^` al final de cada línea; en **Linux / Ubuntu**, pega los bloques `bash` manteniendo `\` al final de cada línea y ajusta las rutas de tus binarios (`/home/wcuro/IA/Llama/build/bin`) y GGUF (`/home/wcuro/IA/Modelos`) si usas otra carpeta.
- <img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Arranca un perfil a la vez. Todos usan el puerto `8080` y comparten los recursos de la RTX 3060. Si vas a cambiar de perfil, detén el servidor anterior con `Ctrl+C`.

---

<sub>Iconos de interfaz provenientes de [Bootstrap Icons](https://icons.getbootstrap.com/) (MIT) y [Font Awesome Free](https://fontawesome.com/) (CC BY 4.0).</sub>
