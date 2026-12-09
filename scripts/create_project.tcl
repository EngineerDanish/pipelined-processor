# Recreates the Vivado project inside build/vivado from the files in this repo.
# Sources are referenced in place, not copied, so rtl/, tb/ and constraints/ stay the single source of truth.

set script_dir [file dirname [file normalize [info script]]]
set repo_dir   [file dirname $script_dir]
set proj_name  "pipelined_processor"
set proj_dir   [file join $repo_dir build vivado]
set part       "xc7a35tcpg236-1"

create_project $proj_name $proj_dir -part $part -force
set_property target_language Verilog [current_project]

proc add_if_any {fileset pattern} {
    set files [glob -nocomplain $pattern]
    if {[llength $files] > 0} {
        add_files -norecurse -fileset $fileset $files
    }
}

add_if_any sources_1 [file join $repo_dir rtl *.sv]
add_if_any sources_1 [file join $repo_dir programs *.mem]
add_if_any sim_1     [file join $repo_dir tb *.sv]
add_if_any constrs_1 [file join $repo_dir constraints *.xdc]
