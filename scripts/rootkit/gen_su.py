# -*- coding: utf-8 -*-
# 生成 ARM su 二进制：execve("/system/bin/suwrap", ["/system/bin/sh", 原始参数...], envp)
# suwrap 再按需转发给全能力 sudaemon。基于现有 su_dev 的 ELF 头模板。
import io, struct

def mov_imm(rd, imm8):
    return 0xe3a00000 | (rd << 12) | imm8

def orr_imm(rd, rn, rot, imm8):
    return 0xe3800000 | (rn << 16) | (rd << 12) | (rot << 8) | imm8

def str_imm(rt, rn, off):
    assert 0 <= off < 4096
    return 0xe5800000 | (rn << 16) | (rt << 12) | off

def ldr_imm(rt, rn, off):
    return 0xe5900000 | (rn << 16) | (rt << 12) | off

def add_imm(rd, rn, imm12):
    return 0xe2800000 | (rn << 16) | (rd << 12) | imm12

def sub_imm(rd, rn, imm12):
    return 0xe2400000 | (rn << 16) | (rd << 12) | imm12

def mov_reg(rd, rm):
    return 0xe1a00000 | (rd << 12) | rm

def cmp_reg(rn, rm):
    return 0xe1500000 | (rn << 16) | rm

def branch(cond, offset):
    return (cond << 28) | 0x0a000000 | (offset & 0xFFFFFF)

def emit_str(instrs, rn, off, s):
    # 把 4 字节一批的字符串写入 [rn+off]，末尾补 NUL
    b = s.encode() + b"\x00"
    while len(b) % 4 != 0:
        b += b"\x00"
    for i in range(0, len(b), 4):
        w = b[i] | (b[i+1] << 8) | (b[i+2] << 16) | (b[i+3] << 24)
        c = [w & 0xFF, (w >> 8) & 0xFF, (w >> 16) & 0xFF, (w >> 24) & 0xFF]
        instrs.append(mov_imm(10, c[0]))
        if c[1]: instrs.append(orr_imm(10, 10, 12, c[1]))  # rot12 -> ROR24 == ROL8 -> <<8
        if c[2]: instrs.append(orr_imm(10, 10, 8, c[2]))   # rot8  -> <<16
        if c[3]: instrs.append(orr_imm(10, 10, 4, c[3]))   # rot4  -> ROR8 == ROL24 -> <<24
        instrs.append(str_imm(10, rn, off + i))

ins = []
# r6=sp, r4=argc, r5=argv, r8=缓冲区(sp-256)
ins.append(mov_reg(6, 13))              # mov r6, sp
ins.append(ldr_imm(4, 6, 0))            # ldr r4, [r6]        ; argc
ins.append(add_imm(5, 6, 4))            # add r5, r6, #4      ; argv
ins.append(sub_imm(8, 6, 0xc01))        # sub r8, r6, #256

# A = "/system/bin/suwrap" @ r8+0
emit_str(ins, 8, 0, "/sys")
emit_str(ins, 8, 4, "tem/")
emit_str(ins, 8, 8, "bin/")
emit_str(ins, 8, 12, "suwr")
emit_str(ins, 8, 16, "ap")
# B = "/system/bin/sh" @ r8+32
emit_str(ins, 8, 32, "/sys")
emit_str(ins, 8, 36, "tem/")
emit_str(ins, 8, 40, "bin/")
emit_str(ins, 8, 44, "sh")

# argv2 @ r9=r8+64
ins.append(add_imm(9, 8, 0x40))         # add r9, r8, #64
ins.append(str_imm(8, 9, 0))            # str r8,  [r9]      ; argv2[0] = A
ins.append(add_imm(10, 8, 0x20))        # add r10, r8, #32
ins.append(str_imm(10, 9, 4))           # str r10, [r9,#4]   ; argv2[1] = B
ins.append(mov_imm(0, 1))               # mov r0, #1         ; i=1
ins.append(add_imm(2, 9, 8))            # add r2, r9, #8     ; dest
cploop = len(ins)
ins.append(cmp_reg(0, 4))               # cmp r0, r4
bge_idx = len(ins)
ins.append(branch(0xa, 0))              # bge cpend          (回填)
ins.append(0xe7951100)                  # ldr r1, [r5, r0, lsl #2]
ins.append(str_imm(1, 2, 0))            # str r1, [r2]
ins.append(add_imm(0, 0, 1))            # add r0, r0, #1
ins.append(add_imm(2, 2, 4))            # add r2, r2, #4
ins.append(branch(0xe, cploop - (len(ins) + 2)))   # b cploop
cpend = len(ins)
# 回填 bge
ins[bge_idx] = branch(0xa, cpend - (bge_idx + 2))
ins.append(mov_imm(1, 0))               # mov r1, #0
ins.append(str_imm(1, 2, 0))            # str r1, [r2]       ; NULL
# envp = r5 + (argc+1)*4
ins.append(add_imm(3, 4, 1))            # add r3, r4, #1
ins.append(0xe0853103)                  # add r3, r5, r3, lsl #2
# execve(A, argv2, envp)
ins.append(mov_reg(0, 8))               # mov r0, r8
ins.append(mov_reg(1, 9))               # mov r1, r9
ins.append(mov_imm(7, 11))              # mov r7, #11 (execve)
ins.append(0xef000000)                  # svc
# 失败则 exit(127)
ins.append(mov_imm(0, 127))
ins.append(mov_imm(7, 1))               # exit
ins.append(0xef000000)

code = b"".join(struct.pack("<I", x) for x in ins)

# ELF: 复用 su_dev 的头(0x54) + 代码段从 0x80 开始
src = io.open("su_dev", "rb").read()
total = 0x80 + len(code)
out = bytearray(src[:0x54])
out += bytearray(b"\x00" * (0x80 - 0x54))
out += code
# p_filesz / p_memsz @0x44/0x48
struct.pack_into("<I", out, 0x44, total)
struct.pack_into("<I", out, 0x48, total)
assert len(out) == total
io.open("su_new", "wb").write(bytes(out))
print("su_new generated:", total, "bytes,", len(ins), "instructions")
