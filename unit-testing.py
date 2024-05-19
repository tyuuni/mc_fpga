#!/usr/bin/env python3

import re
from pathlib import Path
from vunit.verilog import VUnit

SRC_PATH = Path(__file__).parent / "src"

VU = VUnit.from_argv(compile_builtins=False)
VU.add_vhdl_builtins()
impl = VU.add_library("impl")
generatedTestbenchRegex = re.compile('^tb_.*\.v')
generatedTemplateRegex = re.compile('.*_tmpl\.v')
for vFile in (SRC_PATH / "ip").rglob("*.v"):
    if (not re.match(generatedTestbenchRegex, vFile.name) and not re.match(generatedTemplateRegex, vFile.name)):
        impl.add_source_files(SRC_PATH / "ip" / vFile.name)
impl.add_source_files(SRC_PATH / "utility" / "*.v")
impl.add_source_files(SRC_PATH / "motion" / "Speed_Controller_With_Position_Feedback" / "*.v")

test = VU.add_library("test")
# test.add_source_files(SRC_PATH / "ip" / "tb_Signed_Subtractor_tmpl.sv")
test.add_source_files(SRC_PATH / "motion" / "Speed_Controller_With_Position_Feedback" / "*_tb.sv")
test.add_source_files(SRC_PATH / "utility" / "*_tb.sv")

VU.set_sim_option("modelsim.vsim_flags", ["-L machxo2"])
VU.main()