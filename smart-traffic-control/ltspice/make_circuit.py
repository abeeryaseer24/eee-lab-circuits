"""Single source of truth for the junction controller: writes the LTspice
schematic and checks the same gate list with a small logic simulator."""
import os

# (type, output, inputs)
GATES = [
    ("inv", "NQ3", ["Q3"]), ("inv", "NQ0", ["Q0"]), ("inv", "NEMN", ["EM_NS"]),
    ("and", "Y", ["Q2", "Q1"]),                    # last two ticks of a half cycle
    ("inv", "GRN", ["Y"]),
    ("and", "NS_G", ["NQ3", "GRN"]), ("and", "NS_Y", ["NQ3", "Y"]),
    ("and", "EW_G", ["Q3", "GRN"]),  ("and", "EW_Y", ["Q3", "Y"]),
    ("and", "EMN", ["EM_NS", "EM_NS"]), ("and", "EME", ["EM_EW", "NEMN"]),
    ("and", "H1", ["EMN", "NS_G"]), ("and", "H2", ["EME", "EW_G"]),
    ("or", "HOLD", ["H1", "H2"]),
    ("and", "S1", ["EMN", "EW_G"]), ("and", "S2", ["EME", "NS_G"]),
    ("or", "SKIP", ["S1", "S2"]),
    ("inv", "NHOLD", ["HOLD"]), ("inv", "NSKIP", ["SKIP"]),
    ("and", "RUN", ["NHOLD", "NSKIP"]),
    # binary increment
    ("xor", "X1", ["Q1", "Q0"]), ("and", "C1", ["Q1", "Q0"]),
    ("xor", "X2", ["Q2", "C1"]), ("and", "C2", ["Q2", "Q1", "Q0"]),
    ("xor", "X3", ["Q3", "C2"]),
    # next state: run = count, hold = keep, skip = jump to x110 (yellow)
    ("and", "D0R", ["RUN", "NQ0"]), ("and", "D0H", ["HOLD", "Q0"]), ("or", "D0", ["D0R", "D0H"]),
    ("and", "D1R", ["RUN", "X1"]), ("and", "D1H", ["HOLD", "Q1"]), ("or", "D1", ["D1R", "D1H", "SKIP"]),
    ("and", "D2R", ["RUN", "X2"]), ("and", "D2H", ["HOLD", "Q2"]), ("or", "D2", ["D2R", "D2H", "SKIP"]),
    ("and", "D3R", ["RUN", "X3"]), ("and", "D3K", ["NRUN", "Q3"]), ("or", "D3", ["D3R", "D3K"]),
    ("inv", "NRUN", ["RUN"]),
    # lamp drivers: red is shown whenever that road has neither green nor yellow
    ("inv", "NCLK", ["CLK"]),
    ("or", "NS_ON", ["L_NS_G", "L_NS_Y"]), ("inv", "L_NS_R", ["NS_ON"]),
    ("or", "EW_ON", ["L_EW_G", "L_EW_Y"]), ("inv", "L_EW_R", ["EW_ON"]),
]

def evaluate(sig):
    for _ in range(12):
        for t, o, ins in GATES:
            v = [sig.get(i, 0) for i in ins]
            sig[o] = {"inv": lambda: 1 - v[0], "and": lambda: int(all(v)),
                      "or": lambda: int(any(v)), "xor": lambda: sum(v) % 2}[t]()
    return sig

def check():
    """Exhaustive safety check over every state and emergency input."""
    for s in range(16):
        for en in (0, 1):
            for ee in (0, 1):
                sig = evaluate({"Q0": s & 1, "Q1": s >> 1 & 1, "Q2": s >> 2 & 1,
                                "Q3": s >> 3 & 1, "EM_NS": en, "EM_EW": ee})
                nxt = sum(sig["D%d" % i] << i for i in range(4))
                a = evaluate({**{"Q%d" % i: nxt >> i & 1 for i in range(4)}, "EM_NS": en, "EM_EW": ee})
                assert not ((sig["NS_G"] or sig["NS_Y"]) and (sig["EW_G"] or sig["EW_Y"]))
                # a green never turns straight into the other side's green or a bare red
                for x in ("NS", "EW"):
                    if sig[x + "_G"]:
                        assert a[x + "_G"] or a[x + "_Y"], (s, en, ee, x)
    print("safety check passed: 64 state/input combinations")

def asc():
    out, extra = ["Version 4", "SHEET 1 2600 2120"], []
    def stub(x, y, dx, name):
        out.append(f"WIRE {x} {y} {x+dx} {y}")
        out.append(f"FLAG {x+dx} {y} {name}")
    def sym(kind, x, y, name, attrs=()):
        extra.append(f"SYMBOL {kind} {x} {y} R0")
        extra.append(f"SYMATTR InstName {name}")
        extra.extend(f"SYMATTR {k} {v}" for k, v in attrs)
    for n, (t, o, ins) in enumerate(GATES):
        x, y = 200 + (n % 7) * 320, 160 + (n // 7) * 176
        attrs = (("SpiceLine", "td=2u trise=1u"),)
        sym("Digital\\" + t, x, y, f"A{n+1}", attrs)
        if t == "inv":
            stub(x, y + 64, -32, ins[0]); stub(x + 64, y + 64, 32, o)
            continue
        left = -48 if t == "xor" else -32
        for k, i in enumerate(ins):
            stub(x + left, y + 32 + 16 * k, -48, i)
        stub(x + (16 if t == "xor" else 32), y + 48, 48, o)
    for i in range(4):
        x, y = 300 + i * 480, 1420
        sym("Digital\\dflop", x, y, f"FF{i}", (("SpiceLine", "td=5u trise=1u"),))
        stub(x - 80, y + 48, -32, f"D{i}"); stub(x - 80, y + 96, -32, "CLK"); stub(x + 80, y + 48, 48, f"Q{i}")
    # output registers sample the decoder half a tick after it changes,
    # so decoding glitches never reach a lamp
    for i, n in enumerate(["NS_G", "NS_Y", "EW_G", "EW_Y"]):
        x, y = 300 + i * 480, 1640
        sym("Digital\\dflop", x, y, f"REG{i}", (("SpiceLine", "td=5u trise=1u"),))
        stub(x - 80, y + 48, -32, n); stub(x - 80, y + 96, -32, "NCLK"); stub(x + 80, y + 48, 48, "L_" + n)
    srcs = [("V1", "CLK", "PULSE(0 1 0.5m 1u 1u 0.5m 1m)"),
            ("V2", "EM_NS", "PWL(0 0 28m 0 28.01m 1 34m 1 34.01m 0)"),
            ("V3", "EM_EW", "PWL(0 0 50m 0 50.01m 1 62m 1 62.01m 0)")]
    for k, (name, net, val) in enumerate(srcs):
        x, y = 200 + k * 520, 1900
        sym("voltage", x, y, name, (("Value", val),))
        out.append(f"FLAG {x} {y+16} {net}"); out.append(f"FLAG {x} {y+96} 0")
    out += extra
    out.append("TEXT 200 40 Left 2 ;Four-way junction signal controller with emergency override (1 ms = one 5 s tick)")
    out.append("TEXT 200 2060 Left 2 !.tran 0 72m 0 5u")
    return "\r\n".join(out) + "\r\n"

check()
here = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(here, "junction_controller.asc"), "w", newline="").write(asc())
