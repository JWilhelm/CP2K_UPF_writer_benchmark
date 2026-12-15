#!/bin/bash
# Quantum ESPRESSO (pw.x 7.5) PBE total energy and band gap of 7 systems, each with three versions of the same GTH
# pseudopotentials: UPF file of the current CP2K master, UPF file of the pull request, analytic .gth file (reference).
# Spin-orbit set, all with lspinorb = .true.: AlAs and AlSb with the As/Sb UPF files written (a) from GTH_SOC_POTENTIALS_ZERO_K
# (all spin-orbit coefficients zero: must reproduce the scalar .gth reference exactly) and (b) from GTH_SOC_POTENTIALS.
# 60 Ry, 4x4x4 k-points for the crystals (Gamma for the molecules). Usage: run_qe.sh <number of MPI ranks per run>
here=$(cd $(dirname $0) && pwd); np=$1
export OMP_NUM_THREADS=1
mkdir -p $here/qe && cd $here/qe

# system: species (element:mass), cell, positions, k mesh, number of bands
system_block() {
  case $1 in
    H2)   echo "H:1.008"; echo "ibrav=1, celldm(1)=15.0"; printf "angstrom\nH 0 0 0\nH 0 0 0.74\n"; echo 1; echo 4;;
    H2O)  echo "H:1.008 O:15.999"; echo "ibrav=1, celldm(1)=15.0"; printf "angstrom\nO 0 0 0\nH 0.7572 0.5865 0\nH -0.7572 0.5865 0\n"; echo 1; echo 8;;
    C)    echo "C:12.011"; echo "ibrav=2, celldm(1)=6.7406"; printf "crystal\nC 0 0 0\nC 0.25 0.25 0.25\n"; echo 4; echo 8;;
    Si)   echo "Si:28.086"; echo "ibrav=2, celldm(1)=10.2631"; printf "crystal\nSi 0 0 0\nSi 0.25 0.25 0.25\n"; echo 4; echo 8;;
    AlAs) echo "Al:26.982 As:74.922"; echo "ibrav=2, celldm(1)=10.6969"; printf "crystal\nAl 0 0 0\nAs 0.25 0.25 0.25\n"; echo 4; echo 8;;
    AlSb) echo "Al:26.982 Sb:121.76"; echo "ibrav=2, celldm(1)=11.5944"; printf "crystal\nAl 0 0 0\nSb 0.25 0.25 0.25\n"; echo 4; echo 8;;
    ZnO)  echo "Zn:65.38 O:15.999"; echo "ibrav=2, celldm(1)=8.6549"; printf "crystal\nZn 0 0 0\nO 0.25 0.25 0.25\n"; echo 4; echo 13;;
  esac
}

pseudo_name() {  # element, version (master | pr | gth | soc_master | soc_pr | sock0_master | sock0_pr)
  local el=$1 v=$2 q
  case $el in H) q=q1;; C) q=q4;; O) q=q6;; Al) q=q3;; Si) q=q4;; Zn) q=q12;; As|Sb) q=q5;; esac
  case $v in
    gth) echo $el.GTH-PBE-$q.gth;;
    sock0_*) if [ $el = As ] || [ $el = Sb ]; then echo $el.GTH-PBE-$q-SOC-k0.${v#sock0_}.upf; else echo $el.GTH-PBE-$q.${v#sock0_}.upf; fi;;
    soc_*) if [ $el = As ] || [ $el = Sb ]; then echo $el.GTH-PBE-$q-SOC.${v#soc_}.upf; else echo $el.GTH-PBE-$q.${v#soc_}.upf; fi;;
    *) echo $el.GTH-PBE-$q.$v.upf;;
  esac
}

write_input() {  # system, version, lspinorb (T/F)
  local s=$1 v=$2 so=$3
  mapfile -t b < <(system_block $s)
  local species=(${b[0]}) nb=${b[-1]} k=${b[-2]} nat=$(( ${#b[@]} - 5 )) nso=""
  [ $so = T ] && { nso=", noncolin = .true., lspinorb = .true."; nb=$((2*nb)); }
  cat <<END
&control
  calculation = 'scf', prefix = '${s}_$v$so', outdir = './tmp', pseudo_dir = '$here/pseudo', verbosity = 'high'
/
&system
  ${b[1]}, nat = $nat, ntyp = ${#species[@]}, ecutwfc = 60, nbnd = $nb, occupations = 'fixed'$nso
/
&electrons
  conv_thr = 1.0d-10
/
ATOMIC_SPECIES
END
  for sp in ${species[@]}; do echo "${sp%%:*} ${sp##*:} $(pseudo_name ${sp%%:*} $v)"; done
  echo "ATOMIC_POSITIONS ${b[2]}"
  printf "%s\n" "${b[@]:3:$nat}"
  echo "K_POINTS automatic"; echo "$k $k $k 0 0 0"
}

runs=()
for s in H2 H2O C Si AlAs AlSb ZnO; do for v in gth master pr; do runs+=("$s $v F"); done; done
for s in AlAs AlSb; do for v in sock0_master sock0_pr soc_master soc_pr; do runs+=("$s $v T"); done; done
for r in "${runs[@]}"; do
  read s v so <<< "$r"; name=${s}_${v}_so$so
  write_input $s $v $so > $name.in
  mpirun --bind-to none -np $np pw.x -in $name.in > $name.out 2>&1 < /dev/null
  rm -rf tmp/${s}_$v$so.save
  echo "$name: $(grep -a '^!' $name.out | awk '{print $5}') Ry"
done
