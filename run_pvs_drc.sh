#!/bin/bash
RUN_DIR="/home/vlsi/sky130_release_0.1.0/DRC_RUN"
PDK_DIR="/home/vlsi/sky130_release_0.1.0"
PVS_BIN="/home/install/PVS241/bin/pvs"

export CDS_LIC_FILE="5280@cadence"
export LM_LICENSE_FILE="5280@cadence"
export PVS_HOME="/home/install/PVS241"
export PATH="$PVS_HOME/bin:$PATH"

mkdir -p "$RUN_DIR"
cd "$RUN_DIR"

echo "======================================================================"
echo " [1/3] Generating PVS Control File for Cell 'erfc'..."
echo "======================================================================"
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

echo " [2/3] Executing Cadence PVS DRC Engine..."
echo "======================================================================"
# Using single-dash options for PVS (-control)
"$PVS_BIN" -drc \
    -top_cell erfc \
    -control drc_control.pvl \
    "$PDK_DIR/Sky130_DRC/sky130_rev_0.0_2.12.drc.pvl"

echo ""
echo "======================================================================"
echo " [3/3] DRC RUN SUMMARY & VIOLATION REPORT"
echo "======================================================================"
if [ -f "erfc_drc.sum" ]; then
    echo "Summary Status:"
    grep -E "TOTAL DRC Results Generated|Rules with Results|No DRC violations" erfc_drc.sum
    echo ""
    echo "Rule Checks Summary:"
    tail -n 25 erfc_drc.sum
else
    echo "[-] Checking run output:"
    ls -la
fi
echo "======================================================================"
