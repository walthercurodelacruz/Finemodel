<img src="../../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../../README.md) · [Clientes y agentes](../clientes_agentes.md) · [Claude Desktop (Win11)](claude_code_desktop_lan.md) · [Versión Linux](../../guias/Linux/instalar_skills.md) · [Catálogo Skills](../../skills/README.md)

# <img src="../../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Instalación de *Skills* en Windows 11

Guía paso a paso para activar y distribuir las 18 *skills* de [`skills/`](../../skills/README.md) en clientes de Windows 11 apuntando a `llama-server` local o LAN.

> [!NOTE]
> Todas las *skills* del repositorio fueron auditadas (scripts `.py`/`.sh`/`.js`, archivos `SKILL.md` y el paquete `shadcn-components.tar.gz`) sin código malicioso, redirecciones ocultas ni recolección de credenciales.

---

## Matriz rápida por cliente en Windows 11

| Cliente | ¿Soporta `SKILL.md`? | Alcance | Mecanismo recomendado |
| --- | :---: | --- | --- |
| **Antigravity IDE** | Sí | Workspace / Global | `.agents/skills.json` (repo) o `%USERPROFILE%\.gemini\config\skills.json` |
| **Claude Code CLI** | Sí | Global | *Directory Junction* hacia `%USERPROFILE%\.claude\skills` |
| **VS Code (GitHub Copilot)** | Sí | Global | *Directory Junction* hacia `%USERPROFILE%\.copilot\skills` |
| **Claude Code Desktop** | Sí | App Desktop | Empaquetar `.skill` con `package_skill.py` y cargar en **Settings → Capabilities** |
| **VS Code + Continue** | No | — | Solo chat/edit (`config.yaml`); usa instrucciones manuales si necesitas reglas fijas |

---

## 1. Antigravity IDE (workspace o global)

### En este repositorio (automático)
El archivo [`.agents/skills.json`](../../.agents/skills.json) ya registra la carpeta `skills`:

```json
{
  "entries": [
    {
      "path": "skills"
    }
  ]
}
```

Al abrir el repositorio en Antigravity, todas las *skills* quedan disponibles automáticamente.

### De forma global para cualquier proyecto en Windows 11
Edita o crea `%USERPROFILE%\.gemini\config\skills.json` (en PowerShell):

```powershell
$cfgDir = "$env:USERPROFILE\.gemini\config"
New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
@'
{
  "entries": [
    {
      "path": "C:\\Users\\WALTHER\\Desktop\\Git_Repos\\Finemodel\\skills"
    }
  ]
}
'@ | Set-Content -Path "$cfgDir\skills.json" -Encoding UTF8
```

*(Ajusta la ruta si clonaste el repositorio en otro directorio.)*

---

## 2. Claude Code CLI y VS Code Copilot (*Junction* global en PowerShell)

Ambos clientes leen carpetas de *skills* desde el perfil del usuario. En Windows 11 **no se necesitan privilegios de administrador** si creas un *Junction* (`-ItemType Junction`), asegurándote primero de que existan los directorios padre:

```powershell
$repoSkills = "C:\Users\WALTHER\Desktop\Git_Repos\Finemodel\skills"

New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.claude"  | Out-Null
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.copilot" | Out-Null

New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude\skills"  -Target $repoSkills
New-Item -ItemType Junction -Path "$env:USERPROFILE\.copilot\skills" -Target $repoSkills
```

Si ya existía una carpeta `skills` previa en `.claude` o `.copilot`, respáldala o elimínala antes de ejecutar `New-Item -ItemType Junction`.

Para comprobar que el enlace apunta correctamente al catálogo:

```powershell
Get-ChildItem "$env:USERPROFILE\.claude\skills" -Directory | Select-Object Name
```

---

## 3. Claude Code Desktop (empaquetado `.skill` y subida manual)

Claude Desktop en Windows gestiona las *skills* instaladas internamente (las oficiales integradas aparecen en `%LOCALAPPDATA%\Claude-3p\local-agent-mode-sessions\skills-plugin`, y las personalizadas o adicionales se importan como archivo `.skill`). El archivo `.skill` generado es **multiplataforma** (sirve también en Ubuntu y Fedora).

1. **Asegura `PyYAML` instalado** (requerido por el validador de [`package_skill.py`](../../skills/skill-creator/scripts/package_skill.py)):

```powershell
python -m pip install --user pyyaml
```

2. **Empaqueta la *skill* que necesites** (por ejemplo `games-puzle-wc` o cualquiera de `skills/`):

```powershell
mkdir .\dist -Force | Out-Null
$env:PYTHONPATH = ".\skills\skill-creator"
python .\skills\skill-creator\scripts\package_skill.py .\skills\games-puzle-wc .\dist
```

   Para empaquetar **todo el catálogo** en `.\dist\` de una sola vez:

```powershell
mkdir .\dist -Force | Out-Null
$env:PYTHONPATH = ".\skills\skill-creator"
Get-ChildItem .\skills -Directory | Where-Object { Test-Path (Join-Path $_.FullName "SKILL.md") } | ForEach-Object {
  python .\skills\skill-creator\scripts\package_skill.py $_.FullName .\dist
}
```

3. **Importa el `.skill` en Claude Desktop sin conflictos**:
   - Abre **Settings → Capabilities** (o **Skills**) en Claude Desktop.
   - Ten en cuenta que `docx`, `pdf`, `pptx` y `xlsx` ya vienen integradas de fábrica en Claude Desktop; sube primero las propias (`games-puzle-wc`) o las especializadas que necesites (`mcp-builder`, `frontend-design`, `webapp-testing`, etc.). Si ya tenías una copia manual con el mismo nombre, elimínala o desactívala antes de volver a subirla.
   - Selecciona **Upload skill** y elige el archivo `.skill` generado en `.\dist\`.
   - Verifica la configuración de red LAN descrita en [Claude Code Desktop (Windows 11)](claude_code_desktop_lan.md).

> [!TIP]
> Cuando uses Claude Desktop contra `llama-server` local, asegúrate de iniciar el servidor con [`Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat`](../../Scripts/Qwen4-35B-A3B/Windows/iniciar_llama_turbo.bat), ya que carga [`qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) para tolerar `tool_reference` (`ToolSearch`) sin recortar *skills*.

---

## 4. Verificación y sincronización contra *upstream*

Para comprobar integridad y comparar contra el repositorio oficial de Anthropic (`anthropics/skills`) y la copia local de Claude Desktop:

```powershell
python .\skills\sync_upstream.py --check
```

Si quieres actualizar las *skills* oficiales manteniendo intactas `games-puzle-wc` y las versiones más recientes de `Claude Desktop`:

```powershell
python .\skills\sync_upstream.py --apply
```
