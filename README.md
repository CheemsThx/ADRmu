## Vivado Scripted Build

This repository includes a portable Tcl script to rebuild a Vivado project and export an XSA for Vitis.

### Files
- build.tcl: Batch script to create project, add sources, optionally rebuild BD, run synthesis/implementation, and write XSA.
- .gitignore: Excludes Vivado-generated artifacts and caches.

### Usage
Run from a shell where Vivado is available:

```bash
vivado -mode batch -source build.tcl -tclargs \
  -project_name proj \
  -part xc7z020clg400-1 \
  -board_part xilinx.com:zc702:part0:1.4 \
  -src_dir ./src/hdl \
  -xdc_dir ./constraints \
  -bd_tcl ./bd/system.tcl \
  -out_dir ./export \
  -run_bit true
```

- Omit `-board_part` if you don't use a board file.
- Set `-run_bit true` to include the bitstream in the exported XSA.

### Layout (suggested)
```
src/hdl/           # HDL sources (.v/.sv/.vhd)
constraints/       # XDC files
bd/system.tcl      # Block Design recreation script (from write_bd_tcl)
export/            # Generated XSA output
```

### Generate BD Tcl
In Vivado GUI:
- Tools → Write Tcl… (for project), and/or
- File → Export Block Design… (or `write_bd_tcl` in Tcl console)

### Notes
- Keep only sources and scripts in version control; avoid committing runs/cache/bit.
- For reproducibility, pin the Vivado version in your CI/host.
