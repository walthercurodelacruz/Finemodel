<img src="../../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../../README.md) · [Clientes y agentes](../clientes_agentes.md) · [Instalar Skills (Linux)](instalar_skills.md) · [Versión Windows 11](../Windows/claude_code_desktop_lan.md) · [VS Code + Continue](../Multiplataforma/vscode_continue_lan.md) · [Perfil Linux Qwen4](../../perfiles/Qwen4-35B-A3B-CUDA-Linux.md)

# <img src="../../assets/icons/router.svg" width="24" height="24" align="absmiddle" alt=""> Claude Code Desktop en Linux (Fedora 45 / Ubuntu) contra `llama-server`

> [!NOTE]
> <img src="../../assets/icons/check-circle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Verificado en Fedora 45 (`claude-desktop-rpm`, build `20.3155.1` / `45.8.220.3155.1`) y aplicable a Ubuntu 26.04 LTS:** en estación LAN (Fedora / Ubuntu cliente hacia `10.10.10.106:8080`) se usa un túnel loopback local (`socat` / `systemd-socket-proxyd`) en `127.0.0.1:8080`. **Si ejecutas Claude Code Desktop en el mismo equipo Ubuntu donde corre `llama-server`**, no necesitas túnel: usa directamente `http://127.0.0.1:8080`. En pruebas sobre `Qwen4-35B-A3B` (`128K`) se validaron `/health` (`200 OK`), `/v1/models` y `/v1/messages` (`52,95 t/s` con `21/29` tokens MTP aceptados).

---

## 1. Arquitectura y limitaciones clave de Claude Desktop en Fedora 45

Al igual que en Windows 11 y a diferencia de **Claude Code CLI** (que lee `~/.claude/settings.json` y `ANTHROPIC_BASE_URL`), **Claude Code Desktop** en Linux mantiene las mismas cuatro restricciones:

1. **Ignora `~/.claude/settings.json` y variables de entorno:** toda la configuración de inferencia externa se realiza desde su panel gráfico (**Developer → Configure Third-Party Inference**).
2. **Bloquea conexiones `http://` hacia IPs de red local:** exige `https://` o `http://` sobre *loopback* (`127.0.0.1` o `localhost`). En Fedora 45 el equivalente directo al `netsh interface portproxy` de Windows 11 es un reenvío local con **`socat`** (como servicio `systemd --user`), **`systemd-socket-proxyd`** o **túnel SSH**.
3. **Valida formato de clave y esquema Anthropic:** claves cortas como `not-needed` pueden ser rechazadas por el formulario. Usa una clave con formato estándar (`sk-ant-api03-...`) y el esquema **`x-api-key`** (no `bearer`).
4. **Filtra el descubrimiento de modelos (`/v1/models`):** `[custom-3p]` solo inspecciona el campo principal `data[].id` (ignora `data[].aliases`) y descarta cualquier `id` que no reconozca como modelo de Claude/Anthropic. Si usas varios alias, **`claude-sonnet-4-5` debe ir primero**: `--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`. Si pones `Qwen4-...` primero, `/v1/models` devuelve `"id": "Qwen4-35B-A3B-UD-Q4_K_XL"` y Claude Desktop registra `Gateway /v1/models returned 0 usable models { rawCount: 1 }`.

