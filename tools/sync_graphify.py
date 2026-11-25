#!/usr/bin/env python3
"""Synchronize and enrich the Graphify knowledge graph for High Noon Chaos.

Pipeline steps:
1. Run `python -m graphify update . --force` (AST/config extraction for `.dart`,
   `.json`, `.yaml`, `.py`).
2. Enrich `graphify-out/graph.json` with `.png` image assets under `assets/images/`
   and semantic links between JSON data catalogs (`characters.json`,
   `weapons_evolutions.json`) and `lib/assets/asset_paths.dart`.
3. Run `python -m graphify cluster-only . --no-label` to compute Louvain
   communities and emit `graphify-out/GRAPH_REPORT.md` + `graphify-out/graph.html`
   without requiring external LLM API keys.
4. Run `python -m graphify export wiki` to keep `graphify-out/wiki/` updated.
5. Validate output artifacts and print an exact summary of indexed nodes & edges.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path


def _slug(value: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_]+", "_", value.strip().lower())
    return cleaned.strip("_") or "node"


def _run_graphify(args: list[str], cwd: Path, env: dict[str, str]) -> None:
    cmd = [sys.executable, "-m", "graphify", *args]
    print(f"[sync_graphify] $ {' '.join(cmd)}", flush=True)
    result = subprocess.run(cmd, cwd=str(cwd), env=env, check=False)
    if result.returncode != 0:
        raise RuntimeError(
            f"Graphify command failed with exit code {result.returncode}: {' '.join(cmd)}"
        )


def _enrich_assets_and_catalogs(root: Path, graph_path: Path) -> tuple[int, int]:
    """Ensure PNG assets and JSON catalog relationships are linked in graph.json."""
    if not graph_path.exists():
        return (0, 0)

    data = json.loads(graph_path.read_text(encoding="utf-8"))
    nodes: list[dict] = data.get("nodes", [])
    links_key = "links" if "links" in data else "edges"
    links: list[dict] = data.get(links_key, [])

    node_by_id: dict[str, dict] = {n["id"]: n for n in nodes if "id" in n}
    existing_edges: set[tuple[str, str, str]] = {
        (
            str(e.get("source", "")),
            str(e.get("target", "")),
            str(e.get("relation", "")),
        )
        for e in links
    }

    added_nodes = 0
    added_edges = 0

    def ensure_node(
        node_id: str,
        label: str,
        file_type: str,
        source_file: str,
    ) -> str:
        nonlocal added_nodes
        if node_id not in node_by_id:
            node = {
                "id": node_id,
                "label": label,
                "file_type": file_type,
                "source_file": source_file,
                "source_location": "L1",
                "_origin": "ast",
            }
            nodes.append(node)
            node_by_id[node_id] = node
            added_nodes += 1
        return node_id

    def ensure_edge(
        source: str,
        target: str,
        relation: str,
        source_file: str,
    ) -> None:
        nonlocal added_edges
        if source == target:
            return
        key = (source, target, relation)
        if key not in existing_edges:
            links.append(
                {
                    "source": source,
                    "target": target,
                    "relation": relation,
                    "confidence": "EXTRACTED",
                    "confidence_score": 1.0,
                    "source_file": source_file,
                    "source_location": "L1",
                    "_origin": "ast",
                }
            )
            existing_edges.add(key)
            added_edges += 1

    # Locate AssetPaths node if already extracted from lib/assets/asset_paths.dart
    asset_paths_node_id = None
    for nid, n in node_by_id.items():
        sf = str(n.get("source_file", "")).replace("\\", "/")
        if sf.endswith("lib/assets/asset_paths.dart") and (
            "assetpaths" in nid.lower()
            or str(n.get("label", "")).lower() == "assetpaths"
        ):
            asset_paths_node_id = nid
            break
    if asset_paths_node_id is None:
        asset_paths_node_id = ensure_node(
            "asset_paths_registry",
            "AssetPaths",
            "code",
            "lib/assets/asset_paths.dart",
        )

    # 1. Index all physical PNG files under assets/images/
    images_dir = root / "assets" / "images"
    if images_dir.is_dir():
        for png in sorted(images_dir.rglob("*.png")):
            rel = png.relative_to(root).as_posix()
            nid = ensure_node(
                f"asset_png_{_slug(rel)}",
                png.name,
                "image",
                rel,
            )
            ensure_edge(
                asset_paths_node_id,
                nid,
                "references",
                "lib/assets/asset_paths.dart",
            )

    # 2. Link JSON catalogs (characters.json & weapons_evolutions.json)
    chars_path = root / "assets" / "data" / "characters.json"
    weapons_path = root / "assets" / "data" / "weapons_evolutions.json"

    weapon_nodes: dict[str, str] = {}
    passive_nodes: dict[str, str] = {}

    if weapons_path.is_file():
        weapons_rel = weapons_path.relative_to(root).as_posix()
        catalog_nid = ensure_node(
            "catalog_weapons_evolutions",
            "weapons_evolutions.json",
            "code",
            weapons_rel,
        )
        ensure_edge(
            asset_paths_node_id,
            catalog_nid,
            "loads_catalog",
            "lib/assets/asset_paths.dart",
        )

        wdata = json.loads(weapons_path.read_text(encoding="utf-8"))
        for w in wdata.get("weapons", []):
            wid = w["id"]
            wnid = ensure_node(
                f"weapon_{_slug(wid)}",
                f"Weapon:{w.get('name', wid)}",
                "code",
                weapons_rel,
            )
            weapon_nodes[wid] = wnid
            ensure_edge(catalog_nid, wnid, "defines_weapon", weapons_rel)

        for p in wdata.get("passives", []):
            pid = p["id"]
            pnid = ensure_node(
                f"passive_{_slug(pid)}",
                f"Passive:{p.get('name', pid)}",
                "code",
                weapons_rel,
            )
            passive_nodes[pid] = pnid
            ensure_edge(catalog_nid, pnid, "defines_passive", weapons_rel)

        for evo in wdata.get("evolutions", []):
            base_id = evo.get("baseWeaponId")
            pass_id = evo.get("requiredPassiveId")
            evo_id = evo.get("evolvedWeaponId")
            if base_id in weapon_nodes and evo_id in weapon_nodes:
                ensure_edge(
                    weapon_nodes[base_id],
                    weapon_nodes[evo_id],
                    "evolves_into",
                    weapons_rel,
                )
            if pass_id in passive_nodes and evo_id in weapon_nodes:
                ensure_edge(
                    passive_nodes[pass_id],
                    weapon_nodes[evo_id],
                    "catalyzes_evolution",
                    weapons_rel,
                )

    if chars_path.is_file():
        chars_rel = chars_path.relative_to(root).as_posix()
        chars_catalog_nid = ensure_node(
            "catalog_characters",
            "characters.json",
            "code",
            chars_rel,
        )
        ensure_edge(
            asset_paths_node_id,
            chars_catalog_nid,
            "loads_catalog",
            "lib/assets/asset_paths.dart",
        )

        cdata = json.loads(chars_path.read_text(encoding="utf-8"))
        for ch in cdata.get("characters", []):
            cid = ch["id"]
            cnid = ensure_node(
                f"character_{_slug(cid)}",
                f"Hero:{ch.get('name', cid)}",
                "code",
                chars_rel,
            )
            ensure_edge(chars_catalog_nid, cnid, "defines_character", chars_rel)
            starter_w = ch.get("startingWeaponId")
            if starter_w in weapon_nodes:
                ensure_edge(
                    cnid,
                    weapon_nodes[starter_w],
                    "starts_with_weapon",
                    chars_rel,
                )

    if added_nodes > 0 or added_edges > 0:
        data["nodes"] = nodes
        data[links_key] = links
        graph_path.write_text(
            json.dumps(data, indent=2, ensure_ascii=False),
            encoding="utf-8",
        )

    return (added_nodes, added_edges)


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out_dir = root / "graphify-out"
    graph_json = out_dir / "graph.json"
    report_md = out_dir / "GRAPH_REPORT.md"
    graph_html = out_dir / "graph.html"

    env = os.environ.copy()
    env["PYTHONHASHSEED"] = "0"
    env.setdefault("GRAPHIFY_MAX_WORKERS", "1")
    env["PYTHONUTF8"] = "1"

    # Step 1: AST & Config extraction across .dart, .json, .yaml, .py
    _run_graphify(["update", ".", "--force"], cwd=root, env=env)

    # Step 2: Enrich PNG assets & catalog entity relationships
    added_nodes, added_edges = _enrich_assets_and_catalogs(root, graph_json)
    print(
        f"[sync_graphify] Enriched +{added_nodes} nodes, +{added_edges} edges.",
        flush=True,
    )

    # Step 3: Cluster communities + generate GRAPH_REPORT.md and graph.html (no API key required)
    _run_graphify(["cluster-only", ".", "--no-label"], cwd=root, env=env)

    # Step 4: Export wiki articles for structural navigation
    _run_graphify(["export", "wiki"], cwd=root, env=env)

    # Step 5: Verify artifacts and report exact metrics
    missing = [
        str(p.relative_to(root))
        for p in (graph_json, report_md, graph_html)
        if not p.is_file() or p.stat().st_size == 0
    ]
    if missing:
        print(
            f"[sync_graphify] ERROR: Missing expected output files: {missing}",
            file=sys.stderr,
        )
        return 1

    payload = json.loads(graph_json.read_text(encoding="utf-8"))
    nodes = payload.get("nodes", [])
    links = payload.get("links", payload.get("edges", []))
    communities = {
        n.get("community") for n in nodes if n.get("community") is not None
    }
    source_files = {
        str(n.get("source_file", "")).replace("\\", "/")
        for n in nodes
        if n.get("source_file")
    }
    dart_files = sorted(f for f in source_files if f.endswith(".dart"))
    config_files = sorted(
        f for f in source_files if f.endswith((".json", ".yaml", ".yml"))
    )
    png_files = sorted(f for f in source_files if f.endswith(".png"))

    print("\n=== Graphify Sync Summary (High Noon Chaos) ===")
    print(f"Total Nodes      : {len(nodes)}")
    print(f"Total Edges      : {len(links)}")
    print(f"Communities      : {len(communities)}")
    print(f"Dart Files       : {len(dart_files)}")
    print(f"JSON/YAML Files  : {len(config_files)}")
    print(f"PNG Asset Files  : {len(png_files)}")
    print(f"Artifacts Ready  : graph.json, GRAPH_REPORT.md, graph.html, wiki/")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
