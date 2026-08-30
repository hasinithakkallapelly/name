# Morning Reels

A personal, fully-local "reels" app: you paste Instagram/YouTube links into a
running list, a small backend on your own computer downloads them, and an
iOS app shows a few sets of them in a vertical swipe feed — set to
auto-open first thing in the morning via a Shortcuts automation.

Nothing here talks to any cloud service. Everything lives on your own
machine and your own phone, on your own WiFi.

## How it fits together

```
[iOS app on your phone]  <--- home WiFi --->  [backend on your laptop/Mac]
      MorningReels                                  FastAPI + yt-dlp
                                                            |
                                                     data/media/*.mp4
```

- **backend/** — a small FastAPI server. You give it URLs, it downloads
  them with `yt-dlp`, keeps a list (add/delete), and serves the video
  files over your home network.
- **ios/MorningReels/** — SwiftUI source for the iPhone app: a "Morning"
  tab (the swipeable feed, grouped into sets), a "Manage" tab (your
  running list — add/delete), and "Settings" (backend address).

**Important limitation:** iOS does not allow any third-party app to
auto-launch itself or "pop up" the instant you unlock your phone — Apple
blocks that for privacy/security reasons, full stop, no way around it
without jailbreaking (which this guide does not do). The closest real
equivalent, and what's set up below, is a **Shortcuts personal
automation** that runs at a time you pick (e.g. 7:00 AM) and opens the
app for you automatically, no tap needed.

---

## 1. Run the backend

Requires Python 3.10+ and `ffmpeg` (yt-dlp uses it to merge audio/video).

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
brew install ffmpeg   # macOS; use your package manager on Linux

uvicorn app.main:app --host 0.0.0.0 --port 8787
```

Leave this running on a machine that's on the same WiFi as your phone
(and generally on in the morning — a laptop that sleeps overnight won't
answer requests until it wakes).

Find that machine's LAN IP (macOS: `ipconfig getifaddr en0`) — you'll
enter `http://<that-ip>:8787` into the app's Settings tab.

### Instagram needs your login

Most Instagram reels 404 for a logged-out downloader. Export your
browser's Instagram cookies (e.g. with the "Get cookies.txt" browser
extension) to `backend/cookies.txt` (Netscape format) and the backend
will use them automatically. YouTube Shorts generally work without
cookies.

### Quick test

```bash
curl -X POST localhost:8787/reels -H 'Content-Type: application/json' \
     -d '{"url": "https://www.youtube.com/shorts/XXXXXXXX"}'
curl localhost:8787/reels
```

Status goes `pending` → `downloading` → `ready` (or `failed`, with an
`error` message — retry it from the app once fixed).

---

## 2. Build the iOS app

The Swift source lives in `ios/MorningReels/` as plain files (no
`.xcodeproj` is checked in — generating one by hand tends to produce a
project Xcode won't open cleanly, so create it fresh):

1. Open Xcode → **File → New → Project → iOS → App**.
   - Product Name: `MorningReels`
   - Interface: SwiftUI, Language: Swift
   - Set the Minimum Deployments target to **iOS 17** (the feed uses
     `scrollTargetBehavior`/`scrollPosition`, which need it)
2. Delete the placeholder `ContentView.swift` and `MorningReelsApp.swift`
   Xcode generated.
3. Drag the whole `ios/MorningReels` folder from this repo into the
   Xcode project navigator ("Copy items if needed" checked).
4. Select the project → target → **Signing & Capabilities** → set your
   Apple ID as the team (a free personal team works for running on your
   own device; the app just re-signs every 7 days, which is fine for
   personal use).
5. Add two keys to the target's **Info** tab (or `Info.plist` directly):
   - `NSLocalNetworkUsageDescription` → *"Used to reach the Morning Reels
     server on your home WiFi."* (iOS requires this to allow LAN
     requests.)
   - `NSAppTransportSecurity` → dictionary → `NSAllowsLocalNetworking` →
     `YES` (the backend serves plain HTTP over your LAN, not HTTPS —
     fine for a personal local tool, don't expose it to the internet).
6. Plug in your iPhone, select it as the run destination, hit Run. On
   first launch, go to **Settings on the phone** → General → VPN & Device
   Management → trust your developer certificate.
7. In the app's **Settings** tab, enter `http://<your-computer-ip>:8787`
   and Save.
8. Add a few reels from the **Manage** tab, wait for them to say
   **Ready**, then check the **Morning** tab.

---

## 3. Make it "pop up" every morning

On your iPhone, open the **Shortcuts** app:

1. **Automation** tab → **+** → **Create Personal Automation**.
2. Choose **Time of Day** → set it (e.g. 7:00 AM) → **Daily**.
3. Add action → **Open App** → choose **Morning Reels**.
4. When it asks, turn **off** "Ask Before Running" so it fires silently
   and actually opens the app without a confirmation tap.

Now every morning at that time, your phone will jump straight into the
app, straight into the Morning feed.

---

## Notes / things you'll likely want to tweak

- `GET /morning?sets=3&size=5` on the backend controls how many sets and
  how many reels per set — change the defaults in `backend/app/main.py`
  or have the app pass different numbers.
- The morning feed currently reshuffles from *all* ready reels each time
  it's opened; if you'd rather it not repeat reels you've already seen,
  the simplest addition is a `last_shown_at` field in `store.py` and
  sorting/excluding on that.
- This is single-user by design (no auth) — it's meant to sit on your
  home network, not be exposed to the internet.
