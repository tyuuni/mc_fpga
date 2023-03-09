#!/bin/bash

export LM_LICENSE_FILE=/usr/local/diamond/3.12/license/license.dat
export VUNIT_MODELSIM_PATH='/usr/local/diamond/3.12/modeltech/linuxloem/'
export VUNIT_SIMULATOR=modelsim

rm -rf vunit_out

python3 unit-testing.py