#!/usr/bin/env python3
"""Uploads assets/SnowballSmashAudio.ogg to Roblox with Open Cloud and writes its id into Config.

Usage (on your own computer):
  1. Create an API key at https://create.roblox.com/dashboard/credentials
     with the "Assets" API: Read + Write, and your IP (or 0.0.0.0/0) allowed.
  2. Find your Roblox user id (the number in your profile URL).
  3. python3 tools/upload_audio.py --api-key YOUR_KEY --user-id 12345678
Then rebuild (tools/build.sh) or sync with Rojo. Only the standard library is needed.
"""
import argparse, json, os, re, time, uuid, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "assets", "SnowballSmashAudio.ogg")
CONFIG = os.path.join(ROOT, "src", "shared", "Config.luau")
API = "https://apis.roblox.com/assets/v1"

def request(method, url, key, body=None, headers=None):
    req = urllib.request.Request(url, data=body, method=method, headers=headers or {})
    if key:
        req.add_header("x-api-key", key)
    with urllib.request.urlopen(req) as r:
        return json.loads(r.read().decode())

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--api-key", default=os.environ.get("ROBLOX_API_KEY", ""))
    ap.add_argument("--user-id", required=True)
    a = ap.parse_args()
    meta = {
        "assetType": "Audio",
        "displayName": "Snowball Smash Audio",
        "description": "All sound effects and music for Snowball Smash Simulator (audio sprite).",
        "creationContext": {"creator": {"userId": str(a.user_id)}},
    }
    boundary = uuid.uuid4().hex
    data = open(AUDIO, "rb").read()
    body = (
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n{json.dumps(meta)}\r\n"
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"SnowballSmashAudio.ogg\"\r\n"
        f"Content-Type: audio/ogg\r\n\r\n"
    ).encode() + data + f"\r\n--{boundary}--\r\n".encode()
    op = request("POST", f"{API}/assets", a.api_key, body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    print("upload started:", op.get("path"))
    asset_id = None
    for _ in range(60):
        res = request("GET", f"{API}/{op['path']}", a.api_key)
        if res.get("done"):
            asset_id = res.get("response", {}).get("assetId")
            break
        time.sleep(2)
    if not asset_id:
        raise SystemExit(f"upload did not finish: {res}")
    cfg = open(CONFIG).read()
    cfg = re.sub(r'Config\.SoundSpriteId = "[^"]*"', f'Config.SoundSpriteId = "rbxassetid://{asset_id}"', cfg)
    open(CONFIG, "w").write(cfg)
    print(f"done: rbxassetid://{asset_id} written to src/shared/Config.luau")
    print("Roblox moderates new audio; it can take a few minutes before it plays.")

if __name__ == "__main__":
    main()
