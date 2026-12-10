"""Before/after option cards as 2x PNGs (the visual-options skill). Python 3.9 standard library plus Chromium or Chrome.

One page per option: today on the left in red, the option on the right in green. Each side has a headline, one SVG
drawing on a 540 x 250 canvas, one big number, and a caption. See SKILL.md for a full example."""
import base64
import shutil
import subprocess
import tempfile
from html import escape
from pathlib import Path
from urllib.request import Request, urlopen

RED, GREEN, BLUE, AMBER = "#E5484D", "#3FB950", "#3987E5", "#C98500"
INK, SUB, MUTE, CARD, LINE, PAGE = "#ffffff", "#C3C2B7", "#8A897F", "#232321", "#3A3A36", "#1a1a19"
W = 1280
FONTS = Path.home() / ".cache/visual-options"
FONT_URL = "https://cdn.jsdelivr.net/fontsource/fonts/inter@latest/latin-{}-normal.woff2"
BROWSERS = ("chromium", "chromium-browser", "google-chrome", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
DEFS = "<defs>" + "".join(
    f'<marker id="a{c[1:]}" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto">'
    f'<path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>' for c in (RED, GREEN, BLUE, AMBER, INK, SUB, MUTE)) + "</defs>"


# ---------- Drawing kit: each returns SVG for a side's 540 x 250 canvas ----------

def box(x, y, w, h, fill=BLUE, opacity=1.0, stroke="", dash=False):
    """A filled block. fill="none" with a stroke draws a frame; dash=True marks something removed or empty."""
    s = (f' stroke="{stroke}" stroke-width="2"' + (' stroke-dasharray="4 3"' if dash else "")) if stroke else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="3" fill="{fill}" fill-opacity="{opacity}"{s}/>'


def text(x, y, s, color=SUB, size=14, weight=500, anchor="start"):
    """One line of text with its baseline at y. anchor: start, middle, or end."""
    return f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}">{escape(str(s))}</text>'


def arrow(d, color=MUTE):
    """An arrow along the SVG path `d`, such as "M84,102 L144,102". The color must be one of the constants above."""
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="2" marker-end="url(#a{color[1:]})"/>'


def grid(x, y, cols, rows, fill=BLUE, skip=(), cell=28, gap=6):
    """Rows of squares, for counts and shares. skip: (row, col) pairs to leave empty."""
    return "".join(box(x + c * (cell + gap), y + r * (cell + gap), cell, cell, fill, 0.8)
                   for r in range(rows) for c in range(cols) if (r, c) not in skip)


# ---------- Pages ----------

def side(headline, drawing, number, caption):
    """One half of a page: what happens, one drawing, one big number, and what the number means."""
    return headline, drawing, number, caption


def _card(tag, color, headline, drawing, number, caption):
    return (f'<div style="flex:1;background:{CARD};border:1px solid {LINE};border-top:3px solid {color};padding:18px 22px 20px;display:flex;flex-direction:column;min-width:0">'
            f'<div style="font-size:12px;font-weight:700;letter-spacing:1.2px;color:{color}">{tag}</div>'
            f'<div style="font-size:19px;font-weight:700;margin:4px 0 10px">{escape(headline)}</div>'
            f'<svg viewBox="0 0 540 250" width="100%" style="display:block">{DEFS}{drawing}</svg>'
            f'<div style="display:flex;align-items:center;gap:16px;margin-top:auto;padding-top:12px">'
            f'<div style="font-size:52px;font-weight:800;letter-spacing:-2px;color:{color};line-height:1;white-space:nowrap">{escape(number)}</div>'
            f'<div style="font-size:15px;color:{SUB};line-height:1.4">{escape(caption)}</div></div></div>')


def option(letter, name, idea, today, after, catch, height=600):
    """One page. today and after come from side(). catch: the honest downside, in one sentence."""
    body = (f'<div style="padding:30px 44px;height:{height}px;display:flex;flex-direction:column">'
            f'<div style="font-size:34px;font-weight:800;letter-spacing:-0.8px"><span style="color:{MUTE}">{escape(letter)} ·</span> {escape(name)}</div>'
            f'<div style="font-size:17px;color:{SUB};margin:6px 0 18px">{escape(idea)}</div>'
            f'<div style="display:flex;gap:18px;flex:1;min-height:0">{_card("TODAY", RED, *today)}'
            f'{_card("WITH OPTION " + escape(letter.upper()), GREEN, *after)}</div>'
            f'<div style="margin-top:14px;font-size:15px;color:{SUB}"><b style="color:{INK}">Catch:</b> {escape(catch)}</div></div>')
    slug = "".join(ch if ch.isalnum() else "-" for ch in name.lower()).strip("-")
    return f"option-{letter.lower()}-{slug}.png", body, height


def _fonts() -> str:
    """Inter as @font-face rules, cached after the first run. Without a network the page uses the system font."""
    rules = []
    for weight in (400, 500, 600, 700, 800):
        path = FONTS / f"Inter-{weight}.woff2"
        try:
            if not path.exists() or path.stat().st_size < 1000:
                FONTS.mkdir(parents=True, exist_ok=True)
                path.write_bytes(urlopen(Request(FONT_URL.format(weight), headers={"User-Agent": "visual-options"}), timeout=8).read())
            data = base64.b64encode(path.read_bytes()).decode()
        except Exception:
            return ""
        rules.append(f"@font-face{{font-family:Inter;font-weight:{weight};src:url(data:font/woff2;base64,{data})}}")
    return "".join(rules)


def render(pages, out_dir) -> list:
    """Draws every option() page into out_dir, prints the PNG paths, and returns them."""
    browser = next((b for b in BROWSERS if shutil.which(b) or Path(b).exists()), None)
    if not browser:
        raise SystemExit("needs Chromium or Google Chrome to draw the images")
    out_dir, fonts, paths = Path(out_dir), _fonts(), []
    out_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for i, (name, body, h) in enumerate(pages):
            src, dst = Path(tmp) / f"{i}.html", out_dir / name
            src.write_text(
                '<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" '
                "content=\"default-src 'none'; style-src 'unsafe-inline'; font-src data:\">"
                f"<style>{fonts}*{{box-sizing:border-box;margin:0;padding:0}}html,body{{width:{W}px;height:{h}px;overflow:hidden;"
                f"background:{PAGE};color:{INK};font-family:Inter,-apple-system,'Helvetica Neue',Arial,sans-serif;"
                f"font-variant-numeric:tabular-nums;-webkit-font-smoothing:antialiased}}</style></head><body>{body}</body></html>",
                encoding="utf-8")
            # Its own throwaway profile, never the user's browser. Without the compositor flag a corner can come out blank.
            subprocess.run([browser, "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                            f"--user-data-dir={tmp}/profile-{i}", "--force-device-scale-factor=2", f"--window-size={W},{h}",
                            "--virtual-time-budget=2500", "--run-all-compositor-stages-before-draw",
                            f"--screenshot={dst}", src.as_uri()], capture_output=True, timeout=45, check=True)
            paths.append(str(dst))
    print("\n".join(paths))
    return paths