> [!TIP]
> **Particularidades en Fedora 45 (`claude-desktop-rpm`):**
> - El lanzador `~/.local/bin/claude-desktop` ya inyecta `--password-store=gnome-libsecret` (y `--disable-features=GlobalShortcutsPortal` en GNOME/Wayland) para conservar la sesión en `claude.ai` y evitar avisos repetidos de atajos globales.
> - **Dependencia de inicio de sesión:** Claude Desktop suele requerir haber iniciado sesión en `claude.ai` para mostrar el menú **Developer**. Si necesitas trabajar 100 % *offline* o gestionar `API_TIMEOUT_MS` y `CLAUDE_CODE_MAX_CONTEXT_TOKENS` por archivo JSON, usa **Claude Code CLI** ([ver guía en `clientes_agentes.md`](../clientes_agentes.md#b-claude-code-cli-configuración-por-json-o-terminal)).

---

## 2. Arranque del servidor en LAN (`10.10.10.106:8080`)

En el servidor (`wcuro@Laboratorio` en Ubuntu 26.04 LTS o en **Windows 11**), arranca `llama-server` en `128K` con `--host 0.0.0.0 --port 8080`, `--alias claude-sonnet-4-5` (si usas varios alias, `claude-sonnet-4-5` siempre primero) y la plantilla [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) para soportar `tool_reference`:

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

*(Si el servidor corre en **Windows 11**, arranca directamente con [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat) — ya trae `--chat-template-file qwen4_tool_ref.jinja` y `--alias "claude-sonnet-4-5"` — y abre TCP `8080` con `profile=private,public remoteip=localsubnet`. En Ubuntu con `ufw`: `sudo ufw allow 8080/tcp`. En Fedora 45 cliente no hace falta abrir el puerto `8080` en `firewalld` porque el reenvío escucha solo en `127.0.0.1`.)*

---

## 3. Reenvío *loopback* en Fedora 45 (`127.0.0.1:8080 → 10.10.10.106:8080`)

En Fedora 45 puedes crear el equivalente a `netsh interface portproxy` sin privilegios de `root` mediante un servicio `systemd --user`.

### Opción A: Servicio `systemd --user` con `socat` (recomendada en cliente LAN)

Funciona en **Fedora** y **Ubuntu** cuando Claude Desktop se conecta en LAN a `10.10.10.106` *(si corre en el mismo PC que `llama-server`, omite este paso porque `127.0.0.1:8080` ya responde en local)*.

1. Instala `socat`:
   ```bash
   # Fedora 45
   sudo dnf install -y socat

   # Ubuntu 26.04 LTS / Debian
   sudo apt update && sudo apt install -y socat
   ```

2. *(Opcional — prueba rápida en primer plano antes de crear el servicio)*:
   ```bash
   socat TCP-LISTEN:8080,bind=127.0.0.1,fork,reuseaddr TCP:10.10.10.106:8080
   ```

3. Para dejarlo persistente en tu sesión de usuario, crea `~/.config/systemd/user/llama-loopback.service`:
   ```bash
   mkdir -p ~/.config/systemd/user
   cat <<'EOF' > ~/.config/systemd/user/llama-loopback.service
   [Unit]
   Description=Loopback proxy para llama-server en LAN (127.0.0.1:8080 -> 10.10.10.106:8080)
   After=network-online.target

   [Service]
   ExecStart=/usr/bin/socat TCP-LISTEN:8080,bind=127.0.0.1,fork,reuseaddr TCP:10.10.10.106:8080
   Restart=always
   RestartSec=3

   [Install]
   WantedBy=default.target
   EOF
   ```

4. Activa e inicia el servicio:
   ```bash
   systemctl --user daemon-reload
   systemctl --user enable --now llama-loopback.service
   systemctl --user status llama-loopback.service
   ```

5. Comprueba que el puerto local `127.0.0.1:8080` está escuchando:
   ```bash
   ss -tlnp | grep 8080
   ```

*(Para detenerlo y eliminarlo en el futuro: `systemctl --user disable --now llama-loopback.service && rm ~/.config/systemd/user/llama-loopback.service && systemctl --user daemon-reload`.)*

### Opción B: `systemd-socket-proxyd` (nativo de Fedora, sin instalar paquetes)

Si prefieres no instalar `socat`, `systemd` incluye `systemd-socket-proxyd` con activación por socket bajo demanda:

```bash
mkdir -p ~/.config/systemd/user

cat <<'EOF' > ~/.config/systemd/user/llama-loopback.socket
[Unit]
Description=Socket loopback para llama-server LAN (127.0.0.1:8080)

[Socket]
ListenStream=127.0.0.1:8080

[Install]
WantedBy=sockets.target
EOF

cat <<'EOF' > ~/.config/systemd/user/llama-loopback.service
[Unit]
Description=Proxy loopback systemd hacia llama-server LAN (10.10.10.106:8080)
Requires=llama-loopback.socket
After=llama-loopback.socket

[Service]
ExecStart=/usr/lib/systemd/systemd-socket-proxyd 10.10.10.106:8080
EOF

systemctl --user daemon-reload
systemctl --user enable --now llama-loopback.socket
```

### Opción C: Túnel SSH puntual (si `10.10.10.106` tiene SSH activo)

```bash
ssh -N -L 127.0.0.1:8080:127.0.0.1:8080 wcuro@10.10.10.106
```

---

## 4. Verificación previa desde terminal (antes de abrir Desktop)

Antes de pulsar **Probar conexión** en Claude Desktop, verifica los tres endpoints a través de `127.0.0.1:8080`:

### A. Salud del servidor (`/health`)

Un GGUF de ~36 GB en `128K` tarda en cargarse en RAM/VRAM; mientras tanto responde `503 {"error":{"message":"Loading model",...}}`. Espera hasta obtener `200 OK`:

```bash
curl -i http://127.0.0.1:8080/health
# Esperado cuando está listo: HTTP/1.1 200 OK ... {"status":"ok"}
```

### B. Alias expuesto (`/v1/models`)

```bash
curl -s http://127.0.0.1:8080/v1/models
```

Confirma que el JSON muestra `"id": "claude-sonnet-4-5"`.

### C. Prueba real de `/v1/messages`

```bash
curl -s http://127.0.0.1:8080/v1/messages \
  -H "Content-Type: application/json" \
  -H "anthropic-version: 2023-06-01" \
  -H "x-api-key: sk-ant-api03-localdummykey1234567890" \
  -d '{
    "model": "claude-sonnet-4-5",
    "max_tokens": 32,
    "messages": [{"role": "user", "content": "hola"}]
  }'
```

Debe devolver un JSON con `"type": "message"`, `"role": "assistant"` y bloque `"thinking"` / `"text"` en `"content"`.

---

## 5. Configuración paso a paso en Claude Code Desktop (Fedora 45)

### Paso 1: Activar el Modo Desarrollador

1. En Claude Desktop ve a **Help → Troubleshooting → Enable Developer Mode** *(en esta instalación de Fedora 45 ya figura `"allowDevTools": true` en `~/.config/Claude/developer_settings.json`)*.
2. **Cierra por completo** la aplicación (incluyendo el proceso residente en segundo plano / icono de bandeja):
   ```bash
   pkill -f claude-desktop
   ```
3. Vuelve a abrir **Claude** desde el menú de aplicaciones o ejecutando `~/.local/bin/claude-desktop`.
4. Confirma que aparece el menú **Developer** en la barra superior.

### Paso 2: Configurar *Third-Party Inference*

Abre **Developer → Configure Third-Party Inference** y rellena exactamente estos campos:

| Sección / Campo | Valor recomendado | Notas |
| --- | --- | --- |
| **URL base del gateway** | `http://127.0.0.1:8080` | Escribir en **texto plano**, sin `/v1` al final ni formato de enlace Markdown. |
| **Clave de API de gateway** | `sk-ant-api03-localdummykey1234567890` | Formato estándar Anthropic para pasar la validación del formulario (`llama-server` la ignora). |
| **Esquema de autenticación del gateway** | **`x-api-key`** | Encabezado nativo de Anthropic (preferible frente a `bearer`). |
| **Descubrimiento de modelos** | Activado (`--alias claude-sonnet-4-5`) | Pulsa **Probar descubrimiento de modelos**; debe mostrar **encontrado 1 modelo** (verde). |
| **Verificaciones del modo automático en el servidor** | **Desactivado** | Imprescindible: `llama-server` no implementa este endpoint de revisión de acciones. |
| **Tiempo de espera por inactividad de la transmisión** | **`600` segundos** | Subir desde `300` s para evitar cortes cuando `Qwen4` razona en modo *Thinking* a `128K`. |

*(Alternativa si no quieres reiniciar `llama-server` con `--alias`: desactiva **Descubrimiento de modelos** y añade manualmente el `id` exacto que devolvió `/v1/models`.)*

### Paso 3: Probar, guardar y reiniciar

1. Pulsa **Probar conexión** y verifica que el indicador cambie a **verde**.
2. Haz clic en **Guardar cambios** y luego en **Aplicar cambios**.
3. **Cierra por completo** Claude Desktop (`pkill -f claude-desktop`) y vuelve a abrirlo.

### Paso 4: Validar *tool calling* en la pestaña `Code`

1. Abre una carpeta de proyecto en la pestaña **Code**.
2. Selecciona **`claude-sonnet-4-5`** en el selector de modelo.
3. Envía una orden que requiera herramientas, por ejemplo: *"lista los archivos de esta carpeta"*.
4. Verifica que el modelo ejecuta la herramienta de lectura/listado y que en la consola de `llama-server` aparece `POST /v1/messages` con código `200`.

---

## 6. Guía rápida de errores conocidos (Fedora 45)

| Síntoma en Claude Desktop | Causa real | Solución |
| --- | --- | --- |
| Error rojo bajo la URL o URL duplicada | Pegado como enlace Markdown o uso directo de la IP LAN `10.10.10.106` | Escribir en texto plano `http://127.0.0.1:8080` con el túnel loopback activo. |
| Error rojo en la Clave de API | Cadena muy corta (`not-needed`) rechazada por el validador | Usar `sk-ant-api03-localdummykey1234567890` y esquema `x-api-key`. |
| **Probar conexión** en rojo (`503`) | El modelo de ~36 GB aún está cargando en memoria | Esperar a que `curl -i http://127.0.0.1:8080/health` devuelva `{"status":"ok"}` (`200 OK`). |
| **Probar conexión** en rojo (`Connection refused`) | El servicio `llama-loopback` no está activo en `127.0.0.1:8080` | Revisar `systemctl --user status llama-loopback` y `ss -tlnp \| grep 8080`. |
| **Probar conexión** en rojo (`Connection timed out`) | `llama-server` apagado en `10.10.10.106` o bloqueado por su firewall | Verificar el servidor en `10.10.10.106:8080` y su regla de entrada (`ufw` o Windows Defender). |
| **Descubrimiento: 0 modelos** (`rawCount: 1` en `main.log`) | `llama-server` sin `--alias`, o con otro nombre antes de `claude-sonnet-4-5` en `--alias` (ej. `"Qwen4-...,claude-sonnet-4-5"`), por lo que `data[0].id` no es un modelo Claude | Poner `claude-sonnet-4-5` primero (`--alias "claude-sonnet-4-5,Qwen4-35B-A3B-UD-Q4_K_XL"`), o desactivar **Descubrimiento de modelos** y añadir `claude-sonnet-4-5` manualmente |
| Los cambios no surten efecto tras guardar | Quedó un proceso Electron de Claude en segundo plano | Ejecutar `pkill -f claude-desktop` y volver a lanzar `~/.local/bin/claude-desktop`. |
| Error al ejecutar herramientas en **Code** | Interruptor *Verificaciones del modo automático en el servidor* activado | Desactivar dicho interruptor, guardar, aplicar y reiniciar por completo. |
| Error `500`: `Unexpected content part type tool_reference` en `llama-server` | Claude Desktop envía bloques `tool_reference` (`ToolSearch` / herramientas diferidas) que `llama-server` reenvía al *template* Jinja incrustado de `Qwen4`, pero este solo admite `text/image/video/audio` | Arrancar `llama-server` con `--chat-template-file` apuntando a [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) (ya integrado en `iniciar_llama_turbo.*`); o en el cliente Fedora lanzar con `ENABLE_TOOL_SEARCH=false`. |

---

> [!TIP]
> Para instalar *skills* adicionales del catálogo [`skills/`](../../skills/README.md) en **Claude Code Desktop**, **Claude Code CLI**, **Antigravity** o **VS Code Copilot** en Linux (Fedora/Ubuntu), sigue la guía dedicada [Instalar *Skills* en Linux](instalar_skills.md).
