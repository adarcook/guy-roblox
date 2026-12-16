"""Roblox Open Cloud Assets v1. Never repeat an ambiguous POST."""
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import tempfile
import uuid
from urllib.request import urlopen

from roblox_target import PLACE_ID, UNIVERSE_ID


def request(route, data=None, content_type=None):
    conn = http.client.HTTPSConnection("apis.roblox.com", timeout=90)
    headers = {"x-api-key": os.environ["GUY_ASSET_KEY"]}
    if data:
        headers["Content-Type"] = content_type
    try:
        conn.request("POST" if data else "GET", "/assets/v1/" + route, data, headers)
        response = conn.getresponse()
        if not 200 <= response.status < 300:
            raise RuntimeError(f"Assets HTTP {response.status}")
        return json.load(response)
    finally:
        conn.close()


def create(key, wav, creator):
    boundary = uuid.uuid4().hex
    metadata = json.dumps(dict(assetType="Audio", displayName=key,
                               description="Hebrew narration", creationContext={"creator": creator}))
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n'
            f'Content-Type: application/json\r\n\r\n{metadata}\r\n'
            f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="clip.wav"\r\n'
            'Content-Type: audio/wav\r\n\r\n').encode() + wav + f"\r\n--{boundary}--\r\n".encode()
    return request("assets", body, "multipart/form-data; boundary=" + boundary)["path"]


def record_state(path, data):
    with tempfile.TemporaryDirectory(dir=path.parent) as work:
        temp = Path(work) / "operation.json"
        temp.write_text(json.dumps(data), encoding="utf8")
        temp.replace(path)


def verify_target(owner):
    # The unauthenticated games endpoint masks private entries. In that case
    # GUY_OWNER is the operator's Creator Dashboard verification.
    urls = (
        f"https://apis.roblox.com/universes/v1/places/{PLACE_ID}/universe",
        f"https://games.roblox.com/v1/games?universeIds={UNIVERSE_ID}",
    )
    with urlopen(urls[0], timeout=15) as response:
        if str(json.load(response).get("universeId")) != UNIVERSE_ID:
            raise RuntimeError("Guy Playtest place and universe do not match")
    with urlopen(urls[1], timeout=15) as response:
        games = json.load(response)["data"]
    for game in games:
        if str(game.get("id")) != UNIVERSE_ID:
            continue
        creator = game["creator"]
        kind = {"User": "userId", "Group": "groupId"}.get(creator["type"])
        if f"{kind}:{creator['id']}" != owner or str(game["rootPlaceId"]) != PLACE_ID:
            raise RuntimeError("GUY_OWNER or the root place differs from Roblox's Guy Playtest metadata")


def uploader():
    owner = os.environ.get("GUY_OWNER", "")
    if not re.fullmatch("(userId|groupId):[1-9][0-9]*", owner) or not os.environ.get("GUY_ASSET_KEY"):
        raise ValueError("Set GUY_OWNER from the verified Guy Playtest Creator Dashboard and GUY_ASSET_KEY")
    verify_target(owner)
    kind, number = owner.split(":")

    def upload(key, path, approved_hash):
        wav = path.read_bytes()
        if hashlib.sha256(wav).hexdigest() != approved_hash:
            raise ValueError(f"Approved WAV changed before upload: {key}")
        # Deduplicate by actual bytes and creator, including aliases and future catalog edits.
        state = path.parent / f"{approved_hash}.{kind}-{number}.json"
        try:
            reservation = state.open("x", encoding="utf8")
        except FileExistsError:
            pass
        else:
            with reservation:
                reservation.write("{}")
            operation = create(key, wav, {kind: number})
            record_state(state, {"operation": operation})
        try:
            record = json.loads(state.read_text(encoding="utf8"))
        except ValueError:
            raise RuntimeError(f"Unknown upload outcome, reconcile {state} before retry") from None
        if "approved" in record:
            return record["approved"]
        operation = record.get("operation", "")
        if not re.fullmatch("operations/[a-zA-Z0-9_-]+", operation):
            raise RuntimeError(f"Unknown upload outcome, reconcile {state} before retry")
        result = request(operation)
        if result.get("error"):
            raise RuntimeError(f"Upload failed, inspect {state}")
        if not result.get("done"):
            raise Pending(operation)
        asset = result["response"]
        if asset.get("assetType") != "Audio":
            raise ValueError("Unexpected asset type")
        asset_id = str(asset["assetId"])
        if not re.fullmatch("[1-9][0-9]*", asset_id):
            raise ValueError("Invalid asset ID")
        if asset.get("moderationResult", {}).get("moderationState") != "Approved":
            asset = request("assets/" + asset_id)
            status = asset.get("moderationResult", {}).get("moderationState")
            if status == "Reviewing":
                raise Pending(asset_id)
            if status != "Approved":
                raise RuntimeError(f"Asset {asset_id} not approved: {status}")
        record["approved"] = asset_id
        record_state(state, record)
        return asset_id
    return upload


class Pending(Exception):
    pass
