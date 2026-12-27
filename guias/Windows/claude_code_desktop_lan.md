<img src="../../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../../README.md) · [Clientes y agentes](../clientes_agentes.md) · [Instalar Skills (Win11)](instalar_skills.md) · [Versión Fedora 45](../Linux/claude_code_desktop_fedora_lan.md) · [VS Code + Continue](../Multiplataforma/vscode_continue_lan.md) · [Perfil Linux Qwen4](../../perfiles/Qwen4-35B-A3B-CUDA-Linux.md)

# <img src="../../assets/icons/router.svg" width="24" height="24" align="absmiddle" alt=""> Claude Code Desktop (Windows 11) contra `llama-server` en LAN

> [!NOTE]
> <img src="../../assets/icons/check-circle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Procedimiento verificado el 15 de diciembre de 2026** conectando **Claude Code Desktop (Windows 11)** en LAN contra `llama-server` corriendo en **Ubuntu 26.04 LTS (`wcuro@Laboratorio`, `10.10.10.106:8080`)** con `Qwen4-35B-A3B-UD-Q4_K_XL` (`128K`).

---

## 1. Arquitectura y limitaciones clave de Claude Desktop

A diferencia de **Claude Code CLI** (que lee `~/.claude/settings.json` y `ANTHROPIC_BASE_URL`), **Claude Code Desktop** impone cuatro comportamientos particulares comprobados en pruebas reales:

1. **Ignora `settings.json` y variables de entorno:** toda la configuración de inferencia externa se realiza desde su panel gráfico (**Developer → Configure Third-Party Inference**).
2. **Bloquea conexiones `http://` hacia IPs de red local:** exige `https://` o `http://` sobre *loopback* (`127.0.0.1` o `localhost`). Si introduces `http://10.10.10.106:8080`, el formulario marca error. Se resuelve de forma nativa en Windows 11 con `netsh interface portproxy`.
3. **Valida formato de clave y esquema Anthropic:** claves cortas como `not-needed` pueden fallar la validación del campo en versiones recientes. Requiere una clave con formato estándar (`sk-ant-api03-...`) y esquema **`x-api-key`** (no `bearer`).
4. **Filtra el descubrimiento de modelos (`/v1/models`):** solo inspecciona el campo principal `data[].id` (ignora `data[].aliases`) y descarta cualquier `id` que no reconozca como modelo de Claude/Anthropic. Si pasas varios alias, **`claude-sonnet-4-5` debe ir primero**: `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`.

