#!/bin/bash
PDK_DIR="/home/vlsi/sky130_release_0.1.0"
RUN_DIR="$PDK_DIR/DRC_RUN"
PVS_BIN="/home/install/PVS241/bin/pvs"
STRMOUT_BIN="/home/install/IC251/bin/strmout"

export CDS_LIC_FILE="5280@cadence"
export LM_LICENSE_FILE="5280@cadence"
export PVS_HOME="/home/install/PVS241"
export PATH="$PVS_HOME/bin:$PATH"
export PEGASUS_DRC="$PDK_DIR/Sky130_DRC"

echo " [1/3] Streaming out fresh GDS from Virtuoso..."
"$STRMOUT_BIN" -library erfc -topCell erfc -view layout -strmFile "$PDK_DIR/erfc.gds" > /dev/null 2>&1

echo " [2/3] Running PVS DRC..."
mkdir -p "$RUN_DIR"
cd "$RUN_DIR"

cat << 'PVL' > drc_control.pvl
text_depth -primary;
virtual_connect -colon no;
virtual_connect -semicolon_as_colon yes;
virtual_connect -noname;
virtual_connect -report no;
virtual_connect -depth -primary;
report_summary -drc "erfc_drc.sum" -replace;
max_results -drc 1000;
results_db -drc "erfc_drc.ascii" -ascii;
keep_layers -yes;
abort_on_layout_error yes;
layout_format gdsii;
layout_path "/home/vlsi/sky130_release_0.1.0/erfc.gds";
layout_primary "erfc";
variable NODEN 1;
variable NOGLR 1;
variable NOWARN 1;
PVL

"$PVS_BIN" -drc -top_cell erfc -control drc_control.pvl "$PDK_DIR/Sky130_DRC/sky130_rev_0.0_2.12.drc.pvl" > /dev/null 2>&1

echo " [3/3] Parsing DRC Results..."
python3 - << 'PYEOF'
sum_file = "/home/vlsi/sky130_release_0.1.0/DRC_RUN/erfc_drc.sum"
real_errors = []
density_errors = []

try:
    with open(sum_file, "r") as f:
        for line in f:
            if "RULECHECK" in line and "Total Result" in line:
                parts = line.split()
                rule_name = parts[1]
                idx = parts.index("Result")
                count = int(parts[idx + 1])
                if count > 0:
                    if any(k in rule_name.lower() for k in ["fill", "cdr", "density", "oldfill"]):
                        density_errors.append((rule_name, count))
                    else:
                        real_errors.append((rule_name, count))

    real_errors.sort(key=lambda x: x[1], reverse=True)
    total_real = sum(c for r, c in real_errors)

    print("\n" + "="*70)
    print(f"  TOTAL REAL PHYSICAL DRC VIOLATIONS REMAINING : {total_real}")
    print("="*70)
    print(f"  {'Rule Name':<28} | {'Count':<8}")
    print("  " + "-"*40)
    for r, c in real_errors:
        print(f"  {r:<28} | {c:<8}")
    print("="*70 + "\n")
except Exception as e:
    print(f"[-] Summary not available: {e}")
PYEOF
