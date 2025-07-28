#!/usr/bin/env python
'''
Copyright    : Copyright (c) 2024 by Rockchip. All right reserved.
Filename     : rkcfa_core.py
Creacted By  : vance.wu@rock-chips.com
Creacted Date: 2025-01-07
Description  :
Modify Date  : 2025-01-07
'''

# import os
import sys
import numpy as np
from PIL import Image

class RkCfaPlatformInfo:
    def __init__(self, name, enum_idx, pattern, is_pattern_mirror=False, ed_coefs=[[0, 0, 7], [2, 4, 1]], ed_factor=16):
        self.name = name
        self.enum_idx = enum_idx
        self.pattern = np.array(pattern)
        self.is_pattern_mirror = is_pattern_mirror
        self.ed_coefs = np.array(ed_coefs)
        self.ed_factor = ed_factor

g_cfa_support_platforms = {
    # name, enum_idx(same to 'rkcfa_platform'), cfa_pattern(2D array, 0=R/1=G/2=B/3=W/4=Gray), is_pattern_mirror, ed_coefs(2D array), ed_factor
    'COMMON':   RkCfaPlatformInfo('COMMON',    0, [[4, 4, 4], [4, 4, 4], [4, 4, 4]], False, [[0, 0, 7], [2, 4, 1]], 16),
    'EC060KC1': RkCfaPlatformInfo('EC060KC1',  1, [[0, 1, 2], [1, 2, 0], [2, 0, 1]], False, [[0, 0, 3], [7, 0, 5]], 16),
    'EC070KC1': RkCfaPlatformInfo('EC070KC1',  4, [[1, 2, 0], [2, 0, 1], [0, 1, 2]], False, [[0, 0, 3], [7, 0, 5]], 16),
    'EC078KH6': RkCfaPlatformInfo('EC078KH6',  6, [[1, 2, 0], [2, 0, 1], [0, 1, 2]], False, [[0, 0, 3], [7, 0, 5]], 16),
    'EC103KH3': RkCfaPlatformInfo('EC103KH3',  7, [[0, 2, 1], [1, 0, 2], [2, 1, 0]], False, [[0, 0, 4], [0, 4, 7]], 16),
    'OPM103E5': RkCfaPlatformInfo('OPM103E5',  9, [[2, 3],[1, 0]], True,  [[0, 0, 0, 4, 4], [1, 2, 2, 2, 1]], 16),
    'OPM133C1': RkCfaPlatformInfo('OPM133C1', 10, [[2, 3],[1, 0]], False, [[0, 0, 0, 4, 4], [1, 2, 2, 2, 1]], 16),
    }

class RkCfaPatternInfo:
    def __init__(self, name, enum_idx, pattern, ed_coefs=[[0, 0, 7], [2, 4, 1]], ed_factor=16):
        self.name = name
        self.enum_idx = enum_idx
        self.pattern = np.array(pattern)
        self.ed_coefs = np.array(ed_coefs)
        self.ed_factor = ed_factor

g_cfa_support_patterns = {
    'GRAY':             RkCfaPatternInfo('COMMON',        0x0000, [[4, 4, 4], [4, 4, 4], [4, 4, 4]], [[0, 0, 7], [2, 4, 1]], 16),
    '3X3_RGBGBRBRG':    RkCfaPatternInfo('3X3_RGBGBRBRG', 0x1000, [[0, 1, 2], [1, 2, 0], [2, 0, 1]], [[0, 0, 3], [7, 0, 5]], 16),
    '3X3_GBRBRGRGB':    RkCfaPatternInfo('3X3_GBRBRGRGB', 0x1001, [[1, 2, 0], [2, 0, 1], [0, 1, 2]], [[0, 0, 3], [7, 0, 5]], 16),
    '3x3_RBGGRBBGR':    RkCfaPatternInfo('3x3_RBGGRBBGR', 0x1002, [[0, 2, 1], [1, 0, 2], [2, 1, 0]], [[0, 0, 4], [0, 4, 7]], 16),
    '2x2_BWGR':         RkCfaPatternInfo('2x2_BWGR',      0x2000, [[2, 3],[1, 0]], [[0, 0, 0, 4, 4], [1, 2, 2, 2, 1]], 16),
    '2x2_RGWB':         RkCfaPatternInfo('2x2_RGWB',      0x2001, [[0, 1],[3, 2]], [[0, 0, 0, 4, 4], [1, 2, 2, 2, 1]], 16),
}

