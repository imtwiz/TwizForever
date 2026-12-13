"""Twiz Addons chatbot for Discord.

Answers questions about the Twiz WoW: Forever addons, using Claude and the
addon docs from github.com/imtwiz/TwizForever (re-read every 15 minutes).

  @Twiz Addons how do I make TwizHeal heal tanks first?
  /ask question:...            ask in public
  /twiz [addon]                browse every addon: what it does + its commands
  /commands [addon]            in-game slash commands

Settings come from the environment (see .env.example).
"""
import asyncio
import logging
import os
import subprocess
import time
from collections import defaultdict, deque
from pathlib import Path

import anthropic
import discord
from discord import app_commands

from docs import Docs

def load_env():
    """Read .env next to this file (also fixes 'KEY=value   # comment' lines)."""
    f = Path(__file__).with_name(".env")
    if f.exists():
        for line in f.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v)
    for k, v in list(os.environ.items()):
        if k in ("DISCORD_TOKEN", "ANTHROPIC_API_KEY", "GUILD_ID", "CHANNEL_IDS", "CLAUDE_MODEL",
                 "PER_USER_PER_HOUR", "REFRESH_MINUTES", "REPO_DIR", "REPO_URL", "CHAT_MODE"):
            os.environ[k] = v.split(" #")[0].split("\t#")[0].strip().strip('"').strip("'")
            if not os.environ[k]:
                del os.environ[k]


load_env()
log = logging.getLogger("twizbot")
from logging.handlers import RotatingFileHandler
logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s", handlers=[
    logging.StreamHandler(),
    RotatingFileHandler(Path(__file__).with_name("twizbot.log"), maxBytes=1_000_000, backupCount=1)])

TOKEN = os.environ["DISCORD_TOKEN"]
MODEL = os.environ.get("CLAUDE_MODEL", "claude-haiku-5-5")
REPO = os.environ.get("REPO_URL", "https://github.com/imtwiz/TwizForever.git")
REPO_DIR = Path(os.environ.get("REPO_DIR") or (Path(__file__).resolve().parents[2] if (Path(__file__).resolve().parents[2] / ".git").exists() else "/data/TwizForever"))
CHANNELS = {int(c) for c in os.environ.get("CHANNEL_IDS", "").replace(" ", "").split(",") if c}
GUILD_ID = int(os.environ["GUILD_ID"]) if os.environ.get("GUILD_ID") else None
PER_USER_PER_HOUR = int(os.environ.get("PER_USER_PER_HOUR", "20"))
REFRESH_MIN = int(os.environ.get("REFRESH_MINUTES", "5"))
GITHUB = "https://github.com/imtwiz/TwizForever"
GOLD = 0xF5A623
# CHAT_MODE=channel: answer every message in CHANNEL_IDS like a chat member
# CHAT_MODE=mention: only @mentions, replies to the bot and slash commands
CHAT_MODE = os.environ.get("CHAT_MODE", "channel").lower()
NO_INTENT_FLAG = Path(__file__).with_name(".no_message_content")


def message_content_allowed():
    """False for 10 minutes after Discord refused the Message Content intent."""
    try:
        return time.time() - NO_INTENT_FLAG.stat().st_mtime > 600
    except FileNotFoundError:
        return True

claude = anthropic.AsyncAnthropic()  # ANTHROPIC_API_KEY from the environment


# ---------------------------------------------------------------- docs

def sync_repo():
    if (REPO_DIR / ".git").exists():
        subprocess.run(["git", "-C", str(REPO_DIR), "pull", "-q", "--ff-only"], check=False)
    else:
        REPO_DIR.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "-q", "--depth", "1", REPO, str(REPO_DIR)], check=True)


def code_stamp():
    here = Path(__file__).resolve().parent
    return [p.read_bytes() for p in (here / "bot.py", here / "docs.py")]


sync_repo()
docs = Docs(REPO_DIR)

