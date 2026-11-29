`default_nettype none

// ---------------------------------------------------------------------------
// 1. Multiplexor 2:1 con compuertas básicas (NOT, AND, OR)
// ---------------------------------------------------------------------------
module mux2_1 (
    input  wire d0,
    input  wire d1,
    input  wire sel,
    output wire y
);
    wire nsel;
    wire and0;
    wire and1;

    not (nsel, sel);
    and (and0, d0, nsel);
    and (and1, d1, sel);
    or  (y, and0, and1);
endmodule

// ---------------------------------------------------------------------------
// 2. Multiplexor 16:1 construido con árbol de 15 MUX 2:1
//    addr[3:0] selecciona entre d[15:0] (addr[3] es MSB)
// ---------------------------------------------------------------------------
module mux16_1 (
    input  wire [15:0] d,
    input  wire [3:0]  addr,
    output wire        y
);
    wire [7:0] l1;
    wire [3:0] l2;
    wire [1:0] l3;

    genvar i;
    generate
        // Nivel 1: 8 MUX 2:1 controlados por addr[0]
        for (i = 0; i < 8; i = i + 1) begin : gen_l1
            mux2_1 u_m1 (.d0(d[2*i]), .d1(d[2*i+1]), .sel(addr[0]), .y(l1[i]));
        end
        // Nivel 2: 4 MUX 2:1 controlados por addr[1]
        for (i = 0; i < 4; i = i + 1) begin : gen_l2
            mux2_1 u_m2 (.d0(l1[2*i]), .d1(l1[2*i+1]), .sel(addr[1]), .y(l2[i]));
        end
        // Nivel 3: 2 MUX 2:1 controlados por addr[2]
        for (i = 0; i < 2; i = i + 1) begin : gen_l3
            mux2_1 u_m3 (.d0(l2[2*i]), .d1(l2[2*i+1]), .sel(addr[2]), .y(l3[i]));
        end
    endgenerate

    // Nivel 4: 1 MUX 2:1 controlado por addr[3]
    mux2_1 u_m4 (.d0(l3[0]), .d1(l3[1]), .sel(addr[3]), .y(y));
endmodule

// ---------------------------------------------------------------------------
// 3. LUT de 4 entradas (4-LUT)
// ---------------------------------------------------------------------------
module lut4 (
    input  wire [3:0]  in,
    input  wire [15:0] cfg, // cfg[0] -> in=4'b0000 ... cfg[15] -> in=4'b1111
    output wire        out
);
    mux16_1 u_lut_mux (
        .d(cfg),
        .addr(in),
        .y(out)
    );
endmodule

// ---------------------------------------------------------------------------
// 4. Bloque Lógico Configurable (CLB)
//    17 bits de configuración por CLB: cfg[15:0] para LUT, cfg[16] para sel_ff
// ---------------------------------------------------------------------------
module clb (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [3:0]  in,
    input  wire [16:0] cfg,
    output wire        out
);
    wire lut_out;
    reg  ff_q;
    wire sel_ff;

    assign sel_ff = cfg[16];

    lut4 u_lut (
        .in(in),
        .cfg(cfg[15:0]),
        .out(lut_out)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ff_q <= 1'b0;
        end else begin
            ff_q <= lut_out;
        end
    end

    mux2_1 u_out_mux (
        .d0(lut_out),
        .d1(ff_q),
        .sel(sel_ff),
        .y(out)
    );
endmodule

// ---------------------------------------------------------------------------
// 5. Top Module para Tiny Tapeout: 4 entradas lógicas + 8 salidas CLB
//    Total bitstream = 8 CLBs * 17 bits = 136 bits
//    ui_in[3:0] -> 4 entradas lógicas de usuario
//    ui_in[4]   -> prog_data (entrada serie del bitstream)
//    ui_in[5]   -> prog_clk  (reloj de desplazamiento de configuración)
//    ui_in[6]   -> prog_load_en (1 = desplaza bits de configuración)
//    uo_out[7:0]-> 8 salidas configurables
// ---------------------------------------------------------------------------
module tt_um_mini_fpga_4in_8out (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);
    localparam integer NUM_CLBS = 8;
    localparam integer CFG_BITS_PER_CLB = 17;
    localparam integer TOTAL_CFG_BITS = NUM_CLBS * CFG_BITS_PER_CLB; // 136 bits

    wire [3:0] user_in;
    wire       prog_data;
    wire       prog_clk;
    wire       prog_load_en;

    assign user_in      = ui_in[3:0];
    assign prog_data    = ui_in[4];
    assign prog_clk     = ui_in[5];
    assign prog_load_en = ui_in[6];

    // Pines bidireccionales configurados como entradas inactivas por defecto
    assign uio_out = 8'h00;
    assign uio_oe  = 8'h00;

    // Registro de desplazamiento de 136 bits para almacenar el bitstream
    reg [TOTAL_CFG_BITS-1:0] cfg_shift_reg;

    always @(posedge prog_clk or negedge rst_n) begin
        if (!rst_n) begin
            cfg_shift_reg <= {TOTAL_CFG_BITS{1'b0}};
        end else if (ena && prog_load_en) begin
            cfg_shift_reg <= {cfg_shift_reg[TOTAL_CFG_BITS-2:0], prog_data};
        end
    end

    // Instanciación de los 8 CLBs
    genvar g;
    generate
        for (g = 0; g < NUM_CLBS; g = g + 1) begin : gen_clbs
            clb u_clb (
                .clk(clk),
                .rst_n(rst_n),
                .in(user_in),
                .cfg(cfg_shift_reg[(g*CFG_BITS_PER_CLB) +: CFG_BITS_PER_CLB]),
                .out(uo_out[g])
            );
        end
    endgenerate

    // Evita advertencias por señales no usadas en este prototipo
    wire _unused = &{uio_in, ui_in[7], 1'b0};

endmodule
