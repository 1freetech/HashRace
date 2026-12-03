"""Verify a Godot gameplay PNG and, optionally, its inline public release copy."""

import argparse
from hashlib import sha256
from html.parser import HTMLParser
from io import BytesIO
from pathlib import Path
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

from PIL import Image


class ReleaseImages(HTMLParser):
    def __init__(self, alt):
        super().__init__()
        self.alt = alt
        self.matches = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "img" and attrs.get("alt") == self.alt:
            self.matches.append(attrs)


def decode(payload):
    with Image.open(BytesIO(payload)) as img:
        if img.format != "PNG" or img.size != (1440, 900):
            raise ValueError(f"Unexpected gameplay image format or size: {img.format} {img.size}")
        img.verify()
    with Image.open(BytesIO(payload)) as img:
        img.load()


def read_public(url):
    if urlsplit(url).scheme != "https":
        raise ValueError(f"Not an HTTPS URL: {url}")
    request = Request(url, headers={"User-Agent": "HashRace-release-verification/1.0"})
    with urlopen(request, timeout=30) as response:
        if response.status != 200:
            raise ValueError(f"{url} returned {response.status}")
        return response.read()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rendered_png", type=Path)
    parser.add_argument("--compare-local", type=Path)
    parser.add_argument("--request", nargs=3, metavar=("PAGE", "ALT", "ASSET"))
    args = parser.parse_args()
    original = args.rendered_png.read_bytes()
    decode(original)
    if args.compare_local:
        uploaded = args.compare_local.read_bytes()
        decode(uploaded)
        if uploaded != original:
            raise ValueError("Uploaded bytes differ from the exact rendered PNG")
    if args.request:
        page, alt, asset = args.request
        images = ReleaseImages(alt)
        images.feed(read_public(page).decode("utf-8"))
        if len(images.matches) != 1:
            raise ValueError(f"Expected one inline gameplay image, found {len(images.matches)}")
        image = images.matches[0]
        if image.get("data-canonical-src", image.get("src")) != asset:
            raise ValueError("Release points to a different asset than the verified screenshot")
        public = read_public(image["src"])
        decode(public)
        if public != original:
            raise ValueError("Public inline image differs from the exact rendered PNG")
    print(f"Decoded gameplay PNG SHA-256: {sha256(original).hexdigest()}")


if __name__ == "__main__":
    main()
