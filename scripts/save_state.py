#!/usr/bin/env python3
"""Compare l'état de la machine courante au projet ansible.

- Paquets zypper installés explicitement, flatpaks, dépôts zypper :
  rapport des écarts ; avec --apply, écrit ansible/host_vars/<hôte>/packages.yml
  (host_packages_extra, host_flatpak_extra, host_repos_extra).
- Clés KDE suivies (roles/kde/defaults/main/config.yml, surchargées par machine dans
  host_vars/<hôte>/kde.yml) : relues via kreadconfig et mises à jour en place.

Appelé par save_config.sh ; utilisable seul :
  python3 scripts/save_state.py <hôte> [--apply] [-i] [--no-packages] [--no-kde]
"""
import argparse
import fnmatch
import json
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

try:
    import yaml
except ImportError:
    sys.exit("PyYAML manquant : sudo zypper install python3-PyYAML")

ROOT = Path(__file__).resolve().parent.parent
ANS = ROOT / "ansible"
IGNORE_FILE = ROOT / "resources" / "packages_ignore.txt"

# Rôle -> variable qui l'active (None = toujours joué)
ROLE_FLAG = {
    "base": None,
    "dev": "enable_dev",
    "desktop": "enable_desktop",
    "kde": "enable_kde",
    "gaming": "enable_gaming",
}

# Variable de roles/kde/defaults/main/config.yml -> fichier de ~/.config
KDE_FILES = {
    "kde_kwinrc": "kwinrc",
    "kde_kglobalshortcutsrc": "kglobalshortcutsrc",
    "kde_kdeglobals": "kdeglobals",
    "kde_plasmalocalerc": "plasma-localerc",
    "kde_powermanagementprofilesrc": "powermanagementprofilesrc",
}

# Listes indexées par une variable : seule l'entrée choisie est attendue
DICT_SELECTOR = {
    "dev_packages_container": "container_engine",
    "gaming_gpu_packages": "gpu_vendor",
}

# Dépôts par défaut d'openSUSE, jamais capturés
DEFAULT_REPO_ALIAS = re.compile(r"^(openSUSE:)?repo-|^openSUSE-")


def load(path):
    if not path.exists():
        return {}
    return yaml.safe_load(path.read_text()) or {}


def role_defaults(role):
    """Defaults d'un rôle : main.yml, ou main/*.yml (hors config.yml, valeurs KDE)."""
    base = ANS / "roles" / role / "defaults"
    files = [base / "main.yml"] if (base / "main.yml").exists() else \
        sorted(f for f in (base / "main").glob("*.yml") if f.name != "config.yml")
    out = {}
    for f in files:
        out.update(load(f))
    return out


def defaults_file_of(var):
    """Fichier de defaults d'un rôle qui définit la variable (None si absent)."""
    for role in ROLE_FLAG:
        base = ANS / "roles" / role / "defaults"
        for f in [base / "main.yml", *sorted((base / "main").glob("*.yml"))]:
            if f.exists() and re.search(rf"^{re.escape(var)}\s*:", f.read_text(), re.M):
                return f
    return None


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


# --------------------------------------------------------------------------- contexte hôte

def generated_extras(host):
    """Contenu de host_vars/<hôte>/packages.yml (généré par --apply)."""
    return load(ANS / "host_vars" / host / "packages.yml")


def host_context(host):
    inv = load(ANS / "inventory" / "hosts.yml")
    group = None
    for name, data in ((inv.get("all") or {}).get("children") or {}).items():
        if host in ((data or {}).get("hosts") or {}):
            group = name
            break
    if group is None:
        sys.exit(f"Hôte inconnu dans l'inventaire : {host}")

    v = load(ANS / "group_vars" / "all.yml")
    v.update(load(ANS / "group_vars" / f"{group}.yml"))
    hv_dir = ANS / "host_vars" / host
    if hv_dir.is_dir():
        for f in sorted(hv_dir.glob("*.yml")):
            if f.name not in ("packages.yml", "kde.yml"):  # généré / valeurs KDE
                v.update(load(f))
    v["is_wsl"] = group == "wsl"
    return v


