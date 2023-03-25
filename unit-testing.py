#!/usr/bin/env python3

import re
from pathlib import Path
from vunit.verilog import VUnit

SRC_PATH = Path(__file__).parent / "src"

VU = VUnit.from_argv()
impl = VU.add_library("impl")
generatedTestbenchRegex = re.compile('^tb_.*\.v')
generatedTemplateRegex = re.compile('.*_tmpl\.v')
for vFile in (SRC_PATH / "ip").rglob("*.v"):
    if (not re.match(generatedTestbenchRegex, vFile.name) and not re.match(generatedTemplateRegex, vFile.name)):
        impl.add_source_files(SRC_PATH / "ip" / vFile.name)
impl.add_source_files(SRC_PATH / "utility" / "*.v")
impl.add_source_files(SRC_PATH / "motion" / "serial" / "*.v")
impl.add_source_files(SRC_PATH / "*.v")

test = VU.add_library("test")
test.add_source_files(SRC_PATH / "ip" / "*_tb.sv")
test.add_source_files(SRC_PATH / "utility" / "*_tb.sv")
test.add_source_files(SRC_PATH / "motion" / "serial" / "*_tb.sv")
test.add_source_files(SRC_PATH / "*_tb.sv")

VU.set_sim_option("modelsim.vsim_flags", ["-L machxo2"])
VU.main()