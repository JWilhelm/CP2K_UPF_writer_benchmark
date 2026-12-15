# CP2K UPF writer benchmark

This repository holds all inputs, outputs and scripts of the benchmark for a CP2K pull request that corrects two errors in the UPF files written by the CP2K ATOM code (`&ATOM&PRINT&UPF_FILE`, routine `atom_write_upf` in `src/atom_energy.F`).

Main result: Quantum ESPRESSO gives the same total energy and band gap with the UPF files of the pull request as with the same GTH pseudopotentials in analytic form, in 7 of 7 systems and to all printed digits (1e-8 Ry). With the UPF files of the current CP2K master, 6 of 7 systems are wrong: total energies off by 8 to 32 Ry, negative band gaps, a run that stops and an SCF that does not converge.

## The two errors

1. **Missing `cutoff_radius_index`.** Every `<PP_BETA.n>` block (the radial nonlocal projectors) is written without the attribute `cutoff_radius_index`. Quantum ESPRESSO 7.5 (`upflib/read_upf_new.f90`) and the Yambo converter `p2y` then take the range of the projector as 0 grid points and drop the whole nonlocal part of the pseudopotential, without an error or a warning. This concerns both places where projectors are written: the normal projectors and the second projector for j = l + 1/2 of a pseudopotential with spin-orbit coupling. The pull request writes `cutoff_radius_index` equal to the number of radial grid points (the same value as `size`), so the whole tabulated projector is used.
2. **Wrong `number_of_wfc` with spin-orbit coupling.** For a pseudopotential with spin-orbit coupling, every valence orbital with l > 0 is written twice in `PP_CHI` and `PP_SPIN_ORB` (once for j = l - 1/2, once for j = l + 1/2), but the header attribute `number_of_wfc` counts it once. Example As: the header says 2, the file holds 3 orbitals. Quantum ESPRESSO reads only as many orbitals as the header says, so it misses the j = l + 1/2 orbitals (used for the starting wavefunctions and for projections onto atomic orbitals), and a run without spin-orbit coupling with such a file stops with "wrong chi functions". The pull request counts the orbitals with l > 0 twice. This changes no energy in the spin-orbit runs of this benchmark; it makes the header agree with the content of the file.

The whole change is 6 added lines in `src/atom_energy.F` (`pull_request.patch`). The UPF reader of CP2K (`src/pseudopotentials/atom_upf.F`) uses neither attribute, so no CP2K result changes.

## Versions

- CP2K, current CP2K master: commit `66ee9177861960a09052e67a785274625e1b930c` (15 Dec 2026).
- CP2K, pull request: the same commit plus `pull_request.patch`.
- Quantum ESPRESSO 7.5 (`pw.x`).

## Test set

The test set was fixed before the runs. It has 8 GTH-PBE pseudopotentials of the CP2K file `data/GTH_POTENTIALS` (H q1, C q4, O q6, Al q3, Si q4, Zn q12, As q5, Sb q5) and 7 systems that use them:

| System | Structure | Lattice constant / geometry | k-points | Bands | Pseudopotentials |
|---|---|---|---|---|---|
| H₂ | molecule in a cubic cell of 15 bohr | bond length 0.74 Å | Gamma | 4 | H q1 |
| H₂O | molecule in a cubic cell of 15 bohr | O (0, 0, 0), H (±0.7572, 0.5865, 0) Å | Gamma | 8 | H q1, O q6 |
| C | diamond | 6.7406 bohr | `4x4x4` | 8 | C q4 |
| Si | diamond | 10.2631 bohr | `4x4x4` | 8 | Si q4 |
| AlAs | zinc blende | 10.6969 bohr | `4x4x4` | 8 | Al q3, As q5 |
| AlSb | zinc blende | 11.5944 bohr | `4x4x4` | 8 | Al q3, Sb q5 |
| ZnO | zinc blende | 8.6549 bohr | `4x4x4` | 13 | Zn q12, O q6 |

Spin-orbit set: AlAs and AlSb with the As and Sb pseudopotentials of `data/GTH_SOC_POTENTIALS`, and with a copy of these two pseudopotentials in which all spin-orbit coefficients k are set to zero (`GTH_SOC_POTENTIALS_ZERO_K` in this repository). Al has the scalar UPF file of the same CP2K version. These are 4 runs for each CP2K version, with twice the number of bands.

## Method

