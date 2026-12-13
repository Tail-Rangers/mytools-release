#!/usr/bin/env python3
"""生成应用图标：macOS 用的 .iconset 与 Windows 用的 .ico。

图形与托盘图标（源码里的 `src/tray/icon.rs`）一致：2×2 排列的白色圆角方块。
只依赖 Python 标准库，PNG 与 ICO 都由这里写出，不引入 Pillow 之类的第三方包。

用法：
    python3 scripts/make-icons.py --out dist/icons
"""

import argparse
import struct
import zlib
from pathlib import Path

# 底板颜色与界面主色一致（主题里的 `chart.2` / `chart.4`），自上而下渐变。
ACCENT_TOP = (59, 130, 246)
ACCENT_BOTTOM = (29, 78, 216)
TILE_COLOR = (255, 255, 255)

# `iconutil` 要求这套固定文件名，括号里是像素尺寸。
ICONSET_FILES = {
    "icon_16x16.png": 16,
    "icon_16x16@2x.png": 32,
    "icon_32x32.png": 32,
    "icon_32x32@2x.png": 64,
    "icon_128x128.png": 128,
    "icon_128x128@2x.png": 256,
    "icon_256x256.png": 256,
    "icon_256x256@2x.png": 512,
    "icon_512x512.png": 512,
    "icon_512x512@2x.png": 1024,
}

# Windows 资源管理器、任务栏与安装程序用到的小尺寸。256 以内都有用。
ICO_SIZES = (16, 24, 32, 48, 64, 128, 256)


def rounded_rect_distance(dx, dy, half, radius):
    """点 (dx, dy)（相对中心）到圆角正方形的有符号距离，与托盘图标用的是同一个式子。"""
    qx = abs(dx) - (half - radius)
    qy = abs(dy) - (half - radius)
    outside = (max(qx, 0.0) ** 2 + max(qy, 0.0) ** 2) ** 0.5
    return outside + min(max(qx, qy), 0.0) - radius


def coverage(distance):
    """有符号距离换算成像素覆盖率，边缘因此不会有锯齿。"""
    return min(max(0.5 - distance, 0.0), 1.0)


def render(size):
    """返回 `size`² 的 RGBA 像素，按行优先排列。"""
    side = float(size)
    plate_half = side / 2.0
    # macOS 图标的圆角方形：半径约为边长的 22.37%。
    plate_radius = side * 0.2237

    # 方块铺在一块居中的内框里，间距与留白按托盘图标的比例。
    inner = side * 0.70
    inner_left = (side - inner) / 2.0
    inner_right = inner_left + inner
    margin = inner * 3.0 / 32.0
    gap = inner * 2.0 / 32.0
    tile_side = (inner - margin * 2.0 - gap) / 2.0
    tile_radius = tile_side / 4.0
    tile_half = tile_side / 2.0

    offset = tile_side / 2.0 + gap / 2.0
    centers = (
        (side / 2 - offset, side / 2 - offset),
        (side / 2 + offset, side / 2 - offset),
        (side / 2 - offset, side / 2 + offset),
        (side / 2 + offset, side / 2 + offset),
    )

    rows = []
    for y in range(size):
        # 渐变只与纵向位置有关，每一行算一次底色。
        t = (y + 0.5) / side
        background = tuple(
            round(top + (bottom - top) * t)
            for top, bottom in zip(ACCENT_TOP, ACCENT_BOTTOM)
        )
        ry = y + 0.5
        row = bytearray()
        for x in range(size):
            rx = x + 0.5
            plate = coverage(
                rounded_rect_distance(rx - plate_half, ry - plate_half, plate_half, plate_radius)
            )
            if plate <= 0.0:
                row += b"\0\0\0\0"
                continue

            tiles = 0.0
            if inner_left <= rx <= inner_right and inner_left <= ry <= inner_right:
                # 方块之间互不重叠，覆盖率相加不会超过 1。
                for cx, cy in centers:
                    tiles += coverage(
                        rounded_rect_distance(rx - cx, ry - cy, tile_half, tile_radius)
                    )
                tiles = min(tiles, 1.0)

            row += bytes(
                (
                    round(background[0] + (TILE_COLOR[0] - background[0]) * tiles),
                    round(background[1] + (TILE_COLOR[1] - background[1]) * tiles),
                    round(background[2] + (TILE_COLOR[2] - background[2]) * tiles),
                    round(plate * 255),
                )
            )
        rows.append(bytes(row))
    return rows


def png_bytes(size, rows):
    """把渲染结果写成 PNG（RGBA，无滤波）。"""

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    header = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    raw = b"".join(b"\0" + row for row in rows)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def ico_bytes(images):
    """写成 PNG 内嵌的 ICO：Vista 之后的 Windows 都支持这种形式。"""
    count = len(images)
    offset = 6 + 16 * count
    entries = bytearray()
    payload = bytearray()
    for size, data in images:
        # 尺寸 256 在目录项里记为 0。
        dimension = 0 if size >= 256 else size
        entries += struct.pack(
            "<BBBBHHII", dimension, dimension, 0, 0, 1, 32, len(data), offset
        )
        offset += len(data)
        payload += data
    return struct.pack("<HHH", 0, 1, count) + bytes(entries) + bytes(payload)


def main():
    parser = argparse.ArgumentParser(description="生成 MyTools 的应用图标")
    parser.add_argument("--out", default="dist/icons", help="输出目录，默认 dist/icons")
    args = parser.parse_args()

    out = Path(args.out)
    iconset = out / "AppIcon.iconset"
    iconset.mkdir(parents=True, exist_ok=True)

    cache = {}

    def image(size):
        if size not in cache:
            cache[size] = png_bytes(size, render(size))
        return cache[size]

    for name, size in ICONSET_FILES.items():
        (iconset / name).write_bytes(image(size))

    (out / "AppIcon.ico").write_bytes(ico_bytes([(size, image(size)) for size in ICO_SIZES]))
    (out / "AppIcon-1024.png").write_bytes(image(1024))

    print(f"已生成 PNG 图标集与 .ico：{out}")
    for path in sorted(out.iterdir()):
        print(f"  {path.name}")


if __name__ == "__main__":
    main()
