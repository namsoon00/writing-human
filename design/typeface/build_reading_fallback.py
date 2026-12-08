"""Bundle Japanese reading glyphs and Latin accents from Noto Serif CJK JP 2.003."""
import argparse
import hashlib
import json
from pathlib import Path
from unicodedata import category

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
FONTS = ROOT / "assets/fonts"
SOURCE_HASH = "d9854c7a8ef170b5a7932558856fd64eb8de0b007cd823fed6f9f514ad2803d3"
NAME = "WritingHumanReadingFallback-Regular"
JAPANESE_EDITIONS = ("i-am-a-cat", "night-on-the-galactic-railroad")


def japanese_catalog():
    return {
        ord(char)
        for edition in JAPANESE_EDITIONS
        for chapter in json.loads(
            (ROOT / f"assets/full_works/original-{edition}.json").read_text()
        )
        for text in (chapter["title"], *chapter["paragraphs"])
        for char in text
        if not char.isspace() and category(char) != "Cf"
    }


def jis_level_one():
    # JIS X 0208 rows 16 through 47 are the first-level kanji.
    result = set()
    for row in range(16, 48):
        for cell in range(1, 95):
            decoded = bytes((row + 0xA0, cell + 0xA0)).decode("euc_jp", "ignore")
            if decoded:
                result.add(ord(decoded))
    return result


def build(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCE_HASH:
        raise ValueError("Expected the pinned Noto Serif CJK JP 2.003 Regular OTF")
    with TTFont(path, recalcTimestamp=False) as font:
        cmap = font.getBestCmap()
        catalog = japanese_catalog()
        supported = set(cmap)
        required_latin = set(map(ord, "ÀÉàâäæçéèêëîïñôöœùûüÿßÅå"))
        missing = (catalog | required_latin) - supported
        if missing:
            raise ValueError(f"Fallback source lacks: {''.join(map(chr, sorted(missing)))}")
        keep = catalog | required_latin | jis_level_one()
        for first, last in [
            (0x20, 0x017F),  # Latin-1 and Extended-A, including accented letters.
            (0x0300, 0x036F),  # Combining marks in pasted or decomposed readings.
            (0x3000, 0x30FF),  # Japanese punctuation, hiragana and katakana.
            (0x31F0, 0x31FF),  # Katakana phonetic extensions.
            (0xFF00, 0xFFEF),  # Halfwidth kana and fullwidth punctuation.
        ]:
            keep.update(range(first, last + 1))
        opts = subset.Options()
        opts.layout_features = ["ccmp", "kern", "mark", "mkmk", "vert", "vrt2"]
        opts.name_IDs = ["*"]
        opts.name_languages = ["*"]
        sub = subset.Subsetter(options=opts)
        sub.populate(unicodes=keep & supported)
        sub.subset(font)
        # Replace upstream names while preserving the copyright and license.
        names = {1: "Writing Human Reading Fallback", 2: "Regular",
                 3: NAME + "-2.003", 4: "Writing Human Reading Fallback Regular",
                 6: NAME, 16: "Writing Human Reading Fallback", 17: "Regular",
                 20: NAME, 21: "Writing Human Reading Fallback", 22: "Regular",
                 25: "WritingHumanReadingFallback"}
        for record in font["name"].names:
            if record.nameID in names:
                record.string = names[record.nameID]
        cff = font["CFF "].cff
        cff.fontNames[0] = NAME
        cff[0].FullName = names[4]
        cff[0].FamilyName = names[1]
        target = FONTS / (NAME + ".otf")
        font.save(target)
        cmap = font.getBestCmap()
        assert required_latin <= cmap.keys()
        assert catalog <= cmap.keys()
        print(f"{target.name}: {len(cmap)} mapped characters, {target.stat().st_size:,} bytes")
        print("SHA-256", hashlib.sha256(target.read_bytes()).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    build(parser.parse_args().source)
