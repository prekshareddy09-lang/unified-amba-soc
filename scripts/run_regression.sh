
#!/usr/bin/env bash

cd ~/unified_amba_soc || exit 1

set -u
set -o pipefail

mkdir -p sim results/regression

PASS_COUNT=0
FAIL_COUNT=0
TOTAL=14

run_test() {
    local name="$1"
    local top="$2"
    shift 2

    local output="sim/${name}.out"
    local compile_log="results/regression/${name}_compile.log"
    local run_log="results/regression/${name}.log"

    echo ""
    echo "========================================"
    echo "RUNNING: $name"
    echo "========================================"

    if iverilog -g2012 -Wall -s "$top" -o "$output" "$@" > "$compile_log" 2>&1; then
        cat "$compile_log"

        if vvp "$output" 2>&1 | tee "$run_log"; then
            echo "RESULT: PASS - $name"
            PASS_COUNT=$((PASS_COUNT + 1))
        else
            echo "RESULT: FAIL - SIMULATION - $name"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        fi
    else
        cat "$compile_log"
        echo "RESULT: FAIL - COMPILATION - $name"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
}

# 1. APB4 basic
run_test "apb4_basic" "apb4_basic_tb" \
    rtl/apb4/apb4_master.sv \
    rtl/apb4/apb4_slave.sv \
    tb/tests/apb4_basic_tb.sv

# 2. AHB-Lite basic
run_test "ahb_lite_basic" "ahb_lite_basic_tb" \
    rtl/ahb_lite/ahb_lite_master.sv \
    rtl/ahb_lite/ahb_lite_slave.sv \
    tb/tests/ahb_lite_basic_tb.sv

# 3. AXI4 basic
run_test "axi4_basic" "axi4_basic_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    tb/tests/axi4_basic_tb.sv

# 4. AXI4 write backpressure
run_test "axi4_write_backpressure" "axi4_backpressure_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    tb/tests/axi4_backpressure_tb.sv

# 5. AXI4 read backpressure
run_test "axi4_read_backpressure" "axi4_read_backpressure_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    tb/tests/axi4_read_backpressure_tb.sv

# 6. AXI4 protocol assertions with real DUT
run_test "axi4_assertions" "axi4_assertions_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    assertions/axi4/axi4_protocol_assertions.sv \
    tb/tests/axi4_assertions_tb.sv

# 7. AXI4-to-APB4 bridge
run_test "axi4_to_apb4" "axi4_to_apb4_tb" \
    rtl/apb4/apb4_slave.sv \
    rtl/bridges/axi4_to_apb4/axi4_to_apb4_bridge.sv \
    tb/tests/bridges/axi4_to_apb4_tb.sv

# 8. AHB-Lite-to-APB4 bridge
run_test "ahb_lite_to_apb4" "ahb_lite_to_apb4_tb" \
    rtl/apb4/apb4_slave.sv \
    rtl/bridges/ahb_lite_to_apb4/ahb_lite_to_apb4_bridge.sv \
    tb/tests/bridges/ahb_lite_to_apb4_tb.sv

# 9. ACE coherency
run_test "ace_coherency" "ace_coherency_tb" \
    rtl/ace/ace_coherency_controller.sv \
    tb/tests/ace/ace_coherency_tb.sv

# 10. CHI basic transaction tests
run_test "chi_transaction" "chi_transaction_tb" \
    rtl/chi/chi_transaction_controller.sv \
    tb/tests/chi/chi_transaction_tb.sv

# 11. CHI advanced tests
run_test "chi_advanced" "chi_advanced_tb" \
    rtl/chi/chi_transaction_controller.sv \
    tb/tests/chi/chi_advanced_tb.sv

# 12. Unified SoC integration
run_test "unified_soc" "unified_soc_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    rtl/ahb_lite/ahb_lite_master.sv \
    rtl/ahb_lite/ahb_lite_slave.sv \
    rtl/ace/ace_coherency_controller.sv \
    rtl/chi/chi_transaction_controller.sv \
    rtl/unified_amba_soc_top.sv \
    tb/tests/unified_soc_tb.sv

# 13. Unified peripheral subsystem
run_test "peripheral_subsystem" "unified_amba_peripheral_subsystem_tb" \
    rtl/apb4/apb4_slave.sv \
    rtl/bridges/axi4_to_apb4/axi4_to_apb4_bridge.sv \
    rtl/bridges/ahb_lite_to_apb4/ahb_lite_to_apb4_bridge.sv \
    rtl/unified_amba_peripheral_subsystem.sv \
    tb/tests/unified_amba_peripheral_subsystem_tb.sv

# 14. Full hierarchical SoC integration
run_test "full_top_integration" "unified_amba_soc_full_top_tb" \
    rtl/axi4/axi4_master.sv \
    rtl/axi4/axi4_slave.sv \
    rtl/ahb_lite/ahb_lite_master.sv \
    rtl/ahb_lite/ahb_lite_slave.sv \
    rtl/ace/ace_coherency_controller.sv \
    rtl/chi/chi_transaction_controller.sv \
    rtl/apb4/apb4_slave.sv \
    rtl/bridges/axi4_to_apb4/axi4_to_apb4_bridge.sv \
    rtl/bridges/ahb_lite_to_apb4/ahb_lite_to_apb4_bridge.sv \
    rtl/unified_amba_soc_top.sv \
    rtl/unified_amba_peripheral_subsystem.sv \
    rtl/unified_amba_soc_full_top.sv \
    tb/tests/unified_amba_soc_full_top_tb.sv

# ==========================================
# FINAL REGRESSION SUMMARY
# ==========================================

echo ""
echo "========================================"
echo "UNIFIED AMBA SOC REGRESSION SUMMARY"
echo "========================================"
echo "TOTAL TESTS : $TOTAL"
echo "PASSED      : $PASS_COUNT"
echo "FAILED      : $FAIL_COUNT"
echo "========================================"

{
    echo "UNIFIED AMBA SOC REGRESSION SUMMARY"
    echo "TOTAL TESTS : $TOTAL"
    echo "PASSED      : $PASS_COUNT"
    echo "FAILED      : $FAIL_COUNT"
    echo "========================================"
} | tee results/regression/final_regression_summary.log

if [ "$FAIL_COUNT" -eq 0 ] && [ "$PASS_COUNT" -eq "$TOTAL" ]; then
    echo "OVERALL RESULT: PASS"
    exit 0
else
    echo "OVERALL RESULT: FAIL"
    exit 1
fi

