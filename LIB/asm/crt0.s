; Startup code for cc65 and Shiru's NES library
; based on code by Groepaz/Hitmen <groepaz@gmx.net>, Ullrich von Bassewitz <uz@cc65.org>

; First, deal with defines given thru cmdline

.ifndef __VS_SYSTEM
	__VS_SYSTEM = 0
.endif
.ifndef __THE_ALBUM
	__THE_ALBUM = 0
.endif
.ifndef __HUGE_ROM
	__HUGE_ROM = 0
.endif
.define VS_SYSTEM ::__VS_SYSTEM
.define ___VS_SYSTEM ::__VS_SYSTEM
.define THE_ALBUM ::__THE_ALBUM
.define ___THE_ALBUM ::__THE_ALBUM
.define HUGE_ROM ::__HUGE_ROM
.define ___HUGE_ROM ::__HUGE_ROM
; The latter is to keep the C compilers happy

;REMOVED initlib
;this called the CONDES function
.include "BUILD_FLAGS.s"

.exportzp _VRAM_UPDATE := VRAM_UPDATE

    .export _exit,__STARTUP__:absolute=1
	.export _PAL_BUF := PAL_BUF, _PAL_UPDATE := PAL_UPDATE, _xargs := xargs
	.export _PAL_BUF_RAW := PAL_BUF_RAW, _PAL_PTR := PAL_PTR
	.export _trueFramerate := trueFramerate, _trueCpuRegion := trueCpuRegion, _trueFullRegion := trueFullRegion
	.exportzp _framerate := framerate, _cpuRegion := cpuRegion, _fullRegion := fullRegion
	.exportzp _mouse := mouse, _joypad1 := joypad1, _joypad2 := joypad2
	.exportzp _controllingplayer := controllingplayer, _mouse_mask := mouse_mask
	.import push0,popa,popax,_main

; Linker generated symbols
	.import __C_STACK_START__, __C_STACK_SIZE__
	.import __PAL_BUF_START__, __OAM_BUF_START__, __VRAM_BUF_START__
	.import	__CODE_LOAD__   ,__CODE_RUN__   ,__CODE_SIZE__
	.import	__RODATA_LOAD__ ,__RODATA_RUN__ ,__RODATA_SIZE__

	.import MAPPER, SUBMAPPER, MIRRORING, PRG_BANK_COUNT, CHR_BANK_COUNT, SRAM, TRAINER, CONSOLE_TYPE, PRG_RAM_COUNT, PRG_NVRAM_COUNT, CHR_RAM_COUNT, CHR_NVRAM_COUNT, CPU_PPU_TIMING, HARDWARE_TYPE, MISC_ROMS, DEF_EXP_DEVICE
	.import _SRAM_VALIDATE, _donotresetrng

VRAM_BUF=__VRAM_BUF_START__
OAM_BUF=__OAM_BUF_START__
PAL_BUF_RAW=__PAL_BUF_START__
PAL_BUF=PAL_BUF_RAW+$20

SFX_STRINGS = 0

; .importzp _PAD_STATE, _PAD_STATET ;added
.include "zeropage.inc"

.include "music_songlist.inc"
.include "sfx_sfxlist.inc"

.ifndef _USE_ILLEGAL_OPCODES
	.define _USE_ILLEGAL_OPCODES 0
.endif

.define USE_ILLEGAL_OPCODES ::_USE_ILLEGAL_OPCODES

PPU_CTRL	=$2000
PPU_MASK	=$2001
PPU_STATUS	=$2002
PPU_OAM_ADDR=$2003
PPU_OAM_DATA=$2004
PPU_SCROLL	=$2005
PPU_ADDR	=$2006
PPU_DATA	=$2007
PPU_OAM_DMA	=$4014
PPU_FRAMECNT=$4017
DMC_FREQ	=$4010
CTRL_PORT1	=$4016
CTRL_PORT2	=$4017



.segment "ZEROPAGE"

