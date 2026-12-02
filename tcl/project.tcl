set root [file dirname [file dirname [file normalize [info script]]]]
set simulation_designs {bram ddr4 ddr4-counter mixed-traffic inter-noc}
set hardware_designs {ddr4-board uart-modular uart-integrated}
set designs [concat $simulation_designs $hardware_designs]
set modes {create validate simulate}
if {[llength $argv] < 1 || [llength $argv] > 3} {
    error "Usage: -tclargs <design> ?create|validate|simulate? ?output_directory?"
}
lassign $argv design mode build
if {$design ni $designs} {
    error "Unknown design '$design'. Choose [join $designs {, }]."
}
if {$mode eq ""} {
    set mode create
}
if {$mode ni $modes} {
    error "Unknown mode '$mode'. Choose [join $modes {, }]."
}
if {$mode eq "simulate" && $design ni $simulation_designs} {
    error "Select a simulation design: [join $simulation_designs {, }]."
}
if {$build eq ""} {
    set build [file join $root build $design]
}
set build [file normalize $build]
if {[file exists $build]} {
    error "Output directory already exists: $build. Choose a new directory."
}

set part xcvc1902-vsva2197-1LP-e-S
if {$design in $hardware_designs} {
    set part xcvc1902-vsva2197-2MP-e-S
}
create_project $design $build -part $part
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]
if {$design in $hardware_designs} {
    set_property board_part xilinx.com:vck190:part0:3.3 [current_project]
}
set_property ip_repo_paths [list [file join $root rtl]] [current_project]
update_ip_catalog

set design_source [file join $root bd $design]
if {$design eq "inter-noc"} {
    set csv [file join $build lesson04.csv]
    file copy [file join $root sim lesson04.csv] $csv
    add_files -norecurse $csv
}
import_files -fileset sources_1 -norecurse [file join $design_source design_1.bd]
set bd [get_files */design_1.bd]
open_bd_design $bd
if {$design eq "inter-noc"} {
    set_property CONFIG.USER_USR_DEFINED_PATTERN_CSV $csv [get_bd_cells noc_tg]
}
foreach constraint [glob -nocomplain -directory $design_source *.xdc] {
    add_files -fileset constrs_1 -norecurse $constraint
}
validate_bd_design
save_bd_design
puts "PASS: $design block design validation"
if {$mode eq "validate"} {
    close_project
    return
}

generate_target all $bd
set wrapper [make_wrapper -files $bd -top]
add_files -norecurse $wrapper
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1
if {$mode eq "simulate"} {
    set_property top design_1_wrapper [get_filesets sim_1]
    set runtime 150us
    set log_all_signals true
    if {$design eq "ddr4-counter"} {
        set runtime 50us
        set log_all_signals false
        set_property verilog_define {VCK190_DDR4_SMOKE} [get_filesets sim_1]
    }
    set_property xsim.simulate.runtime $runtime [get_filesets sim_1]
    set_property xsim.simulate.log_all_signals $log_all_signals [get_filesets sim_1]
    launch_simulation
    if {$design eq "ddr4-counter"} {
        foreach master {axi_counter_master_0 axi_counter_master_1} {
            set hierarchy "/design_1_wrapper_sim_wrapper/design_1_wrapper_i/design_1_i/$master/inst/inst_m00_axi"
            set responses [get_value -radix unsigned "$hierarchy/b_resp_cnt"]
            set done [get_value -radix unsigned "$hierarchy/TXN_DONE"]
            set axi_error [get_value -radix unsigned "$hierarchy/ERROR"]
            if {![string is integer -strict $responses] || $responses < 1 || $done ne "1" || $axi_error ne "0"} {
                error "$master missed DDR4 write completion: responses=$responses TXN_DONE=$done ERROR=$axi_error"
            }
            puts "PASS: $master completed $responses DDR4 write bursts in $runtime with ERROR=$axi_error"
        }
    }
    close_sim
    set log_path [file join $build "${design}.sim" sim_1 behav xsim simulate.log]
    set log [open $log_path r]
    set transcript [read $log]
    close $log
    if {[regexp -nocase -line {^[[:space:]]*(Fatal:|Error:|.*TEST_STATUS[[:space:]]*=[[:space:]]*TEST FAIL)} $transcript]} {
        error "XSim reported a failure. See $log_path."
    }
    puts "XSim behavioral run completed for $design"
}
close_project
