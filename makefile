
ifeq ($(OS),Windows_NT)
# Windows
CC = mos-nes-mmc3-clang
CA65 := ca65

define del
del $(subst /,\\,$(1))
endef

define mkdir
mkdir $(subst /,\\,$(1))
endef

PYTHON := python

else ifeq ($(OS),MSDOS)
# MS-DOS
# add "set OS=MSDOS" to autoexec
# DJGPP, GNU fileutils for DJGPP need to be installed
CC = ./BIN/mos-nes-mmc3-clang.exe
CA65 := ./BIN/ca65d.exe

define del
del $(subst /,\\,$(1))
endef

define mkdir
mkdir $(subst /,\\,$(1))
endef

PYTHON := python
DIRSEP := \\

else
# Ubuntu/Debian
CC = mos-nes-mmc3-clang
CA65 := ca65

define del
rm -rf $(1)
endef

define mkdir
mkdir -p $(1)
endef

PYTHON := python3
DIRSEP := /
endif

define cc65IncDir
-I $(1)
endef
define ca65IncDir
-I $(1) --bin-include-dir $(1)
endef
define ld65IncDir
-L $(1) --obj-path $(1)
endef

.DEFAULT_GOAL = main 

NAME = famidash-llvm
OUTDIR_PREFIX = OUT
TMPDIR_PREFIX = TMP
OUTDIR ?= $(OUTDIR_PREFIX)
TMPDIR ?= $(TMPDIR_PREFIX)
CFG ?= link.ld
CFG_OVERSIZE ?= link_oversize.ld

CFLAGS = -flto -Oz -fnonreentrant -std=gnu23 -Wall -Wextra
LDFLAGS = -mreserve-zp=92 -T $(CFG)

ifneq ($(findstring build,$(MAKECMDGOALS)),)
ifeq ($(LEVELSET),)
$(error Level set not specified, you are not calling this makefile correctly)
endif
endif

.PHONY: default clean distclean build oversize


# optimize for code size (the ideal method)
build: $(TMPDIR) $(OUTDIR) $(OUTDIR)/$(NAME).nes
	


all: main oversize

main: LEVELSET = A
main: OUTDIR = $(OUTDIR_PREFIX)/$@
main: TMPDIR = $(TMPDIR_PREFIX)/$@
main:
	@echo Building main...
	@$(MAKE) build LEVELSET=$(LEVELSET) \
	CA65_DEFINES=$(CA65_DEFINES) \
	OUTDIR=$(OUTDIR) TMPDIR=$(TMPDIR) CFG=$(CFG) \
	--no-print-directory

oversize: LEVELSET = B
oversize: OUTDIR = $(OUTDIR_PREFIX)/$@
oversize: TMPDIR = $(TMPDIR_PREFIX)/$@
oversize:
	@echo Building oversize...
	@$(MAKE) build LEVELSET=$(LEVELSET) \
	CA65_DEFINES=$(CA65_DEFINES) \
	OUTDIR=$(OUTDIR) TMPDIR=$(TMPDIR) CFG=$(CFG_OVERSIZE) \
	--no-print-directory

#target: dependencies


$(OUTDIR):
	$(call mkdir,$(OUTDIR))

$(TMPDIR):
	$(call mkdir,$(TMPDIR))


$(TMPDIR)/sfx.o: src/sniperengine/music/*.s
	$(CA65) src/sniperengine/music/music_assets.s -o $@

$(TMPDIR)/music.o: src/sniperengine/music/EXPORTS/lvlset_$(LEVELSET)/music_bank*.dmc src/sniperengine/music/EXPORTS/lvlset_$(LEVELSET)/music_*.s src/sniperengine/NoteTables/*.* 
#	compile all of the music assets into one giant object file
	$(CA65) src/sniperengine/music/EXPORTS/lvlset_$(LEVELSET)/music_data_header.s -o $@


# custom assembly code (not to be put in .prg_rom_fixed_lo)
$(TMPDIR)/asm.o: src/*.s
	$(CC) -c src/*.s -o $@

#$(TMPDIR)/assets.o: src/chr/dnt/*.bin src/assets.c src/assets.h
#	#$(CC) -c src/assets.c $(CFLAGS) -o $@

$(TMPDIR)/sniperengine.o: src/sniperengine/THE_FUCKING_INCLUDE.s 
	$(CA65) src/sniperengine/THE_FUCKING_INCLUDE.s -o $@

#$(TMPDIR)/famistudio.o: src/sniperengine/famistudio_ca65.s
#	$(CA65) src/sniperengine/famistudio_ca65.s -o $@

$(OUTDIR)/$(NAME).nes: $(OUTDIR) $(TMPDIR)/sniperengine.o $(TMPDIR)/music.o $(TMPDIR)/sfx.o $(TMPDIR)/asm.o src/*.h src/*.c src/sniperengine/music/EXPORTS/lvlset_$(LEVELSET)/*.h $(CFG)
    #./generate_everything.sh
	$(CC) -v src/main.c $(TMPDIR)/*.o $(call cc65IncDir,src/sniperengine/music/EXPORTS/lvlset_$(LEVELSET)) $(call cc65IncDir,src/config/$(LEVELSET)) $(CFLAGS) $(LDFLAGS) -o $@


clean:
ifeq ($(OS),Windows_NT)
	$(call del,$(TMPDIR_PREFIX)/*.*)
else ifeq ($(OS),MSDOS)
	$(call del,$(TMPDIR_PREFIX)/*.*)
else
	rm -rf $(TMPDIR_PREFIX)
endif

distclean:
ifeq ($(OS),Windows_NT)
	$(call del,$(OUTDIR_PREFIX)/*.*)
else ifeq ($(OS),MSDOS)
	$(call del,$(OUTDIR_PREFIX)/*.*)
else
	rm -rf $(OUTDIR_PREFIX)
endif
