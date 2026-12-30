#!/bin/bash
OUT="rule_defs.txt"
SUM="./DRC_RUN/erfc_drc.sum"
RULES=$(grep -E "^RULECHECK " "$SUM" | grep -Ev "Total Result[[:space:]]+0[[:space:]]" | awk '{print $2}')

echo "=== PVL files in ./Sky130_DRC ===" > "$OUT"
find ./Sky130_DRC -name "*.pvl" >> "$OUT"

echo -e "\n=== Exact rule definitions ===" >> "$OUT"
for r in $RULES; do
  CNT=$(grep -E "^RULECHECK $r " "$SUM" | awk '{for(i=1;i<=NF;i++) if($i=="Result") print $(i+1)}')
  r_esc=${r//./\\.}
  echo ">>> [$CNT] $r" >> "$OUT"
  grep -rni -B 1 -A 4 -E "^[[:space:]]*rule[[:space:]]+${r_esc}([[:space:]]|\{|$)" ./Sky130_DRC/ >> "$OUT"
done

cat "$OUT"
