#!/usr/bin/env python3
"""Write a GTH pseudopotential of a CP2K potential file as an ABINIT pspcod-10 file (extension .gth),
the analytic GTH format that Quantum ESPRESSO reads (upflib/gth.f90, readgth).
Usage: gth_to_abinit.py <CP2K potential file> <element> <potential name> <output .gth>"""
import sys

ZATOM = {"H": 1, "C": 6, "O": 8, "Al": 13, "Si": 14, "Zn": 30, "As": 33, "Sb": 51}


def read_cp2k_gth(path, element, name):
    """Return rloc, local coefficients and, for every l, (r_l, h matrix, k matrix) of one CP2K GTH entry."""
    lines = [ln.split("#")[0].rstrip() for ln in open(path)]
    start = next(i for i, ln in enumerate(lines) if ln.split()[:1] == [element] and name in ln.split()[1:])
    body = [ln for ln in lines[start + 1:] if ln.strip()]
    zion = sum(int(x) for x in body[0].split())
    loc = body[1].split()
    rloc, nloc = float(loc[0]), int(loc[1])
    cloc = [float(x) for x in loc[2:2 + nloc]]
    head = body[2].split()
    nproj_l, soc = int(head[0]), len(head) > 1 and head[1].upper() == "SOC"
    pos, channels = 3, []
    for l in range(nproj_l):
        first = body[pos].split()
        r, n = float(first[0]), int(first[1])
        rows = [[float(x) for x in first[2:]]] if n > 0 else []
        pos += 1
        for _ in range(1, n):
            rows.append([float(x) for x in body[pos].split()])
            pos += 1
        krows = [[0.0] * (n - i) for i in range(n)]
        if soc and l > 0:
            krows = []
            for _ in range(n):
                krows.append([float(x) for x in body[pos].split()])
                pos += 1
        channels.append((r, n, rows, krows))
    return zion, rloc, cloc, channels


def main():
    path, element, name, out = sys.argv[1:5]
    zion, rloc, cloc, channels = read_cp2k_gth(path, element, name)
    lmax = max(len(channels) - 1, 0)
    with open(out, "w") as f:
        f.write(f"{element} {name} from CP2K {path.split('/')[-1]}, ABINIT pspcod 10 format as read by QE readgth\n")
        f.write(f"{ZATOM[element]} {zion} 261215     zatom, zion, pspdat\n")
        f.write(f"10 11 {lmax} 0 2001 0     pspcod, pspxc, lmax, lloc, mmax, r2well\n")
        f.write(f"{rloc:.8f} {len(cloc)} " + " ".join(f"{c:.8f}" for c in cloc) + "     rloc, nloc, c1..\n")
        f.write(f"{len(channels)}     nnonloc\n")
        if not channels:
            f.write("0.0 0\n")
        for l, (r, n, rows, krows) in enumerate(channels):
            f.write(f"{r:.8f} {n} " + " ".join(f"{h:.8f}" for h in (rows[0] if n else [])) + "\n")
            for row in rows[1:]:
                f.write("    " + " ".join(f"{h:.8f}" for h in row) + "\n")
            if l > 0:
                for row in krows:
                    f.write("    " + " ".join(f"{k:.8f}" for k in row) + "\n")


main()
