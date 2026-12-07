<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Guía Linux Qwen4-35B-A3B](../perfiles/Qwen4-35B-A3B-CUDA-Linux.md) · [Guía Windows Qwen4-35B-A3B](../perfiles/Qwen4-35B-A3B-CUDA.md)

# <img src="../assets/icons/router.svg" width="24" height="24" align="absmiddle" alt=""> Configuración de clientes y agentes sobre `llama-server` (LAN / Local)

> [!NOTE]
> <img src="../assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> Guía dedicada a conectar clientes y agentes (**Claude Code Desktop / CLI** para flujos completos con [*Skills*](../skills/README.md), y **VS Code + Continue** para chat/edición directa sin *skills*) contra `llama-server` (`b13035`, Ubuntu 26.04 LTS, IP LAN de ejemplo `10.10.10.106:8080`), manteniendo intactas las guías de rendimiento y benchmarks de cada modelo.

## 1. Arranque de `llama-server` con `--alias claude-sonnet-4-5`

Agentes como **Claude Code Desktop** validan el nombre del modelo reportado por el servidor (`/v1/models`) antes de iniciar sesión o enviar peticiones a `/v1/messages`. Añadir `--alias claude-sonnet-4-5` hace que `llama-server` exponga ese identificador directamente en la API (y permite combinar varios alias separados por coma, por ejemplo `--alias claude-sonnet-4-5,qwen4-35b-a3b`).

*(En `llama.cpp` `b13035`, `--jinja` viene activado por defecto — necesario para *tool calling* en `/v1/messages` y `/v1/chat/completions`.)*

### Perfil `128K` Turbo + Alias Claude (recomendado para agentes y repos grandes)

```bash
sudo cpupower frequency-set -g performance
cd /home/wcuro/IA/Llama/build/bin

./llama-server \
  -m "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" \
  --mmproj "/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/mmproj-F16.gguf" \
  --no-mmproj-offload \
  --alias "claude-sonnet-4-5" \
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
  --spec-draft-n-ubatch 64
```

### Perfil `64K` Turbo + Alias Claude (máxima velocidad: `60–63 t/s`)

Mismo arranque cambiando solo `--ctx-size 64000` y `--moe-cache-mib 5120`.

> [!TIP]
> **Evitar cortes en pleno razonamiento con agentes:** si un agente envía prompts grandes (`10K+` tokens) y el modelo piensa demasiado antes de responder, puedes añadir `--reasoning-budget 4096` (o `6144`) o `--reasoning-effort low` al arranque de `./llama-server` para forzar el cierre de `</think>` y garantizar la respuesta final.

---

## 2. Claude Code Desktop / CLI (API Anthropic `/v1/messages`)

`llama-server` implementa nativamente los endpoints de Anthropic `POST /v1/messages` y `POST /v1/messages/count_tokens`.

- **Archivo de configuración:**
  - **Linux / macOS:** `~/.claude/settings.json`
  - **Windows:** `%USERPROFILE%\.claude\settings.json`

### Configuración para PC en LAN (`10.10.10.106:8080`)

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
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
    "CLAUDE_CODE_ATTRIBUTION_HEADER": "0",
    "CLAUDE_CODE_DISABLE_1M_CONTEXT": "1",
    "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "32768"
  },
  "model": "claude-sonnet-4-5"
}
```

### Alternativa por variables de entorno en terminal (Linux / macOS)

```bash
export ANTHROPIC_BASE_URL="http://10.10.10.106:8080"
export ANTHROPIC_AUTH_TOKEN="llama-local"
export ANTHROPIC_API_KEY="sk-local-no-key"
export ANTHROPIC_MODEL="claude-sonnet-4-5"
export ANTHROPIC_DEFAULT_SONNET_MODEL="claude-sonnet-4-5"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="claude-sonnet-4-5"
export ANTHROPIC_DEFAULT_OPUS_MODEL="claude-sonnet-4-5"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC="1"
export CLAUDE_CODE_DISABLE_1M_CONTEXT="1"

claude --model claude-sonnet-4-5
```

Dentro de Claude Code puedes verificar el enlace ejecutando `/status`.

---

## 3. VS Code + Continue (LAN / Local)

- **Archivo de configuración:**
  - **Linux / macOS:** `~/.continue/config.yaml`
  - **Windows:** `%USERPROFILE%\.continue\config.yaml`

### Reglas críticas verificadas con `Qwen4-35B-A3B`

1. **Usa `provider: openai` con `/v1`, NO `provider: llama.cpp`:** `provider: llama.cpp` en Continue envía prompts crudos a `/completion`, convierte mensajes estructurados en `"[object Object]"` y mezcla el razonamiento interno `<think>` en el texto visible. Con `provider: openai` + `apiBase: http://10.10.10.106:8080/v1` usa `/v1/chat/completions`, donde `llama-server` procesa correctamente arreglos de contenido, visión, herramientas y `reasoning_content` separado.
2. **Sube `maxTokens` y `timeout` en modo *Thinking*:** Qwen4 consume `maxTokens` entre razonamiento + respuesta final; con `8192` tokens en prompts de `11K+` (contexto + herramientas) puede cortarse en pleno razonamiento.
3. **No asignes `autocomplete` al modelo de 35B:** con `--parallel 1`, el autocompletado en cada pulsación bloquearía la ranura única frente a tus chats o ediciones.
4. **Sin soporte para el catálogo de *Skills* ([`skills/`](../skills/README.md)) por ahora:** en pruebas reales, Continue da problemas al trabajar con nuestras *skills* porque no implementa el ciclo nativo de divulgación progresiva de `SKILL.md` (leer solo `name` + `description`, cargar las instrucciones bajo demanda y ejecutar sus scripts auxiliares `scripts/*.py` con rutas relativas). Forzarlas como reglas o *prompts* estáticos infla el contexto inicial —recortando el presupuesto disponible para `<think>` y `maxTokens`— y falla al resolver recursos y validadores adjuntos. Por ello, **Continue queda reservado exclusivamente para chat directo y edición rápida de código**, mientras que las tareas con *skills* sobre `llama-server` local se ejecutan desde **Claude Code Desktop / CLI** (sección 2), **Antigravity** o **GitHub Copilot (modo Agent)**.

### `config.yaml` recomendado (Thinking + Directo / Edit)

*(Si arrancas el servidor con el perfil `64K`, cambia `contextLength: 128000` por `64000`.)*

```yaml
name: Qwen4 LAN Server
version: 1.0.0
schema: v1

models:
  - name: Qwen4-35B-A3B Thinking (128K LAN)
    provider: openai
    model: claude-sonnet-4-5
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
    model: claude-sonnet-4-5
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
3. **Probar endpoint Anthropic `/v1/messages`:**
   ```bash
   curl http://10.10.10.106:8080/v1/messages \
     -H "Content-Type: application/json" \
     -H "x-api-key: llama-local" \
     -d '{"model":"claude-sonnet-4-5","max_tokens":64,"messages":[{"role":"user","content":"Responde solo: OK"}]}'
   ```
