# Twiz Addons Discord chatbot

Answers questions about the Twiz addons in Discord, using Claude and the docs in this repo
(main README + every addon's README.txt, re-read from GitHub every 15 minutes).

- `@Twiz Addons how do I heal tanks first?` - chat; reply to its answer to keep going
- `/ask` - ask in public
- `/twiz [addon]` - browse every addon (dropdown): what it does, version, commands
- `/commands [addon]` - in-game slash commands

## Setup (once)

Quick way on Linux without Docker: `cd ~/TwizForever && git pull && bash tools/discord_bot/setup.sh` - asks for the bot token and Claude key, finds the server and #wow-dev, installs and starts the bot as a systemd user service.

By hand:

1. https://discord.com/developers/applications > New Application "Twiz Addons".
   Bot > Reset Token > copy it. (No privileged intents needed.)
2. OAuth2 > URL Generator: scopes `bot` + `applications.commands`; bot permissions
   Send Messages, Send Messages in Threads, Embed Links, Read Message History.
   Open the URL and add the bot to your server.
3. Discord: User Settings > Advanced > Developer Mode on; right-click the server icon >
   Copy Server ID, right-click #wow-dev > Copy Channel ID.
4. On the server:
   ```
   git clone https://github.com/imtwiz/TwizForever.git
   cd TwizForever/tools/discord_bot
   cp .env.example .env && nano .env      # paste token, API key, IDs
   docker compose up -d --build
   docker logs -f twizbot                 # "logged in as Twiz Addons#..."
   ```
Update the bot code: `git pull && docker compose up -d --build`. Addon docs update by themselves.