FRAME_CNT: 			.res 1
VRAM_UPDATE: 		.res 1
; NAME_UPD_ADR: 		.res 2
NAME_UPD_ENABLE: 	.res 1
PAL_UPDATE: 		.res 1
; PAL_BG_PTR: 		.res 2
; PAL_SPR_PTR: 		.res 2
PAL_PTR:            .res 2
SCROLL_X: 			.res 1
SCROLL_Y: 			.res 1
SCROLL_X1: 			.res 1
; SCROLL_Y1: 			.res 1
PPU_CTRL_VAR: 		.res 1
PPU_CTRL_VAR1: 		.res 1
PPU_MASK_VAR: 		.res 1
RAND_SEED: 			.res 5
TEMP: 				.res 11
SPRID:				.res 1

PAD_BUF		=TEMP+1

PTR			=TEMP	;word
LEN			=TEMP+2	;word
NEXTSPR		=TEMP+4
SCRX		=TEMP+5
SCRY		=TEMP+6
SRC			=TEMP+7	;word
DST			=TEMP+9	;word

SP_TEMP     =TEMP+7
CHRBANK_TEMP=TEMP+8

RLE_LOW		=TEMP
RLE_HIGH	=TEMP+1
RLE_TAG		=TEMP+2
RLE_BYTE	=TEMP+3

VRAM_INDEX:			.res 1
; variables for nesdoug's metatile system
; META_PTR:			.res 2
; META_PTR2:		.res 2
; DATA_PTR:			.res 2
; META_VAR:			.res 1

; NOTE: These must be zero page and adjacent; the code relies on joypad1_down following mouse.
mouse:				.res 4
joypad1:			.res 3
joypad2 			:= mouse + 1
controllingplayer:	.res 2
mouse_mask:			.res 1
	kMouseZero = 0
	kMouseButtons = 1
	kMouseY = 2
	kMouseX = 3

xargs:				.res 4
noMouse:			.res 1

framerate:			.res 1	;	1 = ~60Hz (NTSC), 0 = ~50Hz (PAL, Dendy)
cpuRegion:			.res 1	;	1 = NTSC speed (also on Dendy), 0 = PAL speed
fullRegion:			.res 1	;	0 = NTSC, 1 = PAL, 2 = Dendy, 3 = WTF

.segment "BSS"
trueFramerate:		.res 1
trueCpuRegion:		.res 1
trueFullRegion:		.res 1
; NOTE: This variable is not page-sensitive and can be absolute.
; advance_sensitivity: .res 1  ; Bool.

;
; NES 2.0 header
;
.segment "HEADER"

    NES2_0_IDENTIFIER = %00001000

    .byte 'N', 'E', 'S', $1A ; ID
    .byte <PRG_BANK_COUNT
    .byte <CHR_BANK_COUNT
    .byte <(MIRRORING | (SRAM << 1) | (TRAINER << 2) | ((MAPPER & $00F) << 4))
    .byte <((MAPPER & $0F0) | CONSOLE_TYPE | NES2_0_IDENTIFIER)
    .byte <(((MAPPER & $F00) >> 8) | SUBMAPPER << 4)
    .byte <(((PRG_BANK_COUNT & $F00) >> 8) | ((CHR_BANK_COUNT & $F00) >> 4))
    .byte <(PRG_RAM_COUNT | (PRG_NVRAM_COUNT << 4))
    .byte <(CHR_RAM_COUNT | (CHR_NVRAM_COUNT << 4))
    .byte <CPU_PPU_TIMING, <HARDWARE_TYPE, <MISC_ROMS, <DEF_EXP_DEVICE

.segment "STARTUP"

start:
_exit:
	lda #%10000000					;	Stolen from initialize_mapper
	sta MMC3_REG_PRG_RAM_PROTECT	;__
    lda $00
    sta $7FFE
    lda $01
    sta $7FFF


    sei
	cld
	ldx #$40
	stx CTRL_PORT2
    ldx #$ff
    txs
    inx
    stx PPU_MASK
    stx DMC_FREQ
    stx PPU_CTRL		;no NMI

initPPU_first:		;
    bit PPU_STATUS	;
@1:					;	Wait out the first frame
    bit PPU_STATUS	;
    bpl @1			;__