def role_enabled(role, v):
    flag = ROLE_FLAG.get(role)
    return flag is None or bool(v.get(flag))


def flatten(value):
    if isinstance(value, str):
        return [value]
    if isinstance(value, list):
        return [x for item in value for x in flatten(item)]
    if isinstance(value, dict):
        return [x for item in value.values() for x in flatten(item)]
    return []


def norm_url(url):
    """Compare les URLs de dépôt sans le schéma (http/https) ni le / final."""
    return re.sub(r"^\w+://", "", url).rstrip("/")


def all_enabled(v):
    """Contexte où tous les rôles/options sont actifs (pour repérer les paquets des rôles inactifs)."""
    w = dict(v, is_wsl=False)
    w.update({flag: True for flag in ROLE_FLAG.values() if flag})
    w["enable_hardware"] = True
    return w


def declared(v):
    """Retourne (rpm connus, rpm attendus, flatpak connus, flatpak attendus, urls de dépôts connues).

    Les ensembles « attendus » sont des dicts nom -> variable d'origine.
    """
    known_rpm, known_fp, repo_urls = set(), set(), set()
    expected_rpm, expected_fp = {}, {}

    def add(key, value, enabled):
        # Seuls les paquets réellement déployés sur cet hôte comptent : un paquet
        # d'un rôle désactivé (ex. steam sur le ThinkPad) doit être capturé.
        if "removed" in key or not enabled:
            return
        if key.endswith("_hardware") and not v.get("enable_hardware"):
            return
        if key.endswith("_gui") and v["is_wsl"]:
            return
        names = set(flatten(value))
        is_fp = "flatpak" in key
        (known_fp if is_fp else known_rpm).update(names)
        # Dicts (moteur de conteneur, GPU) : seule l'entrée sélectionnée est exigée
        if isinstance(value, dict):
            selector = DICT_SELECTOR.get(key)
            choice = v.get(selector) if selector else None
            if choice is None or choice not in value:
                return
            names, key = set(flatten(value[choice])), f"{key}[{choice}]"
        target = expected_fp if is_fp else expected_rpm
        for n in names:
            target.setdefault(n, key)

    for role in ROLE_FLAG:
        defaults = role_defaults(role)
        for key, value in defaults.items():
            if key == "base_repos":
                repo_urls.update(norm_url(r["url"]) for r in value)
            elif "packages" in key:
                add(key, value, role_enabled(role, v))

    # Extras saisis à la main dans group_vars / host_vars (hors fichier généré)
    for key, value in v.items():
        if key.endswith("_packages_extra") and not key.startswith("host_"):
            add(key, value, role_enabled(key.split("_")[0], v))

    return known_rpm, expected_rpm, known_fp, expected_fp, repo_urls


# --------------------------------------------------------------------------- état machine

def installed_names():
    out = run(["rpm", "-qa", "--qf", "%{NAME}\n"]).stdout.split()
    return set(out) - {"gpg-pubkey"}


def user_installed(all_names):
    auto = Path("/var/lib/zypp/AutoInstalled")
    try:
        lines = auto.read_text().splitlines()
        return all_names - {l.strip() for l in lines if l.strip() and not l.startswith("#")}
    except OSError:
        pass
    res = set()
    out = run(["zypper", "--quiet", "--non-interactive", "packages", "--userinstalled"]).stdout
    for line in out.splitlines():
        cols = [c.strip() for c in line.split("|")]
        if len(cols) >= 3 and cols[0].startswith("i"):
            res.add(cols[2])
    return res


def providers(cap):
    """Noms des paquets installés qui fournissent une capacité (ex. python3 -> python313)."""
    r = run(["rpm", "-q", "--whatprovides", "--qf", "%{NAME}\n", cap])
    return set(r.stdout.split()) if r.returncode == 0 else set()


