#!/usr/bin/env python3
"""Replace the kernel inside a stock GKI boot.img with our Image.gz.

Keeps the original v4 header (cmdline, os_version, etc.), partition size and
AVB footer. The generic ramdisk lives in init_boot.img, so ramdisk_size must
be 0 -- stock GKI boot images for asteroids are laid out that way.

Usage: repack_boot.py <stock-boot.img> <Image.gz> <output.img>
"""
import struct
import sys
from pathlib import Path


def align(value, page):
    return (value + page - 1) // page * page


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)

    stock = Path(sys.argv[1]).read_bytes()
    kernel = Path(sys.argv[2]).read_bytes()
    output = Path(sys.argv[3])

    if stock[:8] != b"ANDROID!":
        sys.exit("not an Android boot image")

    header_version = struct.unpack_from("<I", stock, 40)[0]
    header_size = struct.unpack_from("<I", stock, 20)[0]
    ramdisk_size = struct.unpack_from("<I", stock, 12)[0]
    if header_version != 4:
        sys.exit(f"unsupported header_version={header_version} (expected 4)")
    if ramdisk_size:
        sys.exit(f"ramdisk_size={ramdisk_size}: this image needs a ramdisk repack too")

    page = 4096  # boot header v4 uses 4096-byte pages
    kernel_offset = align(header_size, page)

    footer = b""
    if stock[-64:-60] == b"AVBf":
        footer = stock[-64:]

    new_size = len(stock)
    section_end = new_size - len(footer)
    if kernel_offset + len(kernel) > section_end:
        sys.exit("new kernel does not fit in the boot partition")

    header = bytearray(stock[:kernel_offset])
    struct.pack_into("<I", header, 8, len(kernel))

    out = bytearray(header)
    out += kernel
    out += b"\0" * (section_end - len(out))
    out += footer
    output.write_bytes(out)

    print(f"kernel: {len(kernel)} bytes, header v{header_version}, "
          f"cmdline={stock[44:44+1536].split(bytes([0]))[0].decode(errors='replace')!r}")
    print(f"wrote {output} ({len(out)} bytes)")


if __name__ == "__main__":
    main()