; We now have about 30,000 cycles to burn before the PPU stabilizes.
; One thing we can do with this time is put RAM in a known state.
; Here we fill it with $00, which matches what (say) a C compiler
; expects for BSS.  Conveniently, X is still 0.

initRNG:
	lda _donotresetrng
	cmp #1
	bne @setseed
	lda RAND_SEED
	sta aart_lz_buffer
	lda RAND_SEED+1
	sta aart_lz_buffer+1
	lda RAND_SEED+2
	sta aart_lz_buffer+2
	lda RAND_SEED+3
	sta aart_lz_buffer+3
	lda RAND_SEED+4
	sta aart_lz_buffer+4
	jmp clearRAM
	
@setseed:
	lda $FC
	bne @cont1
@fallback1:
	lda #$FD
@cont1:
	sta aart_lz_buffer
	lda $FD
	bne @cont2
@fallback2:
	lda #$FD
@cont2:
	sta aart_lz_buffer+1
	lda $FE
	bne @cont3
@fallback3:
	lda #$FD
@cont3:
	sta aart_lz_buffer+2
	lda $FF
    bne @cont4
@fallback4:
	lda #$FD
@cont4:
	sta aart_lz_buffer+3
	lda $FB
    bne @cont5
@fallback5:
	lda #$FD
@cont5:
	sta aart_lz_buffer+4

clearRAM:
    txa
@1:
    sta $00,x   ;
    sta $0100,x ;
    sta $0200,x ;
    sta $0300,x ;   Clear regular NES RAM
    sta $0400,x ;
    sta $0500,x ;
    sta $0600,x ;
    sta $0700,x ;__
	sta $6000,x ;
	sta $6100,x ;   Clear the collision map space
    sta $6200,x ;
	sta $6300,x ;__
    inx
    bne @1

    sta	framerate
    sta	cpuRegion

	lda aart_lz_buffer
	sta RAND_SEED
	lda aart_lz_buffer+1
	sta RAND_SEED+1
	lda aart_lz_buffer+2
	sta RAND_SEED+2
	lda aart_lz_buffer+3
	sta RAND_SEED+3
	lda aart_lz_buffer+4
	sta RAND_SEED+4

	lda #1
	sta _donotresetrng

	jsr initialize_mapper

	; jsr	zerobss	; Unnecessary, we already zeroed out the entire memory
	; jsr	copydata	; Sets all the initial values of variables

    lda #<(__C_STACK_START__+__C_STACK_SIZE__) ;changed
    sta	sp
    lda	#>(__C_STACK_START__+__C_STACK_SIZE__)
    sta	sp+1            ; Set argument stack ptr

	; jsr	initlib	; removed. this called the CONDES function


initPPU_second:
@1:
    bit PPU_STATUS
    bpl @1

clearPalette:
	lda #$3f
	sta PPU_ADDR
	stx PPU_ADDR
	lda #$0f
	ldx #$20
@1:
	sta PPU_DATA
	dex
	bne @1

clearVRAM:
	txa
	ldy #$20
	sty PPU_ADDR
	sta PPU_ADDR
	ldy #$10
@1:
	sta PPU_DATA
	inx
	bne @1
	dey
	bne @1

	lda #4
	jsr _pal_bright
	jsr _pal_clear
	jsr _oam_clear

	lda #%10100000
	sta <PPU_CTRL_VAR
	sta PPU_CTRL		;enable NMI
	lda #%00000110
	sta <PPU_MASK_VAR

	jsr	getTVSystem		;	0 = NTSC, 1 = PAL, 2 = Dendy, 3 = unknown
	sta	fullRegion		;
	sta	trueFullRegion	;__
	eor	#3				;__ 0 = unknown, 1 = Dendy, 2 = PAL, 3 = NTSC
	cmp	#3				;
	rol	trueFramerate	;	Set framerate to 1 if value <= NTSC
	cmp	#3				;	(so 50Hz systems - PAL, Dendy and unknown get 0)
	rol	framerate		;__
	and	#1				;	Set framerate to the last bit of the value
	sta	cpuRegion		;	(so 1 = NTSC / Dendy, 0 = PAL / unknown)
	sta	trueCpuRegion	;__
	;__	As a result of the code above, an unknown region will behave like PAL

	jsr _ppu_off

