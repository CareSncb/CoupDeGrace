"""Static, read-only analysis of a SNES ROM image (header, vectors, banks, 65816 entry code).
Reads the file as data only. Prints observations; draws no conclusions about gameplay."""
import sys, hashlib, zlib, math, collections

OPS = """BRK i8|ORA dpxi|COP i8|ORA sr|TSB dp|ORA dp|ASL dp|ORA dpil|PHP|ORA im|ASL A|PHD|TSB ab|ORA ab|ASL ab|ORA lg
BPL rel|ORA dpiy|ORA dpi|ORA sriy|TRB dp|ORA dpx|ASL dpx|ORA dpily|CLC|ORA aby|INC A|TCS|TRB ab|ORA abx|ASL abx|ORA lgx
JSR ab|AND dpxi|JSL lg|AND sr|BIT dp|AND dp|ROL dp|AND dpil|PLP|AND im|ROL A|PLD|BIT ab|AND ab|ROL ab|AND lg
BMI rel|AND dpiy|AND dpi|AND sriy|BIT dpx|AND dpx|ROL dpx|AND dpily|SEC|AND aby|DEC A|TSC|BIT abx|AND abx|ROL abx|AND lgx
RTI|EOR dpxi|WDM i8|EOR sr|MVP bm|EOR dp|LSR dp|EOR dpil|PHA|EOR im|LSR A|PHK|JMP ab|EOR ab|LSR ab|EOR lg
BVC rel|EOR dpiy|EOR dpi|EOR sriy|MVN bm|EOR dpx|LSR dpx|EOR dpily|CLI|EOR aby|PHY|TCD|JML lg|EOR abx|LSR abx|EOR lgx
RTS|ADC dpxi|PER rl|ADC sr|STZ dp|ADC dp|ROR dp|ADC dpil|PLA|ADC im|ROR A|RTL|JMP abi|ADC ab|ROR ab|ADC lg
BVS rel|ADC dpiy|ADC dpi|ADC sriy|STZ dpx|ADC dpx|ROR dpx|ADC dpily|SEI|ADC aby|PLY|TDC|JMP abxi|ADC abx|ROR abx|ADC lgx
BRA rel|STA dpxi|BRL rl|STA sr|STY dp|STA dp|STX dp|STA dpil|DEY|BIT im|TXA|PHB|STY ab|STA ab|STX ab|STA lg
BCC rel|STA dpiy|STA dpi|STA sriy|STY dpx|STA dpx|STX dpy|STA dpily|TYA|STA aby|TXS|TXY|STZ ab|STA abx|STZ abx|STA lgx
LDY ix|LDA dpxi|LDX ix|LDA sr|LDY dp|LDA dp|LDX dp|LDA dpil|TAY|LDA im|TAX|PLB|LDY ab|LDA ab|LDX ab|LDA lg
BCS rel|LDA dpiy|LDA dpi|LDA sriy|LDY dpx|LDA dpx|LDX dpy|LDA dpily|CLV|LDA aby|TSX|TYX|LDY abx|LDA abx|LDX aby|LDA lgx
CPY ix|CMP dpxi|REP i8|CMP sr|CPY dp|CMP dp|DEC dp|CMP dpil|INY|CMP im|DEX|WAI|CPY ab|CMP ab|DEC ab|CMP lg
BNE rel|CMP dpiy|CMP dpi|CMP sriy|PEI dpi|CMP dpx|DEC dpx|CMP dpily|CLD|CMP aby|PHX|STP|JML abil|CMP abx|DEC abx|CMP lgx
CPX ix|SBC dpxi|SEP i8|SBC sr|CPX dp|SBC dp|INC dp|SBC dpil|INX|SBC im|NOP|XBA|CPX ab|SBC ab|INC ab|SBC lg
BEQ rel|SBC dpiy|SBC dpi|SBC sriy|PEA ab|SBC dpx|INC dpx|SBC dpily|SED|SBC aby|PLX|XCE|JSR abxi|SBC abx|INC abx|SBC lgx"""
TABLE = [c.split(" ") for row in OPS.splitlines() for c in row.split("|")]
assert len(TABLE) == 256
SIZE = {None: 1, "A": 1, "i8": 2, "dp": 2, "dpx": 2, "dpy": 2, "dpi": 2, "dpxi": 2, "dpiy": 2, "dpil": 2,
        "dpily": 2, "sr": 2, "sriy": 2, "rel": 2, "ab": 3, "abx": 3, "aby": 3, "abi": 3, "abxi": 3,
        "abil": 3, "rl": 3, "bm": 3, "lg": 4, "lgx": 4}
FMT = {"A": "A", "i8": "#${:02X}", "dp": "${:02X}", "dpx": "${:02X},X", "dpy": "${:02X},Y", "dpi": "(${:02X})",
       "dpxi": "(${:02X},X)", "dpiy": "(${:02X}),Y", "dpil": "[${:02X}]", "dpily": "[${:02X}],Y", "sr": "${:02X},S",
       "sriy": "(${:02X},S),Y", "ab": "${:04X}", "abx": "${:04X},X", "aby": "${:04X},Y", "abi": "(${:04X})",
       "abxi": "(${:04X},X)", "abil": "[${:04X}]", "lg": "${:06X}", "lgx": "${:06X},X"}


def lorom_off(addr):
    bank, a = (addr >> 16) & 0x7F, addr & 0xFFFF
    return None if a < 0x8000 else bank * 0x8000 + (a - 0x8000)


