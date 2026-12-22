`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 008: SPI Communication Interface
// Version: 0.1
// Date: 19 December 2026

module nx_io_spi (

    input wire clk,
    input wire rst_n,

    input wire spi_sclk,
    input wire spi_cs_n,
    input wire spi_mosi,

    output wire spi_miso,

    output reg [3:0] addr,

    output reg [7:0] wr_data,

    output reg wr_en,

    input wire [7:0] rd_data

);

    // Synchronize external SPI signals.

    (* async_reg = "true" *)
    reg sclk_meta, sclk_sync;

    (* async_reg = "true" *)
    reg cs_meta, cs_sync;

    (* async_reg = "true" *)
    reg mosi_meta, mosi_sync;

    reg sclk_prev;
    reg cs_prev;

    wire sclk_rise;
    wire sclk_fall;

    assign sclk_rise =
        sclk_sync && !sclk_prev;

    assign sclk_fall =
        !sclk_sync && sclk_prev;

    reg [4:0] bit_count;

    reg [7:0] rx_shift;
    reg [7:0] tx_shift;

    reg miso_bit;

    reg write_command;
    reg header_valid;

    // Dedicated MISO output.
    // Idle output is defined as zero.

    assign spi_miso =
        spi_cs_n ? 1'b0 : miso_bit;

    // Input synchronization

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            sclk_meta <= 0;
            sclk_sync <= 0;

            cs_meta <= 1;
            cs_sync <= 1;

            mosi_meta <= 0;
            mosi_sync <= 0;

            sclk_prev <= 0;
            cs_prev <= 1;

        end

        else begin

            sclk_meta <= spi_sclk;
            sclk_sync <= sclk_meta;

            cs_meta <= spi_cs_n;
            cs_sync <= cs_meta;

            mosi_meta <= spi_mosi;
            mosi_sync <= mosi_meta;

            sclk_prev <= sclk_sync;
            cs_prev <= cs_sync;

        end

    end

    // SPI transaction processing

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            bit_count <= 0;

            rx_shift <= 0;
            tx_shift <= 0;

            miso_bit <= 0;

            write_command <= 0;
            header_valid <= 0;

            addr <= 0;

            wr_data <= 0;
            wr_en <= 0;

        end

        else begin

            wr_en <= 0;

            // Chip select inactive.
            // Commit only a complete valid write.

            if (cs_sync) begin

                if (
                    !cs_prev &&
                    bit_count == 5'd16 &&
                    header_valid &&
                    write_command
                ) begin

                    wr_data <= rx_shift;

                    wr_en <= 1'b1;

                end

                bit_count <= 0;

                rx_shift <= 0;
                tx_shift <= 0;

                miso_bit <= 0;

                write_command <= 0;
                header_valid <= 0;

            end

            else begin

                // Mode 0: sample on rising edge.

                if (sclk_rise) begin

                    if (bit_count < 5'd17)

                        bit_count <= bit_count + 1'b1;

                    if (bit_count < 5'd16)

                        rx_shift <= {
                            rx_shift[6:0],
                            mosi_sync
                        };

                    // Decode first eight bits.

                    if (bit_count == 5'd7) begin

                        write_command <= rx_shift[6];

                        header_valid <=
                            (rx_shift[5:3] == 3'b000);

                        addr <= {
                            rx_shift[2:0],
                            mosi_sync
                        };

                    end

                end

                // Mode 0: update MISO on falling edge.

                if (sclk_fall) begin

                    if (
                        header_valid &&
                        !write_command
                    ) begin

                        if (bit_count == 5'd8) begin

                            miso_bit <= rd_data[7];

                            tx_shift <= {
                                rd_data[6:0],
                                1'b0
                            };

                        end

                        else if (
                            bit_count > 5'd8 &&
                            bit_count < 5'd16
                        ) begin

                            miso_bit <= tx_shift[7];

                            tx_shift <= {
                                tx_shift[6:0],
                                1'b0
                            };

                        end

                        else begin

                            miso_bit <= 0;

                        end

                    end

                    else begin

                        miso_bit <= 0;

                    end

                end

            end

        end

    end

endmodule
