"""Merge the approved writing-desk GLBs with the existing mobile cafe atlas."""
import argparse
import struct
from pathlib import Path

import numpy as np
from PIL import Image
from pack_cafe_meshy import ASSETS, load_model

SIZE = 2048
OLD_SIZE = 1536
BLOCK = 128
LARGE = ("table", "chair", "desk-lamp", "bookshelf", "sideboard", "open-notebook", "closed-book", "lounge-chair", "garden-pavilion", "garden-wall", "cafe-roof", "window-frame", "green-tree", "blossom-tree", "maple-tree", "winter-tree", "pine-tree", "daisy")


def original_records(path):
    data = path.read_bytes()
    assert data[:4] == b"CFM1"
    offset = 6
    records = {}
    for _ in range(struct.unpack_from("<H", data, 4)[0]):
        length, vertices, triangles = struct.unpack_from("<BHH", data, offset)
        offset += 5
        name = data[offset:offset + length].decode()
        offset += length
        positions = np.frombuffer(data, '<i2', vertices * 3, offset).copy().reshape(-1, 3)
        offset += vertices * 6
        normals = np.frombuffer(data, '<i2', vertices * 3, offset).copy().reshape(-1, 3)
        offset += vertices * 6
        uv = np.frombuffer(data, '<u2', vertices * 2, offset).copy().reshape(-1, 2)
        offset += vertices * 4
        indices = np.frombuffer(data, '<u2', triangles * 3, offset).copy().reshape(-1, 3)
        offset += triangles * 6
        records[name] = positions, normals, uv, indices
    assert offset == len(data)
    return records


