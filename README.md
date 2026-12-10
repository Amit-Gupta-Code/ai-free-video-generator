# AI Antigravity Video Skill

**Make narrated faceless shorts for YouTube Shorts, TikTok and Reels on your own computer, for free.**
You give your AI agent a topic. It writes the script, records an AI voice, syncs the captions word by word, animates
every shot, adds sound effects and music, and renders a vertical MP4.

Everything is code that runs on your machine: no AI video generator, no API keys, no credits, no subscription.

```
topic → script → AI voice (Kokoro) → word timings (Whisper) → animated shots → sound + music → frames → MP4
```

---

## Contents

1. [The six styles](#the-six-styles)
2. [Install, step by step](#install-step-by-step) ([Windows](#windows) · [macOS](#macos) · [Linux](#linux))
3. [Use it in Antigravity](#use-it-in-antigravity)
4. [Make a video by hand (no agent)](#make-a-video-by-hand-no-agent)
5. [Voices](#voices)
6. [Troubleshooting](#troubleshooting)
7. [Folders and files](#folders-and-files)
8. [Licenses](#licenses)

---

## The six styles

Each style has a style sheet (the look in one picture), a style guide (`STYLE.md`) and a finished example video
project that renders as it is.

| Style | Best for | Example video |
|---|---|---|
| **Deep Dive 3D** (flagship) | Zack D. Films-like 3D "What happens if…?" body and science explainers | *What happens if you hold your breath?* |
| **Night File 3D** | Unsolved mysteries and true crime, in dark 3D rooms | *The man who jumped out of a plane* (D.B. Cooper) |
| **Inside Out** | Light, fast, flat 2D x-ray explainers | *What if you swallow gum?* |
| **Stick Story** | Stick-figure survival steps: "What would you do if…?" | *What if the power went out for 3 days?* |
| **Paper Atlas** | History told in cut paper, with maps | *How one bakery burned down London* |
| **Tall Tale 3D** | Funny true stories: 2D cartoon people in a sunny 3D world | *The girl who was mailed to grandma* |

<table>
<tr>
<td width="50%"><b>Deep Dive 3D</b><br><img src="styles/deep-dive/style-sheet.png" alt="Deep Dive 3D style sheet"></td>
<td width="50%"><b>Night File 3D</b><br><img src="styles/night-file/style-sheet.png" alt="Night File 3D style sheet"></td>
</tr>
<tr>
<td><b>Inside Out</b><br><img src="styles/inside-out/style-sheet.png" alt="Inside Out style sheet"></td>
<td><b>Stick Story</b><br><img src="styles/stick-story/style-sheet.png" alt="Stick Story style sheet"></td>
</tr>
<tr>
<td><b>Paper Atlas</b><br><img src="styles/paper-atlas/style-sheet.png" alt="Paper Atlas style sheet"></td>
<td><b>Tall Tale 3D</b><br><img src="styles/tall-tale/style-sheet.png" alt="Tall Tale 3D style sheet"></td>
</tr>
</table>

---

## Install, step by step

### What you need

| Tool | Why | Notes |
|---|---|---|
| **Git** | downloads the skill; on Windows it also brings **Git Bash**, which runs the scripts | free |
| **Node.js 22 or newer** | runs the renderer | the "LTS" version is fine |
| **ffmpeg** | turns frames and sound into an MP4 | |
| **Chrome, Chromium or Edge** | draws every frame, invisibly in the background | Edge is built into Windows, so Windows needs nothing extra |
| **Python 3.10 or newer** | the voice, the word timing and the sound | 3.12 is the safest choice |
| **About 2 GB of free disk space** and internet for the first setup | the voice model (~340 MB) and the Whisper model (~0.5 GB) download once | after that, everything works offline |

The setup script checks all of this for you and prints the exact command that fixes anything missing.

> **Where to put the skill:** if you use Antigravity, clone it straight into Antigravity's skills folder (the commands
> below do this), so you never have to move it. Other places work too: see [Use it in Antigravity](#use-it-in-antigravity).

### Windows

**Step 1. Install Git.** Open **PowerShell** (Start menu → type "PowerShell") and run:

```powershell
winget install -e --id Git.Git
```

Or download it from [git-scm.com/download/win](https://git-scm.com/download/win). Close PowerShell and open a new one
afterwards.

**Step 2. Download the skill** into Antigravity's skills folder:

```powershell
git clone https://github.com/Amit-Gupta-Code/ai-free-video-generator.git "$HOME\.gemini\config\skills\ai-antigravity-video-skill"
```

No Git? Click **Code → Download ZIP** on GitHub and unzip it to
`C:\Users\<you>\.gemini\config\skills\ai-antigravity-video-skill`.

**Step 3. Run the setup.** Open that folder in File Explorer and **double-click `setup-windows.cmd`**.

- It asks: *"If Node.js, ffmpeg or Python is missing, install it automatically with winget?"* Press **Y**.
  Windows may show a permission prompt for each installer.
- Then it builds the private Python environment and downloads the voice models. The first run takes 5-15 minutes,
  depending on your internet.
- Wait for **All set**.

<details>
<summary>Prefer typing commands? The same setup from PowerShell</summary>

```powershell
cd "$HOME\.gemini\config\skills\ai-antigravity-video-skill"
scripts\gitbash.cmd scripts/setup.sh --install
```

Or install the tools yourself first, then run the setup without `--install`:

```powershell
winget install -e --id OpenJS.NodeJS.LTS
winget install -e --id Gyan.FFmpeg
winget install -e --id Python.Python.3.12
```

Why `scripts\gitbash.cmd` and not `bash`? In PowerShell, plain `bash` usually starts **WSL** (a separate Linux
system), not Git Bash. `gitbash.cmd` always finds the right one.
</details>

**Step 4. Run the self-test.** `setup-windows.cmd` offers it at the end. Press **Y**. Or run it any time:

```powershell
scripts\gitbash.cmd scripts/selftest.sh
```

It renders a short clip in every style (about 10 minutes with a graphics card; `scripts\gitbash.cmd scripts/selftest.sh inside-out` tests one style in about a minute) and must end with **SELFTEST PASSED**.
It prints where each test clip and contact sheet is, so you can watch them.

**Step 5. Restart Antigravity**, so it loads the skill and sees any newly installed tools. Then go to
[Use it in Antigravity](#use-it-in-antigravity).

### macOS

You need [Homebrew](https://brew.sh). In **Terminal**:

```bash
# 1. the tools (skip any you already have)
brew install git node ffmpeg python@3.12
brew install --cask google-chrome          # skip if you have Chrome or Edge

# 2. the skill, in Antigravity's skills folder
git clone https://github.com/Amit-Gupta-Code/ai-free-video-generator.git ~/.gemini/config/skills/ai-antigravity-video-skill
cd ~/.gemini/config/skills/ai-antigravity-video-skill

# 3. setup (prints "All set"), then the self-test (prints "SELFTEST PASSED")
bash scripts/setup.sh
bash scripts/selftest.sh
```

`bash scripts/setup.sh --install` can install the missing tools with Homebrew for you.

### Linux

Ubuntu / Debian:

```bash
# 1. the tools
sudo apt install -y git ffmpeg python3 python3-venv
# a browser: Google Chrome (.deb from https://www.google.com/chrome/) works everywhere;
#   Debian can also use: sudo apt install -y chromium
#   (avoid the Ubuntu snap Chromium: its private /tmp keeps the renderer from talking to it)
# Node.js 22+: get it from https://nodejs.org/en/download or with nvm (apt's nodejs is often too old)

# 2. the skill, in Antigravity's skills folder
git clone https://github.com/Amit-Gupta-Code/ai-free-video-generator.git ~/.gemini/config/skills/ai-antigravity-video-skill
cd ~/.gemini/config/skills/ai-antigravity-video-skill

# 3. setup, then the self-test
bash scripts/setup.sh
bash scripts/selftest.sh
```

### Setup options

| Command | What it does |
|---|---|
| `bash scripts/setup.sh` | checks the tools, builds the Python environment, downloads the models. Safe to re-run. |
| `bash scripts/setup.sh --check` | only shows what is ready and what is missing (takes seconds, changes nothing) |
| `bash scripts/setup.sh --install` | also installs missing tools with winget (Windows) or Homebrew (macOS) |
| `bash scripts/setup.sh --rebuild` | deletes and rebuilds the Python environment (after a Python upgrade, or when it is broken) |
| `bash scripts/selftest.sh inside-out` | tests one style only. Inside Out is the quickest first test. |
| `bash scripts/selftest.sh --no-voice` | tests without the voice models (estimated timing) |

On Windows, put `scripts\gitbash.cmd` in front instead of `bash`, for example `scripts\gitbash.cmd scripts/setup.sh --check`.

This is what a finished setup looks like:

```
[1/6] Node.js 22 or newer: runs the renderer
  OK      node        v24.11.1
[2/6] ffmpeg + ffprobe: encode the video and audio
  OK      ffmpeg      7.1.1
[3/6] Chrome, Chromium or Edge: draws every frame (headless, in the background)
  OK      browser     C:\Program Files\Google\Chrome\Application\chrome.exe
[4/6] Python 3.10 or newer: the voice, word timing and sound
  OK      python      3.12.8 (py -3.12)
[5/6] Private Python env: numpy, scipy, kokoro-onnx, faster-whisper
  OK      env         ready (Python 3.12)
[6/6] Voice + word-timing models (free, local, downloaded once)
  OK      voice       Kokoro (C:\Users\you\.faceless-shorts\kokoro)
  OK      whisper     small.en

All set
```

Anything not ready is marked **MISSING**, with a `->` line underneath that says how to fix it.

---

## Use it in Antigravity

This section is about [Google Antigravity](https://antigravity.google). The skill works the same way in the
Antigravity IDE, the Antigravity App and the Antigravity CLI.

### 1. Put the skill where Antigravity looks

Antigravity loads a skill from any folder that contains a `SKILL.md`, if that folder sits in one of these places:

| Scope | Folder | Use it when |
|---|---|---|
| **Every workspace** (recommended) | `~/.gemini/config/skills/ai-antigravity-video-skill/`<br>Windows: `C:\Users\<you>\.gemini\config\skills\ai-antigravity-video-skill\` | you want videos from any project |
| **One project only** | `<your-project>/.agents/skills/ai-antigravity-video-skill/` | you want to share it with a team through that project's git repo |
| Older Antigravity IDE versions | `~/.gemini/antigravity/skills/ai-antigravity-video-skill/` | only if your version doesn't load skills from the folder above |

If you followed the install steps, it is already in the first folder. If you downloaded it somewhere else, the
installer copies it for you:

```bash
bash scripts/install_antigravity.sh                          # every workspace
bash scripts/install_antigravity.sh --workspace ~/my-project # one project
bash scripts/install_antigravity.sh --update                 # refresh an installed copy
```

Windows (PowerShell): `scripts\gitbash.cmd scripts/install_antigravity.sh`

Keep only **one** copy. Two folders with the same skill name confuse the agent. The installer warns you if it finds
an old copy in the legacy folder.

### 2. Check that Antigravity sees it

1. **Restart Antigravity**, or start a new conversation. In the Antigravity CLI, `/skills reload` works too.
2. Look for the skill:
   - **IDE:** open the **Customizations** menu. It lists the active skills.
   - **App and CLI:** type `/ai-antigravity-video-skill` in the message box. The CLI turns every skill into a slash command.
3. You don't have to call the skill by name. The agent sees every skill's description on each turn and opens this
   one by itself when you ask for a short video.

### 3. Let the agent run commands

The agent makes the video by running commands in Antigravity's terminal: setup, voice, timing, rendering. A render
takes from one to several minutes. Depending on your Antigravity permission settings, it asks before each command.
Approve them, or allow terminal commands to run automatically while you make videos.

**On Windows**, the agent's terminal is PowerShell. The skill tells the agent to run its scripts through
`scripts\gitbash.cmd` (Git Bash), not plain `bash` (WSL). If you ever see WSL start, or an error like `/bin/bash: not
found`, tell the agent: *"Use scripts\gitbash.cmd for the .sh scripts and scripts\py.cmd for Python."*

### 4. Make your first video

Open any workspace in Antigravity and ask in plain words. Some prompts to start with:

| Style | Try this prompt |
|---|---|
| Deep Dive 3D | *Make a Deep Dive 3D short: what happens if you crack your knuckles?* |
| Night File 3D | *Make a Night File short about the Mary Celeste.* |
| Inside Out | *Make an Inside Out short: what happens if you eat too much salt?* |
| Stick Story | *Make a Stick Story: what would you do if you got lost in a forest?* |
| Paper Atlas | *Make a Paper Atlas short about how the Great Wall of China was built.* |
| Tall Tale 3D | *Make a Tall Tale 3D short about a funny true story. You pick 3 ideas.* |
| Any | *Make a faceless short about volcanoes. Just go.* (the agent picks the style) |

### 5. What happens next

1. **Questions, in one message.** The agent asks only what it doesn't know: topic, length (default ~30 s), voice,
   voiceover mode, music and your end line or handle. Reply **"just go"** to use the defaults.
2. **The plan, on one screen.** You see the title, the full narration with its captions, the shot list and the
   sources for every fact. The agent asks **"Build it?"** and waits. Ask for changes here: this is the cheapest point
   to change anything.
3. **Build.** It creates the project in `~/faceless-shorts/<short-name>/`, records the voice, times every word,
   writes the shots, mixes the sound and renders.
4. **Quality check.** It looks at a contact sheet of the whole video, a frame every half second, before you see
   anything. It fixes problems and tells you what it caught.
5. **Delivery.** It opens the MP4 for you. You also get a cover frame, a title, a caption and 5-8 hashtags. Then you
   get one round of precise changes, and it re-renders only what changed.
6. **Optional: upload to YouTube.** Only when you ask. It uses Zapier and confirms the title, visibility and category
   first.

### 6. Tips for better videos

| You want | Say |
|---|---|
| A different voice | *"Use the af_heart voice"* (see [Voices](#voices)), or *"use a warm female voice"* |
| Your own voice | *"I'll record the voiceover myself."* You get the script, then send your recording. |
| No voice yet | *"Captions only."* Timing is estimated; record the voice later. |
| Different music | *"Use tension music"* · *"bounce music"* · *"no music"* · *"use my track audio/song.mp3"* · *"make the music quieter"* |
| A longer or shorter video | *"Make it 45 seconds."* |
| Ideas | *"Give me 3 ideas for a Deep Dive video and let me choose."* |
| A fix after delivery | *"Shot 4: the caption should say SEVEN YEARS"* · *"Speak a little slower"* · *"Swap the last two shots"* |

### 7. Update the skill

```bash
cd ~/.gemini/config/skills/ai-antigravity-video-skill
git pull
```

On Windows, run the same in PowerShell, with the path `"$HOME\.gemini\config\skills\ai-antigravity-video-skill"`.
Then restart Antigravity. Your video projects in `~/faceless-shorts/` are never touched by an update.

### Other AI agents

The skill is a standard `SKILL.md` folder, so it also works with other agents that load skills and can run terminal
commands. In Claude Code, for example, put it in `~/.claude/skills/ai-antigravity-video-skill/`. The install and
setup steps are the same.

---

## Make a video by hand (no agent)

You can run the whole pipeline yourself. `SKILL` means the skill folder. On Windows, run the `.sh` scripts with
`scripts\gitbash.cmd` and use `scripts\py.cmd` instead of `scripts/py`.

```bash
# 1. a new project from a style's example (renders straight away)
bash SKILL/scripts/new_video.sh --list                     # the styles
bash SKILL/scripts/new_video.sh inside-out salt-short      # → ~/faceless-shorts/salt-short/

# 2. edit script.json (the narration, one line per cut) and src/shots.js (one shot per line)
#    read SKILL/styles/<style>/STYLE.md first: it has the rules and the engine manual

# 3. voice and word timings
SKILL/scripts/py SKILL/scripts/voice.py ~/faceless-shorts/salt-short
SKILL/scripts/py SKILL/scripts/words.py ~/faceless-shorts/salt-short
#    your own recording instead:  words.py <project> --audio my-voice.m4a
#    captions only, no voice:     estimate.py <project>

# 4. inside the project folder
cd ~/faceless-shorts/salt-short
node tools/capture.mjs check                 # must say CHECK OK
node tools/capture.mjs cues                  # the sound cues
SKILL/scripts/py tools/mix.py .              # voice + music + sound effects → data/mix.wav
node tools/capture.mjs sheet review/all.jpg  # contact sheet: look at every frame
node tools/capture.mjs video renders/salt-short.mp4
```

More renderer commands (run `node tools/capture.mjs` alone for the full list):

| Command | What it does |
|---|---|
| `node tools/capture.mjs frames review/f "4.2,8.0"` | full-size pictures of those moments |
| `node tools/capture.mjs video out.mp4 10 15 --draft` | a quick low-quality render of seconds 10-15 |
| `node tools/capture.mjs preview` | plays the video in your browser (add `?t=12.3` to the URL to hold one frame) |

Useful settings in a project's `script.json`:

| Setting | Example | Meaning |
|---|---|---|
| `voice` / `speed` | `"af_heart"`, `1.05` | narrator voice and speed |
| `music` | `"bed"` · `"tension"` · `"bounce"` · `"none"` · `"audio/my-track.mp3"` | the music |
| `music_db` | `-4` | music quieter (negative) or louder (positive), in dB |
| `fps` | `24` | frame rate (default 30; 24 renders 20 % faster) |

---

## Voices

All voices are free and run locally (Kokoro). Run `scripts/py scripts/voice.py --list` to see them.

| Voice | Sound |
|---|---|
| `am_michael` | US male, steady explainer (default) |
| `am_puck` | US male, lively, playful |
| `am_fenrir` | US male, deeper |
| `am_onyx` | US male, low (Night File) |
| `af_heart` | US female, warm (best overall) |
| `af_bella` | US female, bright |
| `af_nicole` | US female, soft and close |
| `bm_george` | UK male, documentary (Paper Atlas) |
| `bm_fable` | UK male, storyteller |
| `bf_emma` | UK female, calm |

---

## Troubleshooting

Start with `bash scripts/setup.sh --check` (Windows: `scripts\gitbash.cmd scripts/setup.sh --check`). It shows what
is wrong and how to fix it.

| Problem | Fix |
|---|---|
| In PowerShell, `bash` starts WSL, or says WSL isn't installed | Use `scripts\gitbash.cmd` instead of `bash`. |
| `Git Bash was not found` | Install Git for Windows: `winget install -e --id Git.Git`, then open a new terminal. |
| `node`, `ffmpeg` or `python` not found right after installing them | Close the terminal and open a new one. Restart Antigravity too, so its terminals see the new tools. |
| `$'\r': command not found` | The scripts got Windows line endings. Clone the repo again (its `.gitattributes` prevents this), or run `sed -i 's/\r$//' scripts/*.sh scripts/py`. |
| `package install failed` in setup step 5 | Check the internet connection and re-run. If it keeps failing, install Python 3.12 and run `setup.sh --rebuild`. The last lines of the error are in `~/.faceless-shorts/setup.log`. |
| A model download fails | Re-run setup. It continues where it stopped. Some company networks block GitHub or Hugging Face downloads. |
| `no Chrome, Chromium or Edge found` | Install Google Chrome, or point to a browser: `export CHROME=/path/to/chrome` (PowerShell: `$env:CHROME="C:\path\to\chrome.exe"`). |
| 3D styles render very slowly, or the frames are black | The computer has no usable graphics card. Render with `SOFTWARE_GL=1 QS='&res=0.6&aa=0&shadow=1024' FPS=24 node tools/capture.mjs ...`. About 2 s per frame: start with the 2D styles to try things out. |
| The self-test says `the clip is silent` | Run `scripts/py scripts/voice.py --list`. If that fails, re-run setup. |
| A word sounds wrong | Write numbers and symbols the way they are said ("seven", "percent"), or try another voice or `speed`. |
| A video project already exists | `new_video.sh` never overwrites a project. Pick another name. |
| You need the disk space back | Delete `~/.faceless-shorts` (environment + voice model, ~0.8 GB) and the Whisper model folder `~/.cache/huggingface/hub/models--Systran--faster-whisper-small.en` (~0.5 GB). Run setup again to get them back. |

---

## Folders and files

```
ai-antigravity-video-skill/          the skill (this repository)
├── SKILL.md                         instructions for the AI agent
├── README.md                        this guide
├── setup-windows.cmd                Windows: double-click to set everything up
├── scripts/
│   ├── setup.sh                     one-time setup (--check · --install · --rebuild)
│   ├── selftest.sh                  proves the pipeline works (all styles or the ones you name)
│   ├── new_video.sh                 starts a new video project from a style's example
│   ├── install_antigravity.sh       copies the skill to Antigravity's skills folder
│   ├── voice.py · words.py · estimate.py    voice, word timing, estimated timing
│   ├── py · py.cmd                  run Python from the private environment (bash · Windows)
│   ├── gitbash.cmd                  Windows: run a .sh script in Git Bash (not WSL)
│   └── _common.sh                   shared helpers for the scripts
└── styles/<style>/
    ├── style-sheet.png              the look in one image
    ├── STYLE.md                     the rules + the engine manual
    └── example/                     a complete video project that renders as it is

~/.faceless-shorts/                  private Python environment + voice model (made by setup.sh)
~/faceless-shorts/<short-name>/      your video projects
    ├── script.json                  the narration, captions and settings
    ├── src/shots.js                 the shots
    ├── review/                      contact sheets and frames for checking
    └── renders/                     the finished MP4s
```

---

## Licenses

The code, stories, drawings and sounds are original and free to use in your videos. Inter font: SIL Open Font
License 1.1. Downloaded on first use: Kokoro-82M (Apache-2.0) via kokoro-onnx (MIT), faster-whisper and Whisper
small.en (MIT), numpy, scipy. three.js (MIT) is in `styles/*/example/vendor/`.