def available_in_repos(names):
    """Sous-ensemble de names installable depuis les dépôts actifs (nom exact ou capacité)."""
    names = sorted(names)
    if not names or not shutil.which("zypper"):
        return set(names)  # impossible de vérifier : on ne signale rien à tort
    base = ["zypper", "--non-interactive", "--no-refresh", "--quiet", "--xmlout", "search", "--match-exact"]

    def found(extra_args, query):
        r = run(base + extra_args + query)
        try:
            root = ET.fromstring(r.stdout)
        except ET.ParseError:
            return None
        return {sv.get("name") for sv in root.iter("solvable")}

    hits = found([], names)
    if hits is None:
        return set(names)
    res = set(names) & hits
    for n in set(names) - res:  # ex. python3 fourni par python313
        if found(["--provides"], [n]):
            res.add(n)
    return res


def flatpak_remote_apps():
    if not shutil.which("flatpak"):
        return None
    r = run(["flatpak", "remote-ls", "--app", "--columns=application"])
    return set(r.stdout.split()) if r.returncode == 0 and r.stdout.strip() else None


def flatpaks():
    if not shutil.which("flatpak"):
        return set()
    out = run(["flatpak", "list", "--app", "--columns=application"]).stdout.split()
    return {x for x in out if "." in x}


def repos():
    r = run(["zypper", "--quiet", "--xmlout", "repos"])
    if r.returncode != 0:
        return []
    res = []
    for repo in ET.fromstring(r.stdout).iter("repo"):
        url = (repo.findtext("url") or "").strip()
        alias = repo.get("alias", "")
        if repo.get("enabled") != "1" or not url or DEFAULT_REPO_ALIAS.search(alias):
            continue
        res.append({"name": alias, "url": url, "priority": int(repo.get("priority", 99))})
    return res


def ignore_patterns():
    if not IGNORE_FILE.exists():
        return []
    return [l.strip() for l in IGNORE_FILE.read_text().splitlines()
            if l.strip() and not l.lstrip().startswith("#")]


# --------------------------------------------------------------------------- mode interactif

# lettre -> (libellé, rôle, variable)
RPM_TARGETS = {
    "b": ("base", "base", "base_packages_core"),
    "h": ("hardware", "base", "base_packages_hardware"),
    "d": ("desktop", "desktop", "desktop_packages"),
    "v": ("dev", "dev", "dev_packages"),
    "k": ("kde", "kde", "kde_packages"),
    "g": ("gaming", "gaming", "gaming_packages"),
}
FP_TARGETS = {"d": ("desktop", "desktop", "desktop_flatpak_packages")}
SUGGEST = [
    (("vlc*", "libreoffice*", "*chrom*", "*thunderbird*", "*bridge"), "d"),
    (("patterns-kde*", "plasma*", "kde*"), "k"),
    (("steam*", "lutris*", "wine*", "gamemode*"), "g"),
    (("nvme-*", "kexec-*", "smartmontools", "snapper", "btrfs*", "numactl"), "h"),
]


def suggest(name):
    for pats, letter in SUGGEST:
        if any(fnmatch.fnmatch(name, p) for p in pats):
            return letter
    return "s"


def ask(prompt, valid, default):
    while True:
        a = input(f"{prompt} [{default}] > ").strip() or default
        if a in valid:
            return a
        print(f"  choix invalide ({'/'.join(sorted(valid))})")


def _list_block(lines, var):
    """(index de début, index de fin exclu) des éléments `- x` de la liste var."""
    start = next((i for i, l in enumerate(lines) if re.match(rf"^{re.escape(var)}\s*:", l)), None)
    if start is None:
        return None
    end = start + 1
    while end < len(lines) and re.match(r"^\s*(-\s|#)|^\s*$", lines[end]):
        end += 1
    while end > start + 1 and not re.match(r"^\s*-\s", lines[end - 1]):
        end -= 1
    return start, end


def _item(line):
    m = re.match(r"^\s*-\s+[\"']?([^\"'#\s]+)", line)
    return m.group(1) if m else None


