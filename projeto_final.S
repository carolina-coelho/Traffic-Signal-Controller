; Ficheiro:  projeto_final.S
; Descricao: Projeto final de Arquitetura de Computadores
; Autor:     Carolina Coelho, Renata Castanheira, Bernardo Silva 
; Data:      05-06-2024

; USAR CLK - 10HZ ou 1KHZ ou 100KHZ

; Definicao dos valores dos simbolos utilizados no programa


		.equ 	CPSR_BIT_I, 0b010000          ; Mascara para o bit I do registo CPSR

	
		;Definições do circuito pTC
		    
		.equ     PTC_ADDRESS,  0xFF40        ; Endereco do circuito pTC
		.equ     PTC_TCR, 0                    ; Deslocamento do registo TCR do pTC
		.equ     PTC_TMR, 2                    ; Deslocamento do registo TMR do pTC
		.equ     PTC_TC,  4                    ; Deslocamento do registo TC do pTC
		.equ     PTC_TIR, 6                    ; Deslocamento do registo TIR do pTC
		.equ     PTC_CMD_START, 0            ; Comando para iniciar a contagem no pTC
		.equ     PTC_CMD_STOP, 1             ; Comando para parar a contagem no pTC
		.equ     SYSCLK_FREQ, 100            ; Intervalo de contagem do circuito pTC que suporta a implementação do sysclk
		
		; Definicoes do porto de entrada
		.equ     INPORT_ADDRESS, 0xFF80       ; Endereco do porto de entrada
		
		; Definicoes do porto de saida
		.equ     OUTPORT_ADDRESS, 0xFFC0       ; Endereco do porto de saida
		.equ	 OUTPORT_INIT_VAL, 0            ; Valor inicial do porto de saida
		.equ     STACK_SIZE, 64

		.equ     BLINK_TIME, 5 ; tempo de piscar 
		
		;In_Port
		.equ     PEDESTRIAN_BUTTON, 0x01 ; 00000001
		.equ     CONFIG_BUTTON, 0x10 ; 00010000
		.equ     TIME, 0xE0 ; 1110 0000
	
		;Out_Port		
		.equ     TRAFFIC_LIGHT_R, 0x01 ; TRAFIC_LIGHT = Vermelho 
		.equ     TRAFFIC_LIGHT_G, 0x02 ; TRAFIC_LIGHT = Verde 
		.equ     TRAFFIC_LIGHT_YELLOW, 0X03; TRAFIC_LIGHT = Amarelo
		.equ     PEDESTRIAN_LIGHT_R, 0x04 ; PEDESTRIAN_LIGHT = Vermelho  
		.equ     PEDESTRIAN_LIGHT_G, 0x08 ; PEDESTRIAN_LIGHT = Verde
		.equ     PEDESTRIAN_LIGHT_YELLOW, 0X0C ; PEDESTRIAN_LIGHT = Amarelo 
		.equ     MODE_R, 0x10 ; MODE_LIGHT = Vermelho  
		.equ     MODE_G, 0x20 ; MODE_LIGHT = Verde
		.equ     MODE_YELLOW, 0x30 ;  MODE_LIGHT = Amarelo 
	

		;ESTADOS
		.equ     STATE_INICIAL,0 
		.equ     STATE_CONFIG, 1
		.equ     STATE_PEAO,2
		
		;LEDS
		.equ     TRAFFIC_MASK, 0X03 ; 00000011 
		.equ     MODE_MASK, 0X30 ;00110000
		.equ     PEDESTRIAN_MASK, 0X0C ; 00001100

.text

	.section startup
	b	_start
	ldr	pc, isr_addr
_start:
	ldr	sp, stack_top_addr
    mov r0, pc
    add lr, r0, #4
	ldr	pc, main_addr
    b   .

stack_top_addr:
	.word	stack_top
main_addr:
	.word	main
isr_addr:
	.word	isr

; Seccao:    text
; Descricao: Guarda o código do programa
;
	.text
; Rotina:    main
; Descricao: O programa começa por inicializar uma porta de saída (outport_init) e o clock do sistema (sysclk_init).
; Em seguida, ele desativa as interrupções (habilitando o bit 1 do registrador CPSR). Defenimos o registo (R6), ou seja,
; o retorno da nossa rotina crossin_time no tempo inicial (10s).
; Entra no main_loop que faz o seguinte:
; - Verifica o estado do botão config, se está a 0 ou a 1
; - Verifica de seguida o botão pedestre, ou seja, se houve transição.
; - Inicia o modo inicial ou config ou pedestre dependendo do registo (r3) se é 0,1,2

