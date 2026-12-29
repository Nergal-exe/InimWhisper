<p align="center"><img src="assets/logo-512.png" width="220" alt="InimWhisper logo"></p>

<h1 align="center">InimWhisper</h1>

<p align="center">
Read and answer World of Warcraft: Forever chat in any language.<br>
A WoW addon plus a free Windows desktop app. Built Turkish-first, works for 26 languages.
</p>

<p align="center">
<a href="LICENSE"><img alt="License: GPL v3" src="https://img.shields.io/badge/license-GPLv3-blue.svg"></a>
<img alt="Platform: Windows 10/11 and macOS" src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011%20%7C%20macOS-informational">
<img alt="Game: WoW Forever" src="https://img.shields.io/badge/game-WoW%3A%20Forever-orange">
<a href="../../releases/latest"><img alt="Download the latest release" src="https://img.shields.io/badge/download-latest%20release-brightgreen"></a>
</p>

<p align="center"><img src="assets/screenshots/game-window.png" width="900" alt="The InimWhisper window in the game, with the app's translation box next to it showing the Trade channel in Turkish"></p>

**InimWhisper** lets you read and answer World of Warcraft: Forever chat in
any of 26 languages without leaving the game. It has two parts:

- **The addon** adds a messenger-style window to the game (`/iw w`). Every
  whisper, Battle.net whisper, group chat and channel has its own
  conversation. Write in your own language and press **Enter**; press
  **Ctrl+V** when the translation is ready, and it goes out.
- **The desktop app** (Windows, and macOS as a beta) does the translating. It reads the chat that
  the addon shows it on screen, translates it with the engines you choose
  (free ones work without a key) and shows the translations in a small box
  next to the addon window, or in its own window.

A Spanish player whispers *"hola! vienes a la mazmorra? nos falta tanque"*.
You read *"Merhaba! zindana gelecek misin? tankımız yok"* (or the same in
English, German, Russian…), type *"geliyorum, 2 dk"*, press Enter and Ctrl+V,
and Pedro receives *"voy, 2 minutos"*.

InimWhisper never reads or changes game files, never touches game memory,
never sends keys or clicks to the game, and automates nothing. You start
every message yourself.

