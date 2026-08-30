"""Downloads a reel URL to a local mp4 using yt-dlp, updating the store as it goes."""
from __future__ import annotations

from pathlib import Path

import yt_dlp

from . import store

COOKIES_PATH = Path(__file__).resolve().parent.parent / "cookies.txt"


def download_reel(reel_id: str, url: str) -> None:
    store.update_reel(reel_id, status="downloading", error=None)

    out_template = str(store.MEDIA_DIR / f"{reel_id}.%(ext)s")
    ydl_opts = {
        "outtmpl": out_template,
        "format": "bv*[ext=mp4]+ba[ext=m4a]/b[ext=mp4]/best",
        "merge_output_format": "mp4",
        "noplaylist": True,
        "quiet": True,
        "no_warnings": True,
    }
    if COOKIES_PATH.exists():
        # Export cookies from your logged-in browser session (Netscape
        # format) so Instagram will actually serve reel content.
        ydl_opts["cookiefile"] = str(COOKIES_PATH)

    try:
        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            info = ydl.extract_info(url, download=True)
            filename = Path(ydl.prepare_filename(info)).with_suffix(".mp4").name
        store.update_reel(
            reel_id,
            status="ready",
            title=info.get("title") or info.get("description") or None,
            filename=filename,
        )
    except Exception as exc:  # noqa: BLE001 - surface any failure to the app
        store.update_reel(reel_id, status="failed", error=str(exc))
