#!/usr/bin/env bash
#
# extract-frames.sh — Extract a ScrollFilm frame sequence from a video using ffmpeg.
#
# The frame-sequence technique draws one pre-extracted image per scroll position onto a <canvas>.
# It's smoother than seeking a <video> (especially on iOS/Safari, which throttles currentTime).
#
# Usage:
#   ./extract-frames.sh <input-video> [output-dir] [fps]
#
# Examples:
#   ./extract-frames.sh hero.mp4
#   ./extract-frames.sh hero.mp4 public/frames 30
#
# Defaults: output-dir = ./frames , fps = source fps (every frame)
#
# Output: zero-padded JPGs (0001.jpg, 0002.jpg, ...) at quality -q:v 3.
# JPG (not webp) is used on purpose: many ffmpeg builds lack libwebp, and JPG is universally fast
# to decode in the browser. The 4-digit zero-padding keeps frames in lexical = numeric order, which
# is what the frameUrl(i) helper in the reference code expects.
#
# After extraction the script prints the exact frame count — plug it into `frameCount` (React) or
# the FRAME_COUNT constant (vanilla) in the reference implementation.

set -euo pipefail

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Error: ffmpeg is not installed. Install it first (e.g. 'brew install ffmpeg')." >&2
  exit 1
fi

INPUT="${1:-}"
OUTDIR="${2:-frames}"
FPS="${3:-}"

if [[ -z "$INPUT" ]]; then
  echo "Usage: $0 <input-video> [output-dir] [fps]" >&2
  exit 1
fi

if [[ ! -f "$INPUT" ]]; then
  echo "Error: input video not found: $INPUT" >&2
  exit 1
fi

mkdir -p "$OUTDIR"

echo "Extracting frames from '$INPUT' → '$OUTDIR/' ..."

# Build the -vf filter only when an explicit fps was requested. With no fps, every source frame is
# exported, which gives the smoothest possible scrub (at the cost of more files).
if [[ -n "$FPS" ]]; then
  ffmpeg -hide_banner -loglevel warning -i "$INPUT" -vf "fps=${FPS}" -q:v 3 "$OUTDIR/%04d.jpg"
else
  ffmpeg -hide_banner -loglevel warning -i "$INPUT" -q:v 3 "$OUTDIR/%04d.jpg"
fi

COUNT=$(find "$OUTDIR" -maxdepth 1 -name '*.jpg' | wc -l | tr -d ' ')

echo ""
echo "Done. Extracted ${COUNT} frames to '${OUTDIR}/'."
echo ""
echo "Next steps:"
echo "  1. Host the frames where the page can fetch them (e.g. public/frames/ in Next.js)."
echo "  2. Set the frame count in your code:"
echo "       React:   frameCount={${COUNT}}"
echo "       Vanilla: const FRAME_COUNT = ${COUNT};"
echo "  3. Point frameUrl(i) at the frames, e.g.:"
echo "       (i) => \`/frames/\${String(i + 1).padStart(4, '0')}.jpg\`"
echo ""
echo "  Note: frames are 1-indexed on disk (0001.jpg) but code is usually 0-indexed (i = 0..N-1),"
echo "  so the helper adds 1 and pads to 4 digits. Keep that offset consistent."