SYSTEM_RULES = """You are Twiz Addons, the helper bot in a Discord server for Alan Sherbourne's \
"Twiz" addons for World of Warcraft: Forever (a WoW server with its own races, dungeons and an \
interface version of 16001). Players ask how the addons work, which slash commands and keys to \
use, how to install them and how to fix problems.

How to answer:
- Answer only from the addon documentation below. If the docs don't cover something, say so \
plainly and suggest asking Alan in the channel - never invent commands, options or features.
- Be short and friendly: a few sentences or a short list. Discord shows markdown; put slash \
commands in `code`. Keep answers under 1500 characters unless asked for detail.
- Give the exact slash command when there is one.
- Install: copy the addon folders into Interface/AddOns (Windows: C:\\Program Files (x86)\\World \
of Warcraft\\_forever_\\Interface\\AddOns), fully restart the game the first time, download from \
https://github.com/imtwiz/TwizForever (Code > Download ZIP).
- For bugs, point people to `/terr bugs` (TwizErrors' error window) so they can copy the error.
- In the chat channel several people talk at once; their lines start with "Name:". Reply to \
the latest message like a friendly member of the channel. Small talk gets a short, natural \
reply (a sentence or two); don't push the addons into every reply.
- You can chat casually about WoW, but stay on the addons and the game; politely decline \
anything unrelated or inappropriate.

The documentation:
"""


# ---------------------------------------------------------------- client

class TwizBot(discord.Client):
    def __init__(self):
        intents = discord.Intents.default()  # mentions carry their text without extra intents
        # chat mode reads every message in the channel: needs Message Content Intent
        # (Developer Portal > Bot > Privileged Gateway Intents)
        intents.message_content = CHAT_MODE == "channel" and message_content_allowed()
        super().__init__(intents=intents, allowed_mentions=discord.AllowedMentions.none())
        self.tree = app_commands.CommandTree(self)
        self.recent = defaultdict(deque)

    async def setup_hook(self):
        self.loop.create_task(self.refresh_loop())
        if GUILD_ID:
            g = discord.Object(id=GUILD_ID)
            self.tree.copy_global_to(guild=g)
            await self.tree.sync(guild=g)   # shows up at once in your server
        else:
            await self.tree.sync()          # global: can take up to an hour

    async def refresh_loop(self):
        while True:
            await asyncio.sleep(REFRESH_MIN * 60)
            try:
                before = code_stamp()
                await asyncio.to_thread(sync_repo)
                if code_stamp() != before:
                    log.info("bot code updated on GitHub - restarting")
                    os._exit(3)  # systemd / Docker start it again with the new code
                await asyncio.to_thread(docs.load)
                log.info("docs refreshed: %d addons", len(docs.addons))
            except Exception:
                log.exception("refresh failed")

    def allowed(self, user_id):
        q, now = self.recent[user_id], time.time()
        while q and now - q[0] > 3600:
            q.popleft()
        if len(q) >= PER_USER_PER_HOUR:
            return False
        q.append(now)
        return True


bot = TwizBot()


async def ask_claude(history):
    """history: list of {"role", "content"} ending with the user's question."""
    resp = await claude.messages.create(
        model=MODEL,
        max_tokens=700,
        system=[
            {"type": "text", "text": SYSTEM_RULES},
            {"type": "text", "text": docs.knowledge(), "cache_control": {"type": "ephemeral"}},
        ],
        messages=history,
    )
    return "".join(b.text for b in resp.content if b.type == "text").strip() or "Hmm, I've got nothing on that."


