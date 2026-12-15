"""Roblox Open Cloud Assets v1. Never repeat an ambiguous POST."""
import http.client
import json
import os
import re
import uuid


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


def create(key, path, creator):
    boundary = uuid.uuid4().hex
    metadata = json.dumps(dict(assetType="Audio", displayName=key,
                               description="Hebrew narration", creationContext={"creator": creator}))
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n'
            f'Content-Type: application/json\r\n\r\n{metadata}\r\n'
            f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="clip.wav"\r\n'
            'Content-Type: audio/wav\r\n\r\n').encode() + path.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    return request("assets", body, "multipart/form-data; boundary=" + boundary)["path"]


def uploader():
    owner = os.environ["GUY_OWNER"]
    if not re.fullmatch("(userId|groupId):[1-9][0-9]*", owner) or not os.environ.get("GUY_ASSET_KEY"):
        raise ValueError("Set verified Guy creator and Assets credential")
    kind, number = owner.split(":")

    def upload(key, path):
        state = path.with_suffix(f".{kind}-{number}.json")
        if not state.exists():
            with state.open("x") as file:
                file.write("{}")
            operation = create(key, path, {kind: number})
            state.write_text(json.dumps({"operation": operation}))
        record = json.loads(state.read_text())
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
        state.write_text(json.dumps(record))
        return asset_id
    return upload


class Pending(Exception):
    pass