def disasm(rom, addr, count, m=1, x=1, stop_at_return=True):
    out = []
    for _ in range(count):
        off = lorom_off(addr)
        if off is None or off >= len(rom):
            out.append(f"  {addr:06X}  (outside ROM)"); break
        op = rom[off]
        ent = TABLE[op]; mn = ent[0]; mode = ent[1] if len(ent) > 1 else None
        if mode == "im": size = 2 if m else 3
        elif mode == "ix": size = 2 if x else 3
        else: size = SIZE[mode]
        raw = rom[off:off + size]
        val = int.from_bytes(raw[1:], "little") if size > 1 else 0
        if mode in ("im", "ix"): arg = ("#${:0%dX}" % ((size - 1) * 2)).format(val)
        elif mode == "rel": arg = "${:06X}".format((addr & 0xFF0000) | ((addr + 2 + (val - 256 if val > 127 else val)) & 0xFFFF))
        elif mode == "rl": arg = "${:06X}".format((addr & 0xFF0000) | ((addr + 3 + (val - 65536 if val > 32767 else val)) & 0xFFFF))
        elif mode == "bm": arg = "${:02X},${:02X}".format(raw[2], raw[1])
        elif mode: arg = FMT[mode].format(val)
        else: arg = ""
        if mn == "REP": m = 0 if val & 0x20 else m; x = 0 if val & 0x10 else x
        if mn == "SEP": m = 1 if val & 0x20 else m; x = 1 if val & 0x10 else x
        out.append(f"  {addr:06X}  {raw.hex(' ').upper():<12} {mn} {arg}")
        addr = (addr & 0xFF0000) | ((addr + size) & 0xFFFF)
        if stop_at_return and mn in ("RTS", "RTL", "RTI", "JMP", "JML", "BRA", "BRL", "STP"):
            break
    return out


def entropy(b):
    if not b: return 0.0
    c = collections.Counter(b); n = len(b)
    return -sum(v / n * math.log2(v / n) for v in c.values())


def main(path):
    rom = open(path, "rb").read()
    print("== File ==")
    print("size:", len(rom), "bytes =", len(rom) // 1024, "KiB; copier header:", "yes (512 B)" if len(rom) % 1024 == 512 else "no")
    print("CRC32: %08X" % (zlib.crc32(rom) & 0xFFFFFFFF))
    print("SHA-1:", hashlib.sha1(rom).hexdigest())
    print("MD5:  ", hashlib.md5(rom).hexdigest())
    for base, name in ((0x7FC0, "LoROM"), (0xFFC0, "HiROM")):
        h = rom[base:base + 0x40]
        title = h[0:21].decode("ascii", "replace")
        mapmode, chipset, romsz, ramsz, region, dev, ver = h[21], h[22], h[23], h[24], h[25], h[26], h[27]
        cmpl = int.from_bytes(h[28:30], "little"); chk = int.from_bytes(h[30:32], "little")
        print(f"\n== Header candidate {name} @ {base:#06x} ==")
        print(f"title={title!r} map=${mapmode:02X} chipset=${chipset:02X} romsize=${romsz:02X} ({(1 << romsz)} KiB) "
              f"sram=${ramsz:02X} region=${region:02X} dev=${dev:02X} version={ver}")
        print(f"checksum=${chk:04X} complement=${cmpl:04X} pair_ok={(chk ^ cmpl) == 0xFFFF}")
        if name == "LoROM":
            vec = {n: int.from_bytes(rom[base + o: base + o + 2], "little") for n, o in
                   (("NAT_COP", 0x24), ("NAT_BRK", 0x26), ("NAT_NMI", 0x2A), ("NAT_IRQ", 0x2E), ("EMU_RESET", 0x3C), ("EMU_NMI", 0x3A), ("EMU_IRQ", 0x3E))}
            print("vectors:", {k: f"${v:04X}" for k, v in vec.items()})
    s = sum(rom) & 0xFFFF
    print(f"\ncomputed sum16 of image = ${s:04X}")

    print("\n== 32 KiB bank map (LoROM bank, entropy bits/byte, %00, %FF) ==")
    cats = collections.Counter()
    for i in range(len(rom) // 0x8000):
        b = rom[i * 0x8000:(i + 1) * 0x8000]
        e = entropy(b); z = b.count(0) / len(b) * 100; f = b.count(0xFF) / len(b) * 100
        kind = "very dense (compressed/audio?)" if e > 7.5 else "dense" if e > 6.5 else "mixed (code/tables?)" if e > 4.5 else "sparse/padding"
        cats[kind] += 1
        print(f"  bank ${i:02X}/${i | 0x80:02X}  H={e:4.2f}  00={z:5.1f}%  FF={f:5.1f}%  {kind}")
    print("summary:", dict(cats))

    print("\n== Heuristic call-target census (JSL opcode $22 + 24-bit ROM target; data bytes can match) ==")
    tg = collections.Counter()
    for i in range(len(rom) - 3):
        if rom[i] == 0x22:
            t = rom[i + 1] | rom[i + 2] << 8 | rom[i + 3] << 16
            if (t & 0xFFFF) >= 0x8000 and ((t >> 16) & 0x7F) < len(rom) // 0x8000 and (t >> 16) not in (0x7E, 0x7F):
                tg[t] += 1
    for t, n in tg.most_common(15):
        print(f"  ${t:06X}  x{n}")

    rst = int.from_bytes(rom[0x7FFC:0x7FFE], "little")
    nmi = int.from_bytes(rom[0x7FEA:0x7FEC], "little")
    print(f"\n== RESET entry ${rst:04X} (bank $00, emulation mode, M=X=1) ==")
    print("\n".join(disasm(rom, rst, 60)))
    print(f"\n== Native NMI entry ${nmi:04X} ==")
    print("\n".join(disasm(rom, nmi, 40)))


if __name__ == "__main__":
    main(sys.argv[1])