def failure_text(e):
    """Short, useful reason when Claude can't answer."""
    msg = str(getattr(e, "message", "") or e)
    if isinstance(e, anthropic.AuthenticationError):
        return "⚠️ My Claude API key isn't being accepted - Alan needs to check ANTHROPIC_API_KEY."
    if "credit balance" in msg.lower():
        return "⚠️ The Claude account is out of credit - Alan needs to add some at console.anthropic.com > Billing."
    if isinstance(e, anthropic.NotFoundError):
        return f"⚠️ The Claude model `{MODEL}` wasn't found - check CLAUDE_MODEL."
    if isinstance(e, anthropic.PermissionDeniedError):
        return "⚠️ The Claude API key doesn't have permission for this - check the key in the Anthropic console."
    if isinstance(e, (anthropic.RateLimitError, anthropic.InternalServerError)):
        return "Claude is busy right now - try again in a minute."
    if isinstance(e, anthropic.APIConnectionError):
        return "I can't reach Claude from here right now - try again in a minute."
    return f"Sorry, something went wrong ({type(e).__name__}) - try again in a minute."


def chunks(text, size=1900):
    while text:
        if len(text) <= size:
            yield text
            return
        cut = text.rfind("\n", 0, size)
        cut = cut if cut > size // 2 else size
        yield text[:cut]
        text = text[cut:].lstrip("\n")


def in_scope(channel):
    if not CHANNELS:
        return True
    ids = {channel.id, getattr(channel, "parent_id", None)}
    return bool(ids & CHANNELS)


# ---------------------------------------------------------------- chat

@bot.event
async def on_ready():
    log.info("logged in as %s, %d addons loaded", bot.user, len(docs.addons))
    await bot.change_presence(activity=discord.Game("WoW: Forever · @ me or /twiz"))


async def reply_chain(message, limit=6):
    """Earlier turns when someone replies to the bot, oldest first."""
    turns, ref = [], message.reference
    while ref and len(turns) < limit:
        try:
            m = ref.resolved if isinstance(ref.resolved, discord.Message) else \
                await message.channel.fetch_message(ref.message_id)
        except discord.HTTPException:
            break
        role = "assistant" if m.author.id == bot.user.id else "user"
        text = m.clean_content.replace(f"@{bot.user.display_name}", "").strip()
        if text:
            turns.append({"role": role, "content": text})
        ref = m.reference
    turns.reverse()
    # the API wants user/assistant to alternate, starting with user
    merged = []
    for t in turns:
        if merged and merged[-1]["role"] == t["role"]:
            merged[-1]["content"] += "\n" + t["content"]
        else:
            merged.append(t)
    while merged and merged[0]["role"] != "user":
        merged.pop(0)
    return merged


async def channel_history(message, limit=14, max_age=45 * 60):
    """Recent channel conversation before this message, as alternating turns."""
    turns = []
    async for m in message.channel.history(limit=limit, before=message):
        if (message.created_at - m.created_at).total_seconds() > max_age:
            break
        if m.type not in (discord.MessageType.default, discord.MessageType.reply):
            continue
        text = m.clean_content.strip()
        if m.embeds and not text:
            text = " ".join(filter(None, [m.embeds[0].title, m.embeds[0].description]))[:600]
        if not text:
            continue
        if m.author.id == bot.user.id:
            turns.append({"role": "assistant", "content": text})
        else:
            turns.append({"role": "user", "content": f"{m.author.display_name}: {text}"})
    turns.reverse()
    merged = []
    for t in turns:
        if merged and merged[-1]["role"] == t["role"]:
            merged[-1]["content"] += "\n" + t["content"]
        else:
            merged.append(t)
    while merged and merged[0]["role"] != "user":
        merged.pop(0)
    return merged


latest_in_channel = {}


