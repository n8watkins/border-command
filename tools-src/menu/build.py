"""Puts the start screen into one page, with its styles, code, lettering the how-to text and the credits inside.
Run by web.sh: python3 -I tools-src/menu/build.py <page to write>     Godot fills in the $GODOT_ names when it exports."""
import base64
import sys
from pathlib import Path

here = Path(__file__).resolve().parent


def page():
    s = (here / "page.html").read_text()
    css = (here / "menu.css").read_text()
    for font in ("title.woff2", "small.woff2"):
        css = put(css, f"url({font})", f"url(data:font/woff2;base64,{base64.b64encode((here / font).read_bytes()).decode()})")
    s = put(s, "/*CSS*/", css)
    s = put(s, "/*HOWTO*/null", (here.parent.parent / "walk/data/howto.json").read_text().strip())
    s = put(s, "/*CREDITS*/null", (here.parent.parent / "walk/data/credits.json").read_text().strip())
    return put(s, "/*JS*/", (here / "menu.js").read_text())


def put(s, old, new):
    assert s.count(old) == 1, old
    return s.replace(old, new)


if __name__ == "__main__":
    Path(sys.argv[1]).write_text(page())
