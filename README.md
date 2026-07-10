# Posit Arithmetic Acceleration on a RISC-V Core

This repository contains Vivado/Xilinx project directories for exploring posit arithmetic acceleration on RISC-V-based designs. The project is organized into separate FPGA project folders that represent different configuration variants of the core and accelerator setup.
The full paper is available at https://link.springer.com/chapter/10.1007/978-981-19-6634-7_40
## Repository layout

- RV32IMFP/: base project for the RISC-V core configuration.
- RV32IMF_XPosit_2/: project variant using the posit arithmetic extension.
- RV32IMF_XPosit_2_RoCC/: project variant including a RoCC-based accelerator integration.

## What this repository contains

These folders include the Vivado project files and source tree needed to build and inspect the hardware designs for the posit arithmetic experiments.

## Getting started

1. Open the desired .xpr project file in Xilinx Vivado.
2. Review the source files under the corresponding project folder.
3. Run synthesis and implementation as needed for your experiment or target FPGA.
