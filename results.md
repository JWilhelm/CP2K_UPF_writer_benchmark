| System | Pseudopotentials | E (Ry) .gth | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |
|---|---|---|---|---|---|---|---|---|
| H2 | GTH-PBE H q1 | -2.322713 | -2.322713 | -2.322713 | 10.027 | 10.027 | 10.027 | 0.0e+00 |
| H2O | GTH-PBE H q1, O q6 | -33.770601 | SCF not converged | -33.770601 | 5.992 | – | 5.992 | 0.0e+00 |
| C | GTH-PBE C q4 | -22.693096 | -44.739432 | -22.693096 | 4.423 | -8.074 | 4.423 | 0.0e+00 |
| Si | GTH-PBE Si q4 | -15.740627 | -39.513084 | -15.740627 | 0.695 | -5.501 | 0.695 | 0.0e+00 |
| AlAs | GTH-PBE Al q3, As q5 | -16.839693 | QE stops (cdiaghg: S matrix not positive definite) | -16.839693 | 1.404 | – | 1.404 | 0.0e+00 |
| AlSb | GTH-PBE Al q3, Sb q5 | -15.239910 | -23.298533 | -15.239910 | 1.186 | -1.596 | 1.186 | 0.0e+00 |
| ZnO | GTH-PBE Zn q12, O q6 | -136.909561 | -168.601701 | -136.909561 | -0.035 | 2.166 | -0.035 | 0.0e+00 |

Spin-orbit coupling, QE with lspinorb = .true. (As, Sb UPF files with spin-orbit projectors; Al scalar):

| System | spin-orbit coefficients k | E (Ry) .gth (scalar) | E (Ry) master UPF | E (Ry) PR UPF | gap (eV) .gth (scalar) | gap (eV) master UPF | gap (eV) PR UPF | PR − .gth (Ry) |
|---|---|---|---|---|---|---|---|---|
| AlAs | zero (GTH_SOC_POTENTIALS_ZERO_K) | -16.839693 | QE stops (cdiaghg: eigenvectors failed to converge) | -16.839693 | 1.404 | – | 1.404 | 0.0e+00 |
| AlAs | GTH_SOC_POTENTIALS | -16.839693 | QE stops (cdiaghg: eigenvectors failed to converge) | -16.840496 | 1.404 | – | 1.307 | -8.0e-04 (spin-orbit coupling) |
| AlSb | zero (GTH_SOC_POTENTIALS_ZERO_K) | -15.239910 | QE stops (cdiaghg: eigenvectors failed to converge) | -15.239910 | 1.186 | – | 1.186 | 0.0e+00 |
| AlSb | GTH_SOC_POTENTIALS | -15.239910 | QE stops (cdiaghg: eigenvectors failed to converge) | -15.244554 | 1.186 | – | 0.973 | -4.6e-03 (spin-orbit coupling) |

Scalar set: master UPF differs from .gth by more than 1e-5 Ry in 6 of 7 systems; PR UPF agrees with .gth within 1e-5 Ry in 7 of 7.
