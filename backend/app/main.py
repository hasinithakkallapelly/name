from __future__ import annotations

import random

from fastapi import BackgroundTasks, FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

from . import store
from .downloader import download_reel

app = FastAPI(title="Morning Reels")

app.mount("/media", StaticFiles(directory=store.MEDIA_DIR), name="media")


class AddReelRequest(BaseModel):
    url: str


@app.get("/health")
def health():
    return {"ok": True}


@app.get("/reels")
def get_reels():
    return store.list_reels()


@app.post("/reels", status_code=201)
def create_reel(payload: AddReelRequest, background_tasks: BackgroundTasks):
    url = payload.url.strip()
    if not url:
        raise HTTPException(status_code=400, detail="url is required")
    reel = store.add_reel(url)
    background_tasks.add_task(download_reel, reel["id"], url)
    return reel


@app.post("/reels/{reel_id}/retry")
def retry_reel(reel_id: str, background_tasks: BackgroundTasks):
    reel = store.get_reel(reel_id)
    if reel is None:
        raise HTTPException(status_code=404, detail="reel not found")
    background_tasks.add_task(download_reel, reel_id, reel["url"])
    return store.update_reel(reel_id, status="pending", error=None)


@app.delete("/reels/{reel_id}", status_code=204)
def remove_reel(reel_id: str):
    removed = store.delete_reel(reel_id)
    if removed is None:
        raise HTTPException(status_code=404, detail="reel not found")
    return None


@app.get("/morning")
def morning_sets(sets: int = 3, size: int = 5):
    ready = [r for r in store.list_reels() if r["status"] == "ready"]
    random.shuffle(ready)

    total_wanted = sets * size
    picked = ready[:total_wanted]

    grouped: list[list[dict]] = []
    for i in range(sets):
        chunk = picked[i * size : (i + 1) * size]
        if chunk:
            grouped.append(chunk)

    return {"sets": grouped}
