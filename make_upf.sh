#!/bin/bash
# Writes UPF files with the CP2K ATOM code (&PRINT%UPF_FILE, routine atom_write_upf in src/atom_energy.F) for 8 GTH-PBE
# pseudopotentials (scalar, data/GTH_POTENTIALS) and 2 with spin-orbit coupling (data/GTH_SOC_POTENTIALS), once with the
# current CP2K master and once with the pull request, and the same potentials as analytic ABINIT pspcod-10 files (.gth).
# GTH_SOC_POTENTIALS_ZERO_K (this directory): As and Sb of GTH_SOC_POTENTIALS with all spin-orbit coefficients set to zero.
# Usage: make_upf.sh <cp2k.psmp of the current master> <cp2k.psmp with the pull request> <CP2K data directory>
set -e
here=$(cd $(dirname $0) && pwd)
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 CP2K_DATA_DIR=$3
specs=(
  "H  q1  GTH_POTENTIALS     none        1s1"
  "C  q4  GTH_POTENTIALS     [He]        2s2_2p2"
  "O  q6  GTH_POTENTIALS     [He]        2s2_2p4"
  "Al q3  GTH_POTENTIALS     [Ne]        3s2_3p1"
  "Si q4  GTH_POTENTIALS     [Ne]        3s2_3p2"
  "Zn q12 GTH_POTENTIALS     [Ar]        3d10_4s2"
  "As q5  GTH_POTENTIALS     [Ar]_3d10   4s2_4p3"
  "Sb q5  GTH_POTENTIALS     [Kr]_4d10   5s2_5p3"
  "As q5  GTH_SOC_POTENTIALS [Ar]_3d10   4s2_4p3"
  "Sb q5  GTH_SOC_POTENTIALS [Kr]_4d10   5s2_5p3"
  "As q5  GTH_SOC_POTENTIALS_ZERO_K [Ar]_3d10   4s2_4p3"
  "Sb q5  GTH_SOC_POTENTIALS_ZERO_K [Kr]_4d10   5s2_5p3"
)
mkdir -p $here/pseudo
for version in master pr; do
  [ $version = master ] && exe=$1 || exe=$2
  mkdir -p $here/atom_$version && cd $here/atom_$version
  for spec in "${specs[@]}"; do
    read el q file core val <<< "$spec"
    tag=$el.GTH-PBE-$q; path=$file
    [ $file = GTH_SOC_POTENTIALS ] && tag=$tag-SOC
    [ $file = GTH_SOC_POTENTIALS_ZERO_K ] && { tag=$tag-SOC-k0; path=$here/$file; }
    cat > $tag.inp <<END
&GLOBAL
  PROGRAM_NAME ATOM
  PROJECT $tag
&END GLOBAL
&ATOM
  ELEMENT $el
  CORE ${core//_/ }
  ELECTRON_CONFIGURATION CORE ${val//_/ }
  &METHOD
    METHOD_TYPE KOHN-SHAM
    &XC
      &XC_FUNCTIONAL PBE
      &END XC_FUNCTIONAL
    &END XC
  &END METHOD
  &POTENTIAL
    PSEUDO_TYPE GTH
    POTENTIAL_FILE_NAME $path
    POTENTIAL_NAME GTH-PBE-$q
  &END POTENTIAL
  &PP_BASIS
    BASIS_TYPE GEOMETRICAL_GTO
    GRID_POINTS 1500
  &END PP_BASIS
  &PRINT
    &UPF_FILE
      FILENAME =$tag.$version.upf
    &END UPF_FILE
  &END PRINT
&END ATOM
END
    $exe -i $tag.inp -o $tag.out
    cp $tag.$version.upf $here/pseudo/
    [ $version = pr ] && [ $file = GTH_POTENTIALS ] && python3 $here/gth_to_abinit.py $3/$file $el GTH-PBE-$q $here/pseudo/$tag.gth
  done
done
echo "UPF files and .gth files in $here/pseudo"
