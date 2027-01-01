################################################################################
# SDC Constraints for Synopsys Design Compiler (DC)
# Target Top Module : barrett_synth_wrap (wraps Barrett_reminder)
# Process Node      : SCL 180nm (verify library units with: report_lib)
# Assumed Units     : Time = ns, Capacitance = pF (typical for SCL 180nm .lib)
################################################################################

# ------------------------------------------------------------------------------
# 1. Target Clock Definition (EDIT CLK_PERIOD to sweep frequencies)
#    100.0 ns = 10 MHz  |  40.0 ns = 25 MHz  |  20.0 ns = 50 MHz  |  10.0 ns = 100 MHz
# ------------------------------------------------------------------------------
set CLK_PERIOD 18.0

create_clock -name clk -period $CLK_PERIOD [get_ports clk]

# Pre-CTS clock margin (skew + jitter) and transition
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold  0.2 [get_clocks clk]
set_clock_transition         0.2 [get_clocks clk]

# ------------------------------------------------------------------------------
# 2. Input / Output Delays
#    Modest delays keep I/O paths from hiding the internal reg-to-reg path:
#      x_reg / q_reg / mu_reg  --->  Barrett_reminder  --->  r_reg
# ------------------------------------------------------------------------------
set IO_DELAY_MAX [expr {$CLK_PERIOD * 0.2}]
set IO_DELAY_MIN 0.2

set DATA_INPUTS [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]

set_input_delay  -max $IO_DELAY_MAX -clock clk $DATA_INPUTS
set_input_delay  -min $IO_DELAY_MIN -clock clk $DATA_INPUTS

set_output_delay -max $IO_DELAY_MAX -clock clk [all_outputs]
set_output_delay -min $IO_DELAY_MIN -clock clk [all_outputs]

# ------------------------------------------------------------------------------
# 3. Reset Handling (for standalone wrapper timing check only)
#    In full-chip top-level STA, remove this and constrain reset properly.
# ------------------------------------------------------------------------------
set_false_path -from [get_ports rst_n]

# ------------------------------------------------------------------------------
# 4. Input Transition & Output Load (pre-layout placeholders)
#    Replace set_input_transition with set_driving_cell using your actual
#    SCL 180nm buffer/inv cell name once you confirm it in your .lib.
# ------------------------------------------------------------------------------
set_input_transition 0.2 [remove_from_collection [all_inputs] [get_ports clk]]
set_load             0.05 [all_outputs]

# Optional example (uncomment and set your real SCL 180nm cell name):
# set_driving_cell -lib_cell <YOUR_SCL180_BUF_CELL> $DATA_INPUTS

# ------------------------------------------------------------------------------
# 5. Design Rule Constraints (optional — adjust to match SCL 180nm .lib limits)
# ------------------------------------------------------------------------------
set_max_transition 1.0 [current_design]
set_max_fanout     16  [current_design]