- **UPF files.** For every pseudopotential, the CP2K ATOM code (Kohn-Sham, PBE, `GEOMETRICAL_GTO` basis, 1500 radial grid points) writes a UPF file, once with the current CP2K master and once with the pull request (`make_upf.sh`).
- **Reference.** Quantum ESPRESSO also reads GTH pseudopotentials in analytic form (ABINIT format `pspcod` 10, extension `.gth`) and then builds the projectors from the GTH parameters itself, without any tabulated projector. `gth_to_abinit.py` converts the entries of the CP2K file `data/GTH_POTENTIALS` into this format. A correct UPF file must give the same result as the `.gth` file.
- **Quantum ESPRESSO runs.** `pw.x` 7.5, PBE, `ecutwfc` 60 Ry, `4x4x4` k-points for the crystals and the Gamma point for the molecules, `conv_thr` 1e-10, fixed occupations. Every system is run three times with identical settings: `.gth` files, UPF files of the current CP2K master, UPF files of the pull request. The settings are the same for all three versions of a pseudopotential; convergence with the plane-wave cutoff and the k-mesh is not the subject of this test.
- **Quantities.** Total energy in Ry and band gap in eV, the gap taken as the difference of the lowest unoccupied and the highest occupied level that `pw.x` prints for the k-mesh of the run.
- **Spin-orbit check.** The runs of the spin-orbit set have `noncolin = .true.` and `lspinorb = .true.`. With all coefficients k = 0, the two projectors for j = l - 1/2 and j = l + 1/2 are identical, so the total energy must be equal to that of the scalar `.gth` reference. This tests the second `<PP_BETA>` block and the orbitals for both j. With the real coefficients k there is no analytic reference; these runs show the size of the spin-orbit effect.
- **A check that was not used.** Running a spin-orbit UPF file in Quantum ESPRESSO with `lspinorb = .false.` is no valid check for GTH pseudopotentials: the averaging routine of Quantum ESPRESSO (`PW/src/average_pp.f90`) keeps only the diagonal of the projector coefficients D_ij and takes square roots of it, so it cannot represent a GTH pseudopotential with several projectors for one l (off-diagonal coefficients, negative coefficients).

## Results

### Scalar pseudopotentials

| System | Pseudopotentials | E (Ry) .gth | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |
|---|---|---|---|---|---|---|---|---|
| H₂ | GTH-PBE H q1 | -2.322713 | -2.322713 | -2.322713 | 10.027 | 10.027 | 10.027 | 0.0e+00 |
| H₂O | GTH-PBE H q1, O q6 | -33.770601 | SCF not converged | -33.770601 | 5.992 | – | 5.992 | 0.0e+00 |
| C | GTH-PBE C q4 | -22.693096 | -44.739432 | -22.693096 | 4.423 | -8.074 | 4.423 | 0.0e+00 |
| Si | GTH-PBE Si q4 | -15.740627 | -39.513084 | -15.740627 | 0.695 | -5.501 | 0.695 | 0.0e+00 |
| AlAs | GTH-PBE Al q3, As q5 | -16.839693 | QE stops (cdiaghg: S matrix not positive definite) | -16.839693 | 1.404 | – | 1.404 | 0.0e+00 |
| AlSb | GTH-PBE Al q3, Sb q5 | -15.239910 | -23.298533 | -15.239910 | 1.186 | -1.596 | 1.186 | 0.0e+00 |
| ZnO | GTH-PBE Zn q12, O q6 | -136.909561 | -168.601701 | -136.909561 | -0.035 | 2.166 | -0.035 | 0.0e+00 |

"master UPF" is the UPF file of the current CP2K master, "PR UPF" the UPF file of the pull request, ".gth" the analytic reference.

The UPF files of the current CP2K master differ from the `.gth` reference by more than 1e-5 Ry in 6 of 7 systems (H₂O: the SCF does not converge; C, Si, AlSb, ZnO: total energy lower by 8 to 32 Ry; AlAs: Quantum ESPRESSO stops). H₂ is right only because the H pseudopotential has no nonlocal part. The UPF files of the pull request agree with the `.gth` reference in 7 of 7 systems; the total energies in `run_qe.log` are identical to all 8 printed decimals.

### Pseudopotentials with spin-orbit coupling

Quantum ESPRESSO with `lspinorb = .true.` (As and Sb UPF files with spin-orbit projectors, Al scalar):

