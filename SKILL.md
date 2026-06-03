---
name: scrollfilm
description: >-
  Build a scroll-driven video landing page — the "ScrollFilm" effect where a video (or image
  sequence) scrubs frame-by-frame as the user scrolls, Apple-product-page style. Generates the
  complete pattern: scrubbing engine, loading overlay, text sections with fade + parallax,
  side navigation dots, progress bar and sticky navbar. Use this skill whenever the user mentions
  "ScrollFilm", "scroll video", "scroll scrubbing", "scrubbing", "scroll-driven video", a video
  that plays/scrubs as you scroll, an Apple-style scroll animation, a cinematic scroll hero, or
  wants a landing page where scrolling drives a video timeline — even if they don't say the exact
  word "ScrollFilm". Works for both vanilla HTML/CSS/JS and React/Next.js projects.
---

# ScrollFilm — Scroll-Driven Video Landing Pages

ScrollFilm is the effect where **scrolling drives a video timeline**: as the user scrolls down, a
full-screen video advances frame by frame; scrolling up rewinds it. Apple popularized it on its
product pages (iPhone, MacBook Pro). The technical name is *scroll scrubbing* or *scroll-driven
video*.

Your job with this skill is to generate a **production-grade, complete** ScrollFilm — not a toy
demo. The full pattern has eight pieces, all working together. Build all of them unless the user
explicitly asks for just the core effect.

## The anatomy of a complete ScrollFilm

These eight pieces are what make it feel premium instead of janky. Each exists for a reason:

1. **Scroll container** — a tall element (e.g. `height: 500vh`) that gives the page room to scroll.
   The taller it is, the slower and smoother the scrub. This is the single most important knob for
   "feel": too short and the video flies by, too tall and it drags.
2. **Sticky stage** — a `position: sticky; top: 0; height: 100vh` wrapper that pins the video to the
   viewport while the tall container scrolls past behind it. This is what keeps the video on screen.
3. **Scrubbing engine** — maps scroll progress (0→1) onto the video. Either
   `video.currentTime = progress * duration` (video technique) or drawing the matching frame onto a
   `<canvas>` (frame-sequence technique). See "Choosing the technique" below.
4. **Loading overlay** — a cover with an animated progress bar shown until the media is ready.
   Without it, users see a blank or half-loaded video and scroll into nothing. The bar animates
   smoothly to ~90% on a timer, then jumps to 100% the instant the media reports ready, then fades.
   This *perceived performance* trick matters as much as real load time.
5. **Text sections** — overlays that fade in and out (with a subtle parallax `translateY`) at
   specific scroll-progress ranges, rendered **on top of** the video. Each section declares a
   `start`/`end` in 0–1 progress space.
6. **Left/right alternation** — sections alternate sides (and the subject of the video usually sits
   on the opposite side) so text never covers the focal point. A legibility scrim/gradient behind
   text keeps it readable over bright footage.
7. **Navigation dots** — a vertical row of dots; the active one is highlighted by progress, and
   clicking scrolls smoothly to that section's midpoint.
8. **Progress bar + navbar** — a thin progress bar (bottom) reflecting scroll, and a fixed navbar
   with a blur/gradient so it stays legible over the film.

## Workflow

1. **Detect the stack.** Look for `package.json` with `react`/`next` → React/Next.js. Otherwise
   assume vanilla HTML/CSS/JS. If unsure, ask the user one short question.
2. **Get the media.** The user gives a `.mp4`. If they only describe it, ask for the file or a path.
3. **Choose the technique** (video vs. frame sequence) — see below.
4. **If frame sequence:** run `scripts/extract-frames.sh` to extract JPGs with ffmpeg.
5. **Read the matching reference file** for the full, copy-pasteable implementation:
   - Vanilla → `references/vanilla.md`
   - React/Next.js → `references/react-nextjs.md`
   Each reference contains BOTH techniques (video and frames). Read only the section you need.
6. **Adapt content** — replace colors, fonts, section copy, number of sections, and the navbar to
   match the user's brand. Keep the engine intact.
7. **Verify** — run the dev server and confirm: media loads behind the overlay, scrubbing tracks
   the scroll in both directions, sections fade at the right points, dots navigate, nothing covers
   the subject on mobile.

## Choosing the technique

Both are in the reference files. Pick deliberately — this is the main architectural decision.

| | **Video scrubbing** (`video.currentTime`) | **Frame sequence** (canvas + JPGs) |
|---|---|---|
| **How** | One `.mp4`, seek its timeline on scroll | Extract N frames, draw the matching one on a `<canvas>` |
| **Setup** | Drop in the video, done | Run ffmpeg to extract frames, host them |
| **Smoothness** | Good on desktop; **mobile Safari/iOS throttles `currentTime` seeking** and can stutter | Buttery on all devices — drawing an image is cheap and deterministic |
| **Page weight** | One file, but the whole video downloads | Many small JPGs, loaded progressively in batches |
| **Best for** | Quick builds, desktop-first, short clips (≤8s) | Maximum fluidity, mobile-critical, the true "Apple" feel |

**Default recommendation:** if the user cares about mobile or wants it to feel flawless, use the
**frame sequence**. If they want the fastest path and it's desktop-first, use **video scrubbing**.
When in doubt, say which you're picking and why in one sentence, then proceed.

## Things that will bite you (hard-won gotchas)

- **iOS/Safari video seeking is throttled.** This is the #1 reason ScrollFilms feel broken on phones.
  If the target is mobile, prefer the frame sequence. For video, set `muted`, `playsInline`,
  `preload="auto"` and a `poster` so something shows before metadata loads.
- **Throttle scroll with `requestAnimationFrame`.** Never seek the video on every raw `scroll`
  event — coalesce with rAF, or the main thread chokes. The references do this.
- **Don't gate the whole thing on full load.** Detect readiness with `readyState >= 1`
  (metadata/duration known) plus a polling fallback, not `canplaythrough`, which may never fire.
- **`prefers-reduced-motion`.** Respect it: render a static first frame (or the poster) and skip the
  scrub for users who opt out. The React frame reference shows this.
- **ffmpeg without libwebp** → export JPG (`-q:v 3`), not webp. The script handles this.
- **Building over a running dev server can corrupt the build cache** (e.g. Next's `.next`), serving
  unstyled pages. Stop the dev server before a production build.
- **Tune `500vh` to the clip.** Longer clips or more sections want a taller container. It's the
  first thing to adjust if the scrub feels too fast or too slow.

## Distribution

This skill is meant to be shared with a community. Keep the engine generic and brand-agnostic so
anyone can drop in their own video, colors and copy. The reference implementations are derived from
two real production landing pages (one video-based, one frame-based), so they're battle-tested, not
theoretical.
