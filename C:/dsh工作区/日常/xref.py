#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""AArch64 static helpers: xref to literal VA (ADRP+ADD / ADRP+LDR), decode one insn."""
import sys, struct
sys.path.insert(0, r'C:\dsh工作区\日常')
from elfre import Elf

def u32(b, off): return int.from_bytes(b[off:off+4], 'little')

def find_xref(e, va_target, scan=None):
    text = e.sec('.text')
    start, end = text['off'], text['off'] + text['size']
    b = e.b
    hits = []
    pages = {}
    for off in range(start, end, 4):
        insn = u32(b, off)
        # ADRP: 1xx1 0000 ... op=1
        if (insn & 0x9F000000) == 0x90000000:
            rd = insn & 0x1f
            immlo = (insn >> 29) & 0x3
            immhi = (insn >> 5) & 0x7ffff
            imm = (immhi << 2) | immlo
            if imm & (1 << 20): imm -= 1 << 21
            pc = e.f2v(off) or off
            page = (pc & ~0xfff) + (imm << 12)
            pages[rd] = (page, off)
        elif (insn & 0x7F800000) == 0x11000000 or (insn & 0x7F800000) == 0x51000000:
            # ADD/SUB (imm, 32/64)
            rd = insn & 0x1f
            rn = (insn >> 5) & 0x1f
            imm = (insn >> 10) & 0xfff
            shift = (insn >> 22) & 1
            if rn in pages:
                base = pages[rn][0]
                if shift: imm <<= 12
                if base + imm == va_target:
                    hits.append((off, e.f2v(off), 'ADRP+ADD', rd))
        elif (insn & 0xFFC00000) == 0xF9400000:
            # LDR (imm, 64-bit unsigned)
            rt = insn & 0x1f
            rn = (insn >> 5) & 0x1f
            imm = ((insn >> 10) & 0xfff) * 8
            if rn in pages and pages[rn][0] + imm == va_target:
                hits.append((off, e.f2v(off), 'ADRP+LDR', rt))
    return hits

if __name__ == '__main__':
    e = Elf(sys.argv[1])
    target = int(sys.argv[2], 16)
    for h in find_xref(e, target):
        print('file=0x%x va=0x%x %s r%d' % h)
