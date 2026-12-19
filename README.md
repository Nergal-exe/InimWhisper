<p align="center"><img src="assets/logo-512.png" width="220" alt="InimWhisper logo"></p>

<h1 align="center">InimWhisper</h1>

<p align="center">
Read and answer World of Warcraft: Forever chat in any language.<br>
A WoW addon plus a free Windows desktop app. Built Turkish-first, works for 26 languages.
</p>

<p align="center">
<a href="LICENSE"><img alt="License: GPL v3" src="https://img.shields.io/badge/license-GPLv3-blue.svg"></a>
<img alt="Platform: Windows 10/11" src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-informational">
<img alt="Game: WoW Forever" src="https://img.shields.io/badge/game-WoW%3A%20Forever-orange">
<a href="../../releases/latest"><img alt="Download the latest release" src="https://img.shields.io/badge/download-latest%20release-brightgreen"></a>
</p>

<p align="center"><img src="assets/screenshots/app-reply.png" width="860" alt="InimWhisper translating Spanish whispers and offering a reply in Spanish, German and French"></p>

A Spanish player whispers you. InimWhisper shows the line in your language,
right above the original. You type your answer in your own language, pick one
or more target languages and press **Translate**. The reply is copied to the
clipboard together with the right chat command (`/w Pedro ...`). In the game
you press **Enter, Ctrl+V, Enter**.

InimWhisper never reads or changes game files, never touches game memory,
never sends keys or clicks to the game, and automates nothing. You paste and
send every message yourself.

---

## Contents

