# SPI_IMPLEMENTATION

## What is SPI?
 
SPI (Serial Peripheral Interface) is a **synchronous** serial bus. The master generates a clock (`SCLK`) and both sides move data on its edges, so there is **no baud rate to agree on beforehand**, unlike UART, where both sides must be configured to the same speed in advance.

## Signals
 
| Signal | Dir | Description |
|---|---|---|
| `SCLK` | master → slave | Serial clock, idles low |
| `MOSI` | master → slave | Master Out, Slave In |
| `MISO` | slave → master | Master In, Slave Out |
| `CS` | master → slave | Chip select, active low, low for the whole transfer |

## Mode 0 in one line
 
`SCLK` idles low. Data is **sampled on the rising edge** and **changed on the falling edge**. The MSB is already on MOSI when CS goes low, before the first rising edge, Because both directions   shift at once, a transfer is an **exchange**: whatever the master sends, it receives one word back in the same time.


## Cycle timing
 
With `H = HALF_PERIOD` and cycle 0 being the clock edge where `cs_out` falls:
 
| Event | Cycle |
|---|---|
| `cs_out` falls, `busy` rises, `tx_data` captured, MSB on MOSI | 0 |
| First `SCLK` rising edge | H + 1 |
| Every following `SCLK` edge | H after the previous one |
| Last `SCLK` falling edge | 2·H·N + 1 (N = word length, e.g. 16H + 1 for 8 bits) |
| `cs_out` rises, `busy` falls, `rx_data` valid | same edge as the last fall |
