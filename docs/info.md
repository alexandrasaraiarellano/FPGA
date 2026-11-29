<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works
Este proyecto implementa una mini-FPGA reconfigurable de 4 entradas lógicas y 8 salidas construida a nivel de compuertas lógicas básicas (AND, OR, NOT, NAND, NOR, XOR), multiplexores y flip-flops. Internamente cuenta con bloques lógicos configurables (CLBs) equipados con tablas de búsqueda (4-LUT) y flip-flops tipo D con selector de salida (combinacional o secuencial). Al cargar una cadena de bits mediante un registro de desplazamiento en serie, cada bloque puede configurarse para comportarse como distintas compuertas lógicas, funciones booleanas o circuitos secuenciales sin modificar el hardware físico.

## How to test

1. **Reiniciar:** Activa y libera el reinicio (`rst_n`) para inicializar la memoria de configuración y los registros internos en estado conocido.
2. **Cargar la configuración (*bitstream*):** Habilita la carga (`prog_load_en`) y envía los bits de configuración uno a uno por `prog_data` aplicando pulsos en `prog_clk` según la tabla de verdad de la compuerta o función deseada. Desactiva `prog_load_en` al terminar para conservar la configuración.
3. **Probar las entradas:** Cambia los valores lógicos en las 4 entradas (`ui_in[3:0]`) y, si usas el modo secuencial, avanza el reloj del sistema (`clk`) para observar el resultado en las 8 salidas (`uo_out[7:0]`).

## External hardware

Interruptores / *DIP switches* en las entradas de prueba y control.
- LEDs o un display de 7 segmentos conectado a las salidas (`uo_out[7:0]`) para visualizar el estado de los bloques lógicos.
- *(Opcional)* Fuente de reloj externa o microcontrolador para generar pulsos en `clk` / `prog_clk` y enviar el *bitstream* en serie.
