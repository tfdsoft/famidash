
// Exported by export_levels.py

const char levelText00[ 7] = "MONSTER";
const char levelText01[ 7] = "PAYLOAD";
const char levelText02[10] = "BEAST MODE";
const char levelText03[ 7] = "MACHINA";
const char levelText04[ 5] = "YEARS";
const char levelText05[10] = "FRONTLINES";
const char levelText06[13] = "SPACE PIRATES";
const char levelText07[ 7] = "STRIKER";
const char levelText08[ 6] = "EMBERS";
const char levelText09[ 7] = "ROUND 1";
const char levelText0A[ 9] = "DANCE OFF";
const char levelText0B[ 1] = "X";


extern const uint8_t levelTextsUpper_lo[];
extern const uint8_t levelTextsUpper_hi[];
extern const uint8_t levelTextsLower_lo[];
extern const uint8_t levelTextsLower_hi[];


const uint8_t levelTextsUpperSize[] = {
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	sizeof(levelText00),
	0,
};

const uint8_t levelTextsLowerSize[] = {
	sizeof(levelText01),
	sizeof(levelText02),
	sizeof(levelText03),
	sizeof(levelText04),
	sizeof(levelText05),
	sizeof(levelText06),
	sizeof(levelText07),
	sizeof(levelText08),
	sizeof(levelText09),
	sizeof(levelText0A),
	sizeof(levelText0B),
};
