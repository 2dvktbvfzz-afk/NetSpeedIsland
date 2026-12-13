#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tiny AArch64 linear disassembler (subset) + function boundary guesser."""
import sys, struct
sys.path.insert(0, r'C:\dsh工作区\日常')
from elfre import Elf

COND = ['eq','ne','cs','cc','mi','pl','vs','vc','hi','ls','ge','lt','gt','le','al','nv']

def sx(v, bits):
    return v - (1 << bits) if v & (1 << (bits - 1)) else v

def dis(insn, pc):
    if insn == 0xd503201f: return 'nop'
    if insn == 0xd65f03c0: return 'ret'
    if (insn & 0xfffffc1f) == 0xd63f0000:
        rn = (insn >> 5) & 31
        return 'blr x%d' % rn
    if (insn & 0xfffffc1f) == 0xd61f0000:
        rn = (insn >> 5) & 31
        return 'br x%d' % rn
    if (insn & 0x7c000000) == 0x14000000:
        off = sx(insn & 0x3ffffff, 26) * 4
        op = 'bl' if insn & 0x80000000 else 'b'
        return '%s 0x%x' % (op, pc + off)
    if (insn & 0xff000010) == 0x54000000:
        off = sx((insn >> 5) & 0x7ffff, 19) * 4
        return 'b.%s 0x%x' % (COND[insn & 0xf], pc + off)
    if (insn & 0x7e000000) == 0x34000000:
        rt = insn & 31
        off = sx((insn >> 5) & 0x7ffff, 19) * 4
        kind = 'cbnz' if insn & 0x01000000 else 'cbz'
        sf = 'x' if insn & 0x80000000 else 'w'
        return '%s %s%d, 0x%x' % (kind, sf, rt, pc + off)
    if (insn & 0x7e000000) == 0x36000000:
        rt = insn & 31
        bit = ((insn >> 31) & 1) * 32 + ((insn >> 19) & 31)
        off = sx((insn >> 5) & 0x3fff, 14) * 4
        kind = 'tbnz' if insn & 0x01000000 else 'tbz'
        return '%s w%d, #%d, 0x%x' % (kind, rt, bit, pc + off)
    if (insn & 0x9f000000) == 0x90000000:
        rd = insn & 31
        immlo = (insn >> 29) & 3
        immhi = (insn >> 5) & 0x7ffff
        imm = sx((immhi << 2) | immlo, 21)
        return 'adrp x%d, 0x%x' % (rd, (pc & ~0xfff) + (imm << 12))
    if (insn & 0x1f000000) == 0x10000000:
        rd = insn & 31
        imm = sx((insn >> 5) & 0x7ffff, 19)
        return 'adr x%d, 0x%x' % (rd, pc + imm)
    if (insn & 0x7f800000) in (0x11000000, 0x51000000):
        rd, rn = insn & 31, (insn >> 5) & 31
        imm = (insn >> 10) & 0xfff
        sh = (insn >> 22) & 1
        sf = 'x' if insn & 0x80000000 else 'w'
        op = 'sub' if insn & 0x40000000 else 'add'
        return '%s %s%d, %s%d, #0x%x%s' % (op, sf, rd, sf, rn, imm << (12 if sh else 0), '' if imm else '')
    if (insn & 0xbf800000) in (0x2a000000, 0x2a000000):
        pass
    if (insn & 0x7fe00000) == 0x2a000000:
        sf = 'x' if insn & 0x80000000 else 'w'
        opc = insn & 0x1f
        name = {0: 'and', 1: 'bic', 2: 'orr', 3: 'orn', 4: 'eor', 5: 'eon', 6: 'ands', 7: 'bics'}.get(opc)
        if name:
            rd, rn, rm = insn & 31, (insn >> 5) & 31, (insn >> 16) & 31
            return '%s %s%d, %s%d, %s%d' % (name, sf, rd, sf, rn, sf, rm)
    if (insn & 0x7f000000) == 0x0b000000:
        sf = 'x' if insn & 0x80000000 else 'w'
        op = {0: 'add', 1: 'adds', 2: 'sub', 3: 'subs'}[(insn >> 29) & 3]
        rd, rn, rm = insn & 31, (insn >> 5) & 31, (insn >> 16) & 31
        return '%s %s%d, %s%d, %s%d' % (op, sf, rd, sf, rn, sf, rm)
    if (insn & 0xff800000) == 0x91000000 or (insn & 0xff800000) == 0xd1000000:
        pass
    if (insn & 0xffc00000) in (0xf9400000, 0xf9000000, 0xb9400000, 0xb9000000):
        op = {(True, 1): 'ldr', (True, 0): 'str', (False, 1): 'ldr32', (False, 0): 'str32'}[(bool(insn & 0x40000000), (insn >> 22) & 1)]
        rt, rn = insn & 31, (insn >> 5) & 31
        imm = ((insn >> 10) & 0xfff) * (8 if insn & 0x40000000 else 4)
        return '%s [x%d, #0x%x]' % (op, rn, imm)
    if (insn & 0x80200800) == 0x80200800 and (insn & 0x0a000000) == 0x08000000:
        return 'stp/ldp?'
    if (insn & 0xffc07c00) == 0xf8000400 or (insn & 0x3ffffc00) == 0x28000400:
        return 'stp/ldp (pre/post)'
    if (insn & 0x3b000000) == 0x39000000:
        op = 'ldrb' if insn & 0x00400000 else 'strb'
        rt, rn = insn & 31, (insn >> 5) & 31
        imm = (insn >> 10) & 0xfff
        return '%s [x%d, #0x%x]' % (op, rn, imm)
    if (insn & 0x7f200000) == 0x32000000:
        rd, rn = insn & 31, (insn >> 5) & 31
        n = insn & 0x1000000 != 0
        imms = ((insn >> 10) & 0x3f)
        immr = ((insn >> 16) & 0x3f)
        return 'orr/and/... bitfield x%d, x%d (immr=%d imms=%d n=%d opc=%d)' % (rd, rn, immr, imms, n, (insn >> 29) & 3)
    if (insn & 0x7f800000) == 0x12800000:
        rd = insn & 31
        imm = (insn >> 5) & 0xffff
        sh = ((insn >> 21) & 3) * 16
        sf = 'x' if insn & 0x80000000 else 'w'
        return 'movn %s%d, #0x%x%s' % (sf, rd, imm, (', lsl #%d' % sh) if sh else '')
    if (insn & 0x7f800000) in (0x52800000, 0x72800000):
        rd = insn & 31
        imm = (insn >> 5) & 0xffff
        sh = ((insn >> 21) & 3) * 16
        return '%s w%d, #0x%x, lsl #%d' % ('movz' if (insn & 0x7f800000) == 0x52800000 else 'movk', rd, imm, sh)
    if (insn & 0x7f800000) == 0xf2800000 or (insn & 0x7f800000) == 0xf2a00000:
        rd = insn & 31
        imm = (insn >> 5) & 0xffff
        sh = ((insn >> 21) & 3) * 16
        return '%s x%d, #0x%x, lsl #%d' % ('movz' if (insn & 0x7f800000) == 0xf2800000 else 'movk', rd, imm, sh)
    if (insn & 0xffe0001f) == 0xd2800000:
        rd = insn & 31
        imm = (insn >> 5) & 0xffff
        sf = 'x' if insn & 0x80000000 else 'w'
        return 'mov %s%d, #0x%x' % (sf, rd, imm)
    if (insn & 0xffe0ffe0) == 0xaa0003e0:
        rd, rm = insn & 31, (insn >> 16) & 31
        sf = 'x' if insn & 0x80000000 else 'w'
        return 'mov %s%d, %s%d' % (sf, rd, sf, rm)
    return '.word 0x%08x' % insn

def dump(e, start_va, count):
    b = e.b
    foff = e.v2f(start_va)
    for i in range(count):
        pc = start_va + i * 4
        insn = int.from_bytes(b[foff: foff + 4], 'little')
        print('%08x: %08x  %s' % (pc, insn, dis(insn, pc)))
        foff += 4

def find_prologue_back(e, va, maxback=0x600):
    b = e.b
    for d in range(0, maxback, 4):
        pc = va - d
        f = e.v2f(pc)
        if f is None:
            break
        insn = int.from_bytes(b[f: f + 4], 'little')
        if (insn & 0xffc07fff) == 0xa9807bfd or (insn & 0xffc07fff) == 0xa9007bfd:  # stp x29,x30,[sp,#..]
            return pc
        if (insn & 0xffc003ff) == 0xd10003ff:  # sub sp,sp
            return pc
    return None

if __name__ == '__main__':
    e = Elf(sys.argv[1])
    cmd = sys.argv[2]
    if cmd == 'dis':
        start = int(sys.argv[3], 16)
        n = int(sys.argv[4], 16) if len(sys.argv) > 4 else 64
        dump(e, start, n)
    elif cmd == 'back':
        print(hex(find_prologue_back(e, int(sys.argv[3], 16))))