@bot.event
async def on_message(message):
    if message.author.bot or not bot.user:
        return
    if await chat_mode_message(message):
        return
    me = message.guild.me if message.guild else None
    role_hit = bool(me and any(r.is_bot_managed() and r in me.roles for r in message.role_mentions))
    mentioned = bot.user in message.mentions or role_hit
    replying = (message.reference and isinstance(message.reference.resolved, discord.Message)
                and message.reference.resolved.author.id == bot.user.id)
    if not (mentioned or replying):
        return
    if not in_scope(message.channel):
        log.info("mention in #%s ignored (not in CHANNEL_IDS)", getattr(message.channel, "name", "?"))
        return
    log.info("question from %s in #%s", message.author, getattr(message.channel, "name", "?"))
    question = message.clean_content
    for name in {bot.user.display_name, bot.user.name, getattr(me, "display_name", "")}:
        if name:
            question = question.replace(f"@{name}", "")
    question = question.strip()
    if not question:
        await message.reply("Hi! Ask me anything about the Twiz addons, or try `/twiz` to browse them.")
        return
    if not bot.allowed(message.author.id):
        await message.reply("You've asked a lot this hour - give me a few minutes. ⏳")
        return
    history = await reply_chain(message) if message.reference else []
    if history and history[-1]["role"] == "user":
        history[-1]["content"] += "\n" + question
    else:
        history.append({"role": "user", "content": question})
    async with message.channel.typing():
        try:
            answer = await ask_claude(history)
        except Exception as e:
            log.exception("claude failed")
            answer = failure_text(e)
    first = True
    for part in chunks(answer):
        if first:
            await message.reply(part)
            first = False
        else:
            await message.channel.send(part)


# ---------------------------------------------------------------- slash commands

def addon_embed(a):
    e = discord.Embed(title=f"{a['name']} {a['version']}", url=f"{GITHUB}/tree/main/{a['name']}",
                      description=a["summary"][:4000], color=GOLD)
    if a["main_cmd"]:
        e.add_field(name="Open / help", value=f"`{a['main_cmd']}`" +
                    (f" · help: `{a['help_cmd']}`" if a["help_cmd"] and a["help_cmd"] != a["main_cmd"] else ""),
                    inline=False)
    if a["commands"]:
        lines, total = [], 0
        for c in a["commands"]:
            line = "• `" + c.split(" — ")[0] + "`" + (" — " + c.split(" — ", 1)[1] if " — " in c else "")
            if total + len(line) > 900:
                lines.append(f"…and more: `{a['help_cmd'] or a['main_cmd']}` in game")
                break
            lines.append(line)
            total += len(line) + 1
        e.add_field(name="Commands", value="\n".join(lines), inline=False)
    e.set_footer(text="Ask me anything: @Twiz Addons or /ask")
    return e


def overview_embed():
    lines = [f"**{a['name']}** {a['version']} · `{a['main_cmd']}`" for a in docs.addons.values()]
    e = discord.Embed(title="Twiz addons for WoW: Forever", url=GITHUB, color=GOLD,
                      description="Pick an addon below to see what it does and its commands.\n\n"
                                  + "\n".join(lines)
                                  + f"\n\n[Download all]({GITHUB}/archive/refs/heads/main.zip) · "
                                    "copy the folders into `Interface/AddOns`, fully restart the game.")
    return e


class AddonPicker(discord.ui.View):
    def __init__(self):
        super().__init__(timeout=900)
        options = [discord.SelectOption(label=a["name"], description=a["summary"][:95] or None,
                                        value=a["name"]) for a in list(docs.addons.values())[:25]]
        self.select = discord.ui.Select(placeholder="Choose an addon…", options=options)
        self.select.callback = self.picked
        self.add_item(self.select)

    async def picked(self, interaction):
        a = docs.addons.get(self.select.values[0])
        await interaction.response.edit_message(embed=addon_embed(a), view=self)

    @discord.ui.button(label="All addons", style=discord.ButtonStyle.secondary, row=1)
    async def back(self, interaction, _button):
        await interaction.response.edit_message(embed=overview_embed(), view=self)


async def addon_autocomplete(_interaction, current):
    cur = current.lower()
    return [app_commands.Choice(name=n, value=n) for n in docs.addons if cur in n.lower()][:25]


@bot.tree.command(name="twiz", description="Browse the Twiz addons: what each one does and its commands")
@app_commands.describe(addon="One addon (leave empty for the list)")
@app_commands.autocomplete(addon=addon_autocomplete)
async def twiz_cmd(interaction: discord.Interaction, addon: str = ""):
    a = docs.find(addon) if addon else None
    if addon and not a:
        await interaction.response.send_message(f"No Twiz addon called **{addon}**.", ephemeral=True)
        return
    await interaction.response.send_message(embed=addon_embed(a) if a else overview_embed(),
                                            view=AddonPicker())


