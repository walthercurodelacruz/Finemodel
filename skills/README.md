<img src="../assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](../README.md) · [Clientes y agentes](../guias/clientes_agentes.md)

# <img src="../assets/icons/journal-code.svg" width="24" height="24" align="absmiddle" alt=""> Catálogo centralizado de *Skills* para agentes

Colección de **18 *skills*** (`SKILL.md` + scripts y recursos) versionada en esta bitácora como **única fuente de verdad** para **Antigravity**, **Claude Code CLI / Desktop** y **VS Code (GitHub Copilot)** en **Windows 11** y **Ubuntu 26.04 LTS**, con verificación periódica sin *fork* contra [`anthropics/skills`](https://github.com/anthropics/skills) y la caché local de Claude Desktop.

> [!NOTE]
> Al abrir este repositorio en **Antigravity**, [`.agents/skills.json`](../.agents/skills.json) carga automáticamente todas las subcarpetas de `skills/` sin configuración adicional. Los archivos sueltos en la raíz de `skills/` (`README.md`, `sync_upstream.py`, `upstream-lock.json`, `THIRD_PARTY_NOTICES.md`) son ignorados por los cargadores de skills.

---

## 1. Inventario de *Skills* activas (18)

### Propias (`user` · convención `-wc`)

| Skill | Propósito |
| --- | --- |
| [`games-puzle-wc`](games-puzle-wc/SKILL.md) | Arquitectura desacoplada, contrato de coordenadas absolutas, render con `set_clip` y verificación *headless* de juegos de puzle estilo Tetris en Python + `pygame`. |

### Desarrollo, Agentes y Testing (Apache 2.0)

| Skill | Propósito |
| --- | --- |
| [`skill-creator`](skill-creator/SKILL.md) | Creación, evaluación, *benchmarking* y optimización de descripciones y flujos para nuevas `SKILL.md`. |
| [`mcp-builder`](mcp-builder/SKILL.md) | Diseño e implementación de servidores MCP de alta calidad en Python (`FastMCP`) o Node/TypeScript (`MCP SDK`). |
| [`claude-api`](claude-api/SKILL.md) | Referencia técnica de Claude API / Anthropic SDK (`/v1/messages`, *tool use*, *streaming*, caché de contexto y agentes). |
| [`webapp-testing`](webapp-testing/SKILL.md) | Pruebas automatizadas, inspección de logs y capturas de aplicaciones web locales con Playwright en Python. |
| [`web-artifacts-builder`](web-artifacts-builder/SKILL.md) | Construcción de artefactos e interfaces web multicomponente con React, Tailwind CSS y `shadcn/ui`. |

### Documentos y Office (Apache 2.0 — versión adelantada de Claude Desktop)

| Skill | Propósito |
| --- | --- |
| [`pdf`](pdf/SKILL.md) | Lectura, extracción de texto/tablas, creación, fusión, división, formularios rellenables, marcas de agua y OCR en `.pdf`. |
| [`docx`](docx/SKILL.md) | Creación, edición, control de cambios, comentarios y validación OOXML/XSD de documentos Word (`.docx` / `.dotx`). |
| [`pptx`](pptx/SKILL.md) | Creación, extracción, edición, plantillas y validación OOXML de presentaciones PowerPoint (`.pptx` / `.potx`). |
| [`xlsx`](xlsx/SKILL.md) | Creación, limpieza, fórmulas financieras, detección de fuentes Symbol/Wingdings (`symbol_rows.py`) y formato en `.xlsx` / `.csv` / `.tsv`. |

### Diseño, Arte y Documentación (Apache 2.0)

| Skill | Propósito |
| --- | --- |
| [`frontend-design`](frontend-design/SKILL.md) | Dirección visual intencional, tipografía, paleta y composición de interfaces web evitando plantillas genéricas. |
| [`theme-factory`](theme-factory/SKILL.md) | 10 temas curados de tipografía y color listos para aplicar a presentaciones, reportes y páginas HTML. |
| [`canvas-design`](canvas-design/SKILL.md) | Composición visual de pósters y piezas estáticas en `.pdf` y `.png` (incluye tipografías abiertas atribuidas en [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)). |
| [`algorithmic-art`](algorithmic-art/SKILL.md) | Arte generativo e interactivo con `p5.js`, aleatoriedad con semilla y exploración de parámetros. |
| [`slack-gif-creator`](slack-gif-creator/SKILL.md) | Creación, optimización de peso y validación de GIFs animados ligeros. |
| [`doc-coauthoring`](doc-coauthoring/SKILL.md) | Flujo estructurado para co-redactar especificaciones técnicas, documentos de decisión y propuestas. |
| [`internal-comms`](internal-comms/SKILL.md) | Plantillas para reportes de avance, reportes de incidentes, actualizaciones técnicas y FAQs. |
| [`brand-guidelines`](brand-guidelines/SKILL.md) | Ejemplo de aplicación consistente de paleta y tipografía institucional sobre artefactos. |

> [!TIP]
> **Qué se omite por defecto en [`upstream-lock.json`](upstream-lock.json):**
> - De **`anthropics/skills`**: `academy-guide` (recomienda cursos de `academy.claude.com` en preguntas generales) y `discernment-nudge` (fuerza a añadir 2–3 preguntas de seguimiento al final de cada respuesta sustantiva). Si alguna vez quieres incluirlas, basta ejecutar `python skills/sync_upstream.py --include-ignored --apply`.
> - De **Claude Desktop (`Claude-3p`)**: metadatos efímeros (`.aside`, `.claude-plugin`, `manifest.json`), comandos internos del contenedor (`setup-claude`, `setup-cowork`, `consolidate-memory`, `explain-usage`), `pdf-reading` (licencia propietaria restrictiva) y el nombre antiguo `games-puzle` (renombrado a `games-puzle-wc` para evitar colisión de nombres con el cargador `anthropic-skills` de Claude Desktop).

---

## 2. Verificación periódica de mejoras (sin *fork* ni submódulos)

El script [`sync_upstream.py`](sync_upstream.py) (Python 3 estándar + `git`, compatible con Windows 11 y Ubuntu 26.04 LTS) clona temporalmente `anthropics/skills` en una carpeta efímera, compara hashes normalizados (`CRLF`/`LF`) contra [`upstream-lock.json`](upstream-lock.json) y revisa también tu caché local de Claude Desktop en Windows:

```bash
# 1. Solo revisar si hay mejoras o skills nuevas (NO modifica archivos)
python skills/sync_upstream.py

# 2. Ver qué líneas cambiaron en una skill concreta frente a GitHub (o frente a Claude Desktop)
python skills/sync_upstream.py --diff mcp-builder
python skills/sync_upstream.py --diff xlsx --source desktop

# 3. Aplicar todas las mejoras detectadas (o solo una skill específica)
python skills/sync_upstream.py --apply
python skills/sync_upstream.py --apply --skill skill-creator
```

- **Protección anti-*downgrade*:** si tu copia local de `docx`, `pdf`, `pptx` o `xlsx` proviene de una versión más nueva de Claude Desktop que aún no se ha publicado en GitHub, el verificador la conserva automáticamente y no la degrada.
- **Rescate automático de skills propias:** si creas una nueva skill junto a Claude Desktop (`creatorType: "user"`), `python skills/sync_upstream.py` la detecta como `[NUEVA PROPIA (Claude Desktop)]` y `--apply` la incorpora directo a `Finemodel/skills/`.

---

## 3. Enlace global sin duplicar archivos

Para que las 18 *skills* estén disponibles en **cualquier otro proyecto** leyendo directamente desde esta carpeta:

### Windows 11 (PowerShell, sin permisos de Administrador)

1. **Antigravity** (`%USERPROFILE%\.gemini\config\skills.json`):
   ```json
   {
     "entries": [
       {
         "path": "C:\\Users\\WALTHER\\Desktop\\Git_Repos\\Finemodel\\skills"
       }
     ]
   }
   ```
2. **Claude Code CLI y GitHub Copilot (VS Code)** mediante *junctions* NTFS (creando antes los directorios padre):
   ```powershell
   $repoSkills = "C:\Users\WALTHER\Desktop\Git_Repos\Finemodel\skills"
   New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.claude"  | Out-Null
   New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.copilot" | Out-Null
   New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude\skills"  -Target $repoSkills
   New-Item -ItemType Junction -Path "$env:USERPROFILE\.copilot\skills" -Target $repoSkills
   ```
3. **Claude Code Desktop (Windows / Ubuntu / Fedora)** mediante archivo `.skill`:
   Empaqueta cualquier carpeta de `skills/` con [`skill-creator/scripts/package_skill.py`](skill-creator/scripts/package_skill.py) (`PYTHONPATH=./skills/skill-creator python3 skills/skill-creator/scripts/package_skill.py skills/<nombre> ./dist`, requiere `pyyaml`) e impórtalo en **Settings → Capabilities → Upload skill**.

Para ver las guías completas por sistema operativo (Antigravity, CLI, Copilot, Claude Desktop y dependencias opcionales), consulta:
- **[Guía de instalación de *Skills* en Windows 11](../guias/Windows/instalar_skills.md)**
- **[Guía de instalación de *Skills* en Linux (Ubuntu / Fedora)](../guias/Linux/instalar_skills.md)**

### Linux / Ubuntu 26.04 LTS / Fedora 45 (`bash`)

Ajusta `REPO_SKILLS` a la ruta donde tengas clonado `Finemodel` (por ejemplo `$HOME/Escritorio/Git_Repos/Finemodel/skills` o `$HOME/Finemodel/skills`):

```bash
REPO_SKILLS="$HOME/Escritorio/Git_Repos/Finemodel/skills"

# Antigravity global
mkdir -p "$HOME/.gemini/config"
cat > "$HOME/.gemini/config/skills.json" <<EOF
{
  "entries": [
    {
      "path": "$REPO_SKILLS"
    }
  ]
}
EOF

# Claude Code CLI y VS Code Copilot
mkdir -p "$HOME/.claude" "$HOME/.copilot"
ln -sfn "$REPO_SKILLS" "$HOME/.claude/skills"
ln -sfn "$REPO_SKILLS" "$HOME/.copilot/skills"
```
