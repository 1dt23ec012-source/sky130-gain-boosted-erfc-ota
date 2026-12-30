#!/bin/bash
echo "=== SKILL (.il) scripts in current directory ==="
ls -la *.il 2>/dev/null || echo "No .il files in $(pwd)"

echo -e "\n=== First error shapes in ./DRC_RUN/erfc_drc.ascii ==="
for r in licon.8 CDR.licon.9 npc.4 CDR.m1.1 CDR.m1.2 CDR.m2.4a via1.1a m3.1 nwell.ntap; do
  echo "--- $r ---"
  awk -v r="$r" '($1==r || ($1=="RULECHECK" && $2==r)) {f=1; n=0} f {print; n++; if(n>=12) exit}' ./DRC_RUN/erfc_drc.ascii
done
