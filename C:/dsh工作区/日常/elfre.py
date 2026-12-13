#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Minimal ELF64 (LE, AArch64/dispatch-agnostic) analyzer: sections, symbols,
raw-text strings table, xref finder for literal offsets (ADRP/ADD, LDR literal)."""
import sys, struct, re, argparse

def u(b, o, n):
    return int.from_bytes(b[o:o+n], 'little')

class Elf:
    def __init__(self, path):
        self.b = open(path, 'rb').read()
        b = self.b
        assert b[:4] == b'\x7fELF', 'not ELF'
        self.is64 = b[4] == 2
        self.le = b[5] == 1
        e = lambda o, n: int.from_bytes(b[o:o+n], 'little' if self.le else 'big')
        self.machine = e(18, 2)
        self.entry = e(24, 8)
        self.shoff = e(0x28, 8)
        self.shentsize = e(0x3a, 2)
        self.shnum = e(0x3c, 2)
        self.shstrndx = e(0x3e, 2)
        phoff = e(0x20, 8); phentsize = e(0x36, 2); phnum = e(0x38, 2)
        self.sections = []
        for i in range(self.shnum):
            o = self.shoff + i * self.shentsize
            name, typ, flags, addr, off, size, link, info, align, entsize = struct.unpack_from('<IIQQQQIIQQ', b, o)
            self.sections.append(dict(name_off=name, type=typ, addr=addr, off=off, size=size, entsize=entsize, link=link))
        shs = self.sections[self.shstrndx]
        strtab = b[shs['off']:shs['off'] + shs['size']]
        for s in self.sections:
            n = strtab[s['name_off']:]
            s['name'] = n.split(b'\x00', 1)[0].decode('latin1')
        # file -> vaddr mapping via PT_LOAD
        self.loads = []
        for i in range(phnum):
            o = phoff + i * phentsize
            p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align = struct.unpack_from('<IIQQQQQQ', b, o)
            if p_type == 1:
                self.loads.append((p_offset, p_vaddr, p_filesz, p_memsz, p_flags))

    def sec(self, name):
        for s in self.sections:
            if s['name'] == name:
                return s
        return None

    def f2v(self, off):
        for po, pv, pf, pm, fl in self.loads:
            if po <= off < po + pf:
                return pv + (off - po)
        return None

    def v2f(self, va):
        for po, pv, pf, pm, fl in self.loads:
            if pv <= va < pv + pf:
                return po + (va - pv)
        return None

    def syms(self, name='.dynsym'):
        allsyms = []
        for sidx, st in enumerate(self.sections):
            if st['name'] != name:
                continue
            allsyms += self._parse_symtab(st)
        return allsyms

    def _parse_symtab(self, st):
        strsec = self.sections[st['link']]
        strs = self.b[strsec['off']:strsec['off'] + strsec['size']]
        out = []
        n = st['size'] // (st['entsize'] or 24)
        for i in range(n):
            o = st['off'] + i * (st['entsize'] or 24)
            nm, info, other, shndx, value, size = struct.unpack_from('<IBBHQQ', self.b, o)
            name = strs[nm:].split(b'\x00', 1)[0].decode('latin1')
            typ = info & 0xf
            bind = info >> 4
            if name:
                out.append(dict(name=name, value=value, size=size, type=typ, bind=bind, shndx=shndx))
        return out

def ascii_strings(data, minlen=4):
    res = []
    for m in re.finditer(rb'[\x20-\x7e]{%d,}' % minlen, data):
        res.append((m.start(), m.group().decode('ascii')))
    return res

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('file')
    ap.add_argument('--cmd', default='info')
    ap.add_argument('--arg')
    a = ap.parse_args()
    e = Elf(a.file)
    if a.cmd == 'info':
        print('machine', hex(e.machine), 'entry', hex(e.entry), 'file_to_vaddr', hex(e.f2v(0)))
        for s in e.sections:
            if s['type'] in (0, 4):
                continue
            print('%-14s off=%08x vaddr=%08x size=%08x' % (s['name'], s['off'], s['addr'], s['size']))
    elif a.cmd == 'strs':
        want = re.compile(a.arg, re.I) if a.arg else None
        for s in e.sections:
            if s['type'] not in (1,):
                continue
            if s['name'] not in ('.rodata', '.data', '.data.rel.ro', '.dynstr', '.comment'):
                continue
            for off, t in ascii_strings(e.b[s['off']:s['off'] + s['size']], 6):
                if want and not want.search(t):
                    continue
                va = e.f2v(s['off'] + off)
                print('%s+%06x  va=%08x  %s' % (s['name'], off, va or 0, t))
    elif a.cmd == 'syms':
        for s in e.syms():
            if s['type'] == 2:
                print('%08x %6d %s' % (s['value'], s['size'], s['name']))
