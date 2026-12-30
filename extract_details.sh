#!/bin/bash
OUT="drc_details_out.txt"
SUM="./DRC_RUN/erfc_drc.sum"
PVL=$(find . -maxdepth 4 -name "*drc*.pvl" 2>/dev/null | head -n 1)

echo "=== PVL Rule File: $PVL ===" > "$OUT"
RULES=$(grep -E "^RULECHECK " "$SUM" | grep -Ev "Total Result[[:space:]]+0[[:space:]]" | awk '{print $2}')

if [ -n "$PVL" ]; then
  for r in $RULES; do
    CAP=$(awk -v r="$r" '$0 ~ "^[[:space:]]*rule[[:space:]]+" r "([[:space:]]|\\{|$)" {f=1; n=0} f {n++; if(/caption/){print; exit}; if(n>10) exit}' "$PVL")
    CNT=$(grep -E "^RULECHECK $r " "$SUM" | awk '{for(i=1;i<=NF;i++) if($i=="Result") print $(i+1)}')
    echo "[$CNT] $r => $CAP" >> "$OUT"
  done
else
  echo "PVL file not found. Printing first 80 lines of erfc_drc.ascii:" >> "$OUT"
  head -n 80 ./DRC_RUN/erfc_drc.ascii >> "$OUT"
fi

echo -e "\n=== Earlier run (./drc_run/erfc.sum) ===" >> "$OUT"
if [ -f "./drc_run/erfc.sum" ]; then
  grep -E "^RULECHECK " ./drc_run/erfc.sum | grep -Ev "Total Result[[:space:]]+0[[:space:]]" >> "$OUT"
fi

cat "$OUT"
