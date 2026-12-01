
;;; Exported by export_levels.py

.segment _LVL_NAME_BANK

.export _levelTextsUpper_lo, _levelTextsUpper_hi, _levelTextsLower_lo, _levelTextsLower_hi

.repeat 12, I
.import .ident(.sprintf("_levelText%02X", I))
.endrepeat

_levelTextsUpper_lo:
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	<_levelText00
.byte	0

_levelTextsUpper_hi:
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	0
.byte	>_levelText00
.byte	0

_levelTextsLower_lo:
.byte	<_levelText01
.byte	<_levelText02
.byte	<_levelText03
.byte	<_levelText04
.byte	<_levelText05
.byte	<_levelText06
.byte	<_levelText07
.byte	<_levelText08
.byte	<_levelText09
.byte	<_levelText0A
.byte	<_levelText0B

_levelTextsLower_hi:
.byte	>_levelText01
.byte	>_levelText02
.byte	>_levelText03
.byte	>_levelText04
.byte	>_levelText05
.byte	>_levelText06
.byte	>_levelText07
.byte	>_levelText08
.byte	>_levelText09
.byte	>_levelText0A
.byte	>_levelText0B
