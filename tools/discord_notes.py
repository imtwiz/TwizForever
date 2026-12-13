#!/usr/bin/env python3
"""Daily Discord release notes for the Twiz addons.

Run once a day (GitHub Actions: .github/workflows/discord-notes.yml). It:
  1. finds the last commit it already announced (git tag "discord-notes-last";
     first run: everything from the last 24 hours),
  2. compares every addon's "## Version:" then and now,
  3. posts one Discord embed per addon that got a new version, with the notes
     taken from the commit messages that touched that addon,
  4. moves the tag to the newest commit so nothing is posted twice.
No new versions that day = no post.

  DISCORD_WEBHOOK_URL=... python3 tools/discord_notes.py           # post
  python3 tools/discord_notes.py --dry-run                         # print only
  python3 tools/discord_notes.py --dry-run --since <sha|tag|date>  # pick base
  add --no-tag to leave the tag where it is
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TAG = "discord-notes-last"
REPO_URL = "https://github.com/imtwiz/TwizForever"
COLOR = 0xF5A623          # Twiz gold
NEW_COLOR = 0x3BA55C      # green for brand-new addons
VERSION_RE = r"\d+\.\d+(?:\.\d+)?"


def git(*args, check=True):
    r = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    if check and r.returncode != 0:
        raise SystemExit(f"git {' '.join(args)} failed: {r.stderr.strip()}")
    return r.stdout.strip()


def toc_version(ref, addon):
    r = subprocess.run(["git", "show", f"{ref}:{addon}/{addon}.toc"], cwd=ROOT,
                       capture_output=True, text=True)
    if r.returncode != 0:
        return None, None
    v = re.search(r"^## Version:\s*(\S+)", r.stdout, re.M)
    n = re.search(r"^## Notes:\s*(.+)$", r.stdout, re.M)
    return (v.group(1) if v else None), (n.group(1).strip() if n else None)


def addons_at(ref):
    out = git("ls-tree", "-d", "--name-only", ref)
    return sorted(a for a in out.splitlines() if a.startswith("Twiz"))


def resolve_base(since):
    """Commit to compare against: --since, else the tag, else 24 h ago."""
    if since:
        if git("rev-parse", "--verify", "-q", since + "^{commit}", check=False):
            return git("rev-parse", since + "^{commit}")
        before = git("rev-list", "-1", f"--before={since}", "HEAD")
        return before or None
    tag = git("rev-parse", "--verify", "-q", TAG + "^{commit}", check=False)
    if tag:
        return tag
    before = git("rev-list", "-1", "--before=24 hours ago", "HEAD")
    return before or None  # None = whole history is newer than 24 h


def clean_note(subject, addon):
    """Turn a commit subject into a note line for one addon."""
    s = subject.strip()
    # drop the hub bump tail: "...; TwizForever 1.3.26"
    if addon != "TwizForever":
        s = re.sub(rf"[;,]?\s*TwizForever {VERSION_RE}\s*$", "", s)
    # "TwizSwap 1.2.0: text" -> "text"
    m = re.match(rf"^{addon} {VERSION_RE}\s*(?:\(new\))?\s*:\s*(.+)$", s)
    if m:
        return m.group(1).strip()
    if addon == "TwizForever":
        lead = re.match(rf"^(Twiz\w+) ({VERSION_RE})", s)
        if lead and lead.group(1) != "TwizForever":
            return f"Menu updated for {lead.group(1)} {lead.group(2)}"
    return s


def releases(base, head):
    rng = f"{base}..{head}" if base else head
    out = []
    for addon in addons_at(head):
        new_v, toc_notes = toc_version(head, addon)
        old_v = toc_version(base, addon)[0] if base else None
        if not new_v or new_v == old_v:
            continue
        subjects = git("log", "--reverse", "--no-merges", "--format=%s", rng,
                       "--", addon).splitlines()
        notes, seen, menu = [], set(), []
        for subj in subjects:
            line = clean_note(subj, addon)
            if line.startswith("Menu updated for "):
                name = line.split()[3]
                if name not in menu:
                    menu.append(name)
                continue
            line = line[:1].upper() + line[1:]
            if line and line not in seen:
                seen.add(line)
                notes.append(line)
        if menu:
            notes.insert(0, "Menu updated for " + ", ".join(menu))
        out.append({"addon": addon, "old": old_v, "new": new_v,
                    "about": toc_notes, "notes": notes})
    # brand-new addons first, then the rest alphabetically, hub last
    out.sort(key=lambda r: (r["old"] is not None, r["addon"] == "TwizForever",
                            r["addon"]))
    return out


def embed_for(rel, head):
    lines = []
    if rel["old"] is None and rel["about"]:
        lines.append(f"*{rel['about']}*\n")
    for n in rel["notes"]:
        lines.append(f"• {n}")
    if not rel["notes"]:
        lines.append("• Maintenance update")
    desc = "\n".join(lines)
    if len(desc) > 3900:
        desc = desc[:3890].rsplit("\n", 1)[0] + "\n• …and more"
    title = (f"🆕 {rel['addon']} {rel['new']}" if rel["old"] is None
             else f"{rel['addon']} {rel['old']} → {rel['new']}")
    return {
        "title": title,
        "url": f"{REPO_URL}/tree/{head}/{rel['addon']}",
        "description": desc,
        "color": NEW_COLOR if rel["old"] is None else COLOR,
    }


def messages(rels, head):
    """Split embeds into Discord-sized messages (10 embeds / 6000 chars)."""
    today = time.strftime("%B %-d, %Y")
    count = len(rels)
    header = (f"## Twiz addons update — {today}\n"
              f"{count} addon{'s' if count != 1 else ''} updated · "
              f"[Download all]({REPO_URL}/archive/refs/heads/main.zip) · "
              "Fully restart the game after installing new addons.")
    msgs, cur, size = [], [], 0
    for rel in rels:
        e = embed_for(rel, head)
        esize = len(e["title"]) + len(e["description"])
        if cur and (len(cur) == 10 or size + esize > 5800):
            msgs.append(cur)
            cur, size = [], 0
        cur.append(e)
        size += esize
    if cur:
        msgs.append(cur)
    payloads = []
    for i, embeds in enumerate(msgs):
        p = {"username": "Twiz Addons", "embeds": embeds,
             "allowed_mentions": {"parse": []}}
        if i == 0:
            p["content"] = header
        payloads.append(p)
    return payloads


def post(webhook, payload):
    data = json.dumps(payload).encode()
    for attempt in range(5):
        req = urllib.request.Request(webhook, data=data, method="POST", headers={
            "Content-Type": "application/json",
            "User-Agent": "TwizDiscordNotes (github.com/imtwiz/TwizForever, 1.0)"})
        try:
            with urllib.request.urlopen(req, timeout=30):
                return
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = float(json.loads(e.read() or b"{}").get("retry_after", 2))
                time.sleep(wait + 0.5)
                continue
            raise SystemExit(f"Discord said {e.code}: {e.read().decode()[:300]}")
    raise SystemExit("Discord kept rate-limiting; gave up")


def main():
    args = sys.argv[1:]
    dry = "--dry-run" in args
    no_tag = "--no-tag" in args or dry
    since = args[args.index("--since") + 1] if "--since" in args else None

    head = git("rev-parse", "HEAD")
    base = resolve_base(since)
    if base == head:
        print("Nothing new since the last post.")
        return
    rels = releases(base, head)
    if not rels:
        print("No addon versions changed; no post.")
    else:
        payloads = messages(rels, head[:7])
        if dry:
            print(json.dumps(payloads, indent=2, ensure_ascii=False))
        else:
            webhook = os.environ.get("DISCORD_WEBHOOK_URL", "").strip()
            if not webhook:
                raise SystemExit("DISCORD_WEBHOOK_URL is not set")
            for p in payloads:
                post(webhook, p)
                time.sleep(1)
            print(f"Posted {len(rels)} release(s) in {len(payloads)} message(s).")
    if not no_tag:
        git("tag", "-f", TAG, head)
        git("push", "-f", "origin", f"refs/tags/{TAG}")
        print(f"Tag {TAG} -> {head[:7]}")


if __name__ == "__main__":
    main()
