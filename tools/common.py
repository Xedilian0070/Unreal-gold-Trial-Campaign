"""Shared helpers: standard library only. No game assets are bundled."""
from pathlib import Path
import base64, hashlib, json, os, re, tempfile

ROOT = Path(__file__).resolve().parents[1]
MAGIC = bytes.fromhex("c1832a9e")
MOD_PACKAGES = ("Trail", "TrailMalcom")
MOD_PROFILES = {"scout": "TrailScout.ini", "solo": "TrailSolo.ini", "malcom": "Malcom.ini"}
CONSOLES = {"scout": "Trail.TrailConsole", "solo": "Trail.SoloConsole", "malcom": "TrailMalcom.MalcomConsole"}

def sha(data):
    return hashlib.sha256(data).hexdigest()

def resolve(root, relative, must_exist=True):
    """Resolve case differences on a Linux install without ambiguous matches."""
    root = Path(root).resolve()
    p = root
    parts = Path(relative).parts
    if Path(relative).is_absolute() or any(x in ("..", ".") for x in parts):
        raise ValueError(f"Unsafe relative path: {relative}")
    for part in parts:
        exact = p / part
        if exact.exists():
            p = exact
        elif p.is_dir():
            matches = [q for q in p.iterdir() if q.name.casefold() == part.casefold()]
            if len(matches) > 1:
                raise ValueError(f"Ambiguous game filename: {relative}")
            p = matches[0] if matches else exact
        else:
            p = exact
    if not p.resolve().is_relative_to(root):
        raise ValueError(f"Path escapes game folder: {relative}")
    if must_exist and not p.is_file():
        raise FileNotFoundError(p)
    return p

def recipe(name):
    return json.loads((ROOT / "patches" / f"{name}.json").read_text())

def apply_recipe(root, row, original):
    """Reconstruct one patched file using only verified local source bytes."""
    if sha(original) != row["before"]:
        raise ValueError(f"Wrong input hash: {row['path']}")
    if "edits" in row:
        out = bytearray(original)
        for index, value in row["edits"]:
            if not 0 <= index < len(out) or not 0 <= value <= 255:
                raise ValueError("Invalid replacement")
            out[index] = value
        out.extend(base64.b64decode(row["append"], validate=True))
        result = bytes(out)
    else:
        sources = [original]
        for spec in row.get("sources", []):
            data = resolve(root, spec["path"]).read_bytes()
            if sha(data) != spec["sha256"]:
                raise ValueError(f"Wrong local source hash: {spec['path']}")
            sources.append(data)
        out = bytearray()
        for op in row["operations"]:
            if op[0] == "bytes":
                out.extend(base64.b64decode(op[1], validate=True))
            elif op[0] == "copy":
                start, length = op[1:3]
                source_id = op[3] if len(op) > 3 else 0
                if not 0 <= source_id < len(sources):
                    raise ValueError("Invalid source")
                source = sources[source_id]
                if start < 0 or length < 0 or start + length > len(source):
                    raise ValueError("Invalid copy bounds")
                out.extend(source[start:start + length])
            else:
                raise ValueError(f"Unknown patch operation: {op[0]}")
        result = bytes(out)
        if len(result) != row["size"]:
            raise ValueError("Patched file length mismatch")
    if sha(result) != row["after"]:
        raise ValueError(f"Patched file hash mismatch: {row['path']}")
    return result

def atomic_write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(dir=path.parent, prefix=".trail-")
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)

def section_set(text, section, key, value):
    """Set a scalar INI key inside exactly the requested section."""
    lines = text.splitlines()
    wanted = "[" + section.casefold() + "]"
    for i,line in enumerate(lines):
        if line.strip().casefold() != wanted:
            continue
        end = i + 1
        while end < len(lines) and not lines[end].lstrip().startswith("["):
            end += 1
        matches = [j for j in range(i+1,end) if lines[j].partition("=")[0].strip().casefold() == key.casefold() and "=" in lines[j]]
        if matches:
            for j in matches:
                lines[j] = f"{key}={value}"
        else:
            lines.insert(end, f"{key}={value}")
        return "\n".join(lines) + "\n"
    raise ValueError(f"Missing INI section {section}")

def new_profile(base, mode, widescreen):
    # Preserve the installed engine's platform-specific renderer and audio.
    text = section_set(base, "Engine.Engine", "Console", CONSOLES[mode])
    if widescreen:
        text = re.sub(r"(?im)^FullscreenViewportX\s*=.*$", "FullscreenViewportX=1920", text)
        text = re.sub(r"(?im)^FullscreenViewportY\s*=.*$", "FullscreenViewportY=1080", text)
    return text

def build_ini(base, packages):
    text = re.sub(r"(?im)^EditPackages\s*=\s*(Trail|TrailMalcom)[ \t]*\r?\n", "", base)
    matches = list(re.finditer(r"(?im)^EditPackages\s*=[^\r\n]+", text))
    if not matches:
        raise ValueError("No EditPackages list found; use a working 227i editor profile.")
    end = matches[-1].end()
    return text[:end] + "".join("\nEditPackages=" + p for p in packages) + text[end:]