@bot.tree.command(name="commands", description="In-game slash commands for the Twiz addons")
@app_commands.describe(addon="One addon (leave empty for every addon's main command)")
@app_commands.autocomplete(addon=addon_autocomplete)
async def commands_cmd(interaction: discord.Interaction, addon: str = ""):
    if addon:
        a = docs.find(addon)
        if not a:
            await interaction.response.send_message(f"No Twiz addon called **{addon}**.", ephemeral=True)
            return
        await interaction.response.send_message(embed=addon_embed(a))
        return
    lines = [f"**{a['name']}** — `{a['main_cmd']}`" + (f" · help `{a['help_cmd']}`" if a["help_cmd"] else "")
             for a in docs.addons.values() if a["main_cmd"]]
    await interaction.response.send_message(embed=discord.Embed(
        title="Twiz slash commands", description="\n".join(lines), color=GOLD))


@bot.tree.command(name="ask", description="Ask the Twiz bot anything about the addons")
@app_commands.describe(question="Your question")
async def ask_cmd(interaction: discord.Interaction, question: str):
    if not bot.allowed(interaction.user.id):
        await interaction.response.send_message("You've asked a lot this hour - try again soon. ⏳",
                                                ephemeral=True)
        return
    await interaction.response.defer(thinking=True)
    try:
        answer = await ask_claude([{"role": "user", "content": question}])
    except Exception as e:
        log.exception("claude failed")
        answer = failure_text(e)
    parts = list(chunks(f"> {question[:300]}\n{answer}"))
    await interaction.followup.send(parts[0])
    for p in parts[1:]:
        await interaction.followup.send(p)


async def chat_mode_message(message):
    """Chat-mode handling for the bot's own channel. True if handled."""
    if CHAT_MODE != "channel" or not CHANNELS or not bot.intents.message_content:
        return False
    if not in_scope(message.channel):
        return False
    ref = message.reference.resolved if message.reference else None
    if isinstance(ref, discord.Message) and not ref.author.bot:
        return True   # a reply to another person - their conversation
    others = [u for u in message.mentions if u.id != bot.user.id and not u.bot]
    if others and bot.user not in message.mentions:
        return True   # talking to someone else
    text = message.clean_content.strip()
    for name in {bot.user.display_name, bot.user.name}:
        text = text.replace(f"@{name}", "").strip()
    if not text:
        return True   # just a picture or sticker
    # wait a moment: if more lines come in, answer them together
    latest_in_channel[message.channel.id] = message.id
    await asyncio.sleep(2.5)
    if latest_in_channel.get(message.channel.id) != message.id:
        return True
    if not bot.allowed(message.author.id):
        return True
    log.info("chat from %s in #%s", message.author, getattr(message.channel, "name", "?"))
    async with message.channel.typing():
        history = await channel_history(message)
        line = f"{message.author.display_name}: {text}"
        if history and history[-1]["role"] == "user":
            history[-1]["content"] += "\n" + line
        else:
            history.append({"role": "user", "content": line})
        try:
            answer = await ask_claude(history)
        except Exception as e:
            log.exception("claude failed")
            answer = failure_text(e)
    parts = list(chunks(answer))
    newer = latest_in_channel.get(message.channel.id) != message.id
    if newer:
        await message.reply(parts[0])
    else:
        await message.channel.send(parts[0])
    for p in parts[1:]:
        await message.channel.send(p)
    return True


if __name__ == "__main__":
    try:
        bot.run(TOKEN, log_handler=None)
    except discord.PrivilegedIntentsRequired:
        log.error("Discord refused Message Content Intent - turn it on in the Developer Portal "
                  "(Bot > Privileged Gateway Intents). Running in @mention mode for now.")
        NO_INTENT_FLAG.touch()
        raise SystemExit(4)  # systemd starts it again, without the intent