def add_to_list(path, var, name):
    lines = path.read_text().splitlines(keepends=True)
    blk = _list_block(lines, var)
    if not blk:
        return False
    start, end = blk
    items = [_item(l) for l in lines[start + 1:end]]
    if name in items:
        return True
    pos = end
    if items == sorted(items, key=str.lower):
        pos = next((start + 1 + i for i, x in enumerate(items) if x.lower() > name.lower()), end)
    lines.insert(pos, f"  - {name}\n")
    path.write_text("".join(lines))
    return True


def remove_from_list(path, var, name):
    lines = path.read_text().splitlines(keepends=True)
    blk = _list_block(lines, var)
    if not blk:
        return False
    for i in range(*blk):
        if _item(lines[i]) == name:
            del lines[i]
            path.write_text("".join(lines))
            return True
    return False


def add_ignore(name):
    with IGNORE_FILE.open("a") as f:
        f.write(f"{name}\n")


def interactive_session(extra_rpm, extra_fp, absent_rpm, unknown, expected_rpm):
    """Traite les écarts ; retourne (extra_rpm, extra_fp) restants pour host_vars."""
    if not sys.stdin.isatty():
        sys.exit("--interactive demande un terminal")
    menu = " ".join(f"[{k}]{v[0]}" for k, v in RPM_TARGETS.items())
    print(f"\n==> Mode interactif : {menu} [o]cet hôte [i]gnorer [s]kip [q]uitter")
    keep_rpm, keep_fp, done = [], [], False
    for name in extra_rpm:
        if done:
            keep_rpm.append(name)
            continue
        a = ask(f"+ {name}", set(RPM_TARGETS) | set("oisq"), suggest(name))
        if a == "q":
            done = True; keep_rpm.append(name)
        elif a == "i":
            add_ignore(name); print("    -> packages_ignore.txt")
        elif a in RPM_TARGETS:
            label, role, var = RPM_TARGETS[a]
            f = defaults_file_of(var)
            if f and add_to_list(f, var, name):
                print(f"    -> {var}")
            else:
                print(f"    ! liste {var} introuvable : laissé pour l'hôte")
                keep_rpm.append(name)
        else:  # o, s : reste dans host_vars/<hôte>/packages.yml
            keep_rpm.append(name)
    for name in extra_fp:
        if done:
            keep_fp.append(name); continue
        a = ask(f"+ flatpak {name} : [d]esktop [o]hôte [s]kip [q]uitter", set("dosq"), "s")
        if a == "q":
            done = True; keep_fp.append(name)
        elif a == "d":
            f = defaults_file_of("desktop_flatpak_packages")
            if f and add_to_list(f, "desktop_flatpak_packages", name):
                print("    -> desktop_flatpak_packages")
            else:
                keep_fp.append(name)
        else:
            keep_fp.append(name)

    if not done:
        print("\n==> Paquets déclarés mais non installés : [r]etirer du profil [k]garder [s]kip [q]uitter")
    for name in absent_rpm:
        if done:
            break
        var = expected_rpm[name]
        if var.startswith("host_vars/"):
            continue  # régénéré depuis les paquets installés
        base_var = var.split("[")[0]
        f = defaults_file_of(base_var)
        if "[" in var or not f:
            print(f"  ~ {name} ({var}) : à retirer à la main")
            continue
        tag = "INTROUVABLE " if name in unknown else ""
        a = ask(f"- {tag}{name} ({var})", set("rksq"), "r" if name in unknown else "s")
        if a == "q":
            done = True
        elif a == "r":
            print("    -> retiré" if remove_from_list(f, base_var, name) else "    ! ligne introuvable")
    return keep_rpm, keep_fp


# --------------------------------------------------------------------------- paquets

