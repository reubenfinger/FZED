# LIBRARY wavetables

FZED's LIBRARY module (EXT module 6; 8 before RH24) loads these 19 wavetables from the FZED disk (RH23: 12 more, picked by ear from wavedit-online's 705 for being unlike the first seven and each other). Each file is 64 single cycles of
256 mono 16-bit samples, as made by WaveEdit.

They come from **wavedit-online** (https://github.com/smpldsnds/wavedit-online, commit
1a8d80f7a062f36eca212f92f24f2ca6329b88ff), a library of wavetables shared by WaveEdit users, which states:

> All wavetables here are under CC0 1.0 Universal (CC0 1.0) Public Domain Dedication.

The seven were chosen as the Dysonant waveset for the Piston Honda Mark III chose them
(https://knobulism.com/finding-stable-wavetables-for-the-piston-honda-mkiii/); each was checked to be sample for
sample the same as its wavedit-online file. The Dysonant set's fifth table, "Lucifer Additive" by Scott Jaeger, is not
in wavedit-online and carries no licence, so it is not included (FZED's ADDITIVE module makes tables of its kind).

| LIBRARY | File | wavedit-online | Chosen as |
|---|---|---|---|
| 1 CLASSIC MORPH | 01-MORPHING.WAV | samples/MORPHING.WAV | Dysonant Z1 |
| 2 BASS | 02-BASS_BY_.WAV | samples/BASS_BY_.WAV | Dysonant Z2 |
| 3 QUANT FM | 03-QUX_FMY.WAV | samples/QUX_FMY.WAV | Dysonant Z3 |
| 4 VOX FORMANT | 04-VOXSYNTH.WAV | samples/VOXSYNTH.WAV | Dysonant Z4 |
| 5 HARMONICS | 05-HARMONIX.WAV | samples/HARMONIX.WAV | Dysonant Z6 |
| 6 BITNOISE | 06-FX_BITNO.WAV | samples/FX_BITNO.WAV | Dysonant Z7 |
| 7 SUPERSAW | 07-SUPERSAW.WAV | samples/SUPERSAW.WAV | Dysonant Z8 |
| 8 PPG WAVE 24 | 08-PPG_WA24.WAV | samples/PPG_WA24.WAV | picked by ear from the 705 (RH23) |
| 9 PPG WAVE 28 | 09-PPG_WA28.WAV | samples/PPG_WA28.WAV | picked by ear from the 705 (RH23) |
| 10 PLEASANT | 10-PLESANT_.WAV | samples/PLESANT_.WAV | picked by ear from the 705 (RH23) |
| 11 SPECTRAL | 11-SPECTRAL.WAV | samples/SPECTRAL.WAV | picked by ear from the 705 (RH23) |
| 12 SPECTRAL 3 | 12-SPECTR03.WAV | samples/SPECTR03.WAV | picked by ear from the 705 (RH23) |
| 13 SINE N | 13-SINE_N.WAV | samples/SINE_N.WAV | picked by ear from the 705 (RH23) |
| 14 TELEPHONE | 14-TELEPHON.WAV | samples/TELEPHON.WAV | picked by ear from the 705 (RH23) |
| 15 RADIUS | 15-RADIUS.WAV | samples/RADIUS.WAV | picked by ear from the 705 (RH23) |
| 16 VIRAL | 16-VIRAL.WAV | samples/VIRAL.WAV | picked by ear from the 705 (RH23) |
| 17 VIRUS SA | 17-VIRUS_SA.WAV | samples/VIRUS_SA.WAV | picked by ear from the 705 (RH23) |
| 18 SOHLER 97 | 18-SOHLER97.WAV | samples/SOHLER97.WAV | picked by ear from the 705 (RH23) |
| 19 PISTON HONDA | 19-PISTON_H.WAV | samples/PISTON_H.WAV | picked by ear from the 705 (RH23) |

On the disk (RH24; RH26 from sector 80): table t (1-19) is at sectors 80 + 32 (t - 1) onwards (to sector 687), two cycles to a sector
(cycle 2k in the first 512 bytes, 2k + 1 in the second, the samples little-endian). Sector 63 holds the 19 names, 17 bytes
each (0-ended), then 5Ah. Sectors 64-79 and 688-1279 are free.
