#!/usr/bin/env python3
"""Sync Boss & Elite POI coordinates for ZZZ Enigma of the Labyrinth from knowaboo.com."""

from __future__ import annotations

import datetime as dt
import json
import pathlib
import re
import urllib.request

BASE_URL = "https://knowaboo.com"
ENEMY_CATEGORIES = {
    "boss",
    "boss-cacophony",
    "boss-special",
    "elite",
    "elite-cacophony",
}

MAP_META = {
    "janus": {
        "name": "Janus Illusion",
        "imageURL": f"{BASE_URL}/map/janus.webp",
        "width": 1616,
        "height": 1629,
        "ocrKeywords": [
            "dove",
            "construction",
            "six dusk",
            "dusk street",
            "lumina",
        ],
        "zones": [
            {"id": "main", "name": "Janus Illusion", "minX": 0, "maxX": 1616},
        ],
    },
    "suburbs": {
        "name": "Suburbs Illusion",
        "imageURL": f"{BASE_URL}/map/suburbs.webp",
        "width": 1805,
        "height": 1426,
        "ocrKeywords": [
            "windworn",
            "highway",
            "bunless",
            "fantasy beach",
            "bahamut",
            "warehouse",
        ],
        "zones": [
            {"id": "main", "name": "Suburbs Illusion", "minX": 0, "maxX": 1805},
        ],
    },
    "darkwater": {
        "name": "Darkwater Research Center",
        "imageURL": f"{BASE_URL}/map/darkwater.webp",
        "width": 2658,
        "height": 1676,
        "ocrKeywords": [
            "laboratory",
            "energy module",
            "soul shrine",
            "darkwater",
        ],
        "zones": [
            {"id": "energy-module", "name": "Lower-Level Energy Module", "minX": 0, "maxX": 840},
            {"id": "laboratory", "name": "Mid-Level Laboratory", "minX": 840, "maxX": 1850},
            {"id": "soul-shrine", "name": "Top-Level Soul Shrine", "minX": 1850, "maxX": 2658},
        ],
    },
}


def fetch_text(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "ZZZEnigmaRouter/1.0"})
    with urllib.request.urlopen(req, timeout=15) as resp:
        return resp.read().decode("utf-8", errors="ignore")


def resolve_zone(zones: list[dict], x: float) -> str:
    for z in zones:
        if z["minX"] <= x <= z["maxX"]:
            return z["id"]
    return zones[0]["id"]


def main() -> None:
    root = pathlib.Path(__file__).resolve().parent.parent
    html = fetch_text(f"{BASE_URL}/map/")
    chunks = sorted(set(re.findall(r"/_next/static/chunks/[a-zA-Z0-9_-]+\.js", html)))

    points_raw: dict[str, list[dict]] | None = None
    versions: dict[str, str] = {}

    for chunk in chunks:
        js = fetch_text(f"{BASE_URL}{chunk}")
        if points_raw is None and '"ENIGMA_POINTS"' in js:
            m = re.search(r'"ENIGMA_POINTS",0,(\{.*?\})\]\)', js)
            if m:
                raw_json = re.sub(r"([{,])([a-zA-Z0-9_]+):", r'\1"\2":', m.group(1))
                points_raw = json.loads(raw_json)
        if '"ENIGMA_MAPS"' in js:
            for slug in MAP_META:
                vm = re.search(
                    rf'slug:"{slug}".*?version:"([^"]+)"',
                    js,
                )
                if vm:
                    versions[slug] = vm.group(1)

    if points_raw is None:
        raise SystemExit("Failed to locate ENIGMA_POINTS in knowaboo.com bundles.")

    maps_out = []
    for slug, meta in MAP_META.items():
        raw_list = points_raw.get(slug, [])
        filtered = []
        for p in raw_list:
            cat = p.get("c")
            if cat not in ENEMY_CATEGORIES:
                continue
            x = float(p["x"])
            y = float(p["y"])
            filtered.append(
                {
                    "id": int(p["i"]),
                    "x": x,
                    "y": y,
                    "category": cat,
                    "floor": str(p["f"]) if "f" in p and p["f"] is not None else None,
                    "modifier": str(p["m"]) if "m" in p and p["m"] is not None else None,
                    "conditional": bool(p.get("r", False)),
                    "zone": resolve_zone(meta["zones"], x),
                }
            )
        filtered.sort(key=lambda item: (item["zone"], item["category"], item["id"]))
        maps_out.append(
            {
                "slug": slug,
                "name": meta["name"],
                "imageURL": meta["imageURL"],
                "width": meta["width"],
                "height": meta["height"],
                "version": versions.get(slug, "latest"),
                "ocrKeywords": meta["ocrKeywords"],
                "zones": meta["zones"],
                "points": filtered,
            }
        )

    payload = {
        "schemaVersion": 1,
        "updatedAt": dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
        "source": {
            "name": "Knowaboo ZZZ Interactive Map / @KELZERO",
            "url": f"{BASE_URL}/map/",
            "author": "@KELZERO",
            "album": "https://imgur.com/a/cTlwhvc",
        },
        "maps": maps_out,
    }

    encoded = json.dumps(payload, indent=2) + "\n"
    data_out = root / "data" / "enigma-points.json"
    res_out = root / "Sources" / "ZZZEnigmaCore" / "Resources" / "enigma-points.json"
    data_out.parent.mkdir(parents=True, exist_ok=True)
    res_out.parent.mkdir(parents=True, exist_ok=True)
    data_out.write_text(encoded, encoding="utf-8")
    res_out.write_text(encoded, encoding="utf-8")

    summary = ", ".join(f"{m['slug']}={len(m['points'])}" for m in maps_out)
    print(f"Synced Boss & Elite points -> {data_out.relative_to(root)} ({summary})")


if __name__ == "__main__":
    main()