main:
    push r4
	mov	r0, #OUTPORT_INIT_VAL
	bl	outport_init  ; Inicializa o porto de saída
	mov	r0, #SYSCLK_FREQ
	bl	sysclk_init  ; Inicializa o clock do sistema
	mov r6, #100 ; inicializar a constante r6 do crossing_time
	mrs	r0, cpsr ; mover o conteudo do cpsr para o registo R0
	mov	r1, #CPSR_BIT_I ;mover o I para o registo R1 
	orr	r0, r0, r1; colocar o I=1, para ativar o modo interrupeção
	msr	cpsr, r0  ; Move o valor atualizado para CPSR
main_loop:
	mov r3, #0 ; r3= state, Inicia o state (estado) do programa como 0, ou seja, state_inicial, pois este é defenido como 0
	bl config_button
	cmp r3,r0
	blo state_config
	bl get_button ; r0 = BOTAO 
	cmp r3,r0
	blo state_peao  
if_inicial:
	mov r1,#STATE_INICIAL
	cmp r3,r1 ; se for igual vai para o estado 0 (estado inical)
	bzs state_inicial
if_config:
	mov r3, #1
	mov r1, #STATE_CONFIG
	cmp r3,r1 ; se for igual vai para o estado 1 (estado config)
	bzs state_config
if_peao:
	mov r3, #2
	mov r1, #STATE_PEAO
	cmp r3,r1 ; se for igual vai para o estado 2 (estado manutenção/configuração)
	beq state_peao
end_if:
	b main_loop
	pop r4

; Rotina:    isr
; Descricao: Incrementa o valor da variável global sysclk.

isr:
    push    lr
    push     r1	
    push     r0
    bl    sysclk_get_ticks
    add    r0, r0, #1
    str    r0, [r1]
    bl    ptc_clr_irq
    pop     r0
    pop     r1
	pop lr
	movs pc,lr
	
; Rotina:    sysclk_get_ticks
; Descricao: Devolve o valor corrente da variᶥl global sysclk.
;            Interface exemplo: uint16_t sysclk_get_ticks ( );


sysclk_get_ticks:
    ldr    r1, sysclk_addr
    ldr    r0, [r1]
    mov     pc, lr

; Rotina:    sysclk_init
; Descricao: Inicia uma nova contagem no periferico pTC com o intervalo de
;            contagem recebido em R0, em ticks, limpando eventuais pedidos de
;            interrupcao pendentes e iniciando com o valor zero a variavel
;            global sysclk.
;            Interface exemplo: void sysclk_init( uint8_t interval );
; Entradas:  R0 - Valor do novo intervalo de contagem, em ticks.
; Efeitos:   Inicia a contagem no periferico a partir do valor zero, limpando
;            eventuais pedidos de interrupcao pendentes e iniciando com o
;            valor zero a variavel global sysclk

sysclk_init:
    push       lr
    bl         ptc_init
    mov        r0, #0
    ldr        r1, sysclk_addr
    str        r0, [r1]
    pop     pc


sysclk_addr:
	.word sysclk


; Rotina: outport_write_bits 
; Descricao: atribui aos bits do porto de saida identificados com o valor lógico um em r0 o valor dos bits correspondentes de r1

