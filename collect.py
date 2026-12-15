#!/usr/bin/env python3
"""Table of all test cases from qe/*.out: QE total energy (Ry) and band gap (eV) with the analytic .gth file,
the UPF file of the current CP2K master and the UPF file of the pull request. Writes results.md."""
import glob
import os
import re

here = os.path.dirname(os.path.abspath(__file__))


def energy_and_gap(path):
    if not os.path.exists(path):
        return None, None
    text = open(path).read()
    e = re.findall(r"^!\s+total energy\s+=\s+(-?\d+\.\d+)", text, re.M)
    g = re.findall(r"highest occupied, lowest unoccupied level \(ev\):\s+(-?\d+\.\d+)\s+(-?\d+\.\d+)", text)
    if "convergence NOT achieved" in text:
        return "SCF not converged", "–"
    err = re.findall(r"Error in routine (\w+) \(\d+\):\s*\n\s*(.+)", text)
    if err:
        return f"QE stops ({err[0][0]}: {err[0][1].strip()})", "–"
    energy = float(e[-1]) if e else None
    gap = float(g[-1][1]) - float(g[-1][0]) if g else None
    return energy, gap


def cell(x, fmt):
    if isinstance(x, str):
        return x
    return "no result" if x is None else fmt.format(x)


def main():
    rows = ["| System | Pseudopotentials | E (Ry) .gth | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |",
            "|---|---|---|---|---|---|---|---|---|"]
    pps = {"H2": "H q1", "H2O": "H q1, O q6", "C": "C q4", "Si": "Si q4", "AlAs": "Al q3, As q5", "AlSb": "Al q3, Sb q5", "ZnO": "Zn q12, O q6"}
    nwrong_master, nright_pr, n = 0, 0, 0
    for s, pp in pps.items():
        r = {v: energy_and_gap(f"{here}/qe/{s}_{v}_soF.out") for v in ("gth", "master", "pr")}
        d = r["pr"][0] - r["gth"][0]
        rows.append(f"| {s} | GTH-PBE {pp} | " + " | ".join(cell(r[v][0], "{:.6f}") for v in ("gth", "master", "pr")) + " | "
                    + " | ".join(cell(r[v][1], "{:.3f}") for v in ("gth", "master", "pr")) + f" | {cell(d, '{:.1e}')} |")
        n += 1
        nwrong_master += isinstance(r["master"][0], str) or abs(r["master"][0] - r["gth"][0]) > 1e-5
        nright_pr += abs(d) < 1e-5
    rows.append("")
    rows.append("Spin-orbit coupling, QE with lspinorb = .true. (As, Sb UPF files with spin-orbit projectors; Al scalar):")
    rows.append("")
    rows.append("| System | spin-orbit coefficients k | E (Ry) .gth (scalar) | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth (scalar) | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |")
    rows.append("|---|---|---|---|---|---|---|---|---|")
    for s in ("AlAs", "AlSb"):
        g = energy_and_gap(f"{here}/qe/{s}_gth_soF.out")
        for v, label in (("sock0", "zero (GTH_SOC_POTENTIALS_ZERO_K)"), ("soc", "GTH_SOC_POTENTIALS")):
            m = energy_and_gap(f"{here}/qe/{s}_{v}_master_soT.out")
            p = energy_and_gap(f"{here}/qe/{s}_{v}_pr_soT.out")
            d = p[0] - g[0]
            rows.append(f"| {s} | {label} | {cell(g[0], '{:.6f}')} | {cell(m[0], '{:.6f}')} | {cell(p[0], '{:.6f}')} | "
                        f"{cell(g[1], '{:.3f}')} | {cell(m[1], '{:.3f}')} | {cell(p[1], '{:.3f}')} | "
                        + (cell(d, '{:.1e}') if v == "sock0" else f"{cell(d, '{:.1e}')} (spin-orbit coupling)") + " |")
    rows.append("")
    rows.append(f"Scalar set: master UPF differs from .gth by more than 1e-5 Ry in {nwrong_master} of {n} systems; PR UPF agrees with .gth within 1e-5 Ry in {nright_pr} of {n}.")
    open(f"{here}/results.md", "w").write("\n".join(rows) + "\n")
    print("\n".join(rows))


main()