init_famistudio:
	LDA #<-1			;   Do famistudio_init
    JSR _music_play		;__
    JSR	famistudio_music_stop

    LDA #<.bank(sounds)
    JSR mmc3_tmp_prg_bank_1
    
	ldx #<sounds
	ldy #>sounds
	jsr famistudio_sfx_init

finish:
	lda #0
	sta PPU_SCROLL
	sta PPU_SCROLL

    cli

	jmp _main			;no parameters
 
	.include "get_tv_system.s"
.if !__THE_ALBUM
	.include "METATILES/metatiles.s"
.endif
	.include "music_data_header.s"
	.include "music_soundTestTables.s"

	.include "all_level_data.s"
	.include "all_level_table.s"

	; Fill the banks unused by both level and music data
.if !__THE_ALBUM
	.if LEVEL_BANK_COUNT <= FIRST_MUSIC_BANK
		.segment "LVL_BANK"
		.repeat FIRST_MUSIC_BANK - LEVEL_BANK_COUNT
			.res 8192
		.endrepeat
	.else
		.error .sprintf("Last Level Bank: 0x%02X", LEVEL_BANK_COUNT - 1)
		.error .sprintf("First Music Bank: 0x%02X", FIRST_MUSIC_BANK)
		.error "The banks of level and music data have collided."
		.error "You have put too much into one ROM."
		.error "Please free up some space by removing something."
	.endif
.endif

	.include "menutext.s"

	.include "mapper.s"
	.include "neslib.s"
	.include "nesdash.s"
	.include "nesdoug.s"
	.include "lz.s"

CURSED_MUSIC_ENABLE = 1
.include "famistudio_ca65.s"

.if !__THE_ALBUM
.segment "SFX_BANK"
.else
.segment "XCD_BANK_06"
.endif
	.include "sfx.s"

.segment "COLLMAP"
	collMap0:		.res 16*15
	collMap1:		.res 16*15
	collMap2:		.res 16*15
	collMap3:		.res 16*12
	ground:			.res 16*3

.segment "SRAM"
	.align 256
	aart_lz_buffer:	.res 512

.segment "VECTORS"

    .word nmi	;$fffa vblank nmi
    .word start	;$fffc reset
   	.word irq	;$fffe irq / brk



