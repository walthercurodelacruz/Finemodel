<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Guías Windows](Windows/claude_code_desktop_lan.md) · [Skills Windows](Windows/instalar_skills.md) · [Guías Linux](Linux/claude_code_desktop_fedora_lan.md) · [Skills Linux](Linux/instalar_skills.md) · [VS Code + Continue](Multiplataforma/vscode_continue_lan.md)

# <img src="../assets/icons/router.svg" width="24" height="24" align="absmiddle" alt=""> Configuración de clientes y agentes sobre `llama-server` (LAN / Local)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> Índice operativo organizado por sistema operativo (`Windows/`, `Linux/`, `Multiplataforma/`) para conectar clientes, agentes e instalar el catálogo de *Skills* contra `llama-server` (`b13035` en Ubuntu 26.04 LTS o compilación híbrida `9835ebd` en Windows 11, IP LAN de ejemplo `10.10.10.106:8080`). Para el perfil `128K` Turbo en Windows 11 (`46,03–49,61 t/s` sostenidos, picos `55,62 t/s` con `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`), consulta [Qwen4-35B-A3B-CUDA.md](../perfiles/Qwen4-35B-A3B-CUDA.md); para los recorridos dedicados de clientes, elige tu sistema operativo en la tabla siguiente.

## Guías organizadas por sistema operativo

| Sistema operativo | Conectividad y clientes | Instalación de *Skills* |
| --- | --- | --- |
| **Windows 11** ([`guias/Windows/`](Windows/)) | [Claude Code Desktop (Windows 11)](Windows/claude_code_desktop_lan.md) | [Instalar *Skills* en Windows 11](Windows/instalar_skills.md) |
| **Linux (Ubuntu / Fedora)** ([`guias/Linux/`](Linux/)) | [Claude Code Desktop (Fedora / Ubuntu)](Linux/claude_code_desktop_fedora_lan.md) | [Instalar *Skills* en Linux](Linux/instalar_skills.md) |
| **Multiplataforma** ([`guias/Multiplataforma/`](Multiplataforma/)) | [VS Code + Continue (Win11 / Ubuntu / Fedora)](Multiplataforma/vscode_continue_lan.md) | En VS Code usa Copilot / Claude CLI ([Win11](Windows/instalar_skills.md) · [Linux](Linux/instalar_skills.md)) |

## Comparativa rápida de clientes

