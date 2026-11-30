# LIBRARY wavetables

FZED's LIBRARY module (EXT module 8) loads these wavetables from the FZED disk. Each file is 64 single cycles of
256 mono 16-bit samples, as made by WaveEdit.

They come from **wavedit-online** (https://github.com/smpldsnds/wavedit-online, commit
1a8d80f7a062f36eca212f92f24f2ca6329b88ff), a library of wavetables shared by WaveEdit users, which states:

> All wavetables here are under CC0 1.0 Universal (CC0 1.0) Public Domain Dedication.

The seven were chosen as the Dysonant waveset for the Piston Honda Mark III chose them
(https://knobulism.com/finding-stable-wavetables-for-the-piston-honda-mkiii/); each was checked to be sample for
sample the same as its wavedit-online file. The Dysonant set's fifth table, "Lucifer Additive" by Scott Jaeger, is not
in wavedit-online and carries no licence, so it is not included (FZED's ADDITIVE module makes tables of its kind).

| LIBRARY | File | wavedit-online | Dysonant |
|---|---|---|---|
| LIB1 CLASSIC MRP | 1-MORPHING.WAV | samples/MORPHING.WAV | Z1 Classic waves morphing |
| LIB2 BASS | 2-BASS_BY_.WAV | samples/BASS_BY_.WAV | Z2 Bass fundamentals |
| LIB3 QUANT FM | 3-QUX_FMY.WAV | samples/QUX_FMY.WAV | Z3 Quantize-X FM-Y |
| LIB4 VOX FORMANT | 4-VOXSYNTH.WAV | samples/VOXSYNTH.WAV | Z4 Vocal formants |
| LIB5 HARMONICS | 5-HARMONIX.WAV | samples/HARMONIX.WAV | Z6 Harmonic sweep |
| LIB6 BITNOISE | 6-FX_BITNO.WAV | samples/FX_BITNO.WAV | Z7 Bitnoise |
| LIB7 SUPERSAW | 7-SUPERSAW.WAV | samples/SUPERSAW.WAV | Z8 Supersaw |

On the disk: table t (1-7) is at sectors 64 + 64 (t - 1) onwards, one cycle to a sector (its first 512 bytes, the
samples little-endian; the rest of the sector 5Ah).
