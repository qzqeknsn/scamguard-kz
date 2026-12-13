"""render.py - frame-exact render of index.html through Chrome (Playwright).

    python render.py frames OUTDIR --fps 60 [--start 0 --end 93]    # every frame, PNG
    python render.py stills OUTDIR --times 1,5,9.5                   # single frames
Frames are seeked with window.renderAt(i / fps), so the output never drops or doubles a frame.
"""
import argparse, pathlib, sys
from playwright.sync_api import sync_playwright

HERE = pathlib.Path(__file__).resolve().parent

ap = argparse.ArgumentParser()
ap.add_argument("mode", choices=["frames", "stills"])
ap.add_argument("out")
ap.add_argument("--fps", type=float, default=60)
ap.add_argument("--start", type=float, default=0)
ap.add_argument("--end", type=float, default=None)
ap.add_argument("--times", default="")
ap.add_argument("--fmt", default="png")
a = ap.parse_args()
out = pathlib.Path(a.out); out.mkdir(parents=True, exist_ok=True)

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", args=["--force-device-scale-factor=1", "--disable-gpu-vsync"])
    pg = b.new_page(viewport={"width": 1920, "height": 1080})
    pg.goto((HERE / "index.html").as_uri())
    pg.evaluate("window.ready")
    pg.evaluate("document.fonts.ready")
    dur = pg.evaluate("window.DURATION")
    if a.mode == "stills":
        for t in [float(x) for x in a.times.split(",") if x]:
            pg.evaluate(f"renderAt({t})")
            pg.screenshot(path=str(out / f"t{t:06.2f}.{a.fmt}"))
    else:
        end = a.end if a.end is not None else dur
        i0, i1 = round(a.start * a.fps), round(end * a.fps)
        for i in range(i0, i1):
            pg.evaluate(f"renderAt({i / a.fps})")
            kw = {"quality": 95} if a.fmt == "jpeg" else {}
            pg.screenshot(path=str(out / f"f{i:06d}.{a.fmt}"), type=a.fmt, **kw)
            if i % 300 == 0: print(f"{i}/{i1}", flush=True)
    b.close()
print("done")