> [!TIP]
> **Dependencia de inicio de sesión:** Claude Desktop suele requerir haber iniciado sesión en `claude.ai` para mostrar el menú **Developer**. Si necesitas trabajar 100 % *offline* o ajustar `API_TIMEOUT_MS` y `CLAUDE_CODE_MAX_CONTEXT_TOKENS` por archivo JSON, usa **Claude Code CLI** ([ver guía en `clientes_agentes.md`](../clientes_agentes.md#b-claude-code-cli-configuración-por-json-o-terminal)).

---

## 2. Arranque del servidor en LAN (`10.10.10.106:8080`)

En el servidor Linux (`wcuro@Laboratorio`), arranca `llama-server` en `128K` con `--alias claude-sonnet-4-5` y la plantilla [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) para evitar errores `500` con `tool_reference` (`ToolSearch` / herramientas diferidas de Claude Desktop):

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

*(Si el servidor corre en **Windows 11**, usa directamente [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat) — ya incluye `--ctx-size 128000`, `--chat-template-file qwen4_tool_ref.jinja` y `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`, usando **32 GB de archivo de paginación en Windows** — y abre TCP `8080` con `netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private,public remoteip=localsubnet`. En Ubuntu con `ufw`: `sudo ufw allow 8080/tcp`.)*

---

## 3. Reenvío *loopback* en Windows 11 (`netsh portproxy`, solo si el servidor está en otra PC)

Si ejecutas **Claude Code Desktop y `llama-server` en la misma PC con Windows 11**, `http://127.0.0.1:8080` ya funciona directo sin configurar `portproxy`.

Si Claude Code Desktop corre en tu Windows 11 en LAN apuntando a otro equipo (por ejemplo `10.10.10.106:8080`), abre **PowerShell como Administrador** y crea la regla para exponerlo en `127.0.0.1:8080`:

```powershell
netsh interface portproxy add v4tov4 listenaddress=127.0.0.1 listenport=8080 connectaddress=10.10.10.106 connectport=8080
```

Verifica que la regla quedó activa y que el servicio **IP Helper (`iphlpsvc`)** está en ejecución (requisito obligatorio de `netsh portproxy`):

```powershell
netsh interface portproxy show v4tov4
Get-Service iphlpsvc
```

*(Para eliminar esta regla en el futuro: `netsh interface portproxy delete v4tov4 listenaddress=127.0.0.1 listenport=8080`.)*

---

## 4. Verificación previa desde PowerShell (antes de abrir Desktop)

Antes de pulsar **Probar conexión** en Claude Desktop, comprueba los tres endpoints a través del túnel local:

### A. Salud del servidor (`/health`)

Un GGUF de ~36 GB en `128K` tarda en cargarse en RAM/VRAM. Mientras carga, el servidor devuelve `503 {"error":{"message":"Loading model",...}}`. Espera hasta recibir `200 OK`:

```powershell
curl.exe -i http://127.0.0.1:8080/health
# Esperado cuando está listo: HTTP/1.1 200 OK ... {"status":"ok"}
```

### B. Alias expuesto (`/v1/models`)

```powershell
curl.exe -i http://127.0.0.1:8080/v1/models
```

Confirma que el JSON muestra `"id": "claude-sonnet-4-5"` (sin `--alias`, aparecería la ruta `/home/wcuro/IA/Modelos/...gguf`).

### C. Prueba real de `/v1/messages` (con `Invoke-RestMethod`)

> [!IMPORTANT]
> En PowerShell, evita pasar JSON con comillas escapadas a `curl.exe` (puede alterar las comillas y provocar `400 Bad Request` / `parse_error.101`). Usa `Invoke-RestMethod` + `ConvertTo-Json`:

```powershell
$body = @{
  model      = "claude-sonnet-4-5"
  max_tokens = 10
  messages   = @(@{ role = "user"; content = "hola" })
} | ConvertTo-Json -Depth 5

Invoke-RestMethod -Uri "http://127.0.0.1:8080/v1/messages" `
  -Method Post `
  -Headers @{ "anthropic-version" = "2023-06-01" } `
  -ContentType "application/json" `
  -Body $body
```

Debe devolver un objeto con `type : message`, `role : assistant` y bloque `thinking` en `content`.

---

## 5. Configuración paso a paso en Claude Code Desktop

### Paso 1: Activar el Modo Desarrollador

1. En la barra superior de Claude Desktop ve a **Help → Troubleshooting → Enable Developer Mode**.
2. **Cierra por completo** la aplicación (incluyendo el icono de la bandeja del sistema junto al reloj) y vuelve a abrirla.
3. Confirma que aparece el menú **Developer** en la barra superior.

### Paso 2: Configurar *Third-Party Inference*

Abre **Developer → Configure Third-Party Inference** y configura exactamente estos parámetros:

| Sección / Campo | Valor recomendado | Notas |
| --- | --- | --- |
| **URL base del gateway** | `http://127.0.0.1:8080` | Escribir en **texto plano**, sin `/v1` al final ni formato de enlace Markdown. |
| **Clave de API de gateway** | `sk-ant-api03-localdummykey1234567890` | Formato estándar Anthropic para pasar la validación del formulario (`llama-server` la ignora). |
| **Esquema de autenticación del gateway** | **`x-api-key`** | Encabezado nativo de Anthropic (preferible frente a `bearer`). |
| **Descubrimiento de modelos** | Activado (`--alias claude-sonnet-4-5`) | Pulsa **Probar descubrimiento de modelos**; debe mostrar **encontrado 1 modelo** (verde). |
| **Verificaciones del modo automático en el servidor** | **Desactivado** | Imprescindible: `llama-server` no implementa este endpoint de revisión de acciones. |
| **Tiempo de espera por inactividad de la transmisión** | **`600` segundos** | Subir desde `300` s para evitar cortes cuando `Qwen4` razona en modo *Thinking* a `128K`. |

*(Alternativa si no quieres reiniciar `llama-server` con `--alias`: desactiva **Descubrimiento de modelos** y añade manualmente en la lista inferior el `id` exacto que devolvió `/v1/models`, por ejemplo `/home/wcuro/IA/Modelos/Qwen4-35B-A3B-UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf`.)*

### Paso 3: Probar, guardar y reiniciar

1. Pulsa **Probar conexión** y verifica que el indicador cambie a **verde**.
2. Haz clic en **Guardar cambios** y luego en **Aplicar cambios**.
3. **Cierra por completo** Claude Desktop (también desde la bandeja del sistema) y vuelve a abrirlo.

### Paso 4: Validar *tool calling* en la pestaña `Code`

1. Abre una carpeta de proyecto en la pestaña **Code**.
2. Selecciona **`claude-sonnet-4-5`** en el selector de modelo.
3. Envía una orden que requiera herramientas, por ejemplo: *"lista los archivos de esta carpeta"*.
4. Verifica que el modelo ejecuta la herramienta de lectura/listado y que en la consola de `llama-server` aparece `POST /v1/messages` con código `200`.

---

## 6. Guía rápida de errores conocidos

| Síntoma en Claude Desktop | Causa real | Solución |
| --- | --- | --- |
| Error rojo bajo la URL o URL duplicada | Pegado como enlace Markdown desde un chat o uso de IP LAN `10.10.10.106` | Borrar y escribir en texto plano `http://127.0.0.1:8080` (con `netsh portproxy` activo). |
| Error rojo en la Clave de API | Cadena muy corta (`not-needed`) rechazada por el validador | Usar `sk-ant-api03-localdummykey1234567890` y esquema `x-api-key`. |
| **Probar conexión** en rojo (`503`) | El modelo de ~36 GB aún está cargando en memoria | Esperar a que `/health` devuelva `{"status":"ok"}` (`200 OK`). |
| **Probar conexión** en rojo (`Failed to connect`) | Túnel `portproxy` inactivo o servicio `iphlpsvc` detenido | Ejecutar `Get-Service iphlpsvc` y recrear la regla `netsh` como Administrador. |
| **Descubrimiento: 0 modelos** | `llama-server` sin `--alias`, o con otro nombre antes de `claude-sonnet-4-5` | Poner `claude-sonnet-4-5` primero en `--alias` o usar lista manual. |
| Error al ejecutar herramientas en **Code** | Interruptor *Verificaciones del modo automático en el servidor* activado | Desactivar dicho interruptor, guardar, aplicar y reiniciar por completo. |
| Error `500`: `Unexpected content part type tool_reference` en `llama-server` | Claude Desktop envía bloques `tool_reference` (`ToolSearch` / herramientas diferidas) que la plantilla incrustada de `Qwen4` rechaza | Arrancar `llama-server` con `--chat-template-file` apuntando a [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) (ya incluido en `iniciar_llama_turbo.*`). |

---

> [!TIP]
> Para instalar *skills* adicionales del catálogo [`skills/`](../../skills/README.md) en **Claude Code Desktop**, **Claude Code CLI**, **Antigravity** o **VS Code Copilot** en Windows 11, sigue la guía dedicada [Instalar *Skills* en Windows 11](instalar_skills.md).