| Cliente | Endpoint | Cómo se configura | URL desde cliente en LAN | Soporte [*Skills*](../skills/README.md) | Guía dedicada |
| --- | --- | --- | --- | :---: | --- |
| **Claude Code Desktop** | `/v1/messages` | Panel gráfico **Developer → Configure Third-Party Inference** (ignora `settings.json`) | `http://127.0.0.1:8080` vía `netsh portproxy` (Windows) o `socat` / `systemd-socket-proxyd` (Fedora) | Completo ([paquete `.skill`](Windows/instalar_skills.md#3-claude-code-desktop-empaquetado-skill-y-subida-manual)) | [Windows 11](Windows/claude_code_desktop_lan.md) · [Fedora 45](Linux/claude_code_desktop_fedora_lan.md) |
| **Claude Code CLI** | `/v1/messages` | `~/.claude/settings.json` o variables de entorno (`100 %` offline) | `http://10.10.10.106:8080` directo | Completo (*Junction* / `ln -sfn`) | Sección 2 abajo |
| **Antigravity IDE** | Integrado / API local | `.agents/skills.json` (workspace) o `~/.gemini/config/skills.json` | Local / LAN | Nativo (automático en el repo) | [Win11](Windows/instalar_skills.md#1-antigravity-ide-workspace-o-global) · [Linux](Linux/instalar_skills.md#1-antigravity-ide-workspace-o-global) |
| **VS Code + Continue** | `/v1/chat/completions` | `~/.continue/config.yaml` (`provider: openai`) | `http://10.10.10.106:8080/v1` directo | No (solo chat/edit) | [VS Code + Continue LAN](Multiplataforma/vscode_continue_lan.md) |

---

## 1. Arranque unificado de `llama-server` (compatible con Claude y Continue)

Para que **Claude Code Desktop** descubra el modelo en `/v1/models` (filtra los IDs que no contengan `claude` o `anthropic`) y **Continue** pueda usar `model: Qwen4-35B-A3B-UD-Q4_K_XL` o `claude-sonnet-4-5` sobre el mismo servidor, usa `--alias`:

* **Alias estándar para Claude Code Desktop / CLI:** `--alias claude-sonnet-4-5`
* **Alias doble si compartes el servidor con el `config.yaml` de Continue:** `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`

*(En `llama.cpp` `b13035`, `--jinja` viene activado por defecto — necesario para *tool calling* en `/v1/messages` y `/v1/chat/completions`.)*

### Perfil `128K` Turbo + Alias (recomendado para agentes y repos grandes)

```bash
sudo cpupower frequency-set -g performance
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
  --spec-draft-n-ubatch 64 \
  --chat-template-file "/ruta/a/Finemodel/Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja" \
  --alias claude-sonnet-4-5
```

*(En **Windows 11**, arranca con [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat) que ya incluye `--chat-template-file qwen4_tool_ref.jinja` y `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"` a `128K` con **32 GB de archivo de paginación en Windows**, funcionando a la vez con Claude Desktop y VS Code Continue. Usar `qwen4_tool_ref.jinja` evita el error `500` `Unexpected content part type tool_reference` cuando Claude Code ejecuta `ToolSearch` o *skills* como `pptx`.)*

> [!TIP]
> **Evitar cortes en pleno razonamiento con agentes:** si un agente envía prompts grandes (`10K+` tokens) y el modelo piensa demasiado antes de responder, puedes añadir `--reasoning-budget 4096` (o `6144`) o `--reasoning-effort low` al arranque de `./llama-server` para forzar el cierre de `</think>` y garantizar la respuesta final.

---

## 2. Claude Code Desktop vs Claude Code CLI (`/v1/messages`)

`llama-server` implementa nativamente los endpoints de Anthropic `POST /v1/messages` y `POST /v1/messages/count_tokens`.

### A. Claude Code Desktop (Windows 11 / Fedora 45 en LAN)

**Claude Code Desktop ignora `~/.claude/settings.json` y `ANTHROPIC_BASE_URL`**, bloquea conexiones `http://` hacia IPs LAN y exige formato estándar de clave (`sk-ant-api03-...`) + esquema `x-api-key` + desactivar *Verificaciones del modo automático en el servidor* + timeout de `600` s.

* **Windows 11** (`netsh interface portproxy` + pruebas con `Invoke-RestMethod`): **[`guias/Windows/claude_code_desktop_lan.md`](Windows/claude_code_desktop_lan.md)**.
* **Linux — Fedora 45 y Ubuntu 26.04 LTS** (`socat` / `systemd-socket-proxyd` o loopback directo en el host Ubuntu): **[`guias/Linux/claude_code_desktop_fedora_lan.md`](Linux/claude_code_desktop_fedora_lan.md)**.

### B. Claude Code CLI (configuración por JSON o terminal)

La CLI sí lee `settings.json`, conecta directamente a `http://10.10.10.106:8080` sin `portproxy` y opera `100 %` *offline* sin requerir inicio de sesión en `claude.ai`:

- **Archivo de configuración:**
  - **Linux / macOS:** `~/.claude/settings.json`
  - **Windows:** `%USERPROFILE%\.claude\settings.json`

*(Si lo ejecutas en la misma PC que el servidor, cambia `10.10.10.106` por `127.0.0.1`. No agregues `/v1` al final de `ANTHROPIC_BASE_URL` porque el cliente Anthropic ya añade `/v1/messages` automáticamente.)*

```json
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "env": {
    "ANTHROPIC_BASE_URL": "http://10.10.10.106:8080",
    "ANTHROPIC_AUTH_TOKEN": "llama-local",
    "ANTHROPIC_API_KEY": "sk-local-no-key",
    "ANTHROPIC_MODEL": "claude-sonnet-4-5",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "claude-sonnet-4-5",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "claude-sonnet-4-5",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "claude-sonnet-4-5",
    "API_TIMEOUT_MS": "600000",
    "CLAUDE_CODE_MAX_CONTEXT_TOKENS": "128000",
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
    "CLAUDE_CODE_ATTRIBUTION_HEADER": "0",
    "CLAUDE_CODE_DISABLE_1M_CONTEXT": "1",
    "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "32768"
  },
  "model": "claude-sonnet-4-5"
}
```

#### Alternativa rápida por PowerShell (Windows) o `bash` (Linux / macOS)

```powershell
# PowerShell (Windows 11)
$env:ANTHROPIC_BASE_URL = "http://10.10.10.106:8080"
$env:ANTHROPIC_AUTH_TOKEN = "not-needed"
claude --model claude-sonnet-4-5
```

```bash
# Bash (Linux / macOS)
export ANTHROPIC_BASE_URL="http://10.10.10.106:8080"
export ANTHROPIC_AUTH_TOKEN="llama-local"
export ANTHROPIC_API_KEY="sk-local-no-key"
export ANTHROPIC_MODEL="claude-sonnet-4-5"
export API_TIMEOUT_MS="600000"
export CLAUDE_CODE_MAX_CONTEXT_TOKENS="128000"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC="1"
export CLAUDE_CODE_DISABLE_1M_CONTEXT="1"

claude --model claude-sonnet-4-5
```

Dentro de Claude Code CLI puedes verificar el enlace ejecutando `/status`.

---

## 3. VS Code + Continue (LAN / Local)

Continue se usa exclusivamente para **chat directo y edición rápida de código (`edit` / `apply`) sin *skills*** (ver detalles, reglas críticas y archivo `config.yaml` completo para `128K` en **[`guias/Multiplataforma/vscode_continue_lan.md`](Multiplataforma/vscode_continue_lan.md)**).

Resumen de reglas verificadas:
1. Usa `provider: openai` + `apiBase: http://10.10.10.106:8080/v1` (nunca `provider: llama.cpp`).
2. Fija `maxTokens: 32768` y `timeout: 600000` en el perfil *Thinking* (`temperature: 1.0`, `topP: 0.95`), y `enable_thinking: false` en el perfil *Directo / Edit* (`temperature: 0.7`, `topP: 0.80`).
3. No asignes `autocomplete` al modelo de 35B (`--parallel 1`).
4. Si compartes el servidor con Claude Code Desktop (`--alias claude-sonnet-4-5`), usa alias múltiple `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"` o actualiza `model:` en `config.yaml` a `claude-sonnet-4-5`.

---

## 4. Comprobación rápida de red y alias (LAN)

1. **Firewall en el servidor:**
   - **Ubuntu (`ufw`):** `sudo ufw allow 8080/tcp`
   - **Windows 11 (CMD/PowerShell Admin):** `netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet`
2. **Verificar salud y alias desde la PC cliente:**
   ```bash
   curl http://10.10.10.106:8080/health
   curl http://10.10.10.106:8080/v1/models
   ```
3. **Probar endpoint Anthropic `/v1/messages` (desde `bash` / Linux):**
   ```bash
   curl http://10.10.10.106:8080/v1/messages \
     -H "Content-Type: application/json" \
     -H "x-api-key: llama-local" \
     -d '{"model":"claude-sonnet-4-5","max_tokens":64,"messages":[{"role":"user","content":"Responde solo: OK"}]}'
   ```
   *(En **Windows PowerShell**, usa `Invoke-RestMethod` como se detalla en [claude_code_desktop_lan.md](Windows/claude_code_desktop_lan.md#c-prueba-real-de-v1messages-con-invoke-restmethod) para evitar errores de comillas con `curl.exe`.)*

---

## 5. Instalación de *Skills* en tus clientes (`skills/`)

Todas las *skills* del catálogo [`skills/`](../skills/README.md) están organizadas y documentadas por sistema operativo:

* **Windows 11** (Antigravity local/global, *Junction* para Claude Code CLI y VS Code Copilot, y `.skill` para Claude Desktop): **[`guias/Windows/instalar_skills.md`](Windows/instalar_skills.md)**.
* **Linux — Ubuntu 26.04 LTS / Fedora 45** (Antigravity, `ln -sfn` para CLI/Copilot, `.skill` para Claude Desktop y dependencias opcionales): **[`guias/Linux/instalar_skills.md`](Linux/instalar_skills.md)**.
