# -*- coding: utf-8 -*-
"""Replace GL22's gl2-svg-mod DoABC with the freshly compiled hybrid exporter."""
import hashlib
import os
import struct
import sys
import zlib

sys.path.insert(0, r'C:\Users\Слава\AppData\Local\Temp\opencode\gctools')
from swfparse import swf_info, iter_tags, get_abc

SRC = r'D:\Мод гача 2\GL22\GL2.swf'
LIB = r'C:\Users\Слава\AppData\Local\Temp\opencode\hybrid\out\app.swf'
OUT = r'C:\Users\Слава\AppData\Local\Temp\opencode\hybrid\out\GL2_hybrid.swf'


def make_tag(code, body):
    if len(body) < 0x3F:
        return struct.pack('<H', (code << 6) | len(body)) + body
    return struct.pack('<HI', (code << 6) | 0x3F, len(body)) + body


def lib_abc(path):
    abcs = get_abc(path)
    print('library ABCs:', [(n, len(a)) for n, a in abcs])
    best = max(abcs, key=lambda t: len(t[1]))
    return best[1]


def main():
    abc = lib_abc(LIB)
    info = swf_info(SRC)
    body = info['body']
    target = None
    for code, name, ds, ln, tl in iter_tags(body, info['header_end']):
        if code == 82:
            target = (ds, ln, tl)
            break
    assert target, 'no DoABC tag'
    ds, ln, tl = target
    flags = struct.unpack_from('<I', body, ds)[0]
    z = body.index(b'\x00', ds + 4)
    label = body[ds + 4:z]
    assert label == b'gl2-svg-mod', label
    inner = struct.pack('<I', flags) + label + b'\x00' + abc
    new_body = body[:tl] + make_tag(82, inner) + body[ds + ln:]
    header = b'CWS' + bytes([info['version']]) + struct.pack('<I', len(new_body) + 8)
    data = header + zlib.compress(new_body, 9)
    with open(OUT, 'wb') as fh:
        fh.write(data)
    print('wrote', OUT, len(data), 'bytes')

    chk = swf_info(OUT)
    abcs = get_abc(OUT)
    assert len(abcs) == 2, len(abcs)
    assert abcs[0][0] == 'gl2-svg-mod'
    assert abcs[0][1] == abc, 'exporter ABC mismatch'
    assert len(abcs[1][1]) == 10728017, len(abcs[1][1])
    print('verify ok: exporter %d, base %d, frames %d' % (len(abcs[0][1]), len(abcs[1][1]), chk['frames']))
    print('sha256', hashlib.sha256(data).hexdigest())


if __name__ == '__main__':
    main()