def packages(host, v, apply, interactive=False):
    if not shutil.which("rpm"):
        print("rpm introuvable : analyse des paquets ignorée")
        return
    known_rpm, expected_rpm, known_fp, expected_fp, repo_urls = declared(v)
    any_rpm, _, any_fp, _, _ = declared(all_enabled(v))
    all_names = installed_names()

    def resolve(caps):
        # Capacités déclarées -> noms réels installés (python3 -> python313...)
        names = set(caps)
        for cap in caps - all_names:
            names |= providers(cap)
        return names

    known_names = resolve(known_rpm)
    other_names = resolve(any_rpm - known_rpm) - known_names

    ignored = ignore_patterns()
    candidates = sorted(
        p for p in user_installed(all_names) - known_names
        if not any(fnmatch.fnmatch(p, pat) for pat in ignored)
    )
    # Paquets d'un rôle inactif sur cet hôte (ex. matériel sur WSL) : signalés, jamais capturés
    inactive_rpm = [p for p in candidates if p in other_names]
    extra_rpm = [p for p in candidates if p not in other_names]

    # Attendus = rôles actifs + extras capturés précédemment pour cet hôte
    gen = generated_extras(host)
    for n in gen.get("host_packages_extra") or []:
        expected_rpm.setdefault(n, f"host_vars/{host}/packages.yml")
    for n in gen.get("host_flatpak_extra") or []:
        expected_fp.setdefault(n, f"host_vars/{host}/packages.yml")

    absent_rpm = sorted(c for c in expected_rpm if c not in all_names and not providers(c))
    installable = available_in_repos(absent_rpm)

    fp = flatpaks()
    inactive_fp = sorted((fp - known_fp) & any_fp)
    extra_fp = sorted(fp - any_fp)
    absent_fp = sorted(set(expected_fp) - fp) if shutil.which("flatpak") else []
    remote_fp = flatpak_remote_apps() if absent_fp else None

    extra_repos = [r for r in repos() if norm_url(r["url"]) not in repo_urls]

    print(f"\n==> Paquets installés non déclarés ({len(extra_rpm)})")
    for p in extra_rpm:
        print(f"  + {p}")
    if inactive_rpm or inactive_fp:
        print(f"\n==> Installés mais déclarés dans un rôle inactif sur {host} "
              f"({len(inactive_rpm) + len(inactive_fp)}, non capturés)")
        for p in inactive_rpm + inactive_fp:
            print(f"  ~ {p}")
    missing = [p for p in absent_rpm if p in installable]
    unknown = [p for p in absent_rpm if p not in installable]
    print(f"\n==> Paquets attendus mais non installés ({len(missing)}) : le playbook les installera")
    for p in missing:
        print(f"  - {p:<30} ({expected_rpm[p]})")
    if unknown:
        print(f"\n==> /!\\ Paquets attendus INTROUVABLES dans les dépôts actifs ({len(unknown)}) : "
              "le playbook échouera, renommer/supprimer")
        for p in unknown:
            print(f"  x {p:<30} ({expected_rpm[p]})")

    print(f"\n==> Flatpaks non déclarés ({len(extra_fp)}) / attendus non installés ({len(absent_fp)})")
    for p in extra_fp:
        print(f"  + {p}")
    for p in absent_fp:
        flag = "  x" if remote_fp is not None and p not in remote_fp else "  -"
        note = ", introuvable sur les remotes" if flag == "  x" else ""
        print(f"{flag} {p:<30} ({expected_fp[p]}{note})")
    print(f"\n==> Dépôts non déclarés ({len(extra_repos)})")
    for r in extra_repos:
        print(f"  + {r['name']}  {r['url']}  (prio {r['priority']})")

    if interactive:
        extra_rpm, extra_fp = interactive_session(extra_rpm, extra_fp, absent_rpm, set(unknown), expected_rpm)
        apply = True
    if not apply:
        print("\n(rapport seul : relancer avec --apply pour écrire host_vars/"
              f"{host}/packages.yml ; ignorer des paquets via {IGNORE_FILE.relative_to(ROOT)})")
        return

    out = ANS / "host_vars" / host / "packages.yml"
    out.parent.mkdir(parents=True, exist_ok=True)

    def yaml_list(name, items):
        if not items:
            return [f"{name}: []"]
        return [f"{name}:"] + [f"  - {json.dumps(i, ensure_ascii=False)}" for i in items]

    lines = [
        "# Fichier généré par save_config.sh --apply : ne pas éditer à la main.",
        "# Paquets/flatpaks/dépôts présents sur cette machine et non déclarés dans les rôles.",
        f"# Exclusions : {IGNORE_FILE.relative_to(ROOT)}",
        *yaml_list("host_packages_extra", extra_rpm),
        *yaml_list("host_flatpak_extra", extra_fp),
    ]
    if extra_repos:
        lines.append("host_repos_extra:")
        for r in extra_repos:
            lines.append(f"  - {{ name: {json.dumps(r['name'])}, url: {json.dumps(r['url'])}, "
                         f"priority: {r['priority']} }}")
    else:
        lines.append("host_repos_extra: []")
    out.write_text("\n".join(lines) + "\n")
    print(f"\n==> Écrit : {out.relative_to(ROOT)}")