def old_slots():
    slots = {}
    small = 0
    for file, key in ASSETS.items():
        if file in LARGE:
            i = LARGE.index(file)
            slots[key] = (i % 6 * 256, i // 6 * 256, 256)
        else:
            slots[key] = (small % 12 * 128, 768 + small // 12 * 128, 128)
            small += 1
    return slots


def normalized(path, *, pen=False, common=None, flip=False):
    p, n, uv, idx, image = load_model(path)
    if pen:
        # The approved pen sources have their nib up; gameplay anchors the nib at y=0.
        p[:, (1, 2)] *= -1
        n[:, (1, 2)] *= -1
    if flip:
        p[:, (0, 2)] *= -1
        n[:, (0, 2)] *= -1
    if common is None:
        lo, hi = p.min(0), p.max(0)
        p = (p - lo) / (hi - lo)
        p[:, (0, 2)] -= .5
    else:
        p = p / np.asarray(common)
    return p, n, uv, idx, image


def merge(parts):
    """Combine pieces with the same book-space origin into one renderable model."""
    positions, normals, uvs, indices = [], [], [], []
    atlas = Image.new('RGB', (1024 * len(parts), 1024))
    base = 0
    for i, (p, n, uv, idx, image) in enumerate(parts):
        positions.append(p); normals.append(n)
        uvs.append((uv + np.array([i, 0])) / np.array([len(parts), 1]))
        indices.append(idx.astype('int32') + base)
        base += len(p)
        atlas.paste(image.resize((1024, 1024), Image.Resampling.LANCZOS), (1024 * i, 0))
    return np.concatenate(positions), np.concatenate(normals), np.concatenate(uvs), np.concatenate(indices), atlas


def desk_assets(source):
    output = {}
    def add(key, path, tile=256, **kwargs):
        output[key] = tile, normalized(path, **kwargs)
    add('deskTable', source / 'cafe-table-meshy-A-20261218/cafe-window-writing-table-A-app-ready.glb', 512)
    tea = source / 'cafe-tea-set-meshy-B-20261218/models'
    for color, suffix in [('ivory', ''), ('celadon', 'Celadon'), ('chestnut', 'Chestnut')]:
        for file, key in [('kettle','kettle'),('infusion-pot','infusionPot'),('teapot-lid','teapotLid'),('tea-cup','teaCup'),('saucer','saucer'),('waste-bowl','wasteBowl'),('leaf-dish','leafDish')]:
            tile = 256 if not suffix and file in ('kettle','infusion-pot','tea-cup','waste-bowl') else 128
            # Match the established spout anchor along local +X.
            add(key + suffix, tea / color / (file + '.glb'), tile, flip=file in ('kettle','infusion-pot'))
    add('teaTray', tea / 'shared/tea-tray.glb', 256)
    stationery = source / 'cafe-stationery-meshy-20261218/models'
    for file, key in [('holder-ivory-fluted','penHolder'),('holder-oak','penHolderOak'),('holder-celadon','penHolderCeladon')]:
        add(key, stationery / (file + '.glb'), 256)
    for file, key in [('fountain-pen','fountainPen'),('pencil','pencil'),('hex-pen','hexPen'),('smooth-pen','smoothPen'),('gel-pen','gelPen'),('light-pen','lightPen')]:
        add(key, stationery / (file + '.glb'), 256, pen=True)
    book = source / 'cafe-notebook-models-20261218/models'
    open_size = (.302,.024,.210)
    for material, suffix in [('brown-linen','Brown'),('ivory-linen','Ivory'),('blue-linen','Blue')]:
        add('notebookCover' + suffix, book / f'open-cover-{material}.glb', 256, common=open_size)
        add('notebookRibbon' + suffix, book / f'ribbon-{material}.glb', 128, common=open_size)
    for paper, suffix in [('cotton','Cotton'),('warm-white','Warm'),('gray-white','Gray'),('cream','Cream')]:
        # The page stacks already contain the original surface; the separate
        # leaf animation remains available without overlapping coplanar faces.
        add('notebookPaper' + suffix, book / f'open-page-stack-{paper}.glb', 256, common=open_size)
    output['deskClosedBook'] = 256, merge([normalized(book / 'closed-cover-brown-linen.glb',common=(.151,.022,.210)), normalized(book / 'closed-page-stack-cotton.glb',common=(.151,.022,.210))])
    output['openNotebook'] = 256, merge([output['notebookCoverBrown'][1],output['notebookPaperCotton'][1]])
    return output


def pack(source, output):
    records = original_records(output / 'geometry-v2.bin')
    old_atlas = Image.open(output / 'atlas-v2.webp').convert('RGBA')
    atlas = Image.new('RGBA',(SIZE,SIZE),(128,128,128,0))
    atlas.paste(old_atlas,(0,0))
    additions = desk_assets(source)
    grid = np.zeros((SIZE//BLOCK,SIZE//BLOCK),dtype=bool)
    for key,(x,y,tile) in old_slots().items():
        if key not in additions:
            grid[y//BLOCK:(y+tile)//BLOCK,x//BLOCK:(x+tile)//BLOCK] = True
    for key, (pos,n,uv,idx) in records.items():
        if key not in additions:
            records[key] = pos,n,np.rint(uv.astype(float)*OLD_SIZE/SIZE).astype('<u2'),idx
    for key,(tile,(p,n,uv,idx,image)) in sorted(additions.items(),key=lambda item:-item[1][0]):
        count=tile//BLOCK;slot=None
        for y in range(grid.shape[0]-count+1):
            for x in range(grid.shape[1]-count+1):
                if not grid[y:y+count,x:x+count].any():
                    slot=(x,y);break
            if slot is not None:break
        if slot is None:raise ValueError(f'No atlas space for {key}')
        x,y=slot;grid[y:y+count,x:x+count]=True;x*=BLOCK;y*=BLOCK
        atlas.paste(image.resize((tile-2,tile-2),Image.Resampling.LANCZOS),(x+1,y+1))
        mapped=(np.clip(uv,0,1)*(tile-3)+[x+1.5,y+1.5])/SIZE
        assert len(idx)<=1000 and len(p)<65536, key
        records[key]=(np.rint(np.clip(p,-1,1)*32767).astype('<i2'),np.rint(np.clip(n,-1,1)*32767).astype('<i2'),np.rint(mapped*65535).astype('<u2'),idx.astype('<u2'))
        print(key,tile,len(idx),'triangles')
    data=bytearray(b'CFM1'+struct.pack('<H',len(records)))
    for key,(p,n,uv,idx) in records.items():
        name=key.encode();data.extend(struct.pack('<BHH',len(name),len(p),len(idx)));data.extend(name)
        for values in (p,n,uv,idx):data.extend(values.tobytes())
    (output/'geometry-v3.bin').write_bytes(data)
    atlas.save(output/'atlas-v3.webp',quality=90,method=5)
    print(len(records),'models',len(data),'geometry bytes', 'atlas', (output/'atlas-v3.webp').stat().st_size)

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('source',type=Path);ap.add_argument('output',type=Path);args=ap.parse_args();pack(args.source,args.output)
