"""Pack static Meshy GLBs for the Flutter cafe renderer (Pillow and NumPy)."""

import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ASSETS = {
    "table": "table",
    "chair": "chair",
    "pen-holder": "penHolder",
    "desk-lamp": "deskLamp",
    "bookshelf": "bookshelf",
    "garden-pavilion": "gardenPavilion",
    "garden-wall": "gardenWall",
    "stone-lantern": "stoneLantern",
    "stone-pagoda": "stonePagoda",
    "path-stone": "pathStone",
    "pond-rock": "pondRock",
    "bud-vase": "budVase",
    "sideboard": "sideboard",
    "kettle": "kettle",
    "teapot": "teapot",
    "cafe-roof": "cafeRoof",
    "window-frame": "windowFrame",
    "hydrangea": "hydrangea",
    "open-notebook": "openNotebook",
    "closed-book": "closedBook",
    "fountain-pen": "fountainPen",
    "pencil": "pencil",
    "hex-pen": "hexPen",
    "smooth-pen": "smoothPen",
    "gel-pen": "gelPen",
    "light-pen": "lightPen",
    "tea-cup": "teaCup",
    "infusion-pot": "infusionPot",
    "teapot-lid": "teapotLid",
    "saucer": "saucer",
    "waste-bowl": "wasteBowl",
    "tea-tray": "teaTray",
    "card-stand": "cardStand",
    "picture-frame": "pictureFrame",
    "pendant-shade": "pendantShade",
    "wall-sconce": "wallSconce",
    "lounge-chair": "loungeChair",
    "side-table": "sideTable",
    "garden-bench": "gardenBench",
    "meditation-mat": "meditationMat",
    "shoe-rack": "shoeRack",
    "garden-lantern": "gardenLantern",
    "rinse-basin": "rinseBasin",
    "stone-table": "stoneTable",
    "potted-plant": "pottedPlant",
    "green-tree": "greenTree",
    "blossom-tree": "blossomTree",
    "daisy": "daisy",
    "reed-clump": "reedClump",
    "maple-tree": "mapleTree",
    "pebble": "pebble",
    "goldfish": "goldfish",
    "lily-pad": "lilyPad",
    "watering-can": "wateringCan",
    "garden-bell": "gardenBell",
    "tea-tin": "teaTin",
    "source-card": "sourceCard",
    "floral-sprig": "floralSprig",
    "wash-stand": "washStand",
    "seat-pad": "seatPad",
    "leaf-dish": "leafDish",
    "garden-gate": "gardenGate",
    "music-box": "musicBox",
    "winter-tree": "winterTree",
    "pine-tree": "pineTree",
    "ornamental-grass": "ornamentalGrass",
    "garden-slipper": "gardenSlipper",
    "trail-sign": "trailSign",
}
DTYPES = {5123: "<u2", 5125: "<u4", 5126: "<f4"}
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def load_model(path):
    data = path.read_bytes()
    magic, version, length, json_len, json_type = struct.unpack_from("<5I", data)
    if (magic, version, length, json_type) != (0x46546C67, 2, len(data), 0x4E4F534A):
        raise ValueError(f"{path.name}: expected binary glTF 2")
    spec = json.loads(data[20:20 + json_len])
    bin_len, bin_type = struct.unpack_from("<II", data, 20 + json_len)
    binary = memoryview(data)[28 + json_len:]
    if bin_type != 0x004E4942 or bin_len != len(binary):
        raise ValueError(f"{path.name}: invalid GLB buffer")

    def buffer_view(index):
        view = spec["bufferViews"][index]
        start = view.get("byteOffset", 0)
        return binary[start:start + view["byteLength"]]

    def attribute(index):
        accessor = spec["accessors"][index]
        kind = np.dtype(DTYPES[accessor["componentType"]])
        components = COMPONENTS[accessor["type"]]
        view = spec["bufferViews"][accessor["bufferView"]]
        return np.ndarray(
            (accessor["count"], components),
            dtype=kind,
            buffer=buffer_view(accessor["bufferView"]),
            offset=accessor.get("byteOffset", 0),
            strides=(view.get("byteStride", components * kind.itemsize), kind.itemsize),
        ).copy()

    nodes = spec["nodes"]
    if len(nodes) != 1 or any(k in nodes[0] for k in ("matrix", "translation", "rotation", "scale")):
        raise ValueError(f"{path.name}: export one mesh with applied node transforms")
    primitives = spec["meshes"][nodes[0]["mesh"]]["primitives"]
    if len(primitives) != 1 or primitives[0].get("mode", 4) != 4:
        raise ValueError(f"{path.name}: export one triangulated material")
    mesh = primitives[0]
    attrs = mesh["attributes"]
    ico = spec["materials"][mesh["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = spec["images"][spec["textures"][ico]["source"]]
    texture = Image.open(io.BytesIO(buffer_view(image["bufferView"]))).convert("RGB")
    return (
        attribute(attrs["POSITION"]), attribute(attrs["NORMAL"]),
        attribute(attrs["TEXCOORD_0"]), attribute(mesh["indices"]).reshape(-1, 3),
        texture,
    )


def orient(name, p, n, indices):
    if name == "pencil" or name.endswith("-pen"):
        mean = p.mean(axis=0)
        centered = p - mean
        _, _, axes = np.linalg.svd(centered, full_matrices=False)
        along = axes[0]
        projected = centered @ along
        radial = np.linalg.norm(centered - projected[:, None] * along[None, :], axis=1)
        negative = radial[projected < np.quantile(projected, .12)]
        positive = radial[projected > np.quantile(projected, .88)]
        if negative.mean() > positive.mean():
            along = -along
        side = axes[1]
        basis = np.vstack((side, along, np.cross(side, along)))
        p[:] = centered @ basis.T
        n[:] = n @ basis.T
        if name == "hex-pen":
            # Tuck the generated clip into the barrel without changing the nib.
            radial = np.median(p[:, 0])
            p[:, 0] = radial + np.clip(p[:, 0] - radial, -.065, .065)
    if name in ("open-notebook", "goldfish", "garden-bench", "shoe-rack", "garden-gate") and np.ptp(p[:, 2]) > np.ptp(p[:, 0]):
        for v in (p, n):
            v[:, (0, 2)] = v[:, (2, 0)] * (-1, 1)
    if name == "open-notebook":
        # The live bookmark is chosen in Flutter. The reference has a built-in
        # ribbon; trim its protrusion so it cannot appear as a second bookmark.
        outside_binding = np.abs(p[:, 0]) > .20 * np.ptp(p[:, 0])
        p[:, 2] = np.maximum(p[:, 2], p[outside_binding, 2].min())
    if name in ("garden-slipper", "picture-frame", "wall-sconce", "source-card") and np.ptp(p[:, 2]) > np.ptp(p[:, 0]):
        for v in (p, n):
            v[:, (0, 2)] = v[:, (2, 0)] * (-1, 1)
    if name in ("kettle", "teapot", "goldfish", "watering-can"):
        p[:, (0, 2)] *= -1
        n[:, (0, 2)] *= -1
    if name == "cafe-roof":
        ridge = p[p[:, 1] >= np.quantile(p[:, 1], .82)]
        if np.ptp(ridge[:, 0]) > np.ptp(ridge[:, 2]):
            for v in (p, n):
                v[:, (0, 2)] = v[:, (2, 0)] * (-1, 1)
    if name == "window-frame" and np.ptp(p[:, 2]) > np.ptp(p[:, 0]):
        for v in (p, n):
            v[:, (0, 2)] = v[:, (2, 0)] * (-1, 1)
    if name in ("chair", "lounge-chair"):
        # Seat angles in the room point away from the back (+Z).
        back = p[p[:, 1] > np.quantile(p[:, 1], .84), 2]
        if back.mean() < 0:
            p[:, (0, 2)] *= -1
            n[:, (0, 2)] *= -1
    if name == "bookshelf":
        # The back is the side with more surface area close to the outer edge.
        a, b, c = p[indices].transpose(1, 0, 2)
        cross = np.cross(b - a, c - a)
        z = ((a + b + c) / 3)[:, 2]
        half_depth = np.abs(p[:, 2]).max()
        if np.abs(cross[z < -.45 * half_depth, 2]).sum() > np.abs(cross[z > .45 * half_depth, 2]).sum():
            p[:, (0, 2)] *= -1
            n[:, (0, 2)] *= -1


FOLIAGE_CUTOUTS = {
    "blossom-tree", "daisy", "green-tree", "maple-tree", "pine-tree",
    "winter-tree", "floral-sprig", "ornamental-grass", "hydrangea",
}


def strip_neutral_bake_background(image):
    # The Meshy foliage atlas stores the empty parts of leaf cards as neutral
    # gray RGB. Keep white petals, warm bark and colored foliage.
    rgb = np.asarray(image).astype(np.float32)
    chroma = np.ptp(rgb, axis=-1)
    luminance = rgb.mean(axis=-1)
    alpha = np.maximum((chroma - 7) / 15, (np.abs(luminance - 128) - 17) / 19)
    image = image.convert("RGBA")
    image.putalpha(Image.fromarray(np.rint(np.clip(alpha, 0, 1) * 255).astype(np.uint8)))
    return image


SIMPLIFIED_ASSETS = {"closed-book", "garden-lantern", "seat-pad", "path-stone", "pond-rock"}


def pack(source, out):
    large = (
        "table", "chair", "desk-lamp", "bookshelf", "sideboard",
        "open-notebook", "closed-book", "lounge-chair", "garden-pavilion",
        "garden-wall", "cafe-roof", "window-frame", "green-tree", "blossom-tree",
        "maple-tree", "winter-tree", "pine-tree", "daisy",
    )
    size = 1536
    atlas = Image.new("RGBA", (size, size), (128, 128, 128, 0))
    models = bytearray(b"CFM1")
    models.extend(struct.pack("<H", len(ASSETS)))
    small_slot = 0
    for name, key in ASSETS.items():
        if name in large:
            slot = large.index(name)
            tile = 256
            x, y = slot % 6 * tile, slot // 6 * tile
        else:
            tile = 128
            x, y = small_slot % 12 * tile, 768 + small_slot // 12 * tile
            small_slot += 1
        if y + tile > size:
            raise ValueError(f"{name}: enlarge the cafe material atlas")
        # Use Meshy's simplified output for frequently repeated pieces.
        variant = ".lod" if name in SIMPLIFIED_ASSETS else ""
        path = source / f"{name}{variant}.glb"
        p, n, uv, indices, image = load_model(path)
        if len(indices) > 1000:
            raise ValueError(f"{path.name}: reduce geometry to at most 1,000 triangles")
        orient(name, p, n, indices)
        lo, hi = p.min(axis=0), p.max(axis=0)
        p = (p - lo) / (hi - lo)
        p[:, (0, 2)] -= .5
        # UVs use glTF's top-left image origin, as does Flutter's image atlas.
        tile_inner = tile - 2
        if name in FOLIAGE_CUTOUTS:
            image = strip_neutral_bake_background(image)
        image = image.resize((tile_inner, tile_inner), Image.Resampling.LANCZOS)
        atlas.paste(image, (x + 1, y + 1))
        uv = (np.clip(uv, 0, 1) * (tile_inner - 1) + (x + 1.5, y + 1.5)) / size
        key = key.encode("ascii")
        models.extend(struct.pack("<BHH", len(key), len(p), len(indices)))
        models.extend(key)
        models.extend(np.rint(p * 32767).astype("<i2").tobytes())
        models.extend(np.rint(np.clip(n, -1, 1) * 32767).astype("<i2").tobytes())
        models.extend(np.rint(uv * 65535).astype("<u2").tobytes())
        models.extend(indices.astype("<u2").tobytes())
        print(f"{name:16} {len(indices):4} triangles")
    out.mkdir(parents=True, exist_ok=True)
    atlas.save(out / "atlas-v2.webp", "WEBP", quality=86, method=5)
    (out / "geometry-v2.bin").write_bytes(models)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    pack(args.source, args.output)
