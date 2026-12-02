#!/bin/bash
# Sweep MinorDefaultFloatSimdFU (opLat, issueLat), opLat+issueLat=7
G=~/gem5; P=~/p2; F=$G/src/cpu/minor/BaseMinorCPU.py
for pair in "1 6" "2 5" "3 4" "4 3" "5 2" "6 1"; do
  set -- $pair; o=$1; i=$2
  python3 - "$F" "$P/BaseMinorCPU.py.orig" $o $i <<"PY"
import sys,re
f,orig,o,i=sys.argv[1:5]
s=open(orig).read()
a=s.index("class MinorDefaultFloatSimdFU"); b=s.index("class MinorDefaultPredFU")
blk=s[a:b]
assert re.search(r"^    opLat = 6\n",blk,re.M)
blk=re.sub(r"^    opLat = 6\n",f"    opLat = {o}\n    issueLat = {i}\n",blk,flags=re.M)
open(f,"w").write(s[:a]+blk+s[b:])
PY
  (cd $G && scons build/X86/gem5.opt -j6 > $P/build_op${o}_is${i}.log 2>&1) || { echo BUILD FAIL $o $i; exit 1; }
  $G/build/X86/gem5.opt -d $P/out_op${o}_is${i} $G/configs/deprecated/example/se.py --cpu-type=X86MinorCPU --caches -c $P/daxpy.x86 > $P/run_op${o}_is${i}.log 2>&1
  echo "== op=$o is=$i"; grep -nE "opLat|issueLat" $P/out_op${o}_is${i}/config.ini | head -20
done
cp $P/BaseMinorCPU.py.orig $F