> **Disclaimer:** InimWhisper is an independent, unofficial project. Blizzard
> Entertainment has not reviewed or approved it. You use it at your own risk.
> The developers accept no responsibility for any action Blizzard may take
> because of InimWhisper, such as a warning, a suspension or a ban.
> [Read the full disclaimer](#disclaimer-blizzards-actions).

---

## Contents

- [Quick start](#quick-start)
- [How it works](#how-it-works)
- [The in-game window](#the-in-game-window)
  - [Conversations and tabs](#conversations-and-tabs)
  - [Writing and translating a reply](#writing-and-translating-a-reply)
  - [Item, spell and quest links](#item-spell-and-quest-links)
  - [Quick replies and templates](#quick-replies-and-templates)
  - [Market board](#market-board)
  - [Search](#search)
  - [People: notes, invites, blocking](#people-notes-invites-blocking)
  - [Notifications](#notifications)
  - [Spam filter](#spam-filter)
  - [Looks: themes, tabs, button icon](#looks-themes-tabs-button-icon)
  - [Pinned and tagged messages](#pinned-and-tagged-messages)
  - [All addon settings](#all-addon-settings)
- [The translation box](#the-translation-box)
- [The desktop app](#the-desktop-app)
- [Optional features](#optional-features)
- [Translation engines](#translation-engines)
- [In-game commands](#in-game-commands)
- [Screenshots](#screenshots)
- [Installation](#installation)
- [Supported languages](#supported-languages)
- [Security and privacy](#security-and-privacy)
- [Compliance with Blizzard's add-on policy](#compliance-with-blizzards-add-on-policy)
- [Troubleshooting](#troubleshooting)
- [FAQ](#faq)
- [Building and testing](#building-and-testing)
- [Project layout](#project-layout)
- [License](#license)

Türkçe kullanım kılavuzu: **[README.tr.md](README.tr.md)**

---

## Quick start

1. **Install the addon.** Copy the `InimWhisper` folder to
   `World of Warcraft\_forever_\Interface\AddOns\` (from
   `InimWhisper-addon.zip` in the [latest release](../../releases/latest)).
2. **Run the app.** Download `InimWhisper.exe` from the same release, put it
   in a folder of its own and start it (on a Mac:
   [the Mac app](#on-a-mac)). It works straight away with the free
   Google engine; a free Gemini key gives better results with game slang.
3. **Run WoW in Windowed or Windowed (Fullscreen) mode** and log in. The
   app's status bar says **Connected**.
4. **Type `/iw w`** in the game (or click the round InimWhisper button) to
   open the window.
5. When someone whispers you, the translation appears in the box next to the
   window. Type your answer in your own language, press **Enter**, wait for
   **"✓ Translation ready — Ctrl+V"** and press **Ctrl+V**. Done.

Type `/iw test` to see four sample messages arrive in the app.

## How it works

WoW add-ons can't reach the internet and can't write files while the game is
running. So the two parts talk through the screen:

```
 World of Warcraft: Forever                        Your PC
┌──────────────────────────────┐          ┌─────────────────────────────────┐
│ InimWhisper addon            │          │ InimWhisper app                 │
│  • listens to chat events    │  pixels  │  • watches only the WoW window  │
│  • the in-game window        ├─────────►│  • decodes the strip            │
│  • draws each line as a tiny │ (screen) │  • translates with the engines  │
│    strip of coloured blocks  │          │    you choose                   │
│    in the bottom-left corner │          │  • shows translations next to   │
└──────────────────────────────┘          │    the window, copies replies   │
                ▲                         └────────────────┬────────────────┘
                │          you press Ctrl+V (clipboard)    │
                └──────────────────────────────────────────┘
```

1. The **addon** listens to chat events. Each line, and each reply you want
   translated, is drawn as a 64 × 8 grid of coloured blocks (3 screen pixels
   each) in the bottom-left corner. The strip is on screen only while there is
   something to send.
2. The **app** captures the WoW window only, finds the strip, checks its
   checksum and decodes the line. Lines already in your language are shown as
   they are; everything else is translated.
3. Your reply comes back through the **clipboard**: the app copies the
   translation, and your own **Ctrl+V** brings it into the game. Nothing is
   typed into the game for you.

The addon is useful on its own too: the window, links, market board, search,
blocking and spam filter all work without the app. Only translation needs it.

## The in-game window

Open it with **`/iw w`**, the round **InimWhisper button** near the minimap
(drag it anywhere), or a key you bind in **Options → Keybindings → AddOns →
InimWhisper**. Move the window by its title bar and resize it from the
bottom-right corner.

<p align="center"><img src="assets/screenshots/addon-window.png" width="720" alt="The InimWhisper window: a whisper with Erlik, his level, race, class and zone in the header, a note, and reactions on the messages"></p>

### Conversations and tabs

- **Three tabs**: **Whispers** (one conversation per person, Battle.net
  whispers included; when a Battle.net friend writes from their character,
  it goes into their Battle.net conversation, which can be turned off in
  Settings → Chat), **Group** (party, raid, instance, guild, officer; every
  group you join gets a conversation of its own, such as "Party · 19.12
  23:24", so earlier groups stay apart; the old one ends with "You left this
  group at 23:40") and
  **Channels** (General, Trade, LookingForGroup, say and yell, plus the
  market board). Each tab shows its unread count.
- The list shows class icons and colours, online dots for your friends, the
  Battle.net and InimWhisper marks, the last message and how long ago it came.
  Pinned conversations stay on top.
- The header shows the person's **level, race, class and zone**, their
  Battle.net name and whether they are online. The zone comes from your
  friends list, Battle.net, your guild list, your group, or the person's own
  InimWhisper.
- Messages are bubbles: yours on the right, theirs on the left; in group chats
  and channels the sender's name is shown in class colour. A **"New
  messages"** line marks where unread messages start.
- Under foreign messages the addon shows short **slang hints** in grey
  (`(satıyorum)`, `(tank)`), even without the app.
- Hover a person in the list for the trash can; click it twice to delete the
  conversation and its history, here and in the app.

### Writing and translating a reply

1. Pick the conversation and type in **your own language**.
2. Choose the target language with the buttons above the box:
   - **Auto** (default): the language this person writes in.
   - **EN, DE, ES, FR, RU…**: your favourite languages. **+** adds any of the
     26 languages; right-click a button to remove it. The choice is
     remembered per person.
   - **As typed**: no translation. Enter sends your text exactly as written.
3. Press **Enter**. The box next to the window turns yellow
   ("Translating…").
4. When it turns green, **"✓ Translation ready — Ctrl+V"** (with a short
   sound), press **Ctrl+V**. The window sends the translation to the open
   conversation straight away. The box also shows the back-translation (↺) so
   you can see what went out.

Good to know:

- Long translations are sent in pieces of up to 255 characters, cut between
  words.
- **Up / Down** in the reply box bring back what you sent before.
- If a whisper can't be delivered because the person is offline, the window
  says so and gives your text back.
- When the game doesn't allow add-ons to send (some combat situations), the
  window puts `/w Name text` into the game's own chat box and you press Enter.
- A pasted translation is sent only if it belongs to the message you just
  asked for in this conversation; anything else stays in the box for you to
  check.
- **Whispering someone opens this window.** "Whisper" in the Friends list,
  a click on a name in chat, **R** to reply or `/w Name` typed in the chat box
  opens the conversation here instead of the game's chat box, and the game's
  box goes back to normal chat (Settings → Chat, on by default). In combat it
  only does this while the window is already open.

### Item, spell and quest links

- Links in messages work like in the chat window: **hover** for the tooltip,
  **click** to open it (Shift-click to link it, Ctrl-click to try it on).
- **Shift-click** an item in your bags, a spell, a quest or a link while the
  reply box has the cursor, and the link goes into the reply box.
- Links survive translation: the app sees only `[Frog Leg Stew]`, keeps the
  name as it is, and the window puts the real link back before sending.

### Quick replies and templates

The speech-bubble button next to Send opens a menu:

- **Quick replies** ("On my way!", "One minute, please.", "Thanks!"…) are put
  into the box and **translated** like anything you type. Their translations
  are **kept on disk** by the app, so each phrase costs one engine call per
  language, ever.
- **Templates** (in group chats and channels, shown in the accent colour) are
  ready-made posts such as `LFM [dungeon], need tank and healer, whisper me`
  or `WTS [item], whisper me`. A template is **sent as written, not
  translated**: edit the `[...]` parts and press Enter.

Write your own in **Settings → Chat**: separate phrases with `;`. Leave a
field empty to use the built-in list.

<p align="center"><img src="assets/screenshots/addon-templates.png" width="720" alt="The quick replies menu in a group chat: templates in blue, then quick replies"></p>

### Market board

The first conversation in the **Channels** tab, **Market board**, collects
the **WTS** (selling) and **WTB** (buying) lines from your channels in the
last hour and groups them **by item**:

- `Selling · 2 — [Thorium Bar]  Kael, Mira` means two people sell Thorium
  Bars. Item links stay clickable.
- It understands `WTS`, `WTB`, `selling`, `buying`, `sell`, `buy` and the
  Spanish, German and French words for them. When there is no link, the words
  after WTS/WTB are used as the item name.
- **Right-click** a line to whisper any of the people in it.

<p align="center"><img src="assets/screenshots/addon-market.png" width="720" alt="The market board: Thorium Bar sold by two people, Black Lotus wanted by two"></p>

### Search

The box above the list searches **names and the text of messages** in the
open tab. A conversation found by its messages shows the matching line in the
accent colour, and matching bubbles are highlighted when you open it. Press
**Enter** on a name that isn't in the list to start a new whisper. From chat:
`/iw find lotus`.

<p align="center"><img src="assets/screenshots/addon-search.png" width="720" alt="Searching for lotus: the Trade channel is found by a WTB Black Lotus message, which is highlighted"></p>

### People: notes, invites, blocking

Right-click a person in the list (or a sender in a group chat) for:

| Item | What it does |
|---|---|
| Pin / Unpin | Keeps the conversation at the top |
| Mark as read | Clears the unread count |
| Add note / Edit note | A short note ("guild mate, healer") shown at the top right of the chat |
| Copy name | Shows the name selected; press Ctrl+C (add-ons can't write to the clipboard) |
| Whisper | Opens a whisper with a group or channel sender |
| Invite to group | A right-click on a person (in the list, or on their message in a group or channel) opens the game's own player menu, the one a right-click on a name in chat opens, with InimWhisper's items added at the bottom. Its "Invite" is run by the game itself, so it works for anyone: a whisper, a party member, someone in Trade or General. For a Battle.net friend it invites the character they play now through Battle.net, like the Friends list; if they lead another group it asks to join instead |
| Block / Unblock | Hides the player everywhere: this window, the app and your chat frames |
| Delete | Deletes the conversation and its history |

Right-click a message to copy it, react to it (between two InimWhisper users:
heart, thumbs up, laugh…) or whisper, invite or block its sender. Between two
InimWhisper users you also see **"typing…"** while the other person writes.
This sharing can be turned off.

### Notifications

When the window is closed, the round button glows and shows the number of
unread messages, with a short preview next to it. In the settings:

- **Notify me for**: everyone, or only friends and guild members.
- **Stay quiet in combat** (on by default) and **in dungeons and raids**.
  Whatever arrives meanwhile is summed up in one notice afterwards.
- **Channel words**: type words such as `thorium, black lotus, ZG`. A channel
  line that mentions one is highlighted and announced, with an optional
  raid-warning sound.
- A sound for new whispers.

### Spam filter

Public chat (channels, say, yell) can be cleaned in **Settings → Blocking and
spam**. Hidden lines disappear from this window, the app **and** your normal
chat frames. Whispers, party, raid and guild are never touched by these rules.

| Rule | Default |
|---|---|
| Boost and carry sellers | on |
| Gold sellers (websites, "cheap gold") | on |
| Guild recruiting | off |
| The same line from the same person repeated within 5 minutes | on |
| Your own words (`/iw filter add <text>`) | — |
| Blocked players (right-click → Block, or `/iw block <name>`) | — |

The **Blocked players** button in the settings lists everyone you blocked;
click a name to unblock.

### Looks: themes, tabs, button icon

- **Six themes**: InimWhisper, WoW, WoW Gold, ElvUI, Jade and Warm (applied
  after `/reload`).
- **Tabs** in the list, or under the window as gold WoW-style tabs.
- **Button icon**: the InimWhisper logo, chat bubbles (theme colour or gold),
  a letter or a scroll.
- Text size, a separate **chat text size** for the messages, background
  opacity, and the width and text size of the translation box.
- The window uses Arial Narrow, so Turkish and other accented letters (ş, ğ,
  ı, ł, ő…) always show.

<p align="center"><img src="assets/screenshots/addon-gold.png" width="720" alt="The WoW Gold theme with the tabs under the window"></p>

### Pinned and tagged messages

Right-click a message and choose **Pin** or **Tag**. Both
are optional: turn them off in **Settings → Features**.

- **Pin** keeps a message in **Saved** (the pin button in the title bar, or
  `/iw saved`). The copy keeps the line, its translation, who wrote it, where
  and when, so it stays even after you delete the conversation or the game
  trims old lines. Unpin it from the message or from Saved.
- **Tags**: Important, Friend, Guild, Trade, Dungeon, Raid, Quest, PvP,
  Follow up and Ignore, plus up to 10 of your own (Settings → Features, "a;
  b"). A message can have several tags; each tag has its own colour.
- **Saved** lists pinned messages first, then the newest. Filter it by
  pinned or by tag, jump to the conversation, or remove a message.
- Tags and pins belong to that one message; they never mark a player.

### All addon settings

The settings open in **their own window** (the gear button in the title bar,
or `/iw settings`), with a category list on the left. `/iw settings features`
opens a category directly. The window can be moved and closes with Escape.

| Category | Settings |
|---|---|
| Look | Theme, tabs in the list or below the window, text size, **chat text size** (the messages only, 10–24), background opacity |
| Language | Window language (auto, Türkçe, English), the languages on the bar |
| Translation box | Width and text size of the app's box next to the window |
| Notifications | Show the button, button icon, glow and preview, sound, notify for everyone or friends and guild, quiet in combat, quiet in dungeons and raids, channel words and their sound |
| Chat | Open whispers here, merge Battle.net and character whispers, hide whispers from the normal chat window, record group chats, record channels, messages kept per conversation (50–500), share reactions and "typing…" |
| Quick replies | Your quick replies and templates |
| Features | Pin messages, message tags, your own tags; where to turn the app's features on and off |
| Blocking | Boost/carry sellers, gold sellers, guild recruiting, repeated lines, the blocked players list |

Settings are saved per character in
`WTF\Account\<account>\<realm>\<character>\SavedVariables\InimWhisper.lua`;
the block list and spam rules per account.

<p align="center"><img src="assets/screenshots/addon-settings.png" width="420" alt="The lower half of the addon settings: notifications, chat, quick replies, templates, blocking and spam"></p>

## The translation box

The app shows a small box next to the in-game window. It shows:

- the **translations of the open conversation** as they arrive; in group chats
  and channels each line starts with the **speaker's name in class colour**;
- your own sent replies ("You: …");
- the state of your reply: *Translating…* (yellow), **✓ Translation ready —
  Ctrl+V** (green, with a short sound), *Sent ✓*, or an error.

Scroll it with the **mouse wheel** to read older lines (up to 200). It follows
the window when you move or resize it, and hides as soon as you switch away
from WoW. It never takes the keyboard or the focus. WoW must run in
**Windowed** or **Windowed (Fullscreen)** mode.

**Why a separate box?** Add-ons can't receive anything from outside the game,
and InimWhisper's rule is that the app never sends anything into the game.
So the translation can't be written into the addon's bubbles; the box is drawn
by the app next to them instead.

## The desktop app

The app's own window is a full messenger for everything the addon sends, with
the translation on top and the original underneath.

<p align="center"><img src="assets/screenshots/app-reply.png" width="820" alt="The app: Pedro's Spanish whispers translated into Turkish"></p>

### Reading

- **Whispers**, **Groups** and **Channels** tabs with unread counts, names in
  class colours, and highlighting for lines that mention your character.
- Each message shows the translation with the original and its language code
  (`ES`, `RU`, `DE`…) underneath. Lines in your own language are shown once.
- Hover a message for **Copy**, **Copy original** and **Translate again**
  (with another engine if you like).
- WoW slang is expanded before classic engines see a line (`dg → dungeon`,
  `pala → paladín`, `хил → целитель`, `tmm → tamam`…).

### Replying from the app

1. Open the conversation and type in your own language.
2. The other player's language is already selected above the box. Click
   another one, or **As typed** to send untranslated.
3. Press **Translate** (or Enter). The reply is copied with the right chat
   command in front (`/w Pedro`, `/p`, `/g`, `/2`…).
4. In WoW: **Enter, Ctrl+V, Enter**.

**Several languages at once:** click **One language** so it says **Many
languages** (or Ctrl/Shift-click the language buttons), pick ES, DE and FR,
press Translate, and copy the card you want. Every translation is translated
back (↺) so you can check it.

### Search

**Ctrl+F** searches names, nicknames, notes **and the text of every saved
message**, original and translation. Conversations found by a message show
it with 🔍, and the matching messages are outlined when you open it.

<p align="center"><img src="assets/screenshots/app-search.png" width="820" alt="Searching for tank in the app: Pedro's messages that mention a tank are outlined"></p>

### Contacts, history, export

- Right-click a person: pin, mute, nickname, note, mark as read, **export the
  chat as TXT or HTML** (with translations), delete.
- Whisper history is kept for as long as you choose (1 to 3,650 days) or not
  at all. Group and channel chat is never written to disk, except messages you
  pin or tag yourself.
- Up to 10 quick replies of its own; unsent drafts are kept per conversation.

### App settings

| Page | What you set there |
|---|---|
| General | Your language (or automatic), interface language (Türkçe/English), which chat types are translated, originals and untranslated lines, AI context, AI engines for busy channels |
| Connection | Connection status; the WoW folder, if the app can't find the WoW window by itself; on a Mac, a shortcut to the Screen Recording settings |
| Translation engines | Engines on/off and their order, keys and models, a **Test** button each, **offline only** |
| Game glossary | The words that aren't translated: search, filter by category, add, edit, delete, switch on or off, import and export (JSON, CSV) |
| Replies | Favourite languages, chat command in front, back-translation, switching to WoW after copying (off by default), the translation box and its sound, quick replies |
| Alerts | Sounds, sounds for group chat, flashing taskbar button |
| Appearance | Midnight (dark) and Daylight themes, interface text size, **chat text size** (messages and translations only, 85–175%), always on top, Channels tab |
| Features | Pin messages, message tags and your own tags with colours, tone hints, comparing engines, translation statistics: each can be turned off |
| Privacy | Save whisper history, days to keep it, delete history (also forgets the saved quick-reply translations) |

### Keyboard and mouse

| Input | Action |
|---|---|
| Enter in the reply box | Translate (and copy, in one-language mode) |
| Ctrl+F | Search people and messages |
| Ctrl+click or Shift+click a language | Select several languages |
| Right-click a language | Remove it from your favourites |
| Right-click a person | Pin, mute, nickname, note, mark as read, export, delete |


## Optional features

Five extras in the app. Each one is switched on and off in **Settings →
Features**; switching one off hides it and keeps what it saved.

### Pinned and tagged messages

Hover a message and click **📌** to pin it or **#** to tag it. The bookmark
button at the top of the contact list opens **Saved**: pinned messages first,
filters for pinned and for each tag, and buttons to open the conversation,
copy, change the tags, unpin or remove.

- Saved messages are kept in `marks.json`, apart from the history: deleting
  the history or a conversation leaves them alone. Each keeps the original,
  the translation, the language, who wrote it, the conversation and the date.
- Ten built-in tags (Important, Friend, Guild, Trade, Dungeon, Raid, Quest,
  PvP, Follow up, Ignore) and up to ten of your own, each with a colour.
- The addon has its own pins and tags inside the game. They are saved by the
  game, and the app can't read them: the two sets are separate.

### Tone hints

A small coloured hint under incoming messages: Friendly, Angry, Sarcastic,
Joking, Rude, Urgent, Confused, Helpful or Formal. A weak guess says
"Maybe …", and a message with mixed signals says **Unclear**. Plain lines
get no hint.

- It is worked out on your PC from word lists in several languages and from
  the shape of the text (capitals, "!!!", "???", "haha", ":D"). It reads the
  original and the translation and sends nothing anywhere.
- It never changes the translation, and it is about one message only: it
  never labels a player or a conversation.

| Message | Hint |
|---|---|
| Hey mate, need some help? | Friendly |
| WHAT ARE YOU DOING?? | Angry |
| Yeah, great job... | Maybe sarcastic |
| PLEASE INVITE ME NOW | Urgent |

### Comparing engines

Hover an incoming message and click **⇄**. Pick two to five engines that are
set up, click **Compare**, and the translations appear side by side with each
engine's name and time. **Use this** keeps that translation in the history;
**Make default** moves the engine to the top of your list.

Nothing is compared unless you ask. Each engine is one request (none if it
already translated that line), so mind the daily limits of free keys.

### Translation statistics

The chart button at the top of the contact list opens the statistics, which
update every few seconds while they are open:

- messages received and translated, success rate and failures, active
  conversations (last hour), translations waiting, time of the last one;
- incoming languages and language pairs (TR → EN, EN → TR and the rest);
- per engine: requests, average time, success rate, errors, how often you
  chose it in a comparison, and which engines are resting after a limit;
- requests in the last minute against the app's cap of 40, the addon
  connection, and the most recent errors;
- Today, 7 days, 30 days or all; a bar chart per day; a **Reset** button.

The numbers come from translations the app makes anyway: the panel never
calls an engine. They are kept on your PC in `stats.json`, as counts only.
No keys and no message text are shown or saved there; anything that looks like
a key is cut out of error messages.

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
| **DeepL** | 500,000 characters a month free | Account | |
| **Claude** | Paid | Anthropic account | |
| **Custom** | — | Optional key | Any OpenAI-compatible server |

Free limits are the providers' figures as of December 2026 and can change.

**Suggested setups**

- Easiest: **Gemini → Google → MyMemory**.
- More free AI: **Gemini → OpenRouter → Google → MyMemory**.
- Private: **Ollama** at the top. Nothing leaves your PC. Tick **Use only
  engines on this PC (offline)** to be sure: engines that aren't on
  `localhost` (Ollama, LM Studio, LibreTranslate or Custom) are then never
  used.
- Official and stable classic translation: **Microsoft Translator** instead of
  Google.

**Game names.** Class, race, spec, spell, ability, talent, profession, city,
zone, dungeon and raid names (about 2,000 terms, such as Frost Mage,
Restoration Shaman, Stormwind, Blackrock Depths, Enchanter) and item names in
[brackets] are kept in both directions, in the game's spelling: "need a tank
for Blackrock Depths" becomes "Blackrock Depths için Tank lazım", not a "water
tank".

**Settings → Game glossary** shows the whole list. You can search it, filter
it by category, add your own terms, edit or delete any term, and switch
protection on or off for one term, for a whole category or for everything.
Lists can be exported and imported as JSON or CSV. Words that are also
everyday words (Need, Pass, Fire, LOS…) are kept only when they are written
the way the game writes them, so "I need help" is still translated. Your
changes are stored in `glossary.json` on your PC.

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

## In-game commands

Type these in the WoW chat box. `/inimwhisper` works as well as `/iw`.

| Command | What it does |
|---|---|
| `/iw` | Lists all commands |
| `/iw w` | Opens or closes the InimWhisper window (also: the round button, or a key in Options → Keybindings → AddOns) |
| `/iw find <text>` | Opens the window and searches names and messages |
| `/iw settings` | Opens the settings window; `/iw settings features` (or `look`, `lang`, `box`, `notify`, `chat`, `replies`, `block`) opens one category |
| `/iw saved` | Opens the window on your pinned and tagged messages |
| `/iw on` / `/iw off` | Turns sending to the app on or off. When off, the strip is hidden |
| `/iw test` | Sends 4 sample messages to the app, to check the connection |
| `/iw status` | Shows whether sending is on, how many lines are waiting, how many lines the filters hid, and whether the strip is visible |
| `/iw lang en` / `/iw lang tr` | Language of the addon's messages and slang hints (English or Turkish) |
| `/iw gloss` | Turns the slang hints in your chat frame on or off |
| `/iw engine [next / gemini / groq ...] [model]` | Switches the app's translation engine (also the **Engine** button in the window, or click the engine name at the bottom of the app) |
| `/iw size <2-12>` | Size of the strip's blocks in pixels (3, or 6 on a Mac). Make it bigger if the app can't read the strip |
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

## Screenshots

| | |
|---|---|
| <img src="assets/screenshots/game-window.png" alt="Addon window and translation box"> | <img src="assets/screenshots/addon-window.png" alt="A whisper conversation"> |
| The in-game window with the app's translation box next to it: the Trade channel in Turkish, with names in class colours. | A whisper: level, race, class and zone in the header, a note, reactions, "typing…". |
| <img src="assets/screenshots/addon-market.png" alt="Market board"> | <img src="assets/screenshots/addon-search.png" alt="Search"> |
| The market board: WTS and WTB lines of the last hour, grouped by item. | Searching messages: "lotus" finds the WTB Black Lotus line. |
| <img src="assets/screenshots/addon-templates.png" alt="Templates and quick replies"> | <img src="assets/screenshots/addon-gold.png" alt="WoW Gold theme"> |
| Templates (sent as written) and quick replies (translated) in a group chat. | The WoW Gold theme with the tabs under the window. |
| <img src="assets/screenshots/addon-settings.png" alt="Addon settings"> | <img src="assets/screenshots/app-groups.png" alt="App group chat"> |
| Addon settings: notifications, chat, quick replies, templates, blocking and spam. | The app: a German guild line translated into Turkish. |
| <img src="assets/screenshots/app-search.png" alt="App search"> | <img src="assets/screenshots/app-glossary-en.png" alt="Game glossary settings"> |
| The app's search finds words inside messages and outlines them. | Settings → Game glossary: search, filter, add and edit the words that aren't translated. |
| <img src="assets/screenshots/app-settings.png" alt="General settings"> | <img src="assets/screenshots/app-reply.png" alt="App reply"> |
| Settings → General. | Whispers translated, with the original underneath. |

Addon pictures come from the WoW UI Simulator running the real addon; app
pictures use the app's built-in demo (`--demo`). The first picture puts the
two side by side.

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
   its settings (`config.json`), whisper history (`history.json`) and saved
   quick-reply translations (`phrases.json`) and your glossary changes
   (`glossary.json`) next to itself.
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

### On a Mac

The Mac app is new (beta): GitHub builds it on its own Macs from the same
code, but it hasn't been tried on many Macs yet. Please report what you see.

1. Download from the [latest release](../../releases/latest):
   `InimWhisper-mac-arm64.zip` for Apple Silicon (M1 and newer) or
   `InimWhisper-mac-intel.zip` for Intel Macs ( → About This Mac shows which
   one you have).
2. Unzip it and move **InimWhisper.app** to **Applications**.
3. The app is not signed by Apple, so the first time **right-click it →
   Open → Open**. (Or: System Settings → Privacy & Security → "Open Anyway".)
4. macOS asks for **Screen Recording** permission the first time the app looks
   for WoW. Allow it in **System Settings → Privacy & Security → Screen &
   System Audio Recording**, turn on InimWhisper, then quit and reopen the app.
   This permission lets the app see the **WoW window only** (it captures that
   window by itself, like OBS's window capture), to read the addon's strip.
5. Any display mode will do: the translation box also opens over WoW when it is
   full screen on its own Space, without taking you out of the game. If you
   don't see it, try **Windowed** mode (Settings → System → Display Mode).
6. Replies: press **Cmd+V** in the game where Windows users press Ctrl+V. The
   addon and the app say Cmd+V on a Mac.
7. If the app keeps saying **Looking for WoW** or **No WoW window found**, open
   **Settings → Connection** and pick the folder WoW is installed in (for
   example `/Applications/World of Warcraft`). The app then recognises the
   game running from that folder, whatever its app is called. Only the path is
   kept; no file in the folder is read. The same page opens the Screen
   Recording settings, and says when that permission is missing.
8. Still no connection? With WoW open and the strip showing (`/iw move`),
   press **Check the connection** on that page. It saves only the bottom-left
   corner of the WoW window as `Documents/InimWhisper/connection-check.png`,
   with a short report next to it, and says what went wrong.

What is different on a Mac:

- Settings, history and saved quick-reply translations are kept in
  `~/Library/Application Support/InimWhisper/`.
- API keys are kept in the **macOS Keychain** (config.json gets only a
  reference). A config.json copied from Windows keeps everything but the keys.
- The app needs **only** Screen Recording. It never asks for Accessibility
  (keyboard or mouse control) or Input Monitoring, because it never types or
  clicks anything.
- From source: install Python 3.12+ and run `bash app/start-mac.command`.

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
| Read or write game memory | ✔ Never. On Windows it finds the WoW window by its title. If you set your WoW folder in the settings, it also asks Windows for the path of the program a window belongs to, the same path Task Manager shows. That request gives no access to memory. On a Mac it uses the window list and app information macOS gives every app |
| Send keys, clicks or other input to the game | ✔ Never. Replies go to the clipboard and you paste them |
| Automate gameplay | ✔ Never. The addon only listens to chat events, draws the strip and shows its window |
| Send chat by itself | ✔ Never. A message leaves the InimWhisper window only when you press Ctrl+V (or Enter or the send button with "As typed"), to the conversation that is open: a person, your group or a channel you are in, like any messenger addon. No protected functions |
| Talk to other players' add-ons in the background | To a person you whisper with, the window sends one small, invisible add-on message at most every 5 minutes: "I use InimWhisper", with your level, class, race and zone. If they use it too, their addon answers the same way and both windows show "uses InimWhisper". Your addon answers such a hello from others automatically, too, also at most every 5 minutes per person. The hello can't be turned off in this version. Between two InimWhisper users it can also send a reaction you chose, and "typing…" at most once every 5 seconds while you type; these two can be turned off. Nothing else is ever sent this way |

### Your data

- No account, no ads, no analytics, no telemetry. The app connects only to the
  translation engines you turn on.
- **API keys** on a Mac are kept in the macOS Keychain. On Windows they are
  stored in `config.json` encrypted with Windows DPAPI. Only
  your Windows account on this PC can decrypt them; a copied `config.json` is
  useless anywhere else. Keys saved by older versions are encrypted on the
  next start.
- **Quick-reply translations**: translations of short replies (up to 80
  characters) are kept in `phrases.json` so they are never paid for twice.
  Deleting the history in **Settings → Privacy** deletes them too.
- **Whisper history** is kept in `history.json` next to the app for as long as
  you choose, and can be turned off or deleted in **Settings → Privacy**.
  Group and channel chat is never saved, except a message you pin or tag
  yourself: that one goes to `marks.json`, and stays until you remove it.
- **Statistics** (`stats.json`) hold counts only: no message text, no names,
  no keys. **Reset** in the statistics panel deletes them.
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
| Pasted translations | The InimWhisper window sends a pasted translation only if its tag matches the request you just made in that same conversation, and only to that person. Anything else stays in the box |
| Screen spoofing | The app captures only the WoW window and accepts the strip only inside it, so a look-alike strip in another window (a web page, a video) can't inject fake chat |
| Secrets management | Keys are encrypted with DPAPI on Windows and kept in the Keychain on a Mac. Requests that carry a key never follow redirects, so a key can't be passed on to another server. Keys travel in headers, never in URLs, error messages or the log. Server answers are capped at 2 MB |
| Environment variables | `INIMWHISPER_<ENGINE>_<FIELD>` is supported for every engine field |
| Dependencies | Pinned versions, checked with `pip-audit`: no known vulnerabilities |
| Addon | Sends chat only when you press Ctrl+V or Enter, to the open conversation; addon messages only as described above. User rules use plain-text matching (`string.find(..., 1, true)`), never Lua patterns. Secret values are skipped |

Found a security problem? Please report it privately through
[a security advisory](../../security/advisories/new) instead of a public issue.

## Compliance with Blizzard's add-on policy

Blizzard's [UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534)
has eight rules. This is how InimWhisper meets each of them:

| # | Rule | InimWhisper |
|---|---|---|
| 1 | Add-ons must be free of charge | ✔ Completely free under the GPLv3. No paid version, no paid service, no account |
| 2 | Add-on code must be completely visible | ✔ The addon is plain Lua and the app is plain Python, both open source in this repository. Nothing is obfuscated |
| 3 | Add-ons must not negatively impact realms or other players | ✔ Chat is sent only when you press a key or a button, only to the open conversation, never on its own. A text over the game's 255-byte limit is split into several messages. Tiny add-on messages only to whisper partners: a hello at most every 5 minutes (can't be turned off in this version), and between InimWhisper users a reaction you chose or "typing…" at most every 5 seconds (these two can be turned off). The strip is updated at most about 7 times a second, and only while there is something to send |
| 4 | Add-ons may not advertise | ✔ No ads or links anywhere in the game |
| 5 | Add-ons may not solicit donations | ✔ No donation requests in the game |
| 6 | No offensive content | ✔ None |
| 7 | Add-ons must follow the Terms of Use and EULA | ✔ It doesn't touch game files, memory or network traffic, sends no input to the game and automates nothing |
| 8 | Blizzard may disable add-on functionality | ✔ The addon uses only the public add-on API and skips chat that the game marks as secret |

Extra steps that keep the risk low:

- The app never types into the game. You press **Enter, Ctrl+V, Enter** (or,
  in the InimWhisper window, **Enter, Ctrl+V**) yourself; there are no macros
  and no simulated keys.
- The app writes to the clipboard only when you ask: when you copy a reply in
  the app, or press Enter in the InimWhisper window.
- The translation box is an ordinary window of the app, shown only while WoW
  is in front. It never takes the keyboard or the focus; it only takes the
  mouse wheel, to scroll.
- The app doesn't inject anything into the game or read its memory. At most, if
  you set your WoW folder, it asks Windows for the path of the program a window
  belongs to. It captures only the WoW window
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
Blizzard's UI team at wowui@blizzard.com.

### Disclaimer: Blizzard's actions

Only Blizzard decides what its rules allow and what it does about it. If
Blizzard takes action because of InimWhisper, whether against the addon, the
app or your account, the developers and contributors of InimWhisper accept no
responsibility for it, as far as the law allows. This includes:

- a warning, a suspension or a permanent ban,
- the loss of characters, items, progress, game time or money,
- the addon or the app no longer working.

The developers can't prevent, appeal or reverse a decision by Blizzard, and
they pay no compensation. By using InimWhisper you accept this risk. If you
don't want to take it, don't use InimWhisper.

The software comes without any warranty; see sections 15 and 16 of the
[GPL v3](LICENSE).

## Troubleshooting

| Problem | What to try |
|---|---|
| The app keeps saying **Looking for WoW…** | Run WoW in Windowed or Windowed (Fullscreen) mode. Check that the addon is enabled (`/iw status` should answer). Type `/iw test` |
| No "Translation ready" box next to the InimWhisper window | Run WoW in Windowed or Windowed (Fullscreen) mode, keep the app running, and check Settings → Replies → translation box. The box shows only while WoW is the window in front |
| It says **Ready · waiting for chat** | That's normal: the strip is hidden because chat is quiet. The next line comes through as usual |
| Lines arrive late or not at all | Keep the bottom-left corner of the WoW window visible (no other window on top of it). Use `/iw reset` if you moved the strip |
| Nothing after changing resolution or UI scale | Wait a few seconds; the app finds the strip again. If not, type `/iw reset` |
| The status bar says "Strip lost" or "no strip" | Hover it for help. "Lost": the UI scale or resolution changed, type `/reload`; make sure nothing covers the bottom-left corner. "No strip": enable the addon and run WoW in Windowed or Windowed (Fullscreen) mode |
| Slang is translated oddly | Turn on Gemini, OpenRouter or Ollama and put it first |
| An engine shows "resting" | It hit its free limit. The next engine takes over; the rest time is shown in Settings |
| A key is rejected | Check it with the **Test** button. Keys saved on another PC or Windows account can't be decrypted here; enter them again |
| Windows SmartScreen blocks the exe | Click **More info → Run anyway**, or run from source |
| Where is the log? | `inimwhisper.log` next to the exe |

Command-line options: `--demo` (sample chat, no game needed), `--cli-demo`
(translate the sample chat in the console with your engines),
`--image screenshot.png` (look for a strip in a screenshot), `--debug` (opens
the developer tools).

## FAQ

**Do I need the app?** For translation, yes. The window, links, market
board, search, blocking and spam filter work with the addon alone.

**Why Ctrl+V and not automatic sending?** Add-ons can't receive anything
from outside the game, and the app never types into the game. The app puts
the translation on the clipboard and your own Ctrl+V brings it in. The
translation starts with a short tag (`[iw:12]`) so the window knows it is the
answer to your request; the tag is removed before sending.

**Can translations appear inside the addon's bubbles?** No: that would need
the app to send data into the game. The translation box is drawn next to the
window instead, and follows it.

**Is it free?** Yes, completely (GPLv3). Google (web) and MyMemory
need no key; Gemini, OpenRouter, Groq and others have free keys.

**Does it cost my free AI quota on busy channels?** Not by default: AI engines
are used for whispers, groups, guild and your replies; channels go to classic
engines. Quick-reply translations are saved and never paid for twice.

**Where are my messages stored?** In the game's SavedVariables (the window's
history) and, if you allow it, in `history.json` next to the app (whispers
only). Deleting the addon doesn't delete SavedVariables; delete
`WTF\Account\<account>\...\SavedVariables\InimWhisper.lua` with the game
closed, or delete conversations in the window.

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
sender, class, flags, text), translate requests from the InimWhisper window (`T`, request id,
conversation, language or `auto`, text) and the window's position (`P`, shown,
x, y, width, height as parts of the screen, conversation).

## Project layout

```
addon/InimWhisper/        WoW addon (Lua)
  InimWhisper.toc         addon manifest
  InimWhisper.lua         events, queue, strip, slash commands
  Encoder.lua             IWB1 encoder
  Filter.lua              spam rules and block list
  Gloss.lua               slang hints
  Window.lua              the InimWhisper window (/iw w)
  Bindings.xml            key binding for the window
  Media/                  icons, theme shapes and their licence notice
  logo.tga                addon list icon
  tests/                  tests for the WoW UI Simulator (not shipped)
app/                      desktop app (Python + HTML)
  inimwhisper.py          main program and the API for the interface
  bridge.py               screen capture and IWB1 decoder
  engines.py              translation engines and fallback chain
  gameterms.py            the built-in game glossary (classes, spells, zones…)
  glossary.py             protects glossary terms; your changes, import and export
  langdetect.py           offline language detection
  slang.py                slang expansion for classic engines
  overlay.py              the translation box next to the InimWhisper window
  overlay_web.py          the same box on a Mac (a second web window)
  store.py                settings, validation and history
  winutil.py              clipboard, window and DPAPI helpers (Windows)
  macutil.py              WoW window capture, clipboard and Keychain (macOS)
  start.bat               run from source on Windows
  start-mac.command       run from source on a Mac
  ui/                     interface (HTML, CSS, JavaScript)
assets/                   logo, icons (.ico, .icns), screenshots
tests/                    test suite
requirements-dev.txt      Windows build and tests
requirements-mac.txt      Mac build (adds PyObjC and keyring)
.github/workflows/        release build: Windows exe, Mac apps, addon zip
```

## License

InimWhisper is free software: you can redistribute it and/or modify it under
the terms of the **GNU General Public License v3.0**. See [LICENSE](LICENSE).

The licences of the icons and pictures in `addon/InimWhisper/Media` are in
`Media/LICENSE-icons.txt`.

World of Warcraft and Blizzard Entertainment are trademarks or registered
trademarks of Blizzard Entertainment, Inc. InimWhisper is not affiliated with
or endorsed by Blizzard Entertainment. See the
[disclaimer](#disclaimer-blizzards-actions).
