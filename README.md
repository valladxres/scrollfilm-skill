# 🎬 ScrollFilm — Claude Code Skill

> Build Apple-style **scroll-driven video** landing pages with Claude, in one prompt.

ScrollFilm is the effect where **scrolling drives a video timeline**: as the user scrolls down, a
full-screen video advances frame by frame; scrolling up rewinds it. Apple popularized it on its
product pages (iPhone, MacBook Pro). The technical name is *scroll scrubbing*.

This is a [Claude Code](https://claude.com/claude-code) skill. Once installed, just ask Claude:

> "Make me a ScrollFilm with this video"

…and it generates the **complete, production-grade pattern** — not a toy demo.

## ✨ What it generates

The full pattern, with every piece that makes it feel premium:

- **Scrubbing engine** — scroll progress mapped onto the video timeline
- **Loading overlay** with an animated progress bar (perceived-performance trick)
- **Text sections** that fade in/out with subtle parallax as you scroll
- **Left/right alternation** so text never covers the video's subject
- **Navigation dots** with click-to-scroll
- **Progress bar** + sticky **navbar**

## 🧰 Works with your stack & your media

| | |
|---|---|
| **Stacks** | Vanilla HTML/CSS/JS **and** React/Next.js |
| **Techniques** | Video scrubbing (`video.currentTime`) **and** frame sequence (canvas + JPGs) — the skill picks the right one, or you choose |
| **Includes** | An `ffmpeg` script to extract frames from any `.mp4` |

The skill explains the trade-off (video = quick & desktop-first; frames = buttery smooth, great on
mobile/iOS) and picks accordingly.

## 📦 Install

```bash
npx skills add valladxres/scrollfilm-skill
```

Or download the latest `.skill` from [Releases](../../releases) and install it in Claude Code.

## 🚀 Use

After installing, just describe what you want:

```
Make me a ScrollFilm with hero.mp4 — navy background, gold accent,
three text sections: a headline, a feature, and a CTA.
```

Claude reads the skill, picks video vs. frames, and writes the full page adapted to your brand.

## 📁 What's inside

```
scrollfilm-skill/
├── SKILL.md                  # the skill: technique decision + pattern anatomy + gotchas
├── references/
│   ├── vanilla.md            # complete HTML/CSS/JS (video + frames)
│   └── react-nextjs.md       # complete React/Next.js (video + frames)
└── scripts/
    └── extract-frames.sh     # ffmpeg → frame sequence
```

## 🧪 Battle-tested

The reference implementations are derived from two real production landing pages — one video-based,
one frame-based — so the code is proven, not theoretical. It even bakes in the hard-won gotchas
(iOS throttles video seeking → prefer frames on mobile; `requestAnimationFrame` throttling;
`readyState`-based readiness; `prefers-reduced-motion`; ffmpeg JPG export).

## 📜 License

MIT © Aaron Valladares

---

Made by [@valladxres](https://github.com/valladxres) · Built with [Claude Code](https://claude.com/claude-code)
