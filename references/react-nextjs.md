# ScrollFilm — React / Next.js implementation

Two complete, copy-pasteable components, derived from real production landing pages. Both render the
full pattern (scrub + loading overlay + sections + dots + progress bar). Pick the one matching the
technique you chose in SKILL.md. Adapt colors, copy and sections to the user's brand; keep the
engine intact.

Both are Client Components (`'use client'`). In Next.js App Router, put them under `app/` and render
from a `page.tsx`. No external deps for the video version; the frame version optionally uses GSAP
but a no-dependency variant is included too.

## Table of contents
- [Shared helpers](#shared-helpers)
- [Section data model](#section-data-model)
- [Technique A — Video scrubbing](#technique-a--video-scrubbing)
- [Technique B — Frame sequence (canvas)](#technique-b--frame-sequence-canvas)
- [Wiring it into a page](#wiring-it-into-a-page)

---

## Shared helpers

Both techniques use these. Put them at the top of the component file (or a `lib/scrollfilm.ts`).

```ts
export function clamp(v: number, min: number, max: number) {
  return Math.min(Math.max(v, min), max);
}

// Opacity for a section active between `start` and `end` (in 0..1 progress space),
// fading in/out over `fade` of progress at each edge.
export function sectionOpacity(start: number, end: number, progress: number, fade = 0.04): number {
  if (progress <= start || progress >= end) return 0;
  const inPct = start + fade;
  const outPct = end - fade;
  if (progress < inPct) return (progress - start) / fade;
  if (progress > outPct) return (end - progress) / fade;
  return 1;
}

// Subtle parallax: how far (px) to translate the section as progress moves through its range.
export function sectionY(start: number, end: number, progress: number, range = 40): number {
  const mid = (start + end) / 2;
  return ((progress - mid) / (end - start)) * range;
}
```

## Section data model

A section is content shown over the film during a scroll-progress window. `side` keeps text off the
video's subject.

```tsx
import type { ReactNode } from 'react';

export type Side = 'left' | 'right' | 'center' | 'full';

export interface Section {
  id: string;
  side: Side;
  start: number; // 0..1 progress where it begins appearing
  end: number;   // 0..1 progress where it's gone
  content: ReactNode;
}

// Example — tune ranges so sections don't overlap awkwardly; leave small gaps for clean handoffs.
const SECTIONS: Section[] = [
  { id: 'hero',  side: 'left',  start: -0.04, end: 0.24, content: <h1 className="text-6xl font-bold text-white">Your headline.</h1> },
  { id: 'two',   side: 'right', start: 0.30,  end: 0.54, content: <h2 className="text-5xl text-white">Second beat.</h2> },
  { id: 'cta',   side: 'left',  start: 0.78,  end: 1.0,  content: <h2 className="text-5xl text-white">Ready?</h2> },
];
```

---

## Technique A — Video scrubbing

One `.mp4`, seeked on scroll. Best for desktop-first/quick builds. No dependencies.

```tsx
'use client';

import { useEffect, useRef, useState, useCallback } from 'react';
import { clamp, sectionOpacity, sectionY, type Section } from '@/lib/scrollfilm';

interface ScrollFilmVideoProps {
  src: string;            // e.g. "/hero.mp4"
  poster?: string;        // shown before metadata loads — important on iOS
  sections: Section[];
  bg?: string;            // background color of container + overlay, e.g. "#0D3035"
  accent?: string;        // dots / progress / loading bar color, e.g. "#4AABCA"
  scrollVh?: number;      // height of the scroll container in vh; taller = slower scrub (default 500)
}

export function ScrollFilmVideo({
  src, poster, sections, bg = '#0a0a0a', accent = '#4AABCA', scrollVh = 500,
}: ScrollFilmVideoProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const videoRef = useRef<HTMLVideoElement>(null);
  const rafRef = useRef<number>(0);

  const [progress, setProgress] = useState(0);
  const [videoReady, setVideoReady] = useState(false);
  const [loadPct, setLoadPct] = useState(0);
  const [overlayVisible, setOverlayVisible] = useState(true);

  // scroll → scrub. Coalesce scroll events with rAF so we never seek more than once per frame.
  const updateProgress = useCallback(() => {
    const container = containerRef.current;
    if (!container) return;
    const maxScroll = container.offsetHeight - window.innerHeight;
    const p = clamp(window.scrollY / maxScroll, 0, 1);
    setProgress(p);
    const video = videoRef.current;
    if (video && video.readyState >= 1 && video.duration) {
      video.currentTime = p * video.duration;
    }
  }, []);

  useEffect(() => {
    const onScroll = () => {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = requestAnimationFrame(updateProgress);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    updateProgress();
    return () => {
      window.removeEventListener('scroll', onScroll);
      cancelAnimationFrame(rafRef.current);
    };
  }, [updateProgress]);

  // readiness — readyState>=1 means duration is known. Listen to several events AND poll, because
  // on some browsers a single event may never fire.
  useEffect(() => {
    const video = videoRef.current;
    if (!video) return;
    const markReady = () => { if (video.readyState >= 1) setVideoReady(true); };
    video.addEventListener('loadedmetadata', markReady);
    video.addEventListener('canplay', markReady);
    video.addEventListener('canplaythrough', markReady);
    const poll = setInterval(() => {
      if (video.readyState >= 1) { setVideoReady(true); clearInterval(poll); }
    }, 200);
    if (video.readyState >= 1) setVideoReady(true);
    return () => {
      video.removeEventListener('loadedmetadata', markReady);
      video.removeEventListener('canplay', markReady);
      video.removeEventListener('canplaythrough', markReady);
      clearInterval(poll);
    };
  }, []);

  // loading bar: ease to 90% on a timer (perceived progress), then jump to 100% when ready & fade.
  useEffect(() => {
    let raf: number;
    let start: number | null = null;
    const DURATION = 1200;
    const tick = (ts: number) => {
      if (!start) start = ts;
      const pct = Math.min(((ts - start) / DURATION) * 90, 90);
      setLoadPct(Math.round(pct));
      if (pct < 90) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, []);

  useEffect(() => {
    if (!videoReady) return;
    setLoadPct(100);
    const t = setTimeout(() => setOverlayVisible(false), 500);
    return () => clearTimeout(t);
  }, [videoReady]);

  return (
    <div ref={containerRef} style={{ height: `${scrollVh}vh`, background: bg }}>
      <div className="sticky top-0 h-screen overflow-hidden">
        <video
          ref={videoRef} muted playsInline preload="auto" poster={poster}
          className="absolute inset-0 h-full w-full object-cover"
        >
          <source src={src} type="video/mp4" />
        </video>

        {/* Loading overlay */}
        {overlayVisible && (
          <div
            className="absolute inset-0 z-10 flex flex-col items-center justify-center gap-4 transition-opacity duration-500"
            style={{ background: bg, opacity: videoReady ? 0 : 1, pointerEvents: videoReady ? 'none' : 'auto' }}
          >
            <div className="w-48 h-0.5 rounded-full overflow-hidden" style={{ background: 'rgba(255,255,255,0.1)' }}>
              <div className="h-full rounded-full transition-[width] duration-200" style={{ width: `${loadPct}%`, background: accent }} />
            </div>
            <p className="text-[11px] tracking-[2px] uppercase" style={{ color: `${accent}66` }}>Loading</p>
          </div>
        )}

        {/* Sections */}
        {sections.map((s) => {
          const opacity = sectionOpacity(s.start, s.end, progress);
          const y = sectionY(s.start, s.end, progress);
          return (
            <div
              key={s.id}
              className={`absolute inset-0 flex items-center pointer-events-none ${
                s.side === 'left' ? 'justify-start px-8 md:px-16'
                : s.side === 'right' ? 'justify-end px-8 md:px-16'
                : s.side === 'full' ? '' : 'justify-center px-6'
              }`}
              style={{ opacity, transform: `translateY(${y}px)`, transition: 'opacity 0.1s linear', pointerEvents: opacity > 0.5 ? 'auto' : 'none' }}
            >
              {s.content}
            </div>
          );
        })}

        {/* Progress bar */}
        <div className="absolute bottom-0 left-0 right-0 h-px" style={{ background: 'rgba(255,255,255,0.05)' }}>
          <div className="h-full transition-all duration-75" style={{ width: `${progress * 100}%`, background: `${accent}80` }} />
        </div>

        {/* Navigation dots */}
        <div className="absolute right-6 top-1/2 -translate-y-1/2 flex flex-col gap-2 z-20">
          {sections.map((s, i) => {
            const mid = (s.start + s.end) / 2;
            const active = Math.abs(progress - mid) < (s.end - s.start) / 2;
            return (
              <button
                key={s.id}
                onClick={() => {
                  const container = containerRef.current;
                  if (!container) return;
                  const maxScroll = container.offsetHeight - window.innerHeight;
                  window.scrollTo({ top: mid * maxScroll, behavior: 'smooth' });
                }}
                className="transition-all duration-300 rounded-full cursor-pointer"
                style={{
                  width: active ? 8 : 4, height: active ? 8 : 4,
                  background: active ? accent : 'rgba(255,255,255,0.25)',
                  boxShadow: active ? `0 0 8px ${accent}` : 'none',
                }}
                aria-label={`Go to section ${i + 1}`}
              />
            );
          })}
        </div>
      </div>
    </div>
  );
}
```

---

## Technique B — Frame sequence (canvas)

Draws a pre-extracted JPG per scroll position. Smoothest on all devices, especially mobile. Extract
frames first with `scripts/extract-frames.sh`. This variant uses **no dependencies** (native scroll
+ rAF) and includes progressive batch loading, a nearest-loaded-frame fallback, and
`prefers-reduced-motion` support.

```tsx
'use client';

import { useEffect, useRef, useState, useCallback } from 'react';
import { clamp, sectionOpacity, sectionY, type Section } from '@/lib/scrollfilm';

interface ScrollFilmFramesProps {
  frameCount: number;                 // total frames (printed by extract-frames.sh)
  frameUrl: (i: number) => string;    // 0-indexed → URL, e.g. (i) => `/frames/${String(i+1).padStart(4,'0')}.jpg`
  sections: Section[];
  bg?: string;
  accent?: string;
  scrollVh?: number;
}

export function ScrollFilmFrames({
  frameCount, frameUrl, sections, bg = '#0a0a0a', accent = '#4AABCA', scrollVh = 500,
}: ScrollFilmFramesProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const imagesRef = useRef<HTMLImageElement[]>([]);
  const lastDrawnRef = useRef<number>(-1);
  const rafRef = useRef<number>(0);

  const [progress, setProgress] = useState(0);
  const [ready, setReady] = useState(false);
  const [loadPct, setLoadPct] = useState(0);
  const [overlayVisible, setOverlayVisible] = useState(true);
  const [reduced, setReduced] = useState(false);

  useEffect(() => {
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    const update = () => setReduced(mq.matches);
    update();
    mq.addEventListener?.('change', update);
    return () => mq.removeEventListener?.('change', update);
  }, []);

  // progressive frame loading: first batch eagerly (sizes the canvas + shows frame 0), rest in
  // throttled batches so we don't saturate the network.
  useEffect(() => {
    let cancelled = false;
    const images: HTMLImageElement[] = new Array(frameCount);
    imagesRef.current = images;

    const onFirstReady = (img: HTMLImageElement) => {
      if (cancelled) return;
      const canvas = canvasRef.current;
      if (canvas && img.naturalWidth && img.naturalHeight) {
        canvas.width = img.naturalWidth;
        canvas.height = img.naturalHeight;
        canvas.getContext('2d')?.drawImage(img, 0, 0);
        lastDrawnRef.current = 0;
      }
      setReady(true);
    };

    const loadOne = (i: number) => {
      const img = new window.Image();
      img.decoding = 'async';
      if (i === 0) img.onload = () => onFirstReady(img);
      img.src = frameUrl(i);
      images[i] = img;
    };

    const INITIAL = Math.min(24, frameCount);
    for (let i = 0; i < INITIAL; i++) loadOne(i);

    const BATCH = 24;
    let cursor = INITIAL;
    let timer: ReturnType<typeof setTimeout> | null = null;
    const loadNext = () => {
      if (cancelled) return;
      const end = Math.min(frameCount, cursor + BATCH);
      for (let i = cursor; i < end; i++) loadOne(i);
      cursor = end;
      if (cursor < frameCount) timer = setTimeout(loadNext, 70);
    };
    timer = setTimeout(loadNext, 180);

    return () => { cancelled = true; if (timer) clearTimeout(timer); };
  }, [frameCount, frameUrl]);

  // draw a frame, falling back to the nearest already-loaded one so scrubbing never stalls.
  const drawFrame = useCallback((index: number) => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const isLoaded = (i: number) => {
      const img = imagesRef.current[i];
      return !!img && img.complete && img.naturalWidth > 0;
    };
    let useIdx = index;
    if (!isLoaded(useIdx)) {
      let found = -1;
      for (let d = 1; d < frameCount; d++) {
        if (useIdx - d >= 0 && isLoaded(useIdx - d)) { found = useIdx - d; break; }
        if (useIdx + d < frameCount && isLoaded(useIdx + d)) { found = useIdx + d; break; }
      }
      if (found === -1) return;
      useIdx = found;
    }
    if (lastDrawnRef.current === useIdx) return;
    const img = imagesRef.current[useIdx];
    const ctx = canvas.getContext('2d');
    if (!ctx || !img) return;
    ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
    lastDrawnRef.current = useIdx;
  }, [frameCount]);

  const updateProgress = useCallback(() => {
    const container = containerRef.current;
    if (!container) return;
    const maxScroll = container.offsetHeight - window.innerHeight;
    const p = clamp(window.scrollY / maxScroll, 0, 1);
    setProgress(p);
    if (!reduced) drawFrame(Math.min(frameCount - 1, Math.floor(p * frameCount)));
  }, [drawFrame, frameCount, reduced]);

  useEffect(() => {
    const onScroll = () => {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = requestAnimationFrame(updateProgress);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    updateProgress();
    return () => {
      window.removeEventListener('scroll', onScroll);
      cancelAnimationFrame(rafRef.current);
    };
  }, [updateProgress]);

  // loading bar
  useEffect(() => {
    let raf: number; let start: number | null = null;
    const tick = (ts: number) => {
      if (!start) start = ts;
      const pct = Math.min(((ts - start) / 1200) * 90, 90);
      setLoadPct(Math.round(pct));
      if (pct < 90) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, []);

  useEffect(() => {
    if (!ready) return;
    setLoadPct(100);
    const t = setTimeout(() => setOverlayVisible(false), 500);
    return () => clearTimeout(t);
  }, [ready]);

  return (
    <div ref={containerRef} style={{ height: `${scrollVh}vh`, background: bg }}>
      <div className="sticky top-0 h-screen overflow-hidden">
        <canvas ref={canvasRef} className="absolute inset-0 h-full w-full object-cover" aria-hidden />

        {/* legibility scrim — keeps text readable over bright footage */}
        <div className="absolute inset-0 pointer-events-none" style={{
          background: 'linear-gradient(to right, rgba(0,0,0,0.6) 0%, rgba(0,0,0,0.2) 35%, transparent 60%)',
        }} />

        {overlayVisible && (
          <div className="absolute inset-0 z-10 flex flex-col items-center justify-center gap-4 transition-opacity duration-500"
            style={{ background: bg, opacity: ready ? 0 : 1, pointerEvents: ready ? 'none' : 'auto' }}>
            <div className="w-48 h-0.5 rounded-full overflow-hidden" style={{ background: 'rgba(255,255,255,0.1)' }}>
              <div className="h-full rounded-full transition-[width] duration-200" style={{ width: `${loadPct}%`, background: accent }} />
            </div>
            <p className="text-[11px] tracking-[2px] uppercase" style={{ color: `${accent}66` }}>Loading</p>
          </div>
        )}

        {sections.map((s) => {
          const opacity = sectionOpacity(s.start, s.end, progress);
          const y = sectionY(s.start, s.end, progress);
          return (
            <div key={s.id}
              className={`absolute inset-0 flex items-center pointer-events-none ${
                s.side === 'left' ? 'justify-start px-8 md:px-16'
                : s.side === 'right' ? 'justify-end px-8 md:px-16'
                : s.side === 'full' ? '' : 'justify-center px-6'
              }`}
              style={{ opacity, transform: `translateY(${y}px)`, transition: 'opacity 0.1s linear', pointerEvents: opacity > 0.5 ? 'auto' : 'none' }}>
              {s.content}
            </div>
          );
        })}

        <div className="absolute bottom-0 left-0 right-0 h-px" style={{ background: 'rgba(255,255,255,0.05)' }}>
          <div className="h-full transition-all duration-75" style={{ width: `${progress * 100}%`, background: `${accent}80` }} />
        </div>

        <div className="absolute right-6 top-1/2 -translate-y-1/2 flex flex-col gap-2 z-20">
          {sections.map((s, i) => {
            const mid = (s.start + s.end) / 2;
            const active = Math.abs(progress - mid) < (s.end - s.start) / 2;
            return (
              <button key={s.id}
                onClick={() => {
                  const container = containerRef.current;
                  if (!container) return;
                  const maxScroll = container.offsetHeight - window.innerHeight;
                  window.scrollTo({ top: mid * maxScroll, behavior: 'smooth' });
                }}
                className="transition-all duration-300 rounded-full cursor-pointer"
                style={{ width: active ? 8 : 4, height: active ? 8 : 4, background: active ? accent : 'rgba(255,255,255,0.25)', boxShadow: active ? `0 0 8px ${accent}` : 'none' }}
                aria-label={`Go to section ${i + 1}`} />
            );
          })}
        </div>
      </div>
    </div>
  );
}
```

> **GSAP variant:** the original production frame component used GSAP `ScrollTrigger` with
> `scrub: 0.5` for inertial smoothing and `gsap.timeline()` for the text fade/blur. The native
> version above is dependency-free and works well; reach for GSAP only if you want the extra
> inertia/easing or are already using it. The scrub math (`progress → frame index`) is identical.

---

## Wiring it into a page

```tsx
// app/page.tsx
import { ScrollFilmVideo } from './ScrollFilmVideo'; // or ScrollFilmFrames
import type { Section } from '@/lib/scrollfilm';

const sections: Section[] = [/* ...as in the section data model above... */];

export default function Page() {
  return (
    <ScrollFilmVideo
      src="/hero.mp4"
      poster="/poster.jpg"
      sections={sections}
      bg="#0D3035"
      accent="#4AABCA"
      scrollVh={500}
    />
  );
  // Frames: <ScrollFilmFrames frameCount={242} frameUrl={(i) => `/frames/${String(i+1).padStart(4,'0')}.jpg`} ... />
}
```

Add a fixed navbar above and a footer below as plain elements — they're not part of the engine. Give
the navbar a `bg-gradient-to-b from-black/60 to-transparent` (or blur) so it stays legible over the
film.
