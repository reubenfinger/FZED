# Third-Party Notices

## Airwindows

Airwindows effects code and algorithms by Chris Johnson are used/adapted in the FZED optional software, including Pockey2 and Tube2 processing. The FZ versions adapt those algorithms for the Casio hardware; they are not unmodified desktop plug-ins or guaranteed bit-identical ports. The FZED browser editor sends MIDI controls rather than executing those audio algorithms in the browser.

The upstream repository uses the **MIT License**, copyright (c) 2018 Chris Johnson. The Pockey2 and Tube2 processing source files also carry the notice **Copyright (c) 2016 airwindows, Airwindows uses the MIT license**; that source-specific attribution is preserved here in addition to the repository licence.

The complete repository licence is included in `LICENSE_AIRWINDOWS.txt` and reproduced in the user manual. Preserve both the copyright/permission notice and relevant source-file notices when redistributing the derived code. This attribution does not assert that all unrelated FZED code has been relicensed under MIT, or imply Airwindows endorsement.

Upstream sources checked:

- [Airwindows repository licence](https://github.com/airwindows/airwindows/blob/master/LICENSE)
- [Pockey2 processing source](https://github.com/airwindows/airwindows/blob/master/plugins/WinVST/Pockey2/Pockey2Proc.cpp)
- [Tube2 processing source](https://github.com/airwindows/airwindows/blob/master/plugins/WinVST/Tube2/Tube2Proc.cpp)

## Browser Icons

The separate Lucide notices are preserved in `LUCIDE_LICENSE`. Airwindows' MIT licence is not a substitute for those notices.

## LIBRARY Wavetables (RH20)

The 19 wavetables on the FZED disk that EXT LIBRARY (module 8) loads come from [wavedit-online](https://github.com/smpldsnds/wavedit-online), a library of wavetables shared by WaveEdit users, which states: "All wavetables here are under CC0 1.0 Universal (CC0 1.0) Public Domain Dedication." Seven are the tables the Dysonant waveset for the Piston Honda Mark III chose, each checked to be sample for sample the same as its wavedit-online file; twelve more were picked by ear from wavedit-online's 705 (RH23); the files, their sources and the disk layout are listed in `work/fzed/tables/NOTICE.md`. No attribution is required by CC0; it is given here as a courtesy and so the source can be checked.
