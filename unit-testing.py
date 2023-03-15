#!/usr/bin/env python3

from pathlib import Path
from vunit.verilog import VUnit

SRC_PATH = Path(__file__).parent / "src"

VU = VUnit.from_argv()
impl = VU.add_library("impl")
impl.add_source_files(SRC_PATH / "utility" / "*.v")
impl.add_source_files(SRC_PATH / "*.v")
VU.add_library("test").add_source_files(SRC_PATH / "*_tb.sv")

VU.main()