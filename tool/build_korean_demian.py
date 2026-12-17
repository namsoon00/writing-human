#!/usr/bin/env python3
"""Build the private Korean Demian edition for mobile or owner-only web preview."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile
from zipfile import ZipFile

from build_published_ios import prepare_ios, verified_revision, verify_signatures
from published_source import ROOT, prepare_native_hook, run


ASSET = Path("assets/native_catalog/demian")
ORIGINAL_SHA = "83e755914ce46ab0d8deed541abac87710c017f1a73a4cc7af0ea002504e5b48"
IMAGE_NAMES = {
    "images/01-bridge.jpg",
    "images/04-sparrowhawk.jpg",
    "images/05-reply.jpg",
    "images/06-fire.jpg",
    "images/07-garden.jpg",
}
DEFINE = "--dart-define=WRITING_HUMAN_KOREAN_DEMIAN=true"
BUILDS = {
    "ios-simulator": (["ios", "--simulator", "--debug"], "ios/iphonesimulator/Runner.app"),
    "ios-device": (["ios", "--release"], "ios/iphoneos/Runner.app"),
    "ios-unsigned": (["ios", "--no-codesign", "--release"], "ios/iphoneos/Runner.app"),
    "android-apk": (["apk", "--debug"], "app/outputs/flutter-apk/app-debug.apk"),
    "sites-preview": (None, "dist"),
}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def stage_edition(package, checkout):
    with ZipFile(package) as bundle:
        def read_json(name):
            return json.loads(bundle.read(name))

        metadata = read_json("edition-info.json")
        requirements = {
            "title": "데미안",
            "language": "ko",
            "originalLanguage": "de",
            "publicationStatus": "app_edition",
            "sourceSha256": ORIGINAL_SHA,
            "chapters": 9,
            "artworks": 5,
            "alignedSourceParagraphs": 780,
            "editoriallyReviewedParagraphs": 780,
            "automaticDraftParagraphs": 0,
            "rightsScope": "대한민국 설치형 앱 수록",
        }
        if any(metadata.get(key) != value for key, value in requirements.items()):
            raise ValueError("The private package must be the reviewed Korean app edition")
        chapters = read_json("demian-ko.json")
        if len(chapters) != 9 or any(
            not isinstance(chapter.get("title"), str)
            or not chapter.get("paragraphs")
            or any(not isinstance(p, str) or not p.strip() for p in chapter["paragraphs"])
            for chapter in chapters
        ):
            raise ValueError("Expected the foreword and all eight nonempty chapters")

        positions = read_json("paragraph-map.json")
        ids = [row["paragraphId"] for row in positions]
        covered = [set() for _ in chapters]
        if len(ids) != 780 or len(set(ids)) != 780 or ids != sorted(ids):
            raise ValueError("Expected 780 unique source entries in order")
        for row in positions:
            chapter = row["chapterIndex"]
            first, last = row["firstParagraphIndex"], row["lastParagraphIndex"]
            if (
                not 0 <= chapter < len(chapters)
                or not row["paragraphId"].startswith(f"{chapter:02}-")
                or row["reviewedAgainstGerman"] is not True
                or not 0 <= first <= last < len(chapters[chapter]["paragraphs"])
            ):
                raise ValueError("Invalid source alignment or an unreviewed entry")
            for index in range(first, last + 1):
                if index in covered[chapter]:
                    raise ValueError("Two source entries map to the same translated paragraph")
                covered[chapter].add(index)
        for chapter, indices in zip(chapters, covered):
            if indices != {i for i, text in enumerate(chapter["paragraphs"]) if text != "·"}:
                raise ValueError("The reviewed entries must cover all translated paragraphs")

        illustrations = read_json("app-illustrations.json")
        if len(illustrations) != len(IMAGE_NAMES) or {
            entry["asset"] for entry in illustrations
        } != IMAGE_NAMES:
            raise ValueError("The edition must include the five reviewed illustrations")

        files = {}
        for entry in illustrations:
            chapter = entry["chapterIndex"]
            index = entry["afterParagraphIndex"]
            name = entry["asset"]
            image = bundle.read(name)
            if (
                digest(image) != entry["sha256"]
                or not 0 <= chapter < len(chapters)
                or index not in covered[chapter]
            ):
                raise ValueError(f"Invalid image or position: {name}")
            scenes = chapters[chapter].setdefault("illustrations", {})
            if index in scenes:
                raise ValueError("Two illustrations follow the same paragraph")
            scenes[index] = name
            files[name] = image
        files["ko.json"] = json.dumps(chapters, ensure_ascii=False).encode("utf-8")

    directory = checkout / ASSET
    directory.mkdir(parents=True)
    for name, data in files.items():
        path = directory / name
        path.parent.mkdir(exist_ok=True)
        path.write_bytes(data)

    pubspec = checkout / "pubspec.yaml"
    yaml = pubspec.read_text()
    section = "  assets:\n"
    if yaml.count(section) != 1:
        raise RuntimeError("Expected exactly one Flutter assets section")
    pubspec.write_text(yaml.replace(section, (
        f"{section}    - {ASSET}/ko.json\n    - {ASSET}/images/\n"
    )))
    return {name: digest(data) for name, data in files.items()}


def verify_build(artifact, hashes):
    if artifact.is_dir():
        bundle_root = (
            "client/assets" if artifact.name == "dist"
            else "Frameworks/App.framework/flutter_assets"
        )
        bundle = artifact / bundle_root / ASSET
        observed = {name: digest((bundle / name).read_bytes()) for name in hashes}
    else:
        with ZipFile(artifact) as apk:
            bundle = Path("assets/flutter_assets") / ASSET
            observed = {name: digest(apk.read(str(bundle / name))) for name in hashes}
    if observed != hashes:
        raise RuntimeError("The built app does not contain the reviewed assets")


def build_edition(edition, output, targets, revision, verify_reader=False):
    edition, output = edition.resolve(), output.resolve()
    if output == ROOT or ROOT in output.parents or output.exists():
        raise ValueError("Choose a new private output directory outside this source checkout")
    if shutil.disk_usage(ROOT).free < 10 * 1024**3:
        raise ValueError("Free at least 10 GiB before building an app")

    output.mkdir(parents=True, mode=0o700)
    with tempfile.TemporaryDirectory(prefix="writing-human-demian-") as temp:
        scratch = Path(temp)
        print(f"Private build staging: {scratch}", flush=True)
        checkout = scratch / "source"
        checkout.mkdir()
        archive = scratch / "source.tar"
        run("git", "archive", "--format=tar", "-o", str(archive), revision)
        run("tar", "-xf", str(archive), "-C", str(checkout))
        archive.unlink()
        hashes = stage_edition(edition, checkout)
        if any(target.startswith("ios-") for target in targets):
            prepare_ios(checkout, revision)
        else:
            prepare_native_hook(checkout)
        if verify_reader:
            test_args = (
                DEFINE, "test/bookshelf_test.dart", "--plain-name",
                "The private Demian bundle opens the complete Korean edition",
            )
            if any(target != "sites-preview" for target in targets):
                run("flutter", "test", *test_args, cwd=checkout)
            if "sites-preview" in targets:
                run("flutter", "test", "--platform", "chrome", *test_args, cwd=checkout)
        for target in dict.fromkeys(targets):
            flags, relative = BUILDS[target]
            if target == "sites-preview":
                run("node", "tool/build_site.mjs", "--private-demian-preview", cwd=checkout)
                artifact = checkout / relative
            else:
                run("flutter", "build", *flags, DEFINE, cwd=checkout)
                artifact = checkout / "build" / relative
            if target == "ios-device":
                verify_signatures(artifact, scratch)
                if not verified_revision(artifact, revision):
                    raise RuntimeError("The iPhone app has an expired provisioning profile")
            verify_build(artifact, hashes)
            destination = output / target
            destination.mkdir()
            if artifact.is_dir():
                shutil.copytree(artifact, destination / artifact.name, symlinks=True)
            else:
                shutil.copy2(artifact, destination / artifact.name)
            (destination / "receipt.json").write_text(json.dumps({
                "revision": revision,
                "target": target,
                "editionZipSha256": digest(edition.read_bytes()),
                "bundledAssetSha256": hashes,
            }, indent=2) + "\n")
            print(destination, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("edition", type=Path, help="Private, completed app edition ZIP")
    parser.add_argument("output", type=Path, help="New private output directory")
    parser.add_argument("targets", nargs="+", choices=sorted(BUILDS))
    parser.add_argument("--verify-reader", action="store_true")
    args = parser.parse_args()
    revision = run("git", "rev-parse", "HEAD", capture=True).strip()
    try:
        build_edition(args.edition, args.output, args.targets, revision, args.verify_reader)
    except ValueError as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
