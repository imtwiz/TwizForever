"""Reads the Twiz addon docs from a checkout of imtwiz/TwizForever.

Everything the bot knows comes from here: the main README (what each addon
does, versions, requirements, slash commands) and every addon's README.txt
and .toc. Nothing is hard-coded, so a push to GitHub updates the bot.
"""
import re
from pathlib import Path


def _toc(path):
    text = path.read_text(encoding="utf-8", errors="replace")
    get = lambda key: (re.search(rf"^## {key}:\s*(.+)$", text, re.M) or [None, None])[1]
    return {"version": (get("Version") or "").strip(), "toc_notes": (get("Notes") or "").strip()}


def _strip_md(s):
    return re.sub(r"\*\*(.+?)\*\*", r"\1", s).strip()


def _table(readme, heading):
    """Rows of the first markdown table under '## heading'."""
    m = re.search(rf"^## {heading}\s*\n(.*?)(?=^## |\Z)", readme, re.M | re.S)
    if not m:
        return []
    rows = []
    for line in m.group(1).splitlines():
        if line.startswith("|") and not re.match(r"^\|\s*-", line):
            rows.append([c.strip() for c in line.strip().strip("|").split("|")])
    return rows[1:]  # skip header


def _command_lines(text):
    """'/ts swap   ask for a swap' style lines from an addon README.txt."""
    out, seen = [], set()
    for line in text.splitlines():
        m = re.match(r"^\s*(/[a-z][\w]*(?:[ \t]+[^\s].*?)?)\s*$", line)
        if not m:
            continue
        raw = m.group(1).strip()
        if not re.search(r"\s{2,}", raw) and len(raw.split()) > 3:
            continue  # a sentence that starts with a command, not a command line
        cmd = re.sub(r"\s{2,}-?\s*", " — ", raw, count=1)
        if re.search(r"[.):,]$", cmd.split(" — ")[0]):
            continue  # tail of a sentence, e.g. "/tq sharezone.)"
        key = cmd.split(" — ")[0]
        if key not in seen and len(cmd) < 160:
            seen.add(key)
            out.append(cmd)
    return out


class Docs:
    def __init__(self, root):
        self.root = Path(root)
        self.addons = {}      # name -> dict
        self.readme = ""
        self.load()

    def load(self):
        root = self.root
        self.readme = (root / "README.md").read_text(encoding="utf-8", errors="replace")
        about = {_strip_md(r[0]): (r[1], r[2] if len(r) > 2 else "")
                 for r in _table(self.readme, "Addon list|Addons") or []}
        if not about:  # the addon table sits right under the title
            for line in self.readme.splitlines():
                m = re.match(r"^\|\s*\*\*(Twiz\w+)\*\*\s*\|(.+)\|\s*([\d.]+)\s*\|\s*$", line)
                if m:
                    about[m.group(1)] = (m.group(2).strip(), m.group(3))
        slash = {r[0]: (r[1], r[2] if len(r) > 2 else "") for r in _table(self.readme, "Commands")}
        addons = {}
        for toc in sorted(root.glob("Twiz*/Twiz*.toc")):
            name = toc.parent.name
            if toc.stem != name:
                continue
            info = _toc(toc)
            rtxt = toc.parent / "README.txt"
            readme_txt = rtxt.read_text(encoding="utf-8", errors="replace") if rtxt.exists() else ""
            summary, _ = about.get(name, (info["toc_notes"], ""))
            cmds = _command_lines(readme_txt)
            main_cmd, help_cmd = slash.get(name, ("", ""))
            if not main_cmd and cmds:
                main_cmd = "`" + cmds[0].split()[0] + "`"
            addons[name] = {
                "name": name,
                "version": info["version"],
                "summary": _strip_md(summary or info["toc_notes"] or ""),
                "main_cmd": main_cmd.replace("`", ""),
                "help_cmd": help_cmd.replace("`", ""),
                "commands": cmds,
                "readme": readme_txt,
            }
        self.addons = addons

    def find(self, query):
        q = (query or "").lower().replace(" ", "")
        for n in self.addons:
            if n.lower() == q or n.lower() == "twiz" + q:
                return self.addons[n]
        for n in self.addons:
            if q and q in n.lower():
                return self.addons[n]
        return None

    def knowledge(self):
        """The full text Claude answers from."""
        parts = ["# Main README (github.com/imtwiz/TwizForever)\n", self.readme]
        for a in self.addons.values():
            parts.append(f"\n\n# {a['name']} {a['version']} - README.txt\n{a['readme']}")
        return "".join(parts)