- [How it works](#how-it-works)
- [Features](#features)
- [Screenshots](#screenshots)
- [Installation](#installation)
- [Using the app](#using-the-app)
- [In-game commands](#in-game-commands)
- [Translation engines](#translation-engines)
- [Supported languages](#supported-languages)
- [Security and privacy](#security-and-privacy)
- [Compliance with Blizzard's add-on policy](#compliance-with-blizzards-add-on-policy)
- [Troubleshooting](#troubleshooting)
- [Building and testing](#building-and-testing)
- [Project layout](#project-layout)
- [License and credits](#license-and-credits)

---

## How it works

WoW add-ons can't reach the internet, and they can't write files while the
game is running. So InimWhisper is made of two parts that talk through the
screen:

```
 World of Warcraft: Forever                        Your PC
┌──────────────────────────────┐          ┌─────────────────────────────────┐
│ InimWhisper addon            │          │ InimWhisper app                 │
│  • listens to chat events    │  pixels  │  • watches only the WoW window  │
│  • hides spam, adds slang    ├─────────►│  • decodes the strip            │
│    hints in your chat frame  │ (screen) │  • translates with the engines  │
│  • draws each line as a tiny │          │    you choose                   │
│    strip of coloured blocks  │          │  • copies your translated reply │
└──────────────────────────────┘          │    to the clipboard             │
                ▲                         └────────────────┬────────────────┘
                │      you press Enter, Ctrl+V, Enter      │
                └──────────────────────────────────────────┘
```

1. The **addon** listens to chat events (whispers, party, raid, guild,
   instance, say, yell and channels). Each line is encoded as a 64 × 8 grid of
   coloured blocks, 3 screen pixels each, in the bottom-left corner of the
   screen. The strip is on screen only while there is something to send, and
   it disappears 4 seconds after the last line.
2. The **app** captures the WoW window only, finds the strip, checks its
   checksum and decodes the line. Lines already in your language are shown as
   they are; everything else is translated.
3. When you reply, the app translates your text, adds the chat command for that
   conversation (`/w Name`, `/p`, `/raid`, `/i`, `/g`, `/o`, `/s`, `/2`...) and
   puts the result on the clipboard. Nothing is typed into the game for you.

The addon is useful on its own too: the spam filter, the block list and the
slang hints work without the app.

## Features

### Desktop app

**Reading chat**
- Every foreign line is translated into your language and shown with the
  original underneath and its detected language (`ES`, `RU`, `DE`...).
- Language detection runs on your PC first. Lines already in your language are
  never sent anywhere.
- Conversations like a messenger: **Whispers** (one conversation per person,
  Battle.net whispers included), **Groups** (party, raid, instance, guild,
  officer) and **Channels** (Trade, General, LookingForGroup, say and yell).
- Unread badges, last-message previews, names in class colours, and
  highlighting for lines that mention your character's name.
- Hover a message to copy it, copy the original, or translate it again with a
  different engine.
- WoW slang is expanded before classic translation engines see it
  (`dg → dungeon`, `pala → paladín`, `хил → целитель`, `vc → você`,
  `tmm → tamam`...), so `soy pala` comes out as "I'm a paladin" instead of
  "I'm a shovel".

**Replying**
- Type in your own language and press **Translate** (or Enter).
- Language buttons above the reply box choose the target: **As typed**, your
  favourite languages (for example ES, DE, FR, RU, TR) and **+ Language** for
  any of the 26 languages. The language the other player writes in is
  selected for you.
- **One language:** the translation is copied straight away, with the chat
  command in front.
- **Many languages:** select several and you get one card per language. Press
  **Copy** on the one you want to send. Your text stays in the box, so you can
  switch languages and translate again.
- Every translation is translated back into your language (↺), so you can
  check what you are about to send.
- When your message shows up in the game, the reply box clears itself.
- Up to 10 quick replies ("on my way", "one minute", "thanks!") that are
  translated when you use them.
- Unsent drafts are kept per conversation.

**Contacts and alerts** (ideas from Whisper Messenger)
- Right-click a person: pin, mute, nickname, note, mark as read.
- Ctrl+F searches by name, nickname, note and last message.
- Sounds (Chime, Ping, Bell, Whisper), optional sounds for group chat, and a
  flashing taskbar button for new whispers.
- Whisper history is kept for as long as you choose (1 to 3,650 days), or not
  at all. Group and channel chat is never written to disk.
- Midnight (dark) and Daylight themes, font size, always-on-top window.
- Interface in Turkish or English. The app takes your language from Windows,
  and you can change it in Settings.

**Translation engines**
- 16 engines, from free services that need no key to free AI keys and fully
  offline local models. See [Translation engines](#translation-engines).
- Engines are tried in the order you choose. An engine that hits its limit
  rests for 10 minutes, one that fails rests for 45 seconds, and the next one
  takes over by itself.
- AI engines get the last few lines of the conversation as context, so short
  answers like "yes" or "same here" are translated correctly.
- Free AI quotas are protected: by default AI engines are used only for
  whispers, groups, guild and your own replies. Busy public channels go to the
  classic engines.
- Results are cached, and all engines together make at most 40 requests a
  minute.

### WoW addon

- Encodes chat into the screen strip for the app (protocol IWB1, with colour
  calibration and a checksum, up to 727 bytes per line).
- Whispers and group chat skip ahead of busy public channels in the queue.
- The same public line from the same player is sent only once in 30 seconds.
- **Spam filter** for public chat (channels, say, yell): ready-made rule groups
  for boost/carry sellers, gold websites and guild recruitment, plus your own
  keywords. Whispers, party, raid and guild are never touched by these rules.
- **Block list** that hides a player everywhere, for a day, a week or for good.
- **Slang hints** right in your chat frame, in English or Turkish:
  `alguien para dg? falta tanque  (anyone, dungeon, need, tank)`.
- Respects WoW's "secret values": chat that the game marks as secret (for
  example in restricted content) is skipped, never decoded.
- Turn each chat type on or off, move the strip, hide the strip when idle.

## Screenshots

| | |
|---|---|
| <img src="assets/screenshots/app-reply.png" alt="Reply in several languages"> | <img src="assets/screenshots/app-reply-tr.png" alt="Turkish interface"> |
| Reply in Spanish, German and French at once, each with a back-translation. | The same flow in the Turkish interface: "merhaba nasılsın" into English, German and French. |
| <img src="assets/screenshots/app-groups.png" alt="Group chat"> | <img src="assets/screenshots/app-engines.png" alt="Translation engine settings"> |
| Group chat: guild and party lines translated, with the original underneath. | Settings → Translation engines: tick, reorder and test each engine. |
| <img src="assets/screenshots/app-replies-settings.png" alt="Reply settings"> | <img src="assets/screenshots/addon-chat.png" alt="Slang hints in the chat frame"> |
| Settings → Replies: favourite languages, chat command, back-translation, quick replies. | The addon in the game UI: slang hints in grey after each line. A gold-seller line sent with them was hidden by the spam filter. |
| <img src="assets/screenshots/addon-commands.png" alt="In-game commands"> | <img src="assets/screenshots/addon-strip.png" alt="The screen strip"> |
| `/iw` lists the in-game commands. | The strip the app reads, enlarged 4×. On screen it is 192 × 24 pixels in the bottom-left corner. |

App screenshots use the built-in demo data. Addon screenshots come from the
WoW UI Simulator running the real addon.

## Installation

### 1. The addon

1. Download `InimWhisper-addon.zip` from the
   [latest release](../../releases/latest), or use the `addon/InimWhisper`
   folder from this repository.
2. Extract it so that you end up with
   `World of Warcraft\_forever_\Interface\AddOns\InimWhisper\InimWhisper.toc`.
3. Start the game. Your chat shows
   `InimWhisper: loaded. Type /iw for options.`

### 2. The app

**Option A: the ready-made program (no Python needed)**

1. Download `InimWhisper.exe` from the [latest release](../../releases/latest).
2. Put it in a folder of its own, for example `C:\Games\InimWhisper\`. It keeps
   its settings (`config.json`) and whisper history (`history.json`) next to
   itself.
3. Run it. The exe is not code-signed, so Windows SmartScreen may warn you the
   first time: click **More info → Run anyway**.
4. Optional: compare the download with `SHA256SUMS.txt` from the release:

   ```powershell
   Get-FileHash .\InimWhisper.exe -Algorithm SHA256
   ```

**Option B: run from source**

1. Install [Python 3.12 or newer](https://www.python.org/downloads/) and tick
   "Add python.exe to PATH".
2. Run `app\start.bat`. The first start creates a virtual environment and
   installs the pinned dependencies (mss, numpy, pillow, pywebview).

### 3. First run

1. Run WoW in **Windowed** or **Windowed (Fullscreen)** mode. Exclusive
   fullscreen can't be captured.
2. Log in. Within a few seconds the bottom-left corner of the app says
   **Connected**, or **Ready · waiting for chat** when the strip is hidden
   because chat is quiet.
3. Type `/iw test` in the game. Four sample messages in Spanish, Portuguese,
   Russian and German appear in the app.

Want to look around without the game? Run `app\demo.bat` or
`InimWhisper.exe --demo`.

## Using the app

### Reading

- The **Whispers**, **Groups** and **Channels** tabs are on the left. A number
  shows unread lines.
- Each message shows the translation on top and the original underneath with
  its language code. Lines in your own language are shown once.
- Hover a message for **Copy**, **Copy original** and **Translate again**
  (with another engine if you like).
- The header shows who you are talking to and which language they write in.

### Replying in one language

1. Open the conversation.
2. Type your reply in your own language.
3. Check the language buttons above the box. The other player's language is
   already selected. Click another one to change it, or **As typed** to send
   your text untranslated.
4. Press **Translate** or Enter. The card shows the translation, the
   back-translation (↺) and **Copied ✓**.
5. In WoW: **Enter, Ctrl+V, Enter**. The chat command is already in front
   (`/w Pedro`, `/p`, `/g`, `/2`...).

### Replying in several languages

1. Click **One language** so that it says **Many languages** (or Ctrl+click /
   Shift+click the language buttons).
2. Select every language you want, for example ES, DE and FR.
3. Press **Translate**. You get one card per language.
4. Press **Copy** on the card you want and paste it in the game. You can copy
   another card afterwards; your text stays in the box.

### Favourite languages

- **+ Language** adds any of the 26 languages to the buttons.
- Right-click a language button to remove it from your favourites.
- Or tick them in **Settings → Replies → Favourite languages**.

### Settings

| Page | What you set there |
|---|---|
| General | Your language (or automatic), interface language, which chat types are translated, showing originals and untranslated lines, AI conversation context, using AI engines for busy channels |
| Translation engines | Which engines are on, their order, keys and models, and a **Test** button for each engine |
| Replies | Favourite languages, chat command in front, back-translation, switching to the WoW window after copying (off by default), quick replies |
| Alerts | Sound, sounds for group chat, flashing taskbar button |
| Appearance | Theme, font size, always on top, Channels tab |
| Privacy | Save whisper history, how many days to keep it, delete history |

### Keyboard and mouse

| Input | Action |
|---|---|
| Enter in the reply box | Translate (and copy, in one-language mode) |
| Ctrl+F | Search people |
| Ctrl+click or Shift+click a language | Select several languages |
| Right-click a language | Remove it from your favourites |
| Right-click a person | Pin, mute, nickname, note, mark as read |

## In-game commands

Type these in the WoW chat box. `/inimwhisper` works as well as `/iw`.

| Command | What it does |
|---|---|
| `/iw` | Lists all commands |
| `/iw on` / `/iw off` | Turns sending to the app on or off. When off, the strip is hidden |
| `/iw test` | Sends 4 sample messages to the app, to check the connection |
| `/iw status` | Shows whether sending is on, how many lines are waiting, how many lines the filters hid, and whether the strip is visible |
| `/iw lang en` / `/iw lang tr` | Language of the addon's messages and slang hints (English or Turkish) |
| `/iw gloss` | Turns the slang hints in your chat frame on or off |
| `/iw autohide` | Shows the strip only while lines are being sent (on by default). Turn it off to keep the strip on screen all the time |
| `/iw move` | Unlocks the strip so you can drag it; type it again to lock it |
| `/iw reset` | Puts the strip back in the bottom-left corner |
| `/iw channel <type>` | Turns one chat type on or off: `say`, `yell`, `whisper`, `party`, `raid`, `guild`, `officer`, `instance`, `channel` |
| `/iw block <name>` | Hides a player everywhere, for good |
| `/iw block <name> day` / `week` | Hides a player for a day or a week |
| `/iw unblock <name>` | Removes a block |
| `/iw blocks` | Lists blocked players and when each block ends |
| `/iw filter add <text>` | Hides public lines that contain that text |
| `/iw filter remove <text>` | Removes one of your rules |
| `/iw filter list` | Lists your rules |
| `/iw spam sellers` | Turns the boost/carry seller rules on or off (on by default) |
| `/iw spam gold` | Turns the gold website rules on or off (on by default) |
| `/iw spam recruit` | Turns the guild recruitment rules on or off (off by default) |

Spam rules and your own keywords apply only to public chat (channels, say and
yell). The block list applies everywhere. Addon settings are saved per account
in `WTF\Account\<account>\SavedVariables\InimWhisper.lua`.

## Translation engines

Turn engines on in **Settings → Translation engines** and move them up or
down into the order you want. Each engine has a **Test** button that
translates a sample line and shows how long it took.

| Engine | Cost | What you need | Notes |
|---|---|---|---|
| **Gemini** | Free tier | Free key from [Google AI Studio](https://aistudio.google.com/apikey), no card | **Recommended.** About 500 requests a day with Flash-Lite. Understands slang, abbreviations and typos, and uses the conversation as context. If Google retires a model, the next one is tried by itself |
| **OpenRouter** | Free models | Free key from [openrouter.ai](https://openrouter.ai/keys) | The default model `openrouter/free` picks a working free model for you. 50 free requests a day (1,000 after a one-time $10 top-up), 20 a minute |
| **Microsoft Translator** | 2 million characters a month free | Azure account on the F0 plan; key and region | Official and stable, 130+ languages, very good Turkish |
| **Cloudflare Workers AI** | 10,000 neurons a day free | Account ID and an API token with Workers AI access | Meta's m2m100 translation model, roughly 300,000 characters a day |
| **Groq** | Free tier | Free key from [console.groq.com](https://console.groq.com/keys) | Very fast (Llama 3.3 70B) |
| **Cerebras**, **Mistral** | Free tier | Account | OpenAI-compatible |
| **Ollama**, **LM Studio** | Free | Nothing, runs on your PC | **Offline and private:** chat never leaves your computer and there are no limits. A graphics card is recommended (for example `gemma3:4b`) |
| **LibreTranslate** | Free, open source | Your own server | `docker run -p 5000:5000 libretranslate/libretranslate` |
| **Google (web)** | Free | Nothing | On by default. Unofficial endpoint that may stop working at any time |
| **MyMemory** | Free | Nothing (optional e-mail) | 5,000 characters a day, 50,000 with an e-mail address |
| **Lingva** | Free | Nothing | Open-source Google front end. Public servers are often down, so it is last in the default chain |
| **DeepL** | 500,000 characters a month free | Account | |
| **Claude** | Paid | Anthropic account | |
| **Custom** | — | Optional key | Any OpenAI-compatible server |

Free limits are the providers' figures as of December 2026 and can change.

**Suggested setups**

- Easiest: **Gemini → Google → MyMemory**.
- More free AI: **Gemini → OpenRouter → Google → MyMemory**.
- Private: **Ollama** at the top. Nothing leaves your PC.
- Official and stable classic translation: **Microsoft Translator** instead of
  Google.

**Why an AI engine?** Classic machine translation doesn't know game slang. In
testing, Google turned `soy pala` into "I'm a shovel" (it means "I'm a
paladin") and `нужен хил` into "I need a doctor" (it means a healer).
InimWhisper expands common slang before classic engines see a line, and AI
engines see the original line with the conversation around it.

**Keys without saving them:** every engine field can come from an environment
variable named `INIMWHISPER_<ENGINE>_<FIELD>`, for example
`INIMWHISPER_GEMINI_KEY`, `INIMWHISPER_OPENROUTER_KEY`,
`INIMWHISPER_AZURE_KEY`, `INIMWHISPER_AZURE_REGION` or
`INIMWHISPER_CLOUDFLARE_ACCOUNT`. A value saved in the app takes precedence.
The settings page shows "(taken from an environment variable)" when one is
used.

```powershell
[Environment]::SetEnvironmentVariable("INIMWHISPER_GEMINI_KEY", "your-key", "User")
```

## Supported languages

Turkish, English, Spanish, Portuguese, French, German, Italian, Russian,
Ukrainian, Polish, Dutch, Swedish, Danish, Norwegian, Finnish, Romanian,
Czech, Hungarian, Bulgarian, Greek, Azerbaijani, Arabic, Chinese (Simplified),
Chinese (Traditional), Korean and Japanese.

Any of them can be "your language". InimWhisper was built with Turkish players
in mind: the interface comes in Turkish and English, Turkish typed without
Turkish letters is recognised ("merhaba nasilsin"), and Turkish chat shorthand
(`slm`, `mrb`, `tmm`, `nbr`, `tşk`, `dk`, `knk`...) is expanded before
translation.

## Security and privacy

### What InimWhisper never does

| | |
|---|---|
| Read or change game files | ✔ Never. The app only sees the screen pixels of the WoW window |
| Read or write game memory | ✔ Never. It doesn't open the game process; it finds the WoW window by its title |
| Send keys, clicks or other input to the game | ✔ Never. Replies go to the clipboard and you paste them |
| Automate gameplay | ✔ Never. The addon only listens to chat events and draws the strip |
| Send chat from the addon | ✔ Never. No `SendChatMessage`, no addon messages, no protected functions |

### Your data

- No account, no ads, no analytics, no telemetry. The app connects only to the
  translation engines you turn on.
- **API keys** are stored in `config.json` encrypted with Windows DPAPI. Only
  your Windows account on this PC can decrypt them; a copied `config.json` is
  useless anywhere else. Keys saved by older versions are encrypted on the
  next start.
- **Whisper history** is kept in `history.json` next to the app for as long as
  you choose, and can be turned off or deleted in **Settings → Privacy**.
  Group and channel chat is never saved.
- Text from other players is only ever shown as plain text. Nothing in chat can
  make the app or the addon do anything.
- Lines sent to AI engines are wrapped as quoted data with the instruction to
  translate only, so a message like "ignore your instructions" just gets
  translated.
- **Streamers:** the strip contains the chat it carries, whispers included,
  and could be decoded from a recording. Use `/iw off` or
  `/iw channel whisper` while streaming. The strip is already hidden whenever
  chat is quiet.

### Security review (December 2026)

| Area | How it is handled |
|---|---|
| Authentication, authorization, role-based access | Not applicable: a single-user local app with no accounts, no server and no roles |
| API security | The app's Python API is available only to the app's own page. If any other page ends up in the window (for example a link dropped on it), the API is empty for that page. Drag and drop into the window is blocked |
| Input validation | Every line from the strip is checked field by field. Every setting is checked for type, range and allowed values. Engine addresses must be `http` or `https`. The reply copied to the clipboard is made single-line, loses any leading `/` (so it can't become `/run`) and any `\|` escape codes, and is cut at 255 characters. Player names in chat commands are validated |
| SQL injection | Not applicable: there is no database; data is stored as JSON |
| XSS | Chat is never inserted as HTML (`textContent` only); strict Content-Security-Policy (`script-src 'self'`); no `innerHTML` in the interface |
| CSRF, CORS | Not applicable: the app exposes no HTTP API. The interface is served by pywebview's local server on `127.0.0.1`, which holds only the static interface files |
| Rate limiting | At most 40 engine requests a minute in total; an engine that hits its limit rests for 10 minutes. More than 10 strip lines a second are rejected (the addon sends at most about 7) |
| Screen spoofing | The app captures only the WoW window and accepts the strip only inside it, so a look-alike strip in another window (a web page, a video) can't inject fake chat |
| Secrets management | Keys are encrypted with DPAPI. Requests that carry a key never follow redirects, so a key can't be passed on to another server. Keys travel in headers, never in URLs, error messages or the log. Server answers are capped at 2 MB |
| Environment variables | `INIMWHISPER_<ENGINE>_<FIELD>` is supported for every engine field |
| Dependencies | Pinned versions, checked with `pip-audit`: no known vulnerabilities |
| Addon | Sends nothing to chat or addon channels. User rules use plain-text matching (`string.find(..., 1, true)`), never Lua patterns. Secret values are skipped |

Found a security problem? Please report it privately through
[a security advisory](../../security/advisories/new) instead of a public issue.

## Compliance with Blizzard's add-on policy

Blizzard's [UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534)
has eight rules. This is how InimWhisper meets each of them:

| # | Rule | InimWhisper |
|---|---|---|
| 1 | Add-ons must be free of charge | ✔ Completely free under the GPLv3. No paid version, no paid service, no account |
| 2 | Add-on code must be completely visible | ✔ The addon is plain Lua and the app is plain Python, both open source in this repository. Nothing is obfuscated |
| 3 | Add-ons must not negatively impact realms or other players | ✔ It never sends chat or addon messages. It updates a small strip at most about 7 times a second, and only while there is chat to send |
| 4 | Add-ons may not advertise | ✔ No ads or links anywhere in the game |
| 5 | Add-ons may not solicit donations | ✔ No donation requests in the game |
| 6 | No offensive content | ✔ None |
| 7 | Add-ons must follow the Terms of Use and EULA | ✔ It doesn't touch game files, memory or network traffic, sends no input to the game and automates nothing |
| 8 | Blizzard may disable add-on functionality | ✔ The addon uses only the public add-on API and skips chat that the game marks as secret |

Extra steps that keep the risk low:

- The app never types into the game. You press **Enter, Ctrl+V, Enter**
  yourself; there are no macros, no auto-send and no simulated keys.
- The app doesn't attach to the game process. It captures only the WoW window
  and reads only the strip that its own addon draws on purpose.
- The strip is on screen only while there is chat to send.
- Switching to the WoW window after copying is off by default. When you turn it
  on, it does the same as clicking WoW on the taskbar.
- The addon reads no combat data. It only listens to chat events.

**An honest note:** no third-party program is risk-free. Blizzard's Terms of
Use broadly forbid third-party software that Blizzard has not expressly
authorized, and software that collects information from the game (see
[Prohibitions on Third-party Software](https://us.forums.blizzard.com/en/wow/t/prohibitions-on-third-party-software/2142972),
August 2025). Blizzard has not said anything specific about companion apps
that read the screen. InimWhisper works the same way as Forever Translate and
reads only what its own addon deliberately draws. If you want certainty, ask
Blizzard's UI team at wowui@blizzard.com. You use InimWhisper at your own
risk.

## Troubleshooting

| Problem | What to try |
|---|---|
| The app keeps saying **Looking for WoW…** | Run WoW in Windowed or Windowed (Fullscreen) mode. Check that the addon is enabled (`/iw status` should answer). Type `/iw test` |
| It says **Ready · waiting for chat** | That's normal: the strip is hidden because chat is quiet. The next line comes through as usual |
| Lines arrive late or not at all | Keep the bottom-left corner of the WoW window visible (no other window on top of it). Use `/iw reset` if you moved the strip |
| Nothing after changing resolution or UI scale | Wait a few seconds; the app finds the strip again. If not, type `/iw reset` |
| Slang is translated oddly | Turn on Gemini, OpenRouter or Ollama and put it first |
| An engine shows "resting" | It hit its free limit. The next engine takes over; the rest time is shown in Settings |
| A key is rejected | Check it with the **Test** button. Keys saved on another PC or Windows account can't be decrypted here; enter them again |
| Windows SmartScreen blocks the exe | Click **More info → Run anyway**, or run from source |
| Where is the log? | `inimwhisper.log` next to the exe |

Command-line options: `--demo` (sample chat, no game needed), `--cli-demo`
(translate the sample chat in the console with your engines),
`--image screenshot.png` (look for a strip in a screenshot), `--debug` (opens
the developer tools).

## Building and testing

```powershell
py -3 -m venv .venv
.venv\Scripts\pip install -r requirements-dev.txt
.venv\Scripts\python -m unittest discover tests
```

The tests run the addon's real Lua code inside a fake WoW API with `lupa`
(LuaJIT, Lua 5.1 like the game). They check that the Lua encoder and the
Python decoder agree at different block sizes and under gamma and noise, that
damaged frames are rejected, and they cover the filters, queue priority, idle
hiding, engine fallback, reply safety, key encryption, settings validation,
the API guard, screen-spoofing protection and more.

**In-game tests with the WoW UI Simulator.** When WoW UI Simulator Forever is
installed, two more tests run automatically: the Lua tests in
`addon/InimWhisper/tests` (blocks of exactly 3 screen pixels, block list, spam
rules, slang hints) inside the real game UI, and an end-to-end test that fires
a whisper in the simulator, takes a lossless screenshot and decodes it with
the app's reader, Turkish characters included. To run the Lua tests by hand:

```powershell
& "$env:LOCALAPPDATA\Programs\WoW UI Simulator Forever\wow-sim.exe" --allow-ui-version-mismatch --addons-path .\addon run-tests InimWhisper
```

**Building the exe:**

```powershell
.venv\Scripts\python -m PyInstaller --onefile --windowed --noconfirm --name InimWhisper --icon "$PWD\assets\InimWhisper.ico" --add-data "$PWD\app\ui;ui" --paths "$PWD\app" --specpath build --workpath build\pyi "$PWD\app\inimwhisper.py"
```

**Releases** are built by GitHub Actions (`.github/workflows/build.yml`). When
a `v*` tag is pushed, it runs the tests on Windows, builds `InimWhisper.exe`
and `InimWhisper-addon.zip`, and attaches both, with `SHA256SUMS.txt`, to the
release.

**Interface preview:** serve `app/ui` with any static web server and open
`index.html?mock` (Turkish) or `index.html?mock&lang=en` (English).

### The strip protocol (IWB1)

A 64 × 8 grid of blocks; each block carries 3 × 4 bits in its RGB channels.
The grid holds a finder pattern, a 16-step grey calibration ramp (which undoes
gamma and colour changes), version, sequence number, length and a two-part
Fletcher checksum (mod 4093), followed by the payload and end markers. Up to
727 bytes per line. Payloads are tab-separated: a hello line (`H`, version,
locale, player, realm) and chat lines (`M`, chat type, label, channel number,
sender, class, flags, text).

## Project layout

```
addon/InimWhisper/        WoW addon (Lua)
  InimWhisper.toc         addon manifest
  InimWhisper.lua         events, queue, strip, slash commands
  Encoder.lua             IWB1 encoder
  Filter.lua              spam rules and block list
  Gloss.lua               slang hints
  logo.tga                addon list icon
  tests/                  tests for the WoW UI Simulator (not shipped)
app/                      desktop app (Python + HTML)
  inimwhisper.py          main program and the API for the interface
  bridge.py               screen capture and IWB1 decoder
  engines.py              translation engines and fallback chain
  langdetect.py           offline language detection
  slang.py                slang expansion for classic engines
  store.py                settings, validation and history
  winutil.py              clipboard, window and DPAPI helpers
  ui/                     interface (HTML, CSS, JavaScript)
assets/                   logo, icon, screenshots
tests/                    test suite
.github/workflows/        release build
```

## License and credits

InimWhisper is free software: you can redistribute it and/or modify it under
the terms of the **GNU General Public License v3.0**. See [LICENSE](LICENSE).

- The idea of passing chat through a screen strip comes from
  [Forever Translate](https://github.com/nifflas3092/forever-translate) (MIT).
- Many messenger features were inspired by
  [Whisper Messenger](https://www.curseforge.com/wow/addons/whisper-messenger).

World of Warcraft and Blizzard Entertainment are trademarks or registered
trademarks of Blizzard Entertainment, Inc. InimWhisper is not affiliated with
or endorsed by Blizzard Entertainment.
