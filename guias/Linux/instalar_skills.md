<img src="../../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../../README.md) · [Clientes y agentes](../clientes_agentes.md) · [Claude Desktop (Fedora 45)](claude_code_desktop_fedora_lan.md) · [Versión Windows 11](../../guias/Windows/instalar_skills.md) · [Catálogo Skills](../../skills/README.md)

# <img src="../../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Instalación de *Skills* en Linux (Ubuntu / Fedora)

Guía paso a paso para activar y distribuir las 18 *skills* de [`skills/`](../../skills/README.md) en clientes de Linux (servidor **Ubuntu 26.04 LTS** o estación **Fedora 45**) conectados a `llama-server` local o LAN.

> [!NOTE]
> Todas las *skills* del repositorio fueron auditadas (scripts `.py`/`.sh`/`.js`, archivos `SKILL.md` y el paquete `shadcn-components.tar.gz`) sin código malicioso, redirecciones ocultas ni recolección de credenciales.

---

## Matriz rápida por cliente en Linux

| Cliente | ¿Soporta `SKILL.md`? | Alcance | Mecanismo recomendado |
| --- | :---: | --- | --- |
| **Antigravity IDE** | Sí | Workspace / Global | `.agents/skills.json` (repo) o `~/.gemini/config/skills.json` |
| **Claude Code CLI** | Sí | Global | Enlace simbólico (`ln -sfn`) a `~/.claude/skills` |
| **VS Code (GitHub Copilot)** | Sí | Global | Enlace simbólico (`ln -sfn`) a `~/.copilot/skills` |
| **Claude Code Desktop** | Sí | App Desktop | Empaquetar `.skill` con `package_skill.py` y cargar en **Settings → Capabilities** |
| **VS Code + Continue** | No | — | Solo chat/edit (`config.yaml`); usa reglas en `config.yaml` o prompts propios |

---

## 1. Antigravity IDE (workspace o global)

### En este repositorio (automático)
El archivo [`.agents/skills.json`](../../.agents/skills.json) ya declara la ruta `skills`, por lo que al abrir la carpeta en Antigravity se cargan automáticamente.

### De forma global para cualquier proyecto en Linux
Crea o actualiza `~/.gemini/config/skills.json` indicando la ruta absoluta donde clonaste `Finemodel` (por ejemplo `~/Escritorio/Git_Repos/Finemodel/skills` o `~/Finemodel/skills`):

```bash
REPO_SKILLS="$HOME/Escritorio/Git_Repos/Finemodel/skills"  # Ajusta la ruta si clonaste en otro directorio

mkdir -p ~/.gemini/config
cat << EOF > ~/.gemini/config/skills.json
{
  "entries": [
    {
      "path": "$REPO_SKILLS"
    }
  ]
}
EOF
```

*(Usando `EOF` sin comillas simples, `$REPO_SKILLS` se expande automáticamente a tu ruta real en el archivo JSON.)*

---

## 2. Claude Code CLI y VS Code Copilot (`ln -sfn` global)

Crea los directorios padre si no existen y enlaza simbólicamente la carpeta `skills` del repositorio:

```bash
REPO_SKILLS="$HOME/Escritorio/Git_Repos/Finemodel/skills"   # Ajusta la ruta si clonaste en otro directorio

mkdir -p ~/.claude ~/.copilot
ln -sfn "$REPO_SKILLS" ~/.claude/skills
ln -sfn "$REPO_SKILLS" ~/.copilot/skills
```

Verifica que los enlaces simbólicos resuelvan las 18 *skills*:

```bash
find -L ~/.claude/skills -maxdepth 2 -name SKILL.md | sort
```

---

## 3. Claude Code Desktop en Linux — Ubuntu y Fedora (empaquetado `.skill` y subida manual)

El paquete `.skill` generado es **multiplataforma** (compatible con Claude Code Desktop en Ubuntu, Fedora y Windows 11).

