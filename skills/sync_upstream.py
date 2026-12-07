#!/usr/bin/env python3
"""
Verificador y sincronizador sin fork de skills para Finemodel.

Compara la carpeta local `skills/` contra:
  1. El repositorio oficial https://github.com/anthropics/skills.git (clon superficial temporal).
  2. La caché local de Claude Desktop en Windows (`Claude-3p/.../skills-plugin`), si existe,
     para rescatar skills propias nuevas (`creatorType: "user"`) o mejoras en skills Apache 2.0.

Uso:
  python skills/sync_upstream.py                  # Solo verifica mejoras (no modifica nada)
  python skills/sync_upstream.py --diff pdf       # Muestra diff detallado contra GitHub
  python skills/sync_upstream.py --apply          # Aplica mejoras y skills nuevas detectadas
  python skills/sync_upstream.py --apply --skill mcp-builder
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True

UPSTREAM_REPO = "https://github.com/anthropics/skills.git"

DEFAULT_IGNORED_GITHUB = [
    "academy-guide",
    "discernment-nudge",
]

DEFAULT_IGNORED_DESKTOP = [
    "consolidate-memory",
    "explain-usage",
    "games-puzle",
    "pdf-reading",
    "setup-claude",
    "setup-cowork",
]

TEXT_EXTENSIONS = {
    ".cjs",
    ".css",
    ".html",
    ".js",
    ".json",
    ".jsx",
    ".md",
    ".mjs",
    ".py",
    ".sh",
    ".svg",
    ".toml",
    ".ts",
    ".tsx",
    ".txt",
    ".xml",
    ".xsd",
    ".yaml",
    ".yml",
}


def configure_utf8_output() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            reconfigure(encoding="utf-8", errors="replace")


def force_remove_readonly(func, path, _exc_info) -> None:
    os.chmod(path, stat.S_IWRITE)
    func(path)


def rmtree_safe(path: Path) -> None:
    if not path.exists():
        return
    if sys.version_info >= (3, 12):
        shutil.rmtree(path, onexc=force_remove_readonly)
    else:
        shutil.rmtree(path, onerror=force_remove_readonly)


def normalized_file_bytes(file_path: Path) -> bytes:
    raw = file_path.read_bytes()
    if file_path.suffix.lower() in TEXT_EXTENSIONS or b"\x00" not in raw[:8192]:
        return raw.replace(b"\r\n", b"\n")
    return raw


def compute_tree_hash(folder: Path) -> str:
    h = hashlib.sha256()
    files = sorted(
        (p for p in folder.rglob("*") if p.is_file()),
        key=lambda p: p.relative_to(folder).as_posix(),
    )
    for f in files:
        rel = f.relative_to(folder).as_posix().encode("utf-8")
        data = normalized_file_bytes(f)
        h.update(rel + b"\x00")
        h.update(str(len(data)).encode("ascii") + b"\x00")
        h.update(hashlib.sha256(data).digest())
    return h.hexdigest()


def find_claude_desktop_bundle() -> Path | None:
    local_app_data = os.environ.get("LOCALAPPDATA")
    if not local_app_data:
        return None
    plugin_root = (
        Path(local_app_data)
        / "Claude-3p"
        / "local-agent-mode-sessions"
        / "skills-plugin"
    )
    if not plugin_root.is_dir():
        return None
    manifests = sorted(
        plugin_root.rglob("manifest.json"),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    for manifest in manifests:
        if (manifest.parent / "skills").is_dir():
            return manifest.parent
    return None


def is_desktop_skill_allowed(skill_dir: Path, creator_type: str | None) -> tuple[bool, str]:
    if creator_type == "user":
        return True, "user"
    lic = skill_dir / "LICENSE.txt"
    if not lic.is_file():
        return False, "sin LICENSE.txt verificable"
    text = lic.read_text(encoding="utf-8", errors="ignore")
    if "All rights reserved" in text or "ADDITIONAL RESTRICTIONS" in text:
        return False, "licencia propietaria restrictiva"
    if "Apache License" in text or "MIT License" in text:
        return True, "open-source"
    return False, "licencia no reconocida"


def clone_upstream(dest: Path) -> tuple[str, str]:
    subprocess.run(
        ["git", "clone", "--depth", "1", "--quiet", UPSTREAM_REPO, str(dest)],
        check=True,
    )
    out = subprocess.check_output(
        ["git", "-C", str(dest), "log", "-1", "--format=%H|%ci|%s"],
        text=True,
        encoding="utf-8",
    ).strip()
    sha, date_str, subject = out.split("|", 2)
    return sha, f"{date_str} — {subject}"


def load_lock(lock_path: Path) -> dict:
    if lock_path.is_file():
        return json.loads(lock_path.read_text(encoding="utf-8"))
    return {
        "upstream_repo": UPSTREAM_REPO,
        "last_checked_utc": None,
        "github_commit": None,
        "ignored_github_skills": DEFAULT_IGNORED_GITHUB,
        "ignored_desktop_skills": DEFAULT_IGNORED_DESKTOP,
        "skills": {},
    }


def save_lock(lock_path: Path, data: dict) -> None:
    lock_path.write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )


def copy_skill_clean(src: Path, dst: Path) -> None:
    if dst.exists():
        rmtree_safe(dst)
    shutil.copytree(src, dst)


def run_git_diff(local_dir: Path, remote_dir: Path) -> None:
    cmd = [
        "git",
        "-c",
        "core.safecrlf=false",
        "diff",
        "--no-index",
        "--ignore-cr-at-eol",
        str(local_dir),
        str(remote_dir),
    ]
    proc = subprocess.run(cmd)
    if proc.returncode == 0:
        print("Sin diferencias de contenido (ignorando saltos de línea CRLF/LF).")


def main() -> int:
    configure_utf8_output()
    parser = argparse.ArgumentParser(
        description="Verifica y sincroniza mejoras de skills oficiales y de Claude Desktop sin fork."
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Copia a skills/ las mejoras y nuevas skills detectadas y actualiza upstream-lock.json.",
    )
    parser.add_argument(
        "--skill",
        help="Limita --apply o la revisión a una skill específica por nombre.",
    )
    parser.add_argument(
        "--diff",
        metavar="SKILL",
        help="Muestra el diff completo de una skill contra GitHub (o Claude Desktop con --source desktop).",
    )
    parser.add_argument(
        "--source",
        choices=["github", "desktop"],
        default="github",
        help="Fuente contra la cual comparar cuando se usa --diff (por defecto: github).",
    )
    parser.add_argument(
        "--force-github",
        action="store_true",
        help="Con --apply, permite sobrescribir incluso skills cuya versión local proviene de Claude Desktop.",
    )
    parser.add_argument(
        "--include-ignored",
        action="store_true",
        help="Incluye también las skills omitidas de GitHub (academy-guide, discernment-nudge).",
    )
    parser.add_argument(
        "--init-lock",
        action="store_true",
        help="Registra el estado actual en upstream-lock.json sin copiar ni sobrescribir carpetas.",
    )
    args = parser.parse_args()

    skills_root = Path(__file__).resolve().parent
    lock_path = skills_root / "upstream-lock.json"
    lock = load_lock(lock_path)

    ignored_gh = set() if args.include_ignored else set(lock.get("ignored_github_skills", DEFAULT_IGNORED_GITHUB))
    ignored_dt = set(lock.get("ignored_desktop_skills", DEFAULT_IGNORED_DESKTOP))

    tmp_base = Path(tempfile.mkdtemp(prefix="finemodel-skills-sync-"))
    try:
        gh_clone = tmp_base / "anthropics-skills"
        print(f"Consultando repositorio oficial: {UPSTREAM_REPO} ...")
        gh_sha, gh_info = clone_upstream(gh_clone)
        print(f"Último commit oficial: {gh_sha[:10]} ({gh_info})\n")

        gh_skills_dir = gh_clone / "skills"
        desktop_bundle = find_claude_desktop_bundle()
        desktop_manifest: dict[str, dict] = {}
        if desktop_bundle:
            mfile = desktop_bundle / "manifest.json"
            if mfile.is_file():
                mdata = json.loads(mfile.read_text(encoding="utf-8"))
                for item in mdata.get("skills", []):
                    desktop_manifest[item["name"]] = item

        if args.diff:
            target = args.diff
            local_dir = skills_root / target
            if args.source == "desktop":
                if not desktop_bundle or not (desktop_bundle / "skills" / target).is_dir():
                    print(f"No se encontró '{target}' en Claude Desktop local.", file=sys.stderr)
                    return 1
                remote_dir = desktop_bundle / "skills" / target
            else:
                if not (gh_skills_dir / target).is_dir():
                    print(f"No se encontró '{target}' en anthropics/skills.", file=sys.stderr)
                    return 1
                remote_dir = gh_skills_dir / target
            if not local_dir.is_dir():
                print(f"'{target}' aún no existe localmente en {skills_root}; es una skill nueva.")
                return 0
            run_git_diff(local_dir, remote_dir)
            return 0

        if args.init_lock:
            recorded: dict[str, dict] = {}
            for local_dir in sorted(p for p in skills_root.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()):
                name = local_dir.name
                l_hash = compute_tree_hash(local_dir)
                gh_dir = gh_skills_dir / name
                gh_hash = compute_tree_hash(gh_dir) if gh_dir.is_dir() else None
                dt_dir = (desktop_bundle / "skills" / name) if desktop_bundle else None
                dt_hash = compute_tree_hash(dt_dir) if (dt_dir and dt_dir.is_dir()) else None

                if gh_hash and gh_hash == l_hash:
                    origin = "github"
                elif dt_hash and dt_hash == l_hash and gh_hash:
                    origin = "claude-desktop-ahead"
                else:
                    origin = "user"

                recorded[name] = {
                    "origin": origin,
                    "local_hash": l_hash,
                    "baseline_github_hash": gh_hash,
                    "baseline_desktop_hash": dt_hash,
                }

            lock["upstream_repo"] = UPSTREAM_REPO
            lock["last_checked_utc"] = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            lock["github_commit"] = gh_sha
            lock["ignored_github_skills"] = sorted(lock.get("ignored_github_skills", DEFAULT_IGNORED_GITHUB))
            lock["ignored_desktop_skills"] = sorted(ignored_dt)
            lock["skills"] = recorded
            save_lock(lock_path, lock)
            print(f"upstream-lock.json inicializado con {len(recorded)} skills locales.")
            return 0

        tracked = lock.get("skills", {})
        actions: list[tuple[str, str, Path, str]] = []
        up_to_date: list[str] = []
        ahead_notes: list[str] = []
        manual_review: list[str] = []
        custom_kept: list[str] = []

        # 1. Revisar skills del repositorio oficial GitHub
        for gh_dir in sorted(p for p in gh_skills_dir.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()):
            name = gh_dir.name
            if args.skill and name != args.skill:
                continue
            if name in ignored_gh:
                continue

            gh_hash = compute_tree_hash(gh_dir)
            local_dir = skills_root / name
            prev = tracked.get(name, {})
            prev_gh_hash = prev.get("baseline_github_hash")
            origin = prev.get("origin")

            if not local_dir.is_dir():
                actions.append(("new-github", name, gh_dir, gh_hash))
                continue

            l_hash = compute_tree_hash(local_dir)
            if l_hash == gh_hash:
                up_to_date.append(name)
            elif origin == "claude-desktop-ahead" and prev_gh_hash == gh_hash and not args.force_github:
                ahead_notes.append(f"{name} (versión local de Claude Desktop más reciente; GitHub sin cambios)")
            elif origin == "claude-desktop-ahead" and not args.force_github:
                manual_review.append(
                    f"{name}: GitHub publicó cambios nuevos respecto al último check, pero tu copia local "
                    f"proviene de Claude Desktop. Revisa con: python skills/sync_upstream.py --diff {name}"
                )
            elif origin == "user":
                custom_kept.append(name)
            else:
                actions.append(("update-github", name, gh_dir, gh_hash))

        # 2. Revisar caché local de Claude Desktop (skills propias nuevas o mejoras Apache 2.0)
        if desktop_bundle:
            dt_skills_dir = desktop_bundle / "skills"
            for dt_dir in sorted(p for p in dt_skills_dir.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()):
                name = dt_dir.name
                if args.skill and name != args.skill:
                    continue
                if name in ignored_dt:
                    continue
                meta = desktop_manifest.get(name, {})
                allowed, _reason = is_desktop_skill_allowed(dt_dir, meta.get("creatorType"))
                if not allowed:
                    continue

                dt_hash = compute_tree_hash(dt_dir)
                local_dir = skills_root / name
                prev = tracked.get(name, {})
                prev_dt_hash = prev.get("baseline_desktop_hash")

                if not local_dir.is_dir():
                    if not any(a[1] == name for a in actions):
                        actions.append(("new-desktop", name, dt_dir, dt_hash))
                else:
                    l_hash = compute_tree_hash(local_dir)
                    if l_hash != dt_hash and prev_dt_hash != dt_hash:
                        actions = [a for a in actions if a[1] != name]
                        actions.append(("update-desktop", name, dt_dir, dt_hash))

        # 3. Registrar skills propias locales que no están en GitHub
        for local_dir in sorted(p for p in skills_root.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()):
            name = local_dir.name
            if args.skill and name != args.skill:
                continue
            if not (gh_skills_dir / name).is_dir() and not any(a[1] == name for a in actions):
                custom_kept.append(name)

        # Reporte
        print("=== Resumen de verificación ===")
        print(f"  Al día con GitHub ({len(up_to_date)}): {', '.join(up_to_date) if up_to_date else 'ninguna'}")
        if ahead_notes:
            print(f"  Adelantadas localmente ({len(ahead_notes)}):")
            for item in ahead_notes:
                print(f"    - {item}")
        if custom_kept:
            print(f"  Skills propias conservadas ({len(custom_kept)}): {', '.join(sorted(set(custom_kept)))}")
        if ignored_gh and not args.skill:
            print(f"  Omitidas por configuración ({len(ignored_gh)}): {', '.join(sorted(ignored_gh))}")

        if manual_review:
            print("\n=== Requieren revisión manual ===")
            for msg in manual_review:
                print(f"  ! {msg}")

        if not actions:
            print("\nNo hay mejoras pendientes por aplicar.")
            if args.apply:
                lock["last_checked_utc"] = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
                lock["github_commit"] = gh_sha
                save_lock(lock_path, lock)
            return 0

        print(f"\n=== Mejoras / nuevas skills detectadas ({len(actions)}) ===")
        labels = {
            "new-github": "NUEVA (GitHub)",
            "update-github": "MEJORA (GitHub)",
            "new-desktop": "NUEVA PROPIA (Claude Desktop)",
            "update-desktop": "ACTUALIZADA (Claude Desktop)",
        }
        for kind, name, _src_dir, _h in actions:
            print(f"  + [{labels[kind]}] {name}")

        if not args.apply:
            print("\nModo lectura: no se modificó ningún archivo.")
            print("Ejecuta `python skills/sync_upstream.py --apply` para traer estos cambios.")
            return 0

        print("\nAplicando cambios en skills/ ...")
        for kind, name, src_dir, new_hash in actions:
            dst_dir = skills_root / name
            copy_skill_clean(src_dir, dst_dir)
            gh_dir = gh_skills_dir / name
            gh_hash = compute_tree_hash(gh_dir) if gh_dir.is_dir() else None
            dt_dir = (desktop_bundle / "skills" / name) if desktop_bundle else None
            dt_hash = compute_tree_hash(dt_dir) if (dt_dir and dt_dir.is_dir()) else None

            if kind in ("new-github", "update-github"):
                origin = "github"
            elif gh_hash and gh_hash != new_hash:
                origin = "claude-desktop-ahead"
            else:
                origin = "user"

            tracked[name] = {
                "origin": origin,
                "local_hash": new_hash,
                "baseline_github_hash": gh_hash,
                "baseline_desktop_hash": dt_hash,
            }
            print(f"  OK -> {name}")

        notices_src = gh_clone / "THIRD_PARTY_NOTICES.md"
        if notices_src.is_file():
            shutil.copy2(notices_src, skills_root / "THIRD_PARTY_NOTICES.md")

        lock["last_checked_utc"] = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        lock["github_commit"] = gh_sha
        lock["skills"] = tracked
        save_lock(lock_path, lock)
        print("Sincronización completada y upstream-lock.json actualizado.")
        return 0
    finally:
        rmtree_safe(tmp_base)


if __name__ == "__main__":
    raise SystemExit(main())