.segment "GAMECHR"
.export _GAME_CHR
_GAME_CHR:
 ;   .incbin "GRAPHICS/famidash.chr" ; 8kb		//default (0)
 ;   .incbin "GRAPHICS/famidash-parallax.chr" ; 4kb	//default (8)
 ;   .incbin "GRAPHICS/famidash2.chr" ; 8kb		//theory of everything (12)
 ;   .incbin "GRAPHICS/famidash-parallax2.chr" ; 4kb	//theory of everything (20)
   
    .incbin "GRAPHICS/Level Tiles/SpikesA.chr" ; (0)
    .incbin "GRAPHICS/Level Tiles/SpikesB.chr" ; (1)
    .incbin "GRAPHICS/Level Tiles/SpikesC.chr" ; (2)
    .incbin "GRAPHICS/Level Tiles/BlocksA.chr" ; (3)
    .incbin "GRAPHICS/Level Tiles/BlocksB.chr" ; (4)
    .incbin "GRAPHICS/Level Tiles/BlocksC.chr" ; (5)
    .incbin "GRAPHICS/Level Tiles/BlocksD.chr" ; (6)
    .incbin "GRAPHICS/Level Tiles/SawbladesA.chr" ; (7)
    .incbin "GRAPHICS/Level Tiles/slopesA.chr" ; (9)

    .incbin "GRAPHICS/Gamemode/so_retro_v2.chr" ; 1kb (10) 
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (11)

    .incbin "GRAPHICS/Gamemode/bankgamemodesA.chr" ; 1kb (12)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (13)
    .incbin "GRAPHICS/Gamemode/bankgamemodesAretro.chr" ; 1kb (14)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (15)
    .incbin "GRAPHICS/Gamemode/bankgamemodesB.chr" ; 1kb (16)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (17)
    .incbin "GRAPHICS/Gamemode/bankgamemodesBretro.chr" ; 1kb (18)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (19)

    .incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (20) 
    .incbin "GRAPHICS/Level Sprites/bankblank.chr" ; 1kb (21)
    .incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (22) 
    .incbin "GRAPHICS/Level Sprites/bankblank2.chr" ; 1kb (23)

    .incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (24) 
    .incbin "GRAPHICS/Level Sprites/bankblankcloud.chr" ; 1kb (25)
    .incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (26) 
    .incbin "GRAPHICS/Level Sprites/bankblankcloud2.chr" ; 1kb (27)

    .if (_LEVELSET = 'A') || (_LEVELSET = $B16) || (_LEVELSET = $141006E)	; A or BIG or HUGE
		.incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (28) 
		.incbin "GRAPHICS/Level Sprites/bankblankfingerdash.chr" ; 1kb (29)
		.incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (30) 
		.incbin "GRAPHICS/Level Sprites/bankblankfingerdash2.chr" ; 1kb (31)
	.else
		.incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (28) 
		.incbin "GRAPHICS/Level Sprites/bankblankextra.chr" ; 1kb (29)
		.incbin "GRAPHICS/Level Sprites/bankmain.chr" ; 1kb (30) 
		.incbin "GRAPHICS/Level Sprites/bankblankextra2.chr" ; 1kb (31)
	.endif
	
    .repeat 9, I   ; banks 32 - 49
        .incbin .sprintf("GRAPHICS/Icons/bankicon%02X.chr", I)  ; 1kb
        .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb
    .endrepeat


    .repeat 9, I   ; banks 50 - 67
        .incbin .sprintf("fan icon collection/CONTEST WINNERS/contest%1X.chr", I+1) ; 1kb
        .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb
    .endrepeat


	.if (_LEVELSET = $141006E)

        .incbin "GRAPHICS/Menus/HUGE-demon.chr" ; 1kb (68)
        .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb	(69 - unused, filler)
	.else
        .incbin "fan icon collection/starfox.chr" ; 1kb (68)
        .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (69)
	.endif


    .incbin "GRAPHICS/Level Tiles/SpikesD.chr" ; (70)
    .incbin "GRAPHICS/Level Tiles/BlocksE.chr" ; (71)
    .incbin "GRAPHICS/Level Tiles/BlocksF.chr" ; (72)
    .incbin "GRAPHICS/Level Tiles/slopesE.chr" ; (73)
    .incbin "GRAPHICS/Level Tiles/slopesF.chr" ; (74)

    .incbin "GRAPHICS/Level Tiles/slopesB.chr" ; (75)

    .incbin "GRAPHICS/Gamemode/banktriangle.chr" ; 1kb (76)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (77)
    
    .incbin "GRAPHICS/Gamemode/bankfootball.chr" ; 1kb (78)
    .incbin "GRAPHICS/Level Sprites/bankportals.chr" ; 1kb (79)
    
    .incbin "GRAPHICS/Menus/cursors.chr" ; 2kb (80)

    .if ((_LEVELSET = 'D') || (_LEVELSET = 'E'))
		.incbin "GRAPHICS/Menus/C-menus.chr"    ; 4kb (82)
	.else
		.incbin "GRAPHICS/Menus/menus.chr"    ; 4kb (82)
	.endif
    .incbin "GRAPHICS/Menus/menuicons.chr"    ; 4kb (86)
    .incbin "GRAPHICS/Menus/levelcomplete.chr"    ; 4kb (90)
    .incbin "GRAPHICS/Menus/practicecomplete.chr"    ; 1kb (94)
   .incbin "GRAPHICS/Level Tiles/SawbladesNone.chr" ; 1kb (95)
    .incbin "GRAPHICS/Level Tiles/slopesD.chr" ; (96)

 
.segment "PARALLAXCHR"  ; banks 184 - 255
.export _PARALLAX_CHR
_PARALLAX_CHR:
	.incbin "GRAPHICS/parallax.chr" ; 72kb
