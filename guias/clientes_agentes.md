<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Claude Code Desktop (Windows 11)](claude_code_desktop_lan.md) · [Claude Code Desktop (Fedora 45)](claude_code_desktop_fedora_lan.md) · [VS Code + Continue (LAN)](vscode_continue_lan.md) · [Guía Linux Qwen4](../perfiles/Qwen4-35B-A3B-CUDA-Linux.md) · [Guía Windows Qwen4](../perfiles/Qwen4-35B-A3B-CUDA.md)

# <img src="../assets/icons/router.svg" width="24" height="24" align="absmiddle" alt=""> Configuración de clientes y agentes sobre `llama-server` (LAN / Local)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> Índice operativo para conectar clientes y agentes contra `llama-server` (`b13035` en Ubuntu 26.04 LTS o compilación híbrida `9835ebd` en Windows 11, IP LAN de ejemplo `10.10.10.106:8080`). Para el perfil `128K` Turbo en Windows 11 (`46,03–49,61 t/s` sostenidos, picos `55,62 t/s` con `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`), consulta [Qwen4-35B-A3B-CUDA.md](../perfiles/Qwen4-35B-A3B-CUDA.md); para recorridos paso a paso en Windows 11, consulta las guías dedicadas de **[Claude Code Desktop](claude_code_desktop_lan.md)** y **[VS Code + Continue](vscode_continue_lan.md)**.

## Comparativa rápida de clientes

| Cliente | Endpoint | Cómo se configura | URL desde Windows en LAN | Soporte [*Skills*](../skills/README.md) | Guía dedicada |
| --- | --- | --- | --- | :---: | --- |
| **Claude Code Desktop** | `/v1/messages` | Panel gráfico **Developer → Configure Third-Party Inference** (ignora `settings.json`) | `http://127.0.0.1:8080` vía `netsh portproxy` (Windows) o `socat` / `systemd-socket-proxyd` (Fedora) | Completo | [Windows 11](claude_code_desktop_lan.md) · [Fedora 45](claude_code_desktop_fedora_lan.md) |
| **Claude Code CLI** | `/v1/messages` | `~/.claude/settings.json` o variables de entorno (`100 %` offline) | `http://10.10.10.106:8080` directo | Completo | Sección 2 abajo |
| **VS Code + Continue** | `/v1/chat/completions` | `~/.continue/config.yaml` (`provider: openai`) | `http://10.10.10.106:8080/v1` directo | No (solo chat/edit) | [VS Code + Continue LAN](vscode_continue_lan.md) |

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
  --alias claude-sonnet-4-5
```

### Perfil `64K` Turbo + Alias (máxima velocidad: `60–63 t/s`)

Mismo arranque cambiando solo `--ctx-size 64000` y `--moe-cache-mib 5120`.

> [!TIP]
> **Evitar cortes en pleno razonamiento con agentes:** si un agente envía prompts grandes (`10K+` tokens) y el modelo piensa demasiado antes de responder, puedes añadir `--reasoning-budget 4096` (o `6144`) o `--reasoning-effort low` al arranque de `./llama-server` para forzar el cierre de `</think>` y garantizar la respuesta final.

---

## 2. Claude Code Desktop vs Claude Code CLI (`/v1/messages`)

`llama-server` implementa nativamente los endpoints de Anthropic `POST /v1/messages` y `POST /v1/messages/count_tokens`.

### A. Claude Code Desktop (Windows 11 / Fedora 45 en LAN)

**Claude Code Desktop ignora `~/.claude/settings.json` y `ANTHROPIC_BASE_URL`**, bloquea conexiones `http://` hacia IPs LAN y exige formato estándar de clave (`sk-ant-api03-...`) + esquema `x-api-key` + desactivar *Verificaciones del modo automático en el servidor* + timeout de `600` s.

* **Windows 11** (`netsh interface portproxy` + pruebas con `Invoke-RestMethod`): **[`guias/claude_code_desktop_lan.md`](claude_code_desktop_lan.md)**.
* **Fedora 45** (`socat` / `systemd-socket-proxyd` como servicio de usuario + `curl`): **[`guias/claude_code_desktop_fedora_lan.md`](claude_code_desktop_fedora_lan.md)**.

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

Continue se usa exclusivamente para **chat directo y edición rápida de código (`edit` / `apply`) sin *skills*** (ver detalles, reglas críticas y archivo `config.yaml` completo para `128K` en **[`guias/vscode_continue_lan.md`](vscode_continue_lan.md)**).

Resumen de reglas verificadas:
1. Usa `provider: openai` + `apiBase: http://10.10.10.106:8080/v1` (nunca `provider: llama.cpp`).
2. Fija `maxTokens: 32768` y `timeout: 600000` en el perfil *Thinking* (`temperature: 1.0`, `topP: 0.95`), y `enable_thinking: false` en el perfil *Directo / Edit* (`temperature: 0.7`, `topP: 0.80`).
3. No asignes `autocomplete` al modelo de 35B (`--parallel 1`).
4. Si compartes el servidor con Claude Code Desktop (`--alias claude-sonnet-4-5`), usa alias múltiple `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"` o actualiza `model:` en `config.yaml` a `claude-sonnet-4-5`.

---

## 4. Comprobación rápida de red y alias (LAN)

1. **Firewall en Ubuntu (si `ufw` está activo):**
   ```bash
   sudo ufw allow 8080/tcp
   ```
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
   *(En **Windows PowerShell**, usa `Invoke-RestMethod` como se detalla en [claude_code_desktop_lan.md](claude_code_desktop_lan.md#c-prueba-real-de-v1messages-con-invoke-restmethod) para evitar errores de comillas con `curl.exe`.)*
