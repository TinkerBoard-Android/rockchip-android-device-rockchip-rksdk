#!/usr/bin/env python
'''
Copyright    : Copyright (c) 2024 Rockchip Electronics Co. Ltd. All right reserved.
Filename     : eink_logo.py
Creacted By  : zhibin.huang@rock-chips.com
Creacted Date: 2025-01-17
Description  :
Modify Date  : 2025-01-20
'''

import numpy as np
from PIL import Image
import argparse
import os
import struct
from enum import IntEnum
from rkcfa_core import *

RK_BLK_SIZE = 512
def ALIGN(x, y):
    return (x + y - 1) & ~(y - 1)

cfa_support_platforms = {
    0:  "GRAY",
    1:  "EC060KC1",
    4:  "EC070KC1",
    6:  "EC078KH6",
    7:  "EC103KH3",
    9:  "OPM103E5",
    10: "OPM133C1",
    0x1000: "3X3_RGBGBRBRG",
    0x1001: "3X3_GBRBRGRGB",
    0x1002: "3x3_RBGGRBBGR",
    0x2000: "2x2_BWGR",
    0x2001: "2x2_RGWB"
}

def cfa_support_platform_by_index(idx):
    if idx == 1:
        return cfa_support_platforms[0x1000]
    elif idx == 4 or idx == 6:
        return cfa_support_platforms[0x1001]
    elif idx == 7:
        return cfa_support_platforms[0x1002]
    elif idx == 9 or idx == 10:
        return cfa_support_platforms[0x2000]
    elif idx in cfa_support_platforms:
        return cfa_support_platforms[idx]
    else:
        print("unsupport panel color: {}({}), choose default panel color: {}".format(idx, hex(idx), cfa_support_platforms[0]))
        return cfa_support_platforms[0]

class logo_type(IntEnum):
    EINK_LOGO_RESET = 0
    EINK_LOGO_UBOOT = 1 << 0
    EINK_LOGO_KERNEL = 1 << 1
    EINK_LOGO_CHARGING_0 = 1 << 2
    EINK_LOGO_CHARGING_1 = 1 << 3
    EINK_LOGO_CHARGING_2 = 1 << 4
    EINK_LOGO_CHARGING_3 = 1 << 5
    EINK_LOGO_CHARGING_4 = 1 << 6
    EINK_LOGO_CHARGING_5 = 1 << 7
    EINK_LOGO_CHARGING_LOWPOWER = 1 << 8
    EINK_LOGO_POWEROFF = 1 << 9
    EINK_LOGO_UNMIRROR_TEMP_BUF = 1 << 10

logo_pic = {
    logo_type.EINK_LOGO_UBOOT: "eink_logo/uboot_logo/uboot.bmp",
    logo_type.EINK_LOGO_KERNEL: "eink_logo/kernel_logo/kernel.bmp",
    logo_type.EINK_LOGO_POWEROFF: "eink_logo/uboot_logo/poweroff.bmp",
    logo_type.EINK_LOGO_CHARGING_0: "eink_logo/uboot_logo/battery_0.bmp",
    logo_type.EINK_LOGO_CHARGING_1: "eink_logo/uboot_logo/battery_1.bmp",
    logo_type.EINK_LOGO_CHARGING_2: "eink_logo/uboot_logo/battery_2.bmp",
    logo_type.EINK_LOGO_CHARGING_3: "eink_logo/uboot_logo/battery_3.bmp",
    logo_type.EINK_LOGO_CHARGING_4: "eink_logo/uboot_logo/battery_4.bmp",
    logo_type.EINK_LOGO_CHARGING_5: "eink_logo/uboot_logo/battery_5.bmp",
    logo_type.EINK_LOGO_CHARGING_LOWPOWER: "eink_logo/uboot_logo/battery_fail.bmp"
}
logo_count = 0

screen_w = 0
screen_h = 0
logo_o = 0
logo_w = 0
logo_h = 0

