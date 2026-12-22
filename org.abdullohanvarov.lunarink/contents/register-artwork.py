"""Expose bundled colors and launcher icons to Plasma without replacing other themes."""
import os
from pathlib import Path

data = Path(os.environ.get("XDG_DATA_HOME", Path.home()/".local/share"))
source = Path(__file__).resolve().parent
if source != (data/"plasma/look-and-feel/org.abdullohanvarov.lunarink/contents").resolve():
    raise SystemExit("Install the Lunar Ink global theme first.")
for item, destination in (("LunarInk-Dark", "icons/LunarInk-Dark"), ("colors","color-schemes/LunarInk.colors")):
    target=data/destination
    target.parent.mkdir(parents=True,exist_ok=True)
    if not target.exists() and not target.is_symlink():
        target.symlink_to(source/item)
