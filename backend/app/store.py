"""JSON-file backed storage for the reels list.

Single-user, single-process personal tool, so a lock-guarded JSON file is
plenty - no need for a real database.
"""
from __future__ import annotations

import json
import threading
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MEDIA_DIR = DATA_DIR / "media"
DB_PATH = DATA_DIR / "reels.json"

DATA_DIR.mkdir(parents=True, exist_ok=True)
MEDIA_DIR.mkdir(parents=True, exist_ok=True)

_lock = threading.Lock()


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


def _load() -> list[dict]:
    if not DB_PATH.exists():
        return []
    with DB_PATH.open("r", encoding="utf-8") as f:
        return json.load(f)


def _save(reels: list[dict]) -> None:
    tmp_path = DB_PATH.with_suffix(".tmp")
    with tmp_path.open("w", encoding="utf-8") as f:
        json.dump(reels, f, indent=2)
    tmp_path.replace(DB_PATH)


def guess_source(url: str) -> str:
    lowered = url.lower()
    if "instagram.com" in lowered:
        return "instagram"
    if "youtube.com" in lowered or "youtu.be" in lowered:
        return "youtube"
    return "other"


def list_reels() -> list[dict]:
    with _lock:
        return _load()


def get_reel(reel_id: str) -> Optional[dict]:
    with _lock:
        for reel in _load():
            if reel["id"] == reel_id:
                return reel
    return None


def add_reel(url: str) -> dict:
    reel = {
        "id": uuid.uuid4().hex,
        "url": url,
        "source": guess_source(url),
        "title": None,
        "status": "pending",
        "error": None,
        "added_at": _now(),
        "filename": None,
    }
    with _lock:
        reels = _load()
        reels.append(reel)
        _save(reels)
    return reel


def update_reel(reel_id: str, **fields) -> Optional[dict]:
    with _lock:
        reels = _load()
        for reel in reels:
            if reel["id"] == reel_id:
                reel.update(fields)
                _save(reels)
                return reel
    return None


def delete_reel(reel_id: str) -> Optional[dict]:
    with _lock:
        reels = _load()
        remaining = []
        removed = None
        for reel in reels:
            if reel["id"] == reel_id:
                removed = reel
            else:
                remaining.append(reel)
        if removed is not None:
            _save(remaining)
    if removed and removed.get("filename"):
        file_path = MEDIA_DIR / removed["filename"]
        file_path.unlink(missing_ok=True)
    return removed
