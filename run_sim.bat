@echo off
setlocal

REM 1. Auto-detect Icarus Verilog path if not on PATH
where iverilog >nul 2>&1
if %errorlevel% neq 0 (
    if exist "%LOCALAPPDATA%\Programs\iverilog\bin\iverilog.exe" (
        set "PATH=%LOCALAPPDATA%\Programs\iverilog\bin;%PATH%"
    ) else if exist "C:\iverilog\bin\iverilog.exe" (
        set "PATH=C:\iverilog\bin;%PATH%"
    )
)

where iverilog >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] 'iverilog' was not recognized on PATH.
    echo Expected location: "%LOCALAPPDATA%\Programs\iverilog\bin\iverilog.exe"
    echo If running inside WSL:
    echo   sudo apt install -y iverilog
    echo   ./run_sim.sh
    exit /b 1
)

REM 2. Auto-locate SRAM macro behavioral model (03_tb\ram_256x16A.v fallback)
set "MEM_SRC="
if exist "03_tb\ram_256x16A.v" set "MEM_SRC=03_tb\ram_256x16A.v"
if exist "..\libraries\memories\ram_256x16A.v" set "MEM_SRC=..\libraries\memories\ram_256x16A.v"
if exist "..\library\memories\ram_256x16A.v" set "MEM_SRC=..\library\memories\ram_256x16A.v"
if exist "libraries\memories\ram_256x16A.v" set "MEM_SRC=libraries\memories\ram_256x16A.v"
if exist "library\memories\ram_256x16A.v" set "MEM_SRC=library\memories\ram_256x16A.v"

if not exist "out\T02" mkdir "out\T02"
echo Compiling UART-to-SPI Bridge with Icarus Verilog...
if defined MEM_SRC (
    echo Including SRAM macro model: %MEM_SRC%
    iverilog -Wall -o out\T02\tb.vvp %MEM_SRC% 02_rtl/mem_wrapper.v 02_rtl/sync_fifo.v 02_rtl/uart_rx.v 02_rtl/uart_tx.v 02_rtl/spi_master.v 02_rtl/uart_spi_bridge.v 03_tb/tb_uart_spi_bridge.v
) else (
    iverilog -Wall -o out\T02\tb.vvp 02_rtl/mem_wrapper.v 02_rtl/sync_fifo.v 02_rtl/uart_rx.v 02_rtl/uart_tx.v 02_rtl/spi_master.v 02_rtl/uart_spi_bridge.v 03_tb/tb_uart_spi_bridge.v
)

if %errorlevel% neq 0 (
    echo Compilation failed! Check Device Guard policy or compiler output.
    exit /b %errorlevel%
)
copy out\T02\tb.vvp sim_bridge >nul 2>&1
echo Running verification testbench in vvp...
vvp out\T02\tb.vvp > 03_tb\sim.log 2>&1
type 03_tb\sim.log