| System | spin-orbit coefficients k | E (Ry) .gth (scalar) | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth (scalar) | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |
|---|---|---|---|---|---|---|---|---|
| AlAs | zero (GTH_SOC_POTENTIALS_ZERO_K) | -16.839693 | QE stops (cdiaghg: eigenvectors failed to converge) | -16.839693 | 1.404 | – | 1.404 | 0.0e+00 |
| AlAs | GTH_SOC_POTENTIALS | -16.839693 | QE stops (cdiaghg: eigenvectors failed to converge) | -16.840496 | 1.404 | – | 1.307 | -8.0e-04 (spin-orbit coupling) |
| AlSb | zero (GTH_SOC_POTENTIALS_ZERO_K) | -15.239910 | QE stops (cdiaghg: eigenvectors failed to converge) | -15.239910 | 1.186 | – | 1.186 | 0.0e+00 |
| AlSb | GTH_SOC_POTENTIALS | -15.239910 | QE stops (cdiaghg: eigenvectors failed to converge) | -15.244554 | 1.186 | – | 0.973 | -4.6e-03 (spin-orbit coupling) |

With the UPF files of the current CP2K master, Quantum ESPRESSO stops in 4 of 4 spin-orbit runs. With the pull request and k = 0, the total energy and the gap of AlAs and AlSb are equal to the scalar `.gth` reference in 2 of 2 runs (total energies identical to all 8 printed decimals). With the real coefficients k, spin-orbit coupling lowers the gap on this k-mesh from 1.404 to 1.307 eV (AlAs) and from 1.186 to 0.973 eV (AlSb), and the total energy by 0.8 mRy and 4.6 mRy.

## How to reproduce

Needed: a CP2K executable of the current CP2K master and one with `pull_request.patch` applied, the CP2K `data` directory, `pw.x` of Quantum ESPRESSO 7.5 and `mpirun` in the `PATH`, and `python3`.

```
./make_upf.sh <cp2k.psmp of the current CP2K master> <cp2k.psmp with the pull request> <CP2K data directory>
./run_qe.sh <number of MPI ranks>
python3 collect.py
```

1. `make_upf.sh` writes the ATOM inputs, runs both CP2K executables (`atom_master/`, `atom_pr/`), copies the UPF files into `pseudo/` and writes the `.gth` files with `gth_to_abinit.py`.
2. `run_qe.sh` writes the `pw.x` inputs into `qe/`, runs them one after the other and prints the total energy of every run (`run_qe.log`).
3. `collect.py` reads `qe/*.out` and writes `results.md`, the table of all test cases.

## Files

| Path | Content |
|---|---|
| `pull_request.patch` | the change of the pull request against the current CP2K master (`src/atom_energy.F`) |
| `make_upf.sh` | writes all UPF and `.gth` files |
| `gth_to_abinit.py` | converts a GTH pseudopotential of a CP2K potential file into the analytic ABINIT `pspcod` 10 format (`.gth`) |
| `GTH_SOC_POTENTIALS_ZERO_K` | As and Sb of `data/GTH_SOC_POTENTIALS` with all spin-orbit coefficients k set to zero |
| `run_qe.sh` | writes and runs all Quantum ESPRESSO inputs |
| `run_qe.log` | output of `run_qe.sh`: total energy of every run with 8 decimals |
| `collect.py` | writes `results.md` from `qe/*.out` |
| `results.md` | table of all test cases |
| `atom_master/` | CP2K ATOM inputs (`.inp`), outputs (`.out`) and UPF files (`.master.upf`) of the current CP2K master |
| `atom_pr/` | the same with the pull request (`.pr.upf`) |
| `pseudo/` | all pseudopotential files read by Quantum ESPRESSO: `.gth`, `.master.upf`, `.pr.upf`; `-SOC` marks the files from `GTH_SOC_POTENTIALS`, `-SOC-k0` those from `GTH_SOC_POTENTIALS_ZERO_K` |
| `qe/` | Quantum ESPRESSO inputs (`.in`) and outputs (`.out`), named `<system>_<version>_so<F or T>` |

Versions in the names of the `qe/` files: `gth` (analytic reference), `master` and `pr` (scalar UPF files), `soc_master` and `soc_pr` (As, Sb from `GTH_SOC_POTENTIALS`), `sock0_master` and `sock0_pr` (As, Sb from `GTH_SOC_POTENTIALS_ZERO_K`); `soF` and `soT` stand for `lspinorb = .false.` and `.true.`.

In all inputs and outputs, the paths, user name and host name of the cluster are replaced by the placeholders `<benchmark directory>`, `<run directory>`, `<scratch>`, `<user>` and `<host>`.