# --------------------------------------------------------------------------- KDE

FIELD = re.compile(r"^(\s*-?\s*)(group|groups|key|value)(\s*:\s*)(.*?)\s*$")


KDE_DEFAULTS = ANS / "roles" / "kde" / "defaults" / "main" / "config.yml"


def kde(v, host):
    if not v.get("enable_kde"):
        return
    tool = shutil.which("kreadconfig6") or shutil.which("kreadconfig5")
    if not tool:
        print("\nkreadconfig absent : clés KDE non relues")
        return

    # Chaque machine a ses propres valeurs : host_vars/<hôte>/kde.yml (créé au
    # premier écart) surcharge les valeurs par défaut du rôle (même structure).
    path = ANS / "host_vars" / host / "kde.yml"
    source = path if path.exists() else KDE_DEFAULTS
    lines = source.read_text().splitlines(keepends=True)
    cfg_file, groups, key = None, [], None
    changes, missing = [], []

    for i, line in enumerate(lines):
        top = re.match(r"^(\w+)\s*:", line)
        if top:
            cfg_file = KDE_FILES.get(top.group(1))
            continue
        m = FIELD.match(line)
        if not m or cfg_file is None:
            continue
        field, raw = m.group(2), m.group(4)
        value = yaml.safe_load(raw) if raw else ""
        if field == "group":
            groups = [str(value)]
        elif field == "groups":
            groups = [str(g) for g in value]
        elif field == "key":
            key = str(value)
        else:  # value
            cmd = [tool, "--file", cfg_file]
            for g in groups:
                cmd += ["--group", g]
            cmd += ["--key", key]
            current = run(cmd).stdout.rstrip("\n")
            label = f"{cfg_file} [{'/'.join(groups)}] {key}"
            if current == "":
                missing.append(label)
            elif current != str(value):
                eol = "\n" if line.endswith("\n") else ""
                lines[i] = (m.group(1) + m.group(2) + m.group(3)
                            + json.dumps(current, ensure_ascii=False) + eol)
                changes.append(f"{label} : {value!r} -> {current!r}")

    print(f"\n==> Clés KDE modifiées ({len(changes)})")
    for c in changes:
        print(f"  ~ {c}")
    if missing:
        print(f"==> Clés KDE absentes de la machine ({len(missing)}, inchangées)")
        for c in missing:
            print(f"  ? {c}")
    if changes:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("".join(lines))
        print(f"==> Écrit : {path.relative_to(ROOT)}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("host")
    ap.add_argument("--apply", action="store_true", help="écrire host_vars/<hôte>/packages.yml")
    ap.add_argument("-i", "--interactive", action="store_true",
                    help="classer les paquets dans les profils (defaults des rôles)")
    ap.add_argument("--no-packages", action="store_true")
    ap.add_argument("--no-kde", action="store_true")
    args = ap.parse_args()

    v = host_context(args.host)
    if not args.no_packages:
        packages(args.host, v, args.apply, args.interactive)
    if not args.no_kde:
        kde(v, args.host)


if __name__ == "__main__":
    main()