data_size = 0
out_file = "logo.img"
platform = cfa_support_platforms[0]

version = "1.00"

logo_part_header_format = '4sIIII4s10I'
logo_part_header_size = struct.calcsize(logo_part_header_format)
def create_logo_part_header(magic, total_size, screen_width, screen_height, logo_count, version):
    rsv = (0,) * 10
    header = struct.pack(logo_part_header_format, magic.encode(), total_size, screen_width, screen_height, logo_count, version.encode(), *rsv)
    return header

grayscale_header_format = '4shhhhIII2I'
grayscale_header_size = struct.calcsize(grayscale_header_format)
def create_grayscale_header(magic, x, y, w, h, logo_type, data_offset, data_size):
    rsv = (0, 0)
    header = struct.pack(grayscale_header_format, magic.encode(), x, y, w, h, logo_type, data_offset, data_size, *rsv)
    return header

logo_info_format = logo_part_header_format + (grayscale_header_format * 14)
logo_info_size = struct.calcsize(logo_info_format)
def create_logo_info(logo_part_header, grayscale_headers):
    grayscale_header_bytes = b''.join(grayscale_headers)
    header = logo_part_header + grayscale_header_bytes
    return header

def convert_to_4bit_binary(img: np.ndarray):
    pixels = img.astype(np.uint8).reshape(-1, 2)
    binary_data = (pixels[:, 1] & 0xf0) | (pixels[:, 0] >> 4)
    binary_data = binary_data.tobytes()
    return binary_data

def write_aligned(f, data):
    padding_length = ALIGN(len(data), RK_BLK_SIZE) - len(data)
    padding = bytes(padding_length)
    f.write(data)
    f.write(padding)

def int_or_hex(value):
    try:
        return int(value)
    except ValueError:
        if value.startswith('0x') or value.startswith('0X'):
            try:
                return int(value, 16)
            except ValueError:
                raise argparse.ArgumentTypeError("Invalid integer or hex value: {}".format(value))
        else:
            raise argparse.ArgumentTypeError("Invalid integer or hex value: {}".format(value))

def parse_args():
    global logo_pic, screen_w, screen_h, logo_o, logo_w, logo_h, out_file, platform

    parser = argparse.ArgumentParser()
    parser.add_argument("--uboot-logo", type=str, help="Pack uboot logo to logo.img from given path", default=logo_pic[logo_type.EINK_LOGO_UBOOT])
    parser.add_argument("--kernel-logo", type=str, help="Pack kernel logo to logo.img from given path", default=logo_pic[logo_type.EINK_LOGO_KERNEL])
    parser.add_argument("--poweroff-logo", type=str, help="Pack power off logo to logo.img from given path", default=logo_pic[logo_type.EINK_LOGO_POWEROFF])
    parser.add_argument("--charge-logo", nargs='+', help="Pack charge logos to logo.img from given path", default=[path for key, path in logo_pic.items() if logo_type.EINK_LOGO_CHARGING_0 <= key <= logo_type.EINK_LOGO_CHARGING_LOWPOWER])
    parser.add_argument("--orientation", type=int, help="Set the orientation of logo", default=logo_o)
    parser.add_argument("--screen-width", type=int, help="Set the width of screen", default=screen_w)
    parser.add_argument("--screen-height", type=int, help="Set the height of screen", default=screen_h)
    parser.add_argument("--output", type=str, help="Output logo.img to given path", default=out_file)
    parser.add_argument("--platform", type=int_or_hex, help="Set platform name", default=0)
    args = parser.parse_args()

    if (os.path.exists(args.uboot_logo) == False):
        print("uboot logo", args.uboot_logo, "not exist")
        exit(1)
    logo_pic[logo_type.EINK_LOGO_UBOOT] = args.uboot_logo
    if (os.path.exists(args.kernel_logo) == False):
        print("kernel logo", args.kernel_logo, "not exist")
        exit(1)
    logo_pic[logo_type.EINK_LOGO_KERNEL] = args.kernel_logo
    if (os.path.exists(args.poweroff_logo) == False):
        print("poweroff logo", args.poweroff_logo, "not exist")
        exit(1)
    logo_pic[logo_type.EINK_LOGO_POWEROFF] = args.poweroff_logo
    if (len(args.charge_logo) != 7):
        print("charge logo count not match")
        exit(1)
    i = 0
    for type in logo_pic:
        if (type < logo_type.EINK_LOGO_CHARGING_0 or type > logo_type.EINK_LOGO_CHARGING_LOWPOWER):
            continue
        if (os.path.exists(args.charge_logo[i]) == False):
            print("charge logo", args.charge_logo[i], "not exist")
            exit(1)
        logo_pic[type] = args.charge_logo[i]
        i += 1
    screen_w = args.screen_width
    screen_h = args.screen_height
    logo_o = args.orientation
    if (logo_o == 90 or logo_o == 270):
        logo_w, logo_h = screen_h, screen_w
    else:
        logo_w, logo_h = screen_w, screen_h
    out_file = args.output
    out_dir = os.path.abspath(os.path.dirname(out_file))
    if not os.path.exists(out_dir):
        os.makedirs(out_dir)
    out_file = os.path.join(out_dir, os.path.basename(out_file))
    platform = cfa_support_platform_by_index(args.platform)

