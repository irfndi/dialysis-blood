#!/usr/bin/env python3
"""Render captured terminal text as a self-contained SVG screenshot."""
import sys, html

src, out, title = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(src, encoding="utf-8").read().rstrip("\n")
lines = text.split("\n")
cols = max(60, max((len(l) for l in lines), default=60))
rows = max(8, len(lines))
char_w, line_h, pad_x, pad_y, chrome = 8.4, 20, 22, 18, 38
width = int(pad_x * 2 + cols * char_w)
height = int(chrome + pad_y * 2 + rows * line_h)
esc = lambda s: html.escape(s.rstrip(), quote=False)
body = []
y = chrome + pad_y + 14
for line in lines:
    if line.strip():
        body.append(f'<text x="{pad_x}" y="{y}" xml:space="preserve">{esc(line)}</text>')
    y += line_h
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" font-family="ui-monospace, SFMono-Regular, Menlo, Consolas, 'Liberation Mono', monospace" font-size="14">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#0f172a"/>
      <stop offset="1" stop-color="#0b1220"/>
    </linearGradient>
    <filter id="shadow" x="-10%" y="-10%" width="120%" height="130%">
      <feDropShadow dx="0" dy="10" stdDeviation="16" flood-color="#000" flood-opacity="0.45"/>
    </filter>
  </defs>
  <rect x="8" y="8" width="{width-16}" height="{height-16}" rx="14" fill="url(#bg)" stroke="#1e293b" filter="url(#shadow)"/>
  <rect x="8" y="8" width="{width-16}" height="{chrome}" rx="14" fill="#111c33"/>
  <rect x="8" y="{8+chrome-14}" width="{width-16}" height="14" fill="#111c33"/>
  <circle cx="30" cy="{8+chrome/2}" r="6" fill="#ff5f57"/>
  <circle cx="50" cy="{8+chrome/2}" r="6" fill="#febc2e"/>
  <circle cx="70" cy="{8+chrome/2}" r="6" fill="#28c840"/>
  <text x="{width/2}" y="{8+chrome/2+4}" text-anchor="middle" fill="#94a3b8" font-size="12">{html.escape(title)}</text>
  <g fill="#dbeafe">
    {''.join(body)}
  </g>
</svg>
'''
open(out, "w", encoding="utf-8").write(svg)
print(f"wrote {out} ({width}x{height})")
