#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""无畏契约ERTT防观察.sh  —— 卡密/登录校验 bypass

结构（实测）：
  * ELF64 aarch64，Android NDK 编译，没有 .symtab，逻辑在 .text (0xee10..0x72710)
  * .rodata 0x456 起是一段 73315 (0x11e63) 字节的明文 /bin/sh 脚本，见代码
    0xf414: adrp x1,0x72000 ; 0xf418: movz w2,#0x1e63 ; 0xf41c: add x1,x1,#0xb66
    -> src=0x72b66, len=0x11e63；该脚本内部没有卡密逻辑（只有防火墙/反观察），
       卡密校验 100% 在 ELF 的 T3 网络验证里（user_login + .t3card 自动登录 + 心跳）。
  * main: 0xf86c bl 0x1704c(登录流程)；0xf874 mov w19,w0
          0xf8a4 tbz w19,#0,0xfa40   <- 未登录/卡密错误 -> 打印后 exit
  * 0x134e0 为 T3 SDK 登录/心跳主函数（statecode==0xC8、token、%Y%m%d%H%M 时间戳校验）

两种去掉卡密的方式：
  A. 直接跑脚本（推荐，零校验）：ERTT_unlocked.sh 就是从 rodata 里抠出的原始
     payload，sha1 a4171fc09e44aafacdfb1cb938e37f641e65f788，长度 73315。
  B. 打补丁让 ELF 的登录门失效（本脚本做这个）：把 0xf8a4 的
     `tbz w19,#0,0xfa40` 改成 `nop`，登录失败也走"已登录"分支。
"""
import sys, shutil, hashlib, os

SRC = r'C:\1\无畏契约ERTT防观察.sh'
DST = r'C:\dsh工作区\日常\无畏契约ERTT防观察_patched.sh'

PATCHES = [
    # (file offset == vaddr, 原始 4 字节, 补丁 4 字节, 说明)
    (0xF8A4, 'f30c0036', '1f2003d5', 'main: tbz w19,#0,0xfa40 -> nop（忽略登录结果）'),
]

def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else 'patch'
    if mode == 'patch' and not os.path.exists(DST):
        shutil.copyfile(SRC, DST)
    tgt = DST if mode != 'orig' else SRC
    b = bytearray(open(tgt, 'rb').read())
    for off, orig, new, why in PATCHES:
        cur = b[off:off + 4].hex()
        if mode == 'restore':
            b[off:off + 4] = bytes.fromhex(orig)
            print('[restore] 0x%x %s -> %s  %s' % (off, cur, orig, why))
        else:
            assert cur in (orig, new), '0x%x 期望 %s，实际 %s' % (off, orig, cur)
            b[off:off + 4] = bytes.fromhex(new)
            print('[patch]   0x%x %s -> %s  %s' % (off, cur, new, why))
    open(tgt, 'wb').write(b)
    print('->', tgt, len(b), 'bytes', hashlib.sha1(bytes(b)).hexdigest())

if __name__ == '__main__':
    main()