def dither_ec(img: np.ndarray, ed_coefs, ed_factor, target_bit=4):
    step = 255 / ((1 << target_bit) - 1)
    rnd = step // 2

    H, W = img.shape[0], img.shape[1]
    CH, CW = ed_coefs.shape[0], ed_coefs.shape[1]
    assert(CW <= 5 and CH == 2)
    pad = CW // 2

    ed_coefs = ed_coefs.astype(np.float32) / ed_factor
    ed_coefs = ed_coefs.reshape(-1)[pad+1:]
    error_buf = np.zeros((CH, W + 2 * pad), dtype=np.int16)

    if CW == 3:
        for y in range(H):
            error_row0 = error_buf[y%CH, :].view()
            error_row1 = error_buf[(y+1)%CH, :].view()
            for x in range(W):
                j = pad + x
                errVal = error_row0[j - 1] * ed_coefs[3] + error_row0[j] * ed_coefs[2] + error_row0[j + 1] * ed_coefs[1] + error_row1[j - 1] * ed_coefs[0]
                # errVal = np.dot(error_row0[j - 1:j + 2], ed_coefs[3:0:-1]) + error_row1[j - 1] * ed_coefs[0]
                oldVal = img[y, x] + np.floor(errVal)
                newVal = (oldVal + rnd) // step * step
                newVal = np.clip(newVal, 0, 255)
                img[y, x] = newVal
                error_row1[j] = oldVal - newVal
            error_row0[:] = 0 # reset to 0 for next row
    elif CW == 5:
        for y in range(H):
            error_row0 = error_buf[y%CH, :].view()
            error_row1 = error_buf[(y+1)%CH, :].view()
            for x in range(W):
                j = pad + x
                errVal = error_row0[j - 2] * ed_coefs[6] + error_row0[j - 1] * ed_coefs[5] + error_row0[j] * ed_coefs[4] + \
                    error_row0[j + 1] * ed_coefs[3] + error_row0[j + 2] * ed_coefs[2] + error_row1[j - 2] * ed_coefs[1] + error_row1[j - 1] * ed_coefs[0]
                oldVal = img[y, x] + np.floor(errVal)
                newVal = (oldVal + rnd) // step * step
                newVal = np.clip(newVal, 0, 255)
                img[y, x] = newVal
                error_row1[j] = oldVal - newVal
            error_row0[:] = 0 # reset to 0 for next row

    return img


def c2p_input2pattern(img: np.ndarray, pattern: str, dither8to4=True):
    '''
    color/gray image to pattern image
    support image format: rgba(U8C4), rgb(U8C3), gray(U8C1)
    return pattern image(U8C1) with the low 4bits cleared
    '''

    if pattern in g_cfa_support_patterns:
        pf_info = g_cfa_support_patterns[pattern]
    else:
        print(f'Error: pattern {pattern} is not supported!')
        return None

    H, W, C = img.shape[0], img.shape[1], img.shape[2]
    PH, PW = pf_info.pattern.shape[0], pf_info.pattern.shape[1]

    # COMMON(grayscale) pattern
    if pf_info.name == 'COMMON':
        if C == 1:
            dst = img.copy()
        else:
            dst = img[:,:,0] * 0.299 + img[:,:,1] * 0.587 + img[:,:,2] * 0.114
            dst = np.round(dst).astype(np.uint8)

    # 2x2 RGBW CFA pattern
    elif pf_info.name.startswith('2x2'):
        assert(PH == 2 and PW == 2)
        assert(np.max(pf_info.pattern) <= 3)
        white = np.min(img, axis=2)
        pidx0, pidx1, pidx2, pidx3 = np.ravel(pf_info.pattern) # flattern pattern to 1D array
        dst = np.zeros((H, W), dtype=np.uint8)
        dst[0:H:2, 0:W:2] = img[0:H:2, 0:W:2, pidx0] if pidx0 != 3 else white[0:H:2, 0:W:2]
        dst[0:H:2, 1:W:2] = img[0:H:2, 1:W:2, pidx1] if pidx1 != 3 else white[0:H:2, 1:W:2]
        dst[1:H:2, 0:W:2] = img[1:H:2, 0:W:2, pidx2] if pidx2 != 3 else white[1:H:2, 0:W:2]
        dst[1:H:2, 1:W:2] = img[1:H:2, 1:W:2, pidx3] if pidx3 != 3 else white[1:H:2, 1:W:2]

    # 3x3 RGB CFA pattern
    else:
        assert(PH == 3 and PW == 3)
        assert(np.max(pf_info.pattern) <= 2)
        full_pattern = np.tile(pf_info.pattern, ((H + PH - 1)//PH, (W + PW - 1)//PW)).astype(np.uint8)
        full_pattern = full_pattern[:H, :W]
        dst = np.zeros((H, W), dtype=np.uint8)
        dst += np.where(full_pattern == 0, img[:,:,0], 0)
        dst += np.where(full_pattern == 1, img[:,:,1], 0)
        dst += np.where(full_pattern == 2, img[:,:,2], 0)

    if dither8to4:
        dst = dither_ec(dst, pf_info.ed_coefs, pf_info.ed_factor, target_bit=4)

    return dst & 0xF0


if __name__ == '__main__':
    if len(sys.argv) > 2:
        try:
            img = Image.open(sys.argv[1])
            pattern = sys.argv[2]
            dither8to4 = int(sys.argv[3]) if len(sys.argv) > 3 else 1
            dst = c2p_input2pattern(np.array(img), pattern, dither8to4)
            outfile = sys.argv[4] if len(sys.argv) > 4 else 'output.png'
            Image.fromarray(dst, mode='L').save(outfile)
            print(f'save result to {outfile}.')
        except Exception as err:
            print(f'Error: {err}!')
    else:
        print(f'Usage: python {__file__} <input_image> <pattern_name> [dither8to4]')