if __name__ == "__main__":
    parse_args()

    logo_pic_items = list(logo_pic.items())

    logo_count = len(logo_pic_items)
    grayscale_headers = []
    data_offset = logo_info_size
    for type, path in logo_pic_items:
        if (logo_w == 0 or logo_h == 0):
            img = Image.open(path)
            logo_w = img.size[0]
            logo_h = img.size[1]
            if (logo_o == 90 or logo_o == 270):
                screen_w, screen_h = logo_h, logo_w
            else:
                screen_w, screen_h = logo_w, logo_h

        if (data_size == 0):
            data_size = int(screen_w * screen_h / 2)
            total_size = logo_info_size + 14 * data_size

            logo_part_header = create_logo_part_header("RKEL", total_size, screen_w, screen_h, logo_count, version)

            print("screen_width:", screen_w, "screen height:", screen_h, "output path:", out_file, "panel color:", platform)

        print("type: {type}, offset: {offset}, size: {size}".format(type=type.name, offset=data_offset, size=data_size))
        grayscale_headers.append(create_grayscale_header("GR04", 0, 0, screen_w, screen_h, type, data_offset, data_size))

        data_offset += ALIGN(data_size, RK_BLK_SIZE)

    print("total_size:", total_size)

    grayscale_headers += [b'\x00' * grayscale_header_size] * (14 - len(grayscale_headers))
    logo_info = create_logo_info(logo_part_header, grayscale_headers)

    with open(out_file, "wb") as f:
        f.write(logo_info)
        for type, path in logo_pic_items:
            # if platform != 'COMMON':
            #     print("platform not support")
            # else:
            #     img = np.array(Image.open(path).convert('L').resize((screen_w, screen_h)).getdata(), dtype=np.uint8)
            #     binary = convert_to_4bit_binary(img)
            #     print(type, path, len(binary))
            #     write_aligned(f, binary)

            img = Image.open(path).rotate(angle=-logo_o, expand=True).resize((screen_w, screen_h))
            dither8to4 = 0
            img =  c2p_input2pattern(np.array(img), platform, dither8to4)
            # with open("{type}_{width}x{height}_y4.bin".format(type=type.name, width=screen_w, height=screen_h), "wb") as f1:
            #     f1.write(img.tobytes())
            binary = convert_to_4bit_binary(img)
            print(type, path, len(binary))
            write_aligned(f, binary)
            print("pack {type}: {path} success".format(type=type.name, path=path))
    print("pack logo to {} success".format(out_file))