outport_write_bits:
	push lr
	ldr r2, outport_img_addr
	ldr r3, [ r2, #0]
	and r1, r0, r1
	mvn r0, r0
	and r0, r3, r0
	orr r0, r0, r1
	strb r0, [ r2, #0]
	bl outport_write
	pop pc

; Rotina:    inport_read
; Descricao: Adquire e devolve o valor corrente do porto de entrada.

inport_read:
	ldr	r1, inport_addr
	ldrb	r0, [r1, #0]
	mov	pc, lr

inport_addr:
	.word	INPORT_ADDRESS

; Rotina:    outport_set_bits
; Descricao: Atribui o valor logico 1 aos bits do porto de saida identificados

outport_set_bits:
	push	lr
	ldr	r1, outport_img_addr
	ldrb	r2, [r1, #0]
	orr	r0, r2, r0
	strb	r0, [r1, #0]
	bl	outport_write
	pop	pc


; Rotina:    outport_clear_bits
; Descricao: Atribui o valor logico 0 aos bits do porto de saida identificados

outport_clear_bits:
	push lr
	ldr	r1, outport_img_addr
	ldrb r2, [r1, #0]
	mvn	r0, r0
	and	r0, r2, r0
	strb r0, [r1]
	bl	outport_write
	pop	pc


; Rotina:    outport_init
; Descricao: Faz a iniciacao do porto de saida, nele estabelecendo o valor recebido em r0.

outport_init:
	push	lr
	ldr	r1, outport_img_addr
	strb	r0, [r1]
	bl	outport_write
	pop	pc

; Rotina:    outport_write
; Descricao: Escreve no porto de saida o valor recebido em R0.

outport_write:
	ldr	r1, outport_addr
	strb	r0, [r1, #0]
	mov	pc, lr

outport_addr:
 .word OUTPORT_ADDRESS


; Gestor de periférico para o Pico Timer/Counter (pTC)
;

; Rotina:    ptc_init
; Descricao: Faz a iniciacao do periférico pTC, habilitando o seu funcionamento
;            em modo continuo e com o intervalo de contagem recebido em R0, em
;            ticks.
;            Interface exemplo: void ptc_init( uint8_t interval );
; Entradas:  R0 - Valor do novo intervalo de contagem, em ticks.
; Efeitos:   Inicia a contagem no periferico a partir do valor zero, limpando
;            o pedido de interrupcao eventualmente pendente.
ptc_init:
    push    lr
	ldr	r1, PTC_ADDR
	mov	r2, #PTC_CMD_STOP
	strb	r2, [r1, #PTC_TCR]
	strb	r0, [r1, #PTC_TMR]
    bl  ptc_clr_irq
	mov	r2, #PTC_CMD_START
	strb	r2, [r1, #PTC_TCR]
	pop pc

; Rotina:    ptc_start
; Descricao: Habilita a contagem no periferico pTC.
;            Interface exemplo: void ptc_start( );
; Entradas:  -
; Saidas:    -
; Efeitos:   -
ptc_start:
	ldr	r0, PTC_ADDR
	mov	r1, #PTC_CMD_START
	strb	r1, [r0, #PTC_TCR]
	mov	pc, lr

; Rotina:    ptc_stop
; Descricao: Para a contagem no periferico pTC.
;            Interface exemplo: void ptc_stop( );
; Entradas:  -
; Saidas:    -
; Efeitos:   O valor do registo TC do periferico e colocado a zero.
ptc_stop:
	ldr	r0, PTC_ADDR
	mov	r1, #PTC_CMD_STOP
	strb	r1, [r0, #PTC_TCR]
	mov	pc, lr


; Rotina:    ptc_get_value
; Descricao: Devolve o valor corrente da contagem do periferico pTC.
;            Interface exemplo: uint8_t ptc_get_value( );
; Saidas:    R0 - O valor corrente do registo TC do periferico.

ptc_get_value:
	ldr	r1, PTC_ADDR
	ldrb	r0, [r1, #PTC_TC]
	mov	pc, lr


outport_img_addr:
	.word outport_img

; Rotina:    ptc_clr_irq
; Descricao: Sinaliza o periferico pTC que foi atendido um pedido de
;            interrupção.
;            Interface exemplo: void ptc_clr_irq( );
; Entradas:  -
; Saidas:    -
; Efeitos:   -
ptc_clr_irq:
	ldr	r0, PTC_ADDR
	strb	r1, [r0, #PTC_TIR]
	mov	pc, lr

PTC_ADDR:
	.word	PTC_ADDRESS

; Rotina:    state_inicial
; Descricao: O sistema encontra-se num estado em que o LED L1 apresenta uma luz amarela
;a piscar ao ritmo de 0,5 segundos (amarelo intermitente) e o LED L2 apresenta uma luz
;vermelha permanentemente acesa, assim como o L3 apresenta uma luz verde premanentemente acesa

state_inicial:
	mov R0, #MODE_MASK  ;configuração do l3
	mov R1, #MODE_G	  ;configuração do l3
	bl outport_write_bits ; configuração do l3
	mov R0, #PEDESTRIAN_MASK ;configuração do l2
	mov R1, #PEDESTRIAN_LIGHT_R ;configuração do l2 
	bl outport_write_bits ;configuração do l2	
inicial_l1:
	mov R0, #TRAFFIC_MASK ;configuração do l1
	mov R1, #TRAFFIC_LIGHT_YELLOW ;configuração do l1
	bl outport_write_bits
	bl sysclk_get_ticks
    mov r5, r0
	b  inicial_led_on
inicial_led_on:
	bl sysclk_get_ticks
	sub r0, r0, r5 ; decrementar o tempo 
	mov R2, #BLINK_TIME
	cmp r0, r2
	bhs inical_led_off ; se for maior ou igual vai para o if
	b inicial_led_on ; se nao vai para o inicio fazendo um loop ate ser menor para puder desligar
inical_led_off:
	mov r0, #TRAFFIC_MASK
	mov r1, #0x00
	bl outport_write_bits ; em vez do clear bits uso o write bits para escrever o que ta no r1 (pôr a 0)
	bl sysclk_get_ticks
    mov r5, r0
wait_led_off:
	bl sysclk_get_ticks
	sub r0, r0, r5 ; decrementar o tempo 
	mov R2, #BLINK_TIME
	cmp r0, r2
	blo wait_led_off ; se for menor vai para o led off
	b main_loop


; Rotina:    state_config
; Descricao: O LED L3 deverá apresentar uma luz amarela permanentemente acesa, enquanto os LED
;				L1 e L2 devem apresentar, respetivamente, luzes amarela e verde a piscarem ao ritmo de 0,5
;				segundos. O utilizador pode definir o valor do período de tempo CROSSING_TIME alterando a combinação
; 				nos bits da entrada TIME. O sistema tem um valor pré-definido de 10 segundos.

state_config: 
	mov R0, #MODE_MASK ;configuração do l3
	mov r1, #MODE_YELLOW ;configuraçsão do l3
	bl outport_write_bits ;configuração do l3
config_l1_l2:
	mov R0, #TRAFFIC_MASK ;configuração do l1
	mov R1, #TRAFFIC_LIGHT_YELLOW ;configuração do l1
	bl outport_write_bits
	bl sysclk_get_ticks 
	mov r0, #PEDESTRIAN_MASK ;configuração do l2
	mov r1, #PEDESTRIAN_LIGHT_G
	bl outport_write_bits
	bl sysclk_get_ticks  
	mov r5, r0
	b  config_led_on
config_led_on:
	bl sysclk_get_ticks
	sub r0, r0, r5 
	mov R2, #BLINK_TIME
	cmp r0, r2
	bhs if_2 ; se for maior ou igual vai para o if
	b config_led_on ; se nao vai para o inicio fazendo um loop ate ser menor para puder desligar
if_2: 
	b config_led_off
config_led_off:
	mov r0, #TRAFFIC_MASK
	mov r1, #0x00
	bl outport_write_bits ; em vez do clear bits usamos o write bits para escrever o que ta no r1 (pôr a 0)
	bl sysclk_get_ticks
   	mov r5, r0
	mov r0, #PEDESTRIAN_MASK
	mov r1, #0x00
	bl outport_write_bits ; em vez do clear bits usamos o write bits para escrever o que ta no r1 (pôr a 0)
	bl sysclk_get_ticks
   	mov r5, r0
wait_led_config_off:
	bl sysclk_get_ticks
	sub r0, r0, r5 ; decrementar o tempo 
	mov R2, #BLINK_TIME
	cmp r0, r2
	blo wait_led_config_off ; se for menor vai para o led off
	b get_CROSSING_TIME
	b main_loop
	

; Rotina:    state_peao
; Descricao: Neste estado o LED L1 apresenta uma luz vermelha permanentemente
;            acesa e o LED L2 apresenta uma luz verde permanentemente acesa. Não esquecer que o LED L3 continua acesso a verde.   

state_peao:
	mov r3, #STATE_PEAO ; R3= 2 (r3= estado)
	mov R0, #TRAFFIC_MASK ;configuração do l1
	mov R1, #TRAFFIC_LIGHT_R ;configuração do l1
	bl outport_write_bits ;configuração do l1
	mov R0, #PEDESTRIAN_MASK ;configuração do l2
	mov R1, #PEDESTRIAN_LIGHT_G ;configuração do l1
	bl outport_write_bits
	mov R0, #MODE_MASK ;configuração do l3
	mov r1, #MODE_G ;configuração do l1
	bl outport_write_bits
	bl sysclk_get_ticks
    mov r5, r0
crossing_time_on:
	bl get_button ; r0 = BOTAO 
	mov r8, #1 ; verificarse da com r1
	cmp r0,r8
	beq state_peao ; se o resultado for =1 entro no state_peao
	bl sysclk_get_ticks
	sub r0, r0, r5 ; decrementar o tempo 
	cmp r0, r6 
	bhs if_TIME ; se for maior ou igual vai para o if
	b crossing_time_on 
if_TIME:
	mov r5, r0
	b end_if
	
; Rotina:    get_button
; Descricao: É lido o botão anterior para guardar e ler a posição atual do botao
;				caso o anterior seja =0, e o atual =1 vou para o true ou seja =1, se 
;    			o anterior for =0 e o atual =0 vou para =0, e assim sucessivamente, irei avaliar o estado do botao
; Saidas:    R0 

get_button:
    push lr
    push r4
    push r5
    bl inport_read ; r0 
    mov r1, #PEDESTRIAN_BUTTON      ; o botao atual lido
    and r1, r1, r0                    ; aplica a mascara
    ldr r5, previous_button_addr  ;guardar o botão anterior na variável global
    ldr r2, [r5, #0]                  ;lê o valor do botão anterior em r2
    str r1, [r5, #0]                  ; Atualiza o valor do botão anterior com o valor do botão atual que vai ser o novo antigo
    cmp r1, r2                       ; Compara o botão anterior com o atual
    blo if_transition             ; Se o botão anterior for =<0 (menor), vai para if_transition
    b return_0
if_transition:
    mov r0, #1            ;só no caso do valor anterior ser 0 e o valor atual ser 1 é que vai retornar 1
    b end_get          
return_0:             
    mov r0, #0          ; caso contrario vai retornar 0
end_get:
    pop r4
    pop r5
    pop pc

previous_button_addr:
	.word previous_button
	
; Rotina:    config_button
; Descricao: Caso o botão atual seja 0 irá retornar 0, se não se a mascar lida do botão for 1 retorna 1.
;Para depois na main avaliar o seu retorno caso seja 0 irá para o estado inicial (STATE_INICIAL), senão vai para o estado de 
; configuração (STATE_CONFIG)
; Saidas:    R0 

config_button:
    push lr
    push r4
    bl inport_read ; r0 
    mov r1, #CONFIG_BUTTON  ; o botao atual lido
    and r1, r1, r0  ; aplica a mascara
    mov r4, #0
    cmp r1, r4
    beq reutrn_0_config;o switch vai ser =0
    b return_1_config; se o switch for =1
reutrn_0_config:
    mov r0, #0 
    b end_button
return_1_config:
    mov r0, #1
    b end_button
end_button:
    pop r4
    pop pc
	
; Rotina:    crossing_time
; Descricao: Rotina que establece o valor do sinal TIME utilizado para definir o tempo que o sinal verde
;            de travessia de peões deve estar aberto, em que os três bits do input (I5, I6, I7), 
;            especificam um conjunto de cinco valores distintos entre 10 a 60 segundos.
; Saidas:    R6
 
get_CROSSING_TIME:
	push R4
	push R5
	push r6
	
	bl inport_read ; r0 
    mov R4,	R0 ; r4= r0
	mov R5,#TIME  ; r5 = 0xE0
	and R4, R4, R5     ; Máscara 11100000 para isolar os bits 5, 6 e 7 e movê-los para as posições 0, 1 e 2
    lsr r4, r4, #5     ; Desloca os bits para a direita (posições 0, 1 e 2) logo desloga 5 vezes
	ldr r1, addr_CROSSING_TIME ; Tabela de mapeamento dos tempos (em segundos)
	add r4,r4,r4 ; dar saltos de dois em dois
	ldr r6, [r1, r4]; Calcula o endereço do tempo correspondente e carrega o valor do tempo da tabela
	pop r6
	pop r5
	pop r4 
	b main_loop


addr_CROSSING_TIME:
	.word CROSSING_TIME
	
; Seccao:    .data
; Descricao: Guarda as variáveis globais com um valor inicial definido
;
    .data
outport_img:
	.space	1

	.align
sysclk: ; variável global para contagem de ticks
	.space	2
	
previous_button: ; variável global do PEDESTRIAN_BUTTON
	.space 2

counter: 
	.space 2
	.align

CROSSING_TIME:
.word 100, 200, 400, 500, 600, 100, 100, 100  ;cada um corresponde respetivamente aos valores 000, 001, 010, 011, 100, 
;101 (não irá ser usado),110 (não irá ser usado), 111 (não irá ser usado).

; Seccao:    stack
; Descricao: Implementa a pilha com o tamanho definido pelo simbolo STACK_SIZE
;
	.stack    ;implementa a pilha com o tamanho definido pelo simbolo STACK_SIZE
    .space    STACK_SIZE
stack_top:
