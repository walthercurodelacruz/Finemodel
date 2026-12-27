<img src="../../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../../README.md) · [Clientes y agentes](../clientes_agentes.md) · [Claude Desktop (Win11)](../Windows/claude_code_desktop_lan.md) · [Claude Desktop (Fedora 45)](../Linux/claude_code_desktop_fedora_lan.md) · [Perfil Linux Qwen4](../../perfiles/Qwen4-35B-A3B-CUDA-Linux.md)

# <img src="../../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> VS Code + Continue contra `llama-server` en LAN (Windows 11 / Ubuntu / Fedora)

> [!NOTE]
> <img src="../../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> Configuración multiplataforma verificada para **VS Code + Continue** en **Windows 11, Ubuntu y Fedora** conectando en local o LAN hacia `llama-server` (`10.10.10.106:8080`) con `Qwen4-35B-A3B-UD-Q4_K_XL` (`128K`). Continue queda reservado para **chat directo y edición/aplicación de código (`edit` / `apply`) sin *skills***; para usar *skills* dentro de VS Code, emplea **GitHub Copilot** o **Claude Code CLI** en el terminal integrado ([Windows](../../guias/Windows/instalar_skills.md) · [Linux](../../guias/Linux/instalar_skills.md)).

---

## 1. Reglas críticas de configuración

1. **Usa `provider: openai` con `/v1`, NO `provider: llama.cpp`:** `provider: llama.cpp` en Continue envía prompts crudos a `/completion`, convierte mensajes estructurados en `"[object Object]"` y mezcla el razonamiento `<think>` dentro de la respuesta visible. Con `provider: openai` y `apiBase: http://10.10.10.106:8080/v1`, Continue usa `/v1/chat/completions`, donde `llama-server` separa correctamente `reasoning_content`, visión y herramientas.
2. **Permite conexión LAN directa:** a diferencia de Claude Code Desktop, Continue **sí** conecta directamente a `http://10.10.10.106:8080/v1` sin necesidad de `netsh portproxy`.
3. **Sube `maxTokens` y `timeout` en modo *Thinking*:** `Qwen4-35B-A3B` consume `maxTokens` entre el bloque `<think>` y la respuesta final; con `8192` tokens en contextos de `11K+` puede cortarse antes de responder. Se usan `maxTokens: 32768` y `timeout: 600000` ms en el perfil *Thinking*.
4. **No asignes el rol `autocomplete` al modelo de 35B:** con `--parallel 1` en `llama-server`, el autocompletado en cada pulsación bloquearía la ranura única frente a tus chats y ediciones.
5. **Sin soporte para el catálogo de *Skills* ([`skills/`](../../skills/README.md)):** Continue no implementa la divulgación progresiva nativa de `SKILL.md` ni resuelve sus scripts auxiliares `scripts/*.py` con rutas relativas. Para tareas basadas en *skills*, usa **Claude Code Desktop / CLI**, **Antigravity** o **GitHub Copilot (modo Agent)** ([ver instalación Windows](../../guias/Windows/instalar_skills.md) · [Linux](../../guias/Linux/instalar_skills.md)).

---

## 2. Sincronización del campo `model:` con `--alias` en `llama-server`

Cuando compartes **un mismo `llama-server` en `10.10.10.106:8080`** entre **Continue** y **Claude Code Desktop** ([ver guía Desktop Windows](../Windows/claude_code_desktop_lan.md) · [Fedora](../Linux/claude_code_desktop_fedora_lan.md)), el servidor arranca con `--alias claude-sonnet-4-5`.

Tienes dos formas limpias de mantener ambos clientes alineados:

* **Opción A (recomendada, ya incluida en [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat) y `.ps1`):** pasa ambos nombres en `--alias` al arrancar `llama-server` (**poniendo `claude-sonnet-4-5` siempre primero**, porque Claude Desktop solo inspecciona `data[0].id`):
  ```bash
  --alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"
  ```
  Así **Claude Code Desktop** descubre `claude-sonnet-4-5` y **Continue** conserva `model: Qwen4-35B-A3B-UD-Q4_K_XL` sin tocar tu `config.yaml`.
* **Opción B (si arrancaste manualmente `llama-server` solo con `--alias claude-sonnet-4-5`):** cambia la línea `model:` de tu `config.yaml` a `model: claude-sonnet-4-5` para que coincida exactamente con `/v1/models`.

*(Nota: si arrancas `llama-server` con un solo modelo, `/v1/chat/completions` suele atender igualmente la petición, pero alinear `model:` y `--alias` evita advertencias de validación en clientes o proxies.)*

---

## 3. `config.yaml` operativo (Thinking + Directo / Edit en `128K`)

* **Ubicación del archivo:**
  * **Windows:** `%USERPROFILE%\.continue\config.yaml`
  * **Linux / macOS:** `~/.continue/config.yaml`

*(Si usas Continue en la misma PC que el servidor, reemplaza `10.10.10.106` por `127.0.0.1`.)*

```yaml
name: Qwen4 LAN Server
version: 1.0.0
schema: v1

models:
  - name: Qwen4-35B-A3B Thinking (128K LAN)
    provider: openai
    model: Qwen4-35B-A3B-UD-Q4_K_XL
    apiBase: http://10.10.10.106:8080/v1
    apiKey: not-needed
    roles:
      - chat
    capabilities:
      - tool_use
      - image_input
    defaultCompletionOptions:
      contextLength: 128000
      maxTokens: 32768
      temperature: 1.0
      topP: 0.95
    requestOptions:
      timeout: 600000

  - name: Qwen4-35B-A3B Directo / Edit (128K LAN)
    provider: openai
    model: Qwen4-35B-A3B-UD-Q4_K_XL
    apiBase: http://10.10.10.106:8080/v1
    apiKey: not-needed
    roles:
      - chat
      - edit
      - apply
    capabilities:
      - tool_use
      - image_input
    defaultCompletionOptions:
      contextLength: 128000
      maxTokens: 16384
      temperature: 0.7
      topP: 0.80
    requestOptions:
      timeout: 300000
      extraBodyProperties:
        chat_template_kwargs:
          enable_thinking: false
```

---

## 4. Comprobación rápida de conectividad desde la PC cliente

```powershell
# Windows (PowerShell)
curl.exe http://10.10.10.106:8080/health
curl.exe http://10.10.10.106:8080/v1/models
```

```bash
# Linux / Fedora 45 / Ubuntu (bash)
curl http://10.10.10.106:8080/health
curl http://10.10.10.106:8080/v1/models
```

Si compartes el mismo servidor con Claude Code Desktop (`--parallel 1`), recuerda no lanzar peticiones pesadas simultáneas desde ambos clientes para evitar esperas en cola sobre el único slot activo.
