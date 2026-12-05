# FPGA Wordle

A five-letter Wordle-style game implemented in VHDL for a Digilent Basys 3 FPGA. Players enter guesses from a computer terminal over UART; the FPGA checks each guess and sends the result back to the terminal.

## Features

- A 128-word on-device answer list
- Up to six guesses per game
- UART receiver and transmitter for terminal interaction
- Per-letter green/yellow/absent feedback
- Reset and new-game controls, with match/fail status on board LEDs

## Design

The top-level design connects the UART receiver, game state machine, and UART output controller.

- `wordle_top.vhd`: top-level module and component wiring
- `wordle_logic.vhd`: word selection, guess handling, and game state
- `wordle_receiver.vhd` and `uarttx.vhd`: serial communication
- `wordle_uart_output.vhd`: formatted guess and feedback output
- `packages.vhd`: shared types
- `wordle_basys3.xdc`: clock, UART, reset, button, and LED pin constraints

Source files are in `E31Final/E31Final.srcs/sources_1/new/`; the board constraints are in `E31Final/E31Final.srcs/constrs_1/new/`.

## Running on hardware

Open the sources in Vivado, select the Basys 3 target, add the provided constraint file, then synthesize and program the board. Connect a serial terminal to the board's USB-UART interface to enter guesses and read feedback. Press the center button to start a new game; SW0 resets the design.

This is a hardware project, so an FPGA board and Vivado are required for an end-to-end run.