1. **Instala la dependencia `PyYAML`** requerida por el validador de [`package_skill.py`](../../skills/skill-creator/scripts/package_skill.py):

```bash
# Fedora 45
sudo dnf install -y python3-pyyaml

# Ubuntu (26.04 LTS / Debian)
sudo apt update && sudo apt install -y python3-yaml
```

2. **Empaqueta la *skill* deseada** ejecutando el script con `PYTHONPATH=./skills/skill-creator` desde la raíz del repositorio (necesario para resolver el import interno `scripts.quick_validate`):

```bash
mkdir -p ./dist
PYTHONPATH=./skills/skill-creator python3 ./skills/skill-creator/scripts/package_skill.py ./skills/games-puzle-wc ./dist
```

   Si quieres empaquetar todo el catálogo de `skills/` en `./dist/`:

```bash
mkdir -p ./dist
for dir in ./skills/*/; do
  [ -f "${dir}SKILL.md" ] && PYTHONPATH=./skills/skill-creator python3 ./skills/skill-creator/scripts/package_skill.py "$dir" ./dist
done
```

3. **Importa el archivo `.skill` en Claude Desktop sin conflictos**:
   - Abre **Settings → Capabilities** (o **Skills**) en Claude Desktop (Ubuntu o Fedora).
   - Ten en cuenta que `docx`, `pdf`, `pptx` y `xlsx` ya vienen integradas de fábrica en Claude Desktop; sube primero las propias (`games-puzle-wc`) o las especializadas que necesites (`mcp-builder`, `frontend-design`, `webapp-testing`, etc.). Si ya existía una *skill* personalizada previa con el mismo nombre, elimínala o desactívala antes de cargar la actualización.
   - Selecciona **Upload skill** y elige el `.skill` generado en `./dist/`.
   - Configura el túnel LAN y `llama-server` según [Claude Code Desktop en Linux (Fedora / Ubuntu)](claude_code_desktop_fedora_lan.md).

> [!TIP]
> Asegúrate de que el servidor `llama-server` arranque con `--chat-template-file` apuntando a [`Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja`](../../Scripts/Qwen4-35B-A3B/qwen4_tool_ref.jinja) para evitar errores `500` con bloques `tool_reference` (`ToolSearch`) cuando Claude Desktop carga *skills* diferidas.

---

## 4. Dependencias opcionales para *skills* ofimáticas y web

La mayoría de *skills* solo requieren instrucciones Markdown (`SKILL.md`). Si vas a ejecutar scripts auxiliares de las *skills* de documentos o web en Linux:

- **PDF / DOCX / PPTX / XLSX** (`pdf`, `docx`, `pptx`, `xlsx`): Python 3 + `pypdf`, `pdfplumber`, `python-docx`, `python-pptx`, `openpyxl` y `libreoffice` para conversión o inspección visual:
  ```bash
  # Fedora 45
  sudo dnf install -y python3-pyyaml python3-pip libreoffice
  pip install --user pypdf pdfplumber python-docx python-pptx openpyxl

  # Ubuntu 26.04 LTS
  sudo apt update && sudo apt install -y python3-yaml python3-pip libreoffice
  pip install --user --break-system-packages pypdf pdfplumber python-docx python-pptx openpyxl
  ```
- **Pruebas web y artefactos** (`webapp-testing`, `web-artifacts-builder`): Node.js / `npm` y `playwright` (o navegador Chromium instalado):
  - **Fedora 45:** `sudo dnf install -y nodejs npm`
  - **Ubuntu 26.04 LTS:** `sudo apt install -y nodejs npm`

---

## 5. Verificación y sincronización contra *upstream*

Para comprobar diferencias respecto a `anthropics/skills`:

```bash
python3 ./skills/sync_upstream.py --check
```

Y para aplicar actualizaciones oficiales sin sobrescribir las *skills* locales marcadas en [`skills/upstream-lock.json`](../../skills/upstream-lock.json):

```bash
python3 ./skills/sync_upstream.py --apply
```
