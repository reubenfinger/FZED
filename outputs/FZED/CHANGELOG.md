# FZED Menu Revision

## Quieter Screen While The Sequencer Plays, Room Won Back (next, RH46i)

- FZED: **nothing is written to the FZ's screen for a setting or an FX value while the sequencer plays.** Each line written holds the FZ's clock up, so turning a sequencer setting or an FX control while it played could drag the timing; the Gills and the editor show those values anyway. STEP REC's own lines (the step, CLEAR 1-3, STEPS CLEARED and the rest) still show, and `SEQ OFF` still shows when it stops. (RH46f did the same for the CC echo.)
- FZED: **CHOP no longer reads the disk again to show its last message** (`CHOP 08/08 OK` and the rest): the message moved into the CHOP-slices overlay. Disk sector 50, which held only that message, is free for later.
- FZED: **131 bytes of always-loaded code won back** (5 were free, now 136), with nothing made slower: MIDI RECEIVE's reply, the wavetable and LIBRARY modules' shared-wave check and `CHOP: NO VOICE` moved to the overlays that use them; three variables nothing read went; shifts by a constant in four places no longer load a register first, which also makes them faster (LFO 2's rate, the loop points, CC2-4 from MIDI input, glide's bend). Live FX are unchanged.
- FZED: two unused source files (the old ARP second part, a copy of the cutoff table) went; the regression no longer leaves copies of the build in tests/.
- With Gills Core 164, a pot on the Gills sends CC11 alone while FZED already has the parameter or FZED number (FZED always worked that way), so the FZ takes up to four pot steps per pass instead of one.

## RH46h Withdrawn (next)

- RH46h (measuring how late each tick of the FZ's clock comes and adding it to the clock word) is taken back out: back to RH46g. On the FZ it ran the internal tempo fast (an ARP at 120 BPM stepped every 92 ms, not 125), and it bent the pitch: the FZ's own handler uses the same clock word to take turns reading its wheels and sliders, so moving it on made it read the wrong one. FZED never changes the FZ's clock word now.

## Internal Tempo Keeps Time (next, RH46g)

- FZED: **the sequencer's own tempo now plays at the tempo set**, with single notes or chords. Recordings at 61, 120 and 187 BPM showed it slow by a near-fixed amount: at 120, a 1/16 step took 143 ms with single notes and 168 ms with 4-note chords instead of 125. The FZ's own routines miss ticks of the FZ's clock while they run: about 3 ms in each note started or stopped, about 9 ms more in each step that plays, and 3-8 % of the time while notes sound (more with more notes). The sequencer now counts those and adds the time back. Steps on a MIDI clock were already exact and are unchanged.

## Internal Tempo Holds While A Knob Turns (next, RH46f)

- FZED: **no CC value on the FZ's screen while the sequencer plays.** Recordings on Internal clock showed the sequence falling steadily behind while the cutoff (and resonance) turned, by 16-30 ms each second (about 3 %), never catching up, and not with tape speed alone. The emulator showed the only extra FZ call a turning knob makes is the screen line for its value (about 6 a second); writing a line evidently holds the FZ's clock interrupt up, so the time the sequencer counts from lost those moments. The sequencer's own messages still show.

## STEP Editing: 128 Steps, Position, Rest / Tie, Delete, Clear (next, RH46e)

- FZED: STEP holds **128 steps** (a SEQ STEPS voice of 400 words; one made by RH46-RH46d keeps its 64).
- FZED: **FZED 70 STEP TYPE** (REST below 16 / NOTE in the middle / TIE 112 up: a rest or tie each time an end is reached), **71 POSITION** (step 1-127, END), **72 DELETE** (below 16: the step at Position or the last; 112 up held 3 s, `CLEAR 1, 2, 3`: all). With Position on a step the FZ shows it (`003 D4`, `001 E4 C4 G4`, `004 REST`) and what is played there replaces it, Position moving on. Turning STEP REC on keeps the sequence.
- FZED: STEP's code is now four sectors: 91 playing, 92 recording / editing, 93 making SEQ STEPS and clearing, 94 showing a step and deleting one (read for a moment when needed). The `STEP: NO ROOM` message is `NO ROOM`; `STEP FULL` when there is no room for another step.
- Editor: STEP's Rest / Tie / Delete / Clear all and Position. Gills: Core 163: in STEP mode SEQUENCER P6 STEP TYPE, P7 POSITION, P8 DELETE.
- Tests: `stp46.py` (recording with the new controls, POSITION shown and replacing, DELETE at END and at a step, CLEAR held, 128 steps and STEP FULL, an RH46 voice kept to 64).

## STEP REC No Longer Breaks The Voice Being Edited (next, RH46d)

- FZED: making the **SEQ STEPS** voice (STEP REC, the first time) asks the FZ for memory, and the FZ can move other voices' samples to make room, the voice being edited among them. FZED kept its own copy of that voice's addresses (Loop Mode Original's loops, the start and end, the loop window's base) and did not refresh it, so after STEP REC the wavetable / loop could not be put back and a render went wrong. Now, if the edit voice moved, FZED refreshes its copies at once, as live FX already does. The `STEP: NO ROOM` message is `NO ROOM` (room for this).
- Gills Core 162 (with RH46c) stops the SEQUENCER view's P5-P10 sending when MODE changes their meaning, which turned STEP REC on by itself.
- Tests: `stp46.py` moves the edit voice's sample as the SEQ STEPS voice is made and checks FZED follows (fails on RH46c).

## Sequencer Clock Setting; Matrix Destinations Reordered (next, RH46c)

- FZED: **FZED 73 CLOCK**: AUTO (as before: its tempo until a MIDI clock comes, then the clock; waits when it stops), AUTO + FALLBACK (its own tempo again 0.4 s after the clock stops, the clock again when it comes back), INTERNAL (MIDI clock and Start ignored; SEQ IN's START/STOP option still applies if on), MIDI CLOCK ONLY.
- Editor and Gills: the matrix destinations (and LFO 2 Dest 2) step with **Sample Start, Loop Start and Loop End last**, after FX Parameter, so a destination control turned towards Loop Window or the FX never passes them. Their values are unchanged, so the FZ, saved banks and other controllers are not affected.
- Editor: **Clock** in the Sequencer panel. Gills: Core 161: CLOCK on the SEQ IN view's P10 (START/STOP stays on P3, its own code now 1399); the destination order.
- Tests: `clk46c.py` (each CLOCK mode with and without a clock); the editor test checks Clock and the destination order.

## Steps Keep Time While A Knob Turns (next, RH46b)

- FZED: **a knob turned fast no longer drags the sequencer.** With MIDI clock coming in and the cutoff turning, STEP's notes came late by up to tens of ms and caught up only when the knob stopped: each value of the sweep was applied in turn, up to 4 a pass at about 7 ms each on the FZ, so a queue built up and the clock bytes behind it were counted one pass late. Now, when a newer value of the same control is already waiting, the older one is skipped (value controls only: CC50-95 and CC113-117; never CC10 / CC11, buttons or modes; a CC10-16 or CC112 in between stops the skip; running status, clock bytes inside messages and SysEx are read as before). And the clock bytes are counted just before every sequencer turn, between CCs too, not once a pass.
- Measured in the emulator at about the FZ's speed for FZED, STEP on 120 BPM MIDI clock with the cutoff swept: at 200 CC/s steps were up to 23 ms late (RH46), now under 9; at 400 CC/s a 206-byte queue left the cutoff 40 values behind the knob (RH46), now at most 13 bytes wait and it ends where the knob ended. Without CCs the steps are about 3.5 ms closer to the clock than before.
- Tests: `cc46b.py` (which CCs are skipped and which kept; the timing and the queue under a 300 CC/s sweep). The emulator's timer can run at FZED's share of the FZ (`FZTPER=60`).

## STEP: A Step Sequencer With Chords (next, RH46)

- FZED: **STEP**, the sequencer's fifth mode (MODE 80-95), in the manner of the SH-101 and the KeyStep: up to 64 steps of up to 4 notes each. **FZED 69 STEP REC** (64-127) records from SEQ IN: a note or chord is the next step when its last key is let go, heard as it is played, its velocity kept; **FZED 70 REST**, **71 TIE**, **72 BACK** (each as its value rises past 64). Playing: the steps at RATE and GATE, a tie carrying the chord before it on; a key held on SEQ IN transposes from the first note and the transposition stays; VELOCITY 0 plays the recorded velocities. The FZ shows `STEP REC nn`.
- FZED: the steps are kept in a voice of their own named **SEQ STEPS** (200 words, made in the first empty voice the first time you record, found again after), so they are saved and loaded with the bank.
- FZED: **each sequencer mode in its own disk sector**: ARP 77, EUCLID 88, TURING 89, WOLFRAM 90, STEP 91 (playing) and 92 (recording). Only the chosen mode's is read; each has room to grow. The first part reads its mode's through a fixed table of entries.
- FZED: FILTER's cutoff table moved to sector 87 (read when FILTER renders) and LOOP TIME's display into the always-loaded code, to make room in the sequencer's first part. Stopping the sequencer (or a live FX or capture stopping it) lets every note of a STEP chord go.
- Editor: **STEP** in the Sequencer's Mode list, with **Record**, **Rest**, **Tie** and **Back** (Shape, Scale, Range and Output hidden for it).
- Gills: Core 160: STEP on the MODE pot; STEP REC, REST, TIE, BACK on the SEQ IN view.
- Tests: `stp46.py` (recording, the SEQ STEPS words, playing, ties and rests at their steps and gates, transposing, velocities, stopping with a chord sounding, recording again into the same voice); `seq44.py` passes with the per-mode sectors. The emulator gained CMPSB and SCASB.

## REGION And SATURATE (next, RH45d)

- FZED: **EXT REGION** (module 9, sector 79): SILENCE, GAIN, FADE IN or FADE OUT over FROM..TO only (CC113-116), with undo; 32-word ramps at the edges of SILENCE and GAIN.
- FZED: **EXT SATURATE** (module 10, sector 80): TUBE (asymmetric), TAPE (soft, highs rolled off), CONSOLE (gentle) saturation as a render (CC113 SHAPE, CC114 DRIVE x 1-8, CC115 CHARACTER, CC116 OUTPUT). The live curve shapes planned for these need always-loaded memory there is none left of, so they are render-only.
- FZED: STRETCH's and SWELL's second halves moved to sectors 85 and 86 (modules 10 and 11 free for modules).
- Gills: Core 158: the module pot through REGION and SATURATE (15 steps) and their P2-P5 names.
- Tests: `rs45.py` (every word against models of both); `ext41.py`'s slot checks follow.

## The Sequencer And The Matrix (next, RH45c)

- FZED: **FZED 66 / 67 SEQ MOD A / B**: a sequencer setting (rate, tempo, gate, shape, length, rotate, scale, range, output, velocity, humanise) follows **FX MIX** (CC117) / **FX PARAMETER** (CC94) while the sequencer plays: their knobs and any matrix route or LFO 2 Dest 2 to them. Those two destinations do nothing else then (live FX can't run with the sequencer), so no source or destination slot was taken.
- FZED: **FZED 68 SEQ OUT**: the matrix's Pattern sources carry each step's place in its range (0-127) while the sequencer plays (Pattern Smooth held at its top meanwhile).
- FZED: SEQ MOD is in the always-loaded code (31 bytes); the sequencer's first part works out each step's place once (CUE's bend and SEQ OUT share it).
- Editor: **Matrix A**, **Matrix B** and **Step out** in the Sequencer panel. Gills: Core 157, SEQ IN view P6-P8.
- Tests: `seq44.py` checks SEQ MOD A / B and SEQ OUT; its reload checks now wait until no code is running in the room they clear (a test artifact: it could pull the code from under the instruction running).

## Character Filters: LADDER, MS-20, SEM (next, RH45b)

- FZED: the render-only **FILTER** has three character models besides the SVF, chosen with **CC114 MODEL** (0-31 SVF as before, 32-63 LADDER, 64-95 MS-20, 96-127 SEM), with **CC113 DRIVE** (x 1 to x 4) into them: LADDER a Moog-style 4-pole with a saturating input (low / band / high-pass from its stages), MS-20 a Korg35-style 2-pole with saturating band feedback, SEM a state-variable filter with soft integrators whose CC94 sweeps low-pass, notch, high-pass. Own code from the published structures; each in its own disk sector (82-84), using the SVF's render (the loop settled) and mix.
- Gills: Core 156 names CC113 / CC114 on the FX page for FILTER (DRIVE, MODEL).
- Tests: `filt45.py` (every word of each model and output against a model of it); `filt28b.py` (the SVF word for word as before) still passes.

## New EXT Modules: TRANSIENT, SWELL, STRETCH, PING-PONG (next, RH45a)

- FZED: **EXT TRANSIENT** (module 13, sector 66): a transient shaper and compressor render effect: ATTACK, SUSTAIN, COMPRESS, OUTPUT (CC113-116); at 64 / 64 / 0 / 64 the sound is unchanged to the bit.
- FZED: **EXT SWELL** (module 14, sectors 67 and 81): a reverse swell (reverb rising into the sound) in a new voice: TAIL, SIZE, DAMP, DECAY, MIX (CC113-117).
- FZED: **EXT STRETCH** (module 15, sectors 68 and 80): time stretch x 0.5 to x 4 at the same pitch in a new voice: LENGTH, GRAIN, LOCK (attacks kept whole) (CC113-115).
- FZED: **EXT PING-PONG** (module 8, sector 78): the sound then the sound backwards in a new voice, loop 1 over the whole: an alternating loop.
- FZED: EXT modules 8-11 now load from sectors 78-81 (they pointed at FZED's own overlays before); the LIBRARY tables moved from sector 80 to 96.
- FZED: **fix: the disk image marks every program sector used.** The sequencer's sectors 76-77 (RH44) were left marked free, so saving something to the FZED disk could have overwritten them.
- Gills: Core 155: the FX EXT module pot steps through the new modules (13 steps) and names their P2-P5.
- Tests: `tr45.py`, `sw45.py`, `ts45.py`, `pp45.py` (every word against a model of each); `ext41.py`'s empty-slot checks moved to the slots still empty.

## Sequencer Humanise (next, RH44d)

- FZED: **FZED 64 HUMANISE VELOCITY** (0 off, 1-127: each note's velocity moved at random by up to +/- this, kept 1-127) and **FZED 65 HUMANISE TIMING** (0 off, 1-127: each note late at random by up to value x 0.31 ms, 39 ms at 127; never early, so the tempo holds on average). A late note's gate still counts from it (a tick more when 10 ms or more late). Every mode, MIDI clock or own tempo; START/STOP and turning the sequencer off drop a note still waiting.
- FZED: the FZED setting number (CC10 88, CC11 n) now takes 0-127 (was 0-63), for FZED 64 and up.
- Editor: **Humanise velocity** and **Humanise timing** in the Sequencer panel.
- Gills: Core 154 adds P4 HUMAN VEL and P5 HUMAN TIME to the SEQ IN view.
- Tests: `seq44.py` checks both (velocities spread round the fixed one; notes up to 39 ms late, no drift, order kept, gates kept).

## LOOP TIME Measures The Sequencer Fairly (next, RH44c)

- FZED: **FZED 48 LOOP TIME** no longer disturbs what it measures. Its display was read from the disk (the CHOP slices overlay, sector 72) into the room the sequencer's engine uses, so each look while the sequencer played read two sectors (the display, then the engine back) and the next look reported that disk time (on the FZ: L073.0 after a look, L392.2 for the first look after starting the sequencer). The display is now in the sequencer's own first part (sector 76): while the sequencer plays a look reads nothing. A look also leaves its own pass (writing the line) and any clock byte waiting meanwhile out of the next look.
- Editor: **Output enabled stays enabled.** It locked itself whenever any MIDI port changed state, and a port opening counts: the editor's own first send on a port, and the System Exclusive connection it opens for Get voice / Send to FZ, each locked it, so it had to be enabled again after nearly every action. Now only the chosen output going away (unplugged, switched off) locks it.
- Editor: **the sample view's Send to FZ and Close are always in sight.** They were at the bottom of the window's scrolling area, out of sight on a laptop screen (and Escape did not close it). Now the title and the actions stay put and the rows between them scroll; there is a close button in the top corner, and Escape closes it.
- Tests: `seq44.py` checks a look while the sequencer plays (no disk read, the engine stays, it plays on); the editor test checks Send to FZ / Close in sight at 1280 x 720 and 1280 x 600, Escape, and that a port opening leaves the output enabled (all four failed on RH44b's editor).

## Sequencer Start/Stop, Steady Steps While Controls Move (next, RH44b)

- FZED: **SEQ IN START/STOP** (FZED 61, add 32): the sequencer plays only from a MIDI Start or Continue to the next MIDI Stop, even with the clock still running; the note sounding stops on the Stop. Start goes back to step 1, Continue carries on. Works with MIDI clock or the FZ's own tempo. Changing only START/STOP keeps the notes held (the channel or LATCH still lets them go).
- FZED: **moving a control no longer holds up the sequencer**. While it plays, a paced LCD line (a CC's echo, an FX value, `SEQ nn vvv`) is written just after a step (still at most one each 60 ms), not between steps, where the time it takes on the FZ's screen delayed the next step. If no step comes for 0.32 s, lines are written as before. The sequencer also gets a turn between the CCs of a pass (up to 4), not only once a pass.
- Editor: **Start/Stop** checkbox on the Sequencer's SEQ IN row.
- Tests: `seq44.py` checks START/STOP (Stop, Continue, Start + clock, Stop with the clock running, off again) and that during a CC stream every LCD line is written just after a step and the steps keep time.

## Sequencer, Matrix Destinations Taken On Rest (next, RH44)

- FZED: **the sequencer** (FZED 52-63): ARP (up, down, up-down, down-up, up + down, random, as played; 1-4 octaves; one note held runs up the scale), EUCLID (hits over steps, rotation), TURING (a looping shift register: locked, changing, or random; density) and WOLFRAM (a cellular automaton: 16 rules, 3-16 cells, seeds), played by the FZ itself on MIDI clock (Start resets it) or its own tempo (61-187 BPM). Rate 1/32T to 4 bars, gate to tie, 16 scales, range, velocity as played or fixed. Notes come in on SEQ IN (a MIDI channel the FZ does not play, 16 to start with), with LATCH. **Output CUE** jumps each step to a place in the sample (the CUE play mode, set by the sequencer), **Reverse steps** play steps backwards. The FZ shows `SEQ ARP`, and `SEQ 53 048` for a setting.
- FZED: the sequencer's code stays in memory while it runs, in two parts: disk sector 76 in the overlay room and sector 77 in the live FX curve's room. So live FX and the sequencer cannot run together (choosing a mode turns live FX off; a live FX on, or capture, stops it); after a render tool or a voice sent from the editor it reads its code again. No idle delay in the main loop while it runs (steps keep time within a pass).
- FZED: **matrix destinations are taken once their control has rested** (about 0.25 s). Turning a route's destination silences the route at once (its old destination back to its own value) and nothing on the way is applied: turning LFO 2 Dest 2 to LOOP WINDOW no longer passes through SAMPLE START and throws the wavetable off. Turning another route meanwhile takes the first one's destination at once.
- Editor: **Sequencer** in the sidebar: every setting by name (the controls for the mode chosen), sent as FZED 52-63.
- Tests: `seq44.py` (the sequencer and the matrix change against models); 54 tests.

## Auto-Naming, RATE CONVERT, AUTO ROOT, LOOP XFADE (next, RH43)

- FZED: **auto-naming**. A finished take (RECORD) is named `TAKE001 36K ` (a count since FZED started, and its rate), unless the voice already has a name of its own; a voice still called TAKE... gets the next number. CHOP's slices are named after their source (its first 9 characters) and their number: `BREAKBEAT 03`, or `SLICE 03` when the source has no name. (Capture takes, which reuse one voice, are left as they are.)
- FZED: **FZED 49 RATE CONVERT**: below 64 arms; then 64-79 36K, 80-95 18K, 96-111 9K, 112-127 4.5K copies the edit voice into a new voice (the first empty one) at that rate, once. Down, each 2, 4 or 8 words become their average (a half, a quarter or an eighth of the memory; the average is its own anti-alias filter); up, straight lines between the words. Start, end and the 8 loops stay on the same place in the sound, the rest of the voice is copied, and it is named after the source and the rate: `BREAKBE 18K `. The FZ shows `RATE 18K : V07`; the source is left as it was, so it can be deleted to free its memory. Refused for the same rate (RATE: SAME), an empty voice, while recording, or without a free voice or memory. Its own overlay, sector 73.
- FZED: **FZED 50 AUTO ROOT**: below 64 arms; 64-127 finds the edit voice's pitch and sets its original key to the nearest note, so it plays in tune across the keyboard. It listens to the sustain loop if there is one, else from an eighth of the way in (past the attack), 57 ms taken down to 4.5 kHz; pitches from 35 Hz to 1.1 kHz. The FZ shows `ROOT: A_3`; a sound with no clear pitch (drums, noise) is left alone (`ROOT: NO PITCH`). Its own overlay, sector 74.
- FZED: **FZED 51 LOOP XFADE**: below 64 arms; 64-127 is the amount (1/64 .. all). The loop's last words are blended, little by little, into the words leading to its start, so the jump back is smooth; at most half the loop, and no more than there is before the loop's start. The sustain loop, or else the end loop. An undo copy is made first, so A/B gets the sound back. The FZ shows `XFADE 01500 W`. Its own overlay, sector 75.
- Editor: **Loop time** (FZED 48), **Rate convert** (a rate and a button, FZED 49), **Auto root** (FZED 50) and **Loop crossfade** (an amount and a button, FZED 51) in the sidebar.
- Build: a NASM warning now stops the build (one short jump had gone out of reach and assembled wrong before it was caught here).

## Loop Timing And The Timer Hook (next, RH42)

- FZED: **FZED 48 LOOP TIME** (64-127) shows two times on the LCD, then starts both again: `L012.3  C004.5MS` = the main loop's longest pass (its work; the idle delay and the armed poll are left out) and the longest time a MIDI clock byte waited before FZED took it, since the last look. Use it while playing, with live FX, a capture, MIDI clock running: it says how much the scheduler would tighten things.
- FZED: the start of the scheduler: a short handler on the FZ's timer interrupt (vector 20h, about 3,240 ticks a second) notes each MIDI clock byte the moment it arrives, then hands on to the FZ's own handler. It is put in at start-up and taken out before leaving (and again if leaving fails). The arpeggiator / pattern sequencer will hang their timing on it.
- Tests: the regression has 47 tests now (the 17 older ones that still pass joined it; 30 that no longer fit went to tests/archive with a note why).

## More Room In The Always-Loaded Code (next, RH41)

- FZED: about 510 bytes more free in the always-loaded code (646 -> 1,156), for what comes next (the scheduler). Nothing works differently, except as below. Moved out:
  - CHOP's slice step (CHSLICE, CHFIN and their helpers CHKEY, WCOPY, CHCHAN, CHNMD) into a new overlay, sector 72; tools overlay 2 gets the slice tools (SLTOOL, note names) from tools overlay 1, and ZCBACK goes to tools overlay 1.
  - MIDI SEND's start (the voice, its area, the first message) into the receive bank overlay (sector 71). The sending itself stays where it was.
  - Leaving FZED's LFO 3 and LCD helpers into the exit overlay.
- FZED: starting MIDI SEND now loads an overlay, so, as with any tool that does, live FX are turned off first, and in capture mode it says TOOLS NOT LOADED instead of sending.
- Editor: about a third of the size (FZED.html 1.48 MB -> 0.41 MB, the zip 527 KB -> 221 KB), working the same: only the 58 icons it uses (from 1,600), the control profile packed (854 KB -> 139 KB) and expanded when the page opens, the zip without the separate editor files (FZED.html holds them), three unused functions gone. The profile now names the built program (fzedflat.bin) instead of a copy of fzed.asm.
- Repositories: old build snapshots, early research scripts, editor leftovers and the dead filter / Karplus-Strong sources removed or archived (all kept in git history).
- Tests: the regression runs from the repo (work/fzed/tests/regress.py, with its baseline builds in tests/baselines), in parallel, with a faster emulator: about 8 minutes instead of 90. The CHOP tests are part of it now.

## Choose Voices To Get, Replace On Send (next, RH40)

- FZED: **FZED 47 SEND WHICH**: 1-64 makes the next MIDI SEND send that voice instead of the edit voice (once; 0 the edit voice). The header's version byte now carries the voice's number (40h + n - 1); editors before RH40 ignore it.
- FZED: MIDI RECEIVE **replace** (F0 7D 46 5A 16 t n ck F7): voice n, just received, takes voice t's place. t's wave memory is let go (only for t if other voices share it), n's record moves into t's slot (banks that play t play the new sound) and n's slot is emptied. Answer 21 4 t; 21 8 0 when it can't (n empty, t = n, out of range); refused while recording (3). In the bank overlay (sector 71).
- Editor: **FZ voices** lists the voices that hold a sound with tick boxes: **Open in sample view**, **Save selected** (one zip of .fzedv + .wav), **Selected to Batch**. Each is fetched with SEND WHICH, so the FZ's edit voice is left alone.
- Editor: the sample view remembers which voice a sound came from. **Send as**: New voice, or **Replace Vnn** (the default for a voice from the FZ).

## Voice Pick Matches The Gills (next, RH39)

- FZED: VOICE PICK steps every two values, as the Gills counts PICK 01-64: PICK 01 is the first voice that holds a sound, PICK 02 the second (RH37-RH38 stepped every value, so PICK 01 could already be the second voice and the first was hard to reach).
- Editor: **Loop play** in the sample view plays round the loop (L markers) at the PLAY AT key, starting a second before the loop's end so the join is heard at once, whatever PLAY (Loop / One-shot) says; moving the markers or editing while it plays is heard straight away. A voice received with no loop gets its L markers on the whole sound.
- FZED: VOICE PICK turned past the last voice that holds a sound keeps the last one (as RH37), and now its preview on line 2 names it too; RH37-RH38 showed 'V65' and stray characters there (the voice picked was right).

## Get Voice Repeats Fixed (next, RH38d, editor only)

- Editor: Get voice from FZ no longer reports thousands of messages missing. The hardware diagnostic showed every message arriving three times at once and nothing lost: pressing Connect MIDI again opened a new MIDI connection while the old one kept listening. The editor now keeps one connection (Connect MIDI again only refreshes the ports), and an FZED message heard twice within 20 ms counts once. MIDI notes from a keyboard on the editor's input were doubled the same way and are fixed too.
- Editor: the Get voice diagnostic adds the repeated copies ignored and the number of MIDI inputs listening. The FZ image is unchanged from RH38.

## Slices On Keys, Number Keys (next, RH38c, editor only)

- Editor: with cuts in the sample view, the keyboard plays the slices as the FZ will after Batch: each on its key (SLICES ON KEYS: One key each from C2, Spread, Spread looped, Last wide looped; Slices to batch takes the same layout).
- Editor: the computer's number keys play: 1-8 the white keys C to C of the keyboard's octave, 9 and 0 D and E above, - and + (=) move the octave; with cuts in the sample view, 1-0 play slices 1-10 and - / + step ten slices. Sample view closed: they play the FZ, as the on-screen keys do.

## Sample View Playback (next, RH38b, editor only)

- Editor: what plays in the sample view follows every edit at once (normalise, gain, rate, markers, loop, one-shot ...), carrying on from where it was.
- Editor: while the sample view is open, the editor's keyboard plays the sample (the on-screen keys, now below the view, or a MIDI keyboard on the editor's input), pitched from its root key, with velocity; the FZ is not played meanwhile.
- Editor: **Undo** and **Redo** (Ctrl / Cmd-Z, Shift-Ctrl / Cmd-Z) for edits and for the rate, Loop / One-shot, root key and cuts. The FZ image is unchanged from RH38.

## Chop And Batch To The FZ (next, RH38)

- Editor: **Chop** in the sample view: cuts found by transients (sensitivity) or an even grid, on rising zero crossings; Alt-click adds a cut, drag moves one, right-click removes one, double-click plays a slice. **Slices to batch**.
- Editor: **Batch to FZ**: files picked, a folder, files or folders dropped anywhere on the editor, or a chop's slices; one rate for all, normalise and strip silence options, size and time estimate; **Send all to FZ** sends them one after another as new voices and lays them out as a bank, as CHOP does: One key each (from C2), Spread, Spread looped, or Last wide looped.
- FZED: MIDI RECEIVE's bank: F0 7D 46 5A 14 (a new bank: the first empty one, its name and size) and 15 (its places: voice, high, low and original key; level 7Fh, all outputs, the FZ's MIDI channel), in a new overlay, sector 71 (the code on disk is 55 KB).

## FZ Voices (next, RH37)

- FZED: **FZED 46 VOICE TABLE** sends all 64 voice records to MIDI OUT (System Exclusive type 5, in the background as MIDI SEND), then says VOICE TABLE SENT.
- Editor: **FZ voices** asks for it and lists every voice: name, mode word, sustain / end loop, memory area and its size, play range, key range and centre, rate, and whether it holds a sound, holds nothing but is counted as a voice (mode word not 0), or is empty. **Save as text** for a report. For the silent duplicate voices seen after deleting a received voice in the FZ's own system.
- FZED: **VOICE PICK** (FZED 11) now steps one voice at a time: 0 the first voice that holds a sound, 1 the next, and so on (past the last, the last), instead of spreading the pot's travel over them. Empty slots the FZ still marks as voices (mode word set, no memory) are skipped.
- (LFO 3's code moved into the main code sectors to make room.)

## Sample View (next, RH36)

- Editor: **Sample view**. Every sound you open and every voice you get from the FZ opens in a waveform view: play it (with its loop, at any key, as the FZ would), drag start / end / loop markers (snapping to rising zero crossings; Shift for free; the wheel zooms, Shift-wheel scrolls), or type them; root key found by pitch detection (or chosen); rate, name, loop or one-shot; normalise, gain, reverse, fade in / out, loop crossfade, crop, strip silence, undo; then Send to FZ, Save WAV or Save FZED voice.
- FZED: a sound file sent from the editor now takes its playing settings from it: whole keyboard, the root key, loop (the default) or one-shot, start / end and the loop; only envelopes, filter, LFO etc. come from a voice on the FZ. A voice (from the FZ or an FZED voice file) keeps its own record, with the points, loop on / off, root key and name from the view.
- Fixed: a sound file that copied a looping voice got its loop points wrong (loop n's start is +14h + 4n, its end +34h + 4n; RH34-35 paired them).

## Send Voice Template (next, RH35)

- FZED: MIDI RECEIVE of a sound file: when the edit voice is empty, the first voice that holds a sound gives the settings (refused only when none does). Only the receive overlay (sector 70) changed.

## Get Voice Diagnostic (next, RH34b, editor only)

- Editor: Get voice from FZ keeps a record of what arrived (each FZED message's kind and length, gaps in the numbering, damaged messages in hex, any other MIDI on that input) and offers **Save diagnostic** when it stops or finishes; when messages are missing it also offers a WAV with silence where they were. The FZ image is unchanged from RH34.

## Fast MIDI Receive (next, RH34, trial)

- FZED: **MIDI RECEIVE**: FZED's System Exclusive from the editor (F0 7D 46 5A 11 header, 12 data of 35 words, 13 end) becomes a new voice, the first empty one, allocated as BACKUP / undo do. An FZED voice file keeps its record (start, end and loops moved with its area); a sound file takes the edit voice's settings, its own rate and name, and start / end / loops on the whole sample. Every message is answered on MIDI OUT (go on / again from / no memory / recording / done, the voice number), so damaged or lost messages are sent again. The collector sits in FZED's MIDI reader (only FZED's messages are kept); the rest is a new overlay, sector 70 (the code on disk is 54 KB).
- Editor: **Send voice to FZ**: an FZED voice file, or any sound file the browser opens, at 36 / 18 / 9 / 4.5 kHz; two messages ahead, about 2,300 bytes a second in the emulator.
- Emulator: `mrecv34.py` (a voice file, a sound file with a damaged message, refused while recording, no memory), `mrecv34e.py` (the editor's own messages); editor: `test_mput.cjs`.

## Fast MIDI Send (next, RH33, trial)

- FZED: **FZED 45 MIDI SEND** sends the edit voice (its settings and its memory area) to MIDI OUT as FZED's own System Exclusive (F0 7D 46 5A ...): 7 data bytes in 8 MIDI bytes, numbered and checksummed messages, no reply to wait for; about 2,400 data bytes a second in the emulator (the FZ's own MIDI dump: under 1,400). In the background, through the FZ's own interrupt-driven MIDI OUT queue (whole messages only), so the FZ keeps playing; STATUS OUT waits. Refused while recording; a second press cancels.
- Editor: **Get voice from FZ** asks for it (FZED 45), receives it and saves a WAV (start .. end, at the voice's rate) or an FZED voice file (.fzedv). Asks for System Exclusive access only then.
- From the ROM (Ghidra): the FZ's own MIDI dump sends 64 bytes as 128 nibbles and waits for a reply after each, and stops the FZ while it runs (work/ghidra/FZ1_ROM_midi_dump.md).
- Emulator: `mdump33.py`; editor: `test_mdump.cjs` (fed the emulator's bytes).

## Fixes After RH31 Tests (next, RH32, trial)

- FZED: **DISINTEGRATE ON / OFF** (FZED 44, off at start): disintegration only acts when it is on, so stray HISS / DECAY / DROPOUTS values no longer act unbidden.
- FZED: STATUS OUT also sends the **input gain** (CC3 8 / 9) and **trigger level** (CC3 32-63). Needs Gills Core 150.
- FZED: ECHO / COMB feedback raised to x 127/128 (was 31/32): longer rings; the soft limiter keeps it in range. Feedback and fold bias loops made cheaper (fold inline, no mix call when fully wet), for less tearing live.
- FZED: the FZ (and STATUS OUT) message for P2 / P3 now names what the control does: **FEEDBK nnn** for ECHO / COMB's CC113 and **TAPS nnn** for its CC114, **F BIAS nnn** for the WAVEFOLDER's CC114 (BITS and DEFREQ before).
- Gills Core 150: LFO 3's values shown properly on the OLED; SHIFT + RENDER shows RENDER = A/B (UNDO); DISINTEGRATE view P5 ON / OFF, FX EXT P6-P9 freed; the RECORD page's top line shows state, rate, gain and trigger.
- Emulator: `dis32.py`.

## Fold Bias (next, RH31, trial)

- FZED: **WAVEFOLDER bias** on CC114 (unused by the wavefolder before): 0-63 off, 64-127 a bias of 0 to about half scale before the fold; out = fold(x + b) - fold(b), so silence stays silent. Live and Render.
- Gills Core 149: P3 on the FX page is FOLD BIAS for WAVEFOLDER.
- Emulator: `wfb31.py`.

## Comb Feedback (next, RH30, trial)

- FZED: **ECHO / COMB feedback.** CC113 (unused by echo before) above 0, with ONE ECHO: each echo is fed back (from what the echo has already written), damped by CC113 (a two-word average in the loop, 0 to a half), the amount CC116 (x 31/32), with a 3 : 1 soft limiter above -6 dB. Short delays ring as a resonator tracking the keyboard; long ones repeat and die away. CC113 = 0 is the plain echo, unchanged.
- Gills Core 149: P2 on the FX page is FEEDBACK/DAMP for ECHO / COMB.
- Emulator: `echofb30.py` (renders against a model, word for word).

## LFO 3 (next, RH29, trial)

- FZED: **LFO 3**, a second LFO 2 (FZED 39-43 as CC89-93), on the voice being edited, and matrix sources 14 LFO 3 / 15 LFO 3 UNIPOLAR. The same code as LFO 2, with LFO 3's settings swapped in after LFO 2 runs.
- Gills Core 149: LFO 3 is a second view of the LFO 2 page; DISINTEGRATE a third view of the FX page (HISS, DECAY, DROPOUTS, EVEN AGEING, MIX, LIVE, RENDER); FZED parameters get pickup / peek memory as CCs have; matrix sources named.
- Emulator: `lfo3_29.py`.

## Room For LFO 3 (next, RH28b, trial)

- FZED: **FILTER is render-only.** Its render is unchanged word for word, loaded from the FZED disk when you render (the filter overlay, sector 69); its live engine, the chase / sweep map and its matrix mapping (FX mix -> resonance, FX parameter -> cutoff) are gone, freeing about 1.7 KB of the code sectors for LFO 3. Live FX on with FILTER or Pockey2 shows RENDER ONLY (LIVE: NO POCKEY before).
- Emulator: `filt28b.py` (renders compared with RH28's).

## Undo (next, RH28, trial)

- FZED: **Undo with A/B.** Render, RENDER FX, EXT EQ and Normalise first copy the words they change into a voice named UNDO (the undo overlay, disk sector 64). **FZED 38 A/B** (>= 120, again after < 64) swaps the edit voice and the copy: A/B: BEFORE / A/B: RENDER. A new Render or Normalise replaces the copy; leaving FZED deletes it (ESC keeps the render). No empty voice or memory: NO UNDO: MEMORY and nothing done; the next press goes ahead. With live FX on the copy is the clean sound.
- Gills Core 148: hold SHIFT and turn RENDER up past 120 for A/B.
- Emulator: `undo28.py`.

## Unison After Recording (next, RH27a, trial)

- FZED: **fix: Unison (DUAL included) did nothing after you had recorded.** It was refused whenever FZED's record state was not idle, and after a take is kept that state stays at DONE, so once you had sampled anything every Unison setting was ignored, with no message (RH7-RH27). It is now refused only while armed or recording, as everything else is. This also stopped BAND TEST's DUAL.
- Emulator: `band27.py BUILD 4` (a take kept: DUAL builds) and `band27.py BUILD 2` (recording: refused).

## Band Test (next, RH27, trial)

- FZED: **EXT module 12, BAND TEST**: one render makes an inverted copy of the edit voice, picks it and sets Unison to DUAL, so the voice and its inverted copy play together and cancel; moving the edit voice's cutoff lets the band between the two cutoffs through, a band-pass from the FZ's own filters, live and with no CPU. A trial, to hear whether a full BAND mode (centre and width controls) is worth building.
- FZED: EXT modules 12 and up load from sector 65 on (63 is the tables' names, 64 is kept for the undo overlay).
- Gills Core 147: EXT MODULE step 12 is BANDTST.
- Emulator: `band27.py`.

## Room For What's Next (next, RH26, trial)

- FZED: **Karplus-Strong is removed** (it never gave the physical-modelling sound hoped for; a rendering EXT module could do that better later). CC112's band 94-102 is FILTER now, so the band numbering doesn't move and old settings that chose Karplus-Strong get the filter. Its preset (FX KS PLUCK) is gone from the editor's bank.
- FZED: **ENTER / ESC run from a disk overlay** (sector 62): what they put back runs once a session, so it no longer sits in memory. If the overlay can't be read (another disk in the drive), FZED stays and says TOOLS NOT LOADED, with nothing half put back; ENTER / ESC again once the FZED disk is back.
- FZED: the LIBRARY tables start at sector 80 (64 before), keeping sectors 64-79 free for modules and overlays (time stretch). EXT module 11 is the exit overlay's sector: BAD MODULE.
- Room: about 1.2 KB of FZED's resident code free again (the high area about 1,000 bytes, the low about 190), for LFO 3, more matrix destinations and per-note matrix at note start.
- Gills Core 146: CC112's band 94-102 named FILTER; KS NOTE / KS FEEDBACK gone.
- Emulator: `esc26.py` (ESC through the overlay, and with it missing).

## Unison Follows The Table (next, RH25, trial)

- FZED: **a table made while unison is on keeps the stack in tune.** A wavetable (WAVETABLE, WAVETABLE 2, ADDITIVE, LIBRARY) sets the voice's original key and key range to the table's, but unison's bank areas kept the old voice's, so every layer was transposed by the difference and SUB / 5TH / OCT layers were pushed out of range or lost. Now the areas follow the table: the same intervals, on the table's keys. DUAL's picked voice keeps its own area.
- Emulator: `unfix25.py` (4 SUB / OCT / 5TH / 2 with LIBRARY and WAVETABLE, DUAL SUB, unison off).

## Library Moves Up (next, RH24, trial)

- FZED: **LIBRARY is EXT module 6 and SAMPLE module 7** (were 8 and 9), so the wavetable tools sit together: WAVETABLE, WAVETABLE 2, ADDITIVE, LIBRARY, SAMPLE. FZED 19: LIBRARY 48-55, SAMPLE 56-63. FZED's own unison and wavetable code moved to sectors 59 and 60, so modules 8 and 9 now show BAD MODULE.
- FZED: **the LIBRARY tables take half the room**: two cycles to a disk sector (sectors 64-671; their names in sector 63), the same 19 tables, sample for sample. Sectors 672-1279 (about 600 KB) are free again, for future modules such as time stretch, or more tables.
- Gills Core 143: LIBRARY and SAMPLE named and set up at module 6 and 7.

## Nineteen Tables (next, RH23, trial)

- FZED: **LIBRARY has 19 tables**, filling the FZED disk to its last sector (RH24: half of it): the seven, then PPG WAVE 24, PPG WAVE 28, PLEASANT, SPECTRAL, SPECTRAL 3, SINE N, TELEPHONE, RADIUS, VIRAL, VIRUS SA, SOHLER 97 and PISTON HONDA, picked by ear (on the Wavetable Audition page) from wavedit-online's 705 CC0 tables for being unlike the first seven and each other. Each table's name is now kept on the disk after its first cycle and shown as it loads, so the module holds no names.
- Gills Core 142: LIBRARY's TABLE pot has 19 named steps.
- Build: a private `LUCIFER=` build now puts LUCIFER in the 19th place.
- Emulator: `lib20.py` covers tables 17 and 19 (the disk's last sectors).

## Tables Keep The Voice (next, RH22, trial)

- FZED: **a table made in a voice whose wave another voice shares keeps the voice's envelopes, filter and the rest.** Heard on RH21: a long release was lost after turning on unison 4 + 5th and loading a new table. Unison's layers share the edit voice's wave, so the table went into new memory (as it should, so the layers keep sounding), but the voice was then set up as an empty one (INIT: default envelopes and filter). Now only a voice that really was empty is; WAVETABLE, WAVETABLE 2 and LIBRARY.
- FZED: LIBRARY's names on line 3 are the table names alone (CLASSIC MORPH ... SUPERSAW), for room; its loader's working memory moved past it in THT.
- Build: `LUCIFER=file.wav sh build.sh` makes a private build with an 8th LIBRARY table (not published: no licence).
- Emulator: `keep22.py` (shared wave: new memory, envelopes kept; empty voice: set up as before; all three modules).

## SAMPLE (next, RH21, trial)

- FZED: **EXT module 9, SAMPLE**: a wavetable from the edit voice's sample, into the first empty voice (the sample's voice kept, as a backup): single cycles taken evenly along the whole sample (chopped or not), each from a rise through zero, resampled to LENGTH; FRAMES / RATE / SMOOTH as WAVETABLE. CC113 PITCH: **AUTO** (the cycle found from the sample: average magnitude difference from its middle, 2 kHz-40 Hz at 36k, the first dip near the deepest, refined between samples; silence or noise gives SAMPLE: NO PITCH) or **KEY** (from the original key and rate). Too big for one sector, it hands over to a second, SMPCUT (sector 61), sharing its settings in the live FX curve table's memory.
- Gills Core 141: EXT MODULE step 9 is SAMPLE: P2 PITCH (AUTO / KEY), P3 FRAMES, P4 LENGTH, P6 RATE.
- Emulator: `smp21.py` (AUTO finds a 100.5-word cycle to within 0.1; KEY's A3; frames against a model; the old voice untouched; silence refused); `ext41.py`'s empty slot is now module 11.

## LIBRARY (next, RH20, trial)

- FZED: **EXT module 8, LIBRARY**: seven wavetables kept on the FZED disk (sectors 64-511, one 256-sample cycle a sector): CLASSIC MORPH, BASS, QUANT FM, VOX FORMANT, HARMONICS, BITNOISE, SUPERSAW, from wavedit-online (CC0), the tables the Dysonant waveset chose (its Lucifer table, which has no licence, is left out; ADDITIVE's PARTIALS make that kind). CC113 picks the table, Render loads it at FRAMES / LENGTH / RATE: 8-64 frames take every 8th ... every cycle, SMOOTH uses all 64 as key frames. The module copies a small loader into the live FX curve table's memory (free while it runs) because a disk read fills the module's own memory.
- FZED: WTCOM's SMOOTH takes 64 key frames for a LIBRARY table; WAVETABLE, WAVETABLE 2 and ADDITIVE are unchanged.
- Gills Core 141: EXT MODULE step 8 is LIBRARY; with it, FX EXT P2 TABLE (7 steps, by name), P3 FRAMES, P4 LENGTH, P6 RATE.
- Emulator: `lib20.py` (four tables at four settings against a model; TOO BIG: MEMORY).

## TOO BIG Says Why (next, RH19, trial)

- FZED: WAVETABLE / WAVETABLE 2's **TOO BIG** now says which: **TOO BIG: MEMORY** when the table is more than the FZ has free (SMOOTH 513 at 1309 words is about 671 K words, more than a 1 MB FZ-1 holds: fewer frames, a shorter LENGTH or a lower RATE), **TOO BIG:NEWVOICE** when the edit voice already holds a smaller table and the new one won't fit in its memory (NEW VOICE first).
- Heard on RH18 (recordings 81-85): the window moves cleanly on single notes, higher notes, chords and unison 4 sub, at 36k and 4.5k.
- Emulator: the test FZ now runs out of memory at 512 K words; `ext41.py` checks both messages.

## Window Step Down, Note By Note (next, RH18, trial)

- FZED: **each playing note gets the window's new end on its own**, the moment it has jumped into the new frame (in the first half of it, so the end is there before the note reaches it). Heard on RH17 (recording 79): the click was much subtler on a single low note, but stronger on higher keys and chords: RH17 waited until every note was in the new frame at once, then sent all of them the new end together, late, through FZED's usual update. Notes that never arrive (a timeout of 1500 looks) still get it then.
- FZED: NEW VOICE's recording check moved into tools overlay 2 (with the scan), for room; while capture mode runs, NEW VOICE now shows the overlay message. Other small trims for room (no change in behaviour).
- Emulator: `down16.py`: a chord, each note given the new end as it arrives; a note seen in the second half of the new frame waits for its next time round.

## Window Step Down Reaches The Note (next, RH17, trial)

- FZED: **RH16's two-step down now reaches the playing note.** Heard on RH16 (slow free LFO): the clicks were still there on the falling half. The FZ doesn't take a playing note's loop from the voice: FZED sends it straight to the GAA (loop restart and trigger) after every window change, and RH16 only waited in the voice, so the note still got the new end at once. The first step (the new start, the old end) is now sent to the playing notes before the wait, and the new end after it, once the note has jumped down.
- FZED: **a wavetable can be made straight after FZED starts with nothing in memory**, as a preset wave could: start-up now sets an empty edit voice up as NEW VOICE does (before, Render did nothing until a voice was made).
- FZED: the play-mode name LOOP moved to the high area, for room.
- Emulator: `down16.py` now checks the order of the restart / trigger commands the note is sent; `empty17.py` (start-up with an empty voice, then a wavetable).

## Clean Window Steps, No Preset Waves (next, RH16)

- FZED: **the loop window steps down without a click.** RH15's tests showed only steps down clicked: the loop's new end fell below where a playing note was and the FZ jumped it back mid-cycle (SMOOTH tables step about 200 times a second, so the clicks were heard as noise). A step down is now made in two: the new start with the old end (seamless), then the new end once no playing generator is in the frame being dropped, read from the GAA's current-address readback (command 80xx, as the ROM's own CUE service); at most about 40 ms, then the end goes in anyway. Steps up are unchanged (they were already seamless).
- FZED: **every MORPH frame starts at 0** (the square's edges at 0): the up-step pops on MORPH's square half came from its frames starting at different levels. FB FM, CZ RES and the other types already start every frame at the same value.
- FZED: **preset waves removed** (CC111 / CC9, the wave overlay's generator): wavetables make them (MORPH, PWM, ADDITIVE). The resident memory they used holds the step-down code. RH15's interrupts-off for the window is gone (it didn't help).
- Gills Core 140: PLAY LOOP P10 PRESET WAVE and its confirm press removed. Editor: Preset Wave and Load Selected Wave removed.
- Emulator: `down16.py` (two-step down, its timeout, steps up, no preset waves); port 1Ah reads as ready.

## Window Moves Without Tearing (next, RH15, trial)

- FZED: **the loop window's rewrite of the voice's loops runs with interrupts held off** (about 0.5 ms each time). Heard on RH14: noise and tearing whenever the window moved, worst with SMOOTH tables (glide moves a frame every cycle, about 200 loop rewrites a second on 164 words). The likely cause: the FZ reading a loop at a note's loop end while FZED had written its new end but not yet its start. A trial: check that MIDI stays reliable with dense MIDI while a window sweep runs (0.5 ms is under the two bytes the FZ's UART holds).
- FZED: **a preset wave loads only on CC9 = 127** (was 120 up). Turning CC115 (LENGTH on the FX EXT page) loaded the last chosen preset wave: STATUS OUT sent 'INPUT x...' as CC9 text on channel 16, it came back into the FZ through the MIDI chain, a space armed the load and the 'x' (120) fired it. The Gills and the editor send 127.
- Emulator: PUSHF / POPF.

## SMOOTH Frames, RATE, PARTIALS (next, RH14)

- FZED: **SMOOTH wavetables**: FRAMES gains 129, 257 and 513 (WAVETABLE, WAVETABLE 2 and ADDITIVE): 33 key frames made by the module, the frames between crossfaded, so glide sweeps through many small steps.
- FZED: **FZED 37 RATE** (36K / 18K / 9K / 4.5K): a table for a voice at that rate, the same pitch in half the words per step down, with the FZ's lower-rate sound.
- FZED: **ADDITIVE PARTIALS**: equal-level partials, one more each key frame (Lucifer style); COMB and ODD / EVEN pick the family.
- FZED: every table's pitch word now takes out the rounding of its length (and nothing is left from the voice before); WAVETABLE 2 now shows TABLE READY.
- FZED: the three modules share a new back end, **WTCOM** (disk sector 58: the voice set-up, SMOOTH's crossfades, ADDITIVE's scaling); the program file is 42 KB. FZED 19 module 7 shows BAD MODULE (WTCOM is not a module of its own); module 8 on is empty.
- Gills Core 139: FRAMES 7 steps, RATE on P6 of the FX EXT page (WTABLE / WTABLE2), ADDITIVE SHAPE 5 steps and FRAMES 7 steps.
- Emulator: `smooth.py`; `ext41.py`, `wt2.py`, `ad5.py` for the 7 frame bands and WTCOM.

## Unison Louder Again (next, RH13)

- FZED: unison level cut 16 for 4 and 20 for MONO (RH12: 24 / 40; MONO lost much of its power, 4 could come up). 2 and DUAL stay uncut.

## Unison Louder (next, RH12)

- FZED: **the unison level cut is much smaller**: none for 2 and DUAL, 24 for 4, 40 for MONO (RH8 had 96 / 160 / 208, far too quiet on the FZ). Velocity > Amp Level still trims a stack that overloads.

## Last Frame Kept Playing (next, RH11)

- FZED: **a wavetable's last frame no longer stops the note.** With the window on the last frame (Window Position 127, or an LFO sweeping to the top), its loop ended exactly on the voice's play end and the FZ ended the note there (found on hardware: dead at 127, fine at 120). WAVETABLE, WAVETABLE 2 and ADDITIVE now take the table's 8 guard words into the play range, so every frame's loop ends before it. Stretch's segments on such a table now start within 7 words of a frame instead of on it.
- Emulator: `ext41.py` (play end and Stretch loops), wavetable tests rerun.

## Faster Window From The Matrix (next, RH10)

- FZED: **the mod matrix moves the loop window every time its value changes** (its pass is about every 1.2 ms), instead of in the 15 ms turns the slow destinations share. Frames glide then follows a fast LFO closely instead of catching up in jumps. The other slow destinations (sample start, loop start / end, LFO 2 rate / depth, FX) keep their pacing. 7 bytes; the high resident area has 10 left.
- Not in this build: frame dithering (about 80 bytes of main-loop code, more than is free; it would also add a faint sub-octave grain).
- Emulator: `winfast.py` (LFO 2 on the window: 2.6 times as many moves alone, about twice with sample start also routed; sample start's pacing unchanged).

## Unison Intervals (next, RH9)

- FZED: **UNISON intervals**: DUAL and 4 each get SUB, 5TH, MIN7, MAJ7 and OCT steps (15 steps in all). The interval moves DUAL's picked voice, or the upper two layers of 4, through the bank area's key centre; the voices themselves are not changed.
- Gills Core 138: the UNISON pot's 15 steps.
- Emulator: `unison.py` checks each interval's key centres and messages.

## Unison Level, Dual Step (next, RH8)

- FZED: **UNISON has five steps**: OFF / DUAL / 2 / 4 / MONO. RH7 played a picked voice as layer 2 whenever one had ever been picked, so UNISON 2 could leave its second layer unfiltered; DUAL is now its own step (DUAL: NO PICK with no voice picked) and 2 is always two copies.
- FZED: **a stack is turned down**: each layer's bank area output level is cut (96 for 2 and DUAL, 160 for 4, 208 for MONO), against the overload heard on 4 and 8 layers when the filter or window moved.
- Manual: glide in MONO is heard as the layers sliding one after another (the FZ passes the bend to its generators in turn).
- Gills Core 137: UNISON pot five steps.
- Emulator: `unison.py` for the five bands, level cut, DUAL / NO PICK.

## Unison, Detune, Dual (next, RH7)

- FZED: **FZED 35 UNISON**: OFF / 2 / 4 / MONO (8). The edit voice stacked on 2, 4 or 8 generators through the FZED bank; the copies share its sample memory and follow its every edit from the main loop, so filter and wavetable-window changes reach all the layers and they scan a table together.
- FZED: **FZED 36 DETUNE**: the copies spread up and down, the outermost by up to about 50 cents.
- FZED: **Dual**: with a voice picked (Voice Pick, not selected), UNISON 2 plays it as the second layer.
- FZED: UNISON OFF empties the copies and goes back to voice mode. The unison code is a new overlay on disk sector 57; the program grows to 41 KB. EXT module slots now run 1-5 (sector 57 was the empty slot 6).
- Gills Core 136: ENV STEPS P10 UNISON (stepped), LFO 2 P8 DETUNE (in cents).
- Not in this build: frame dithering for GLIDE. The resident areas are full; it needs a main-loop timer of its own and is left for later.
- Emulator: `unison.py` (areas, generator masks, copies synced and detuned, Dual, Off); `ext41.py`'s empty-slot check moves to module 7.

## WAVETABLE 2, Module Order, Render FX (next, RH6)

- FZED: **EXT module 4, WAVETABLE 2**: WAVETABLE's table with four new types: FEEDBACK FM, CZ RESONANCE, BYTEBEAT and CHAOS.
- FZED: **EXT modules renumbered**: 1 EQ, 2 BACKUP, 3 WAVETABLE, 4 WAVETABLE 2, 5 ADDITIVE. EXT NOISE is gone.
- FZED: **FZED 34 RENDER FX**: renders the FX Type effect whatever EXT module is chosen, leaving it chosen, so a module can no longer re-render the voice by mistake from the FX page.
- Gills Core 133: ADDITIVE's SHAPE reaches SQUARE and PANEL (the crusher's steps applied on the FX EXT page). Core 134: Render on the FX page sends RENDER FX. Core 135: the new module names and labels, stepped TYPE / FRAMES / LENGTH for both WAVETABLEs.
- Emulator: `wt2.py` (BYTEBEAT and CHAOS word for word against models; FEEDBACK FM and CZ RESONANCE by their shape), `rh6.py` (RENDER FX); `ext41.py`, `glide41.py`, `rh3.py` renumbered, NOISE's checks removed.

## Additive Progress (next, RH5)

- FZED: **EXT ADDITIVE shows its progress**: ADDITIVE 01, 02 ... as each frame is written (on the FZ, and on the Gills with STATUS OUT on), then ADDITIVE OK. A render takes about 0.6 s a frame on the FZ (roughly 7 s for 8 frames, 38 s for 64, timed on hardware); the FZ does nothing else meanwhile, so controls sent during it only act once it is done. TABLE READY (WAVETABLE's part) is now only on the FZ's LCD, briefly.
- Note: PANEL with no levels set on the FZ's SIN SYNTHESIS page makes a silent table.

## EXT ADDITIVE (next, RH4)

- FZED: **STATUS OUT no longer sounds the voice.** Its CC3 status and CC9 text went through the ROM's own MIDI-out call outside recording, and that call also acted on them inside the FZ, sounding the edit voice briefly on every LCD message (and retriggering captures). Everything Status Out sends now goes straight to the MIDI port, as it already did while recording. If the FZ is sending its own MIDI at that moment (keys, thru), the two can garble briefly.
- FZED: **EXT module 5, ADDITIVE**: a wavetable from up to 96 harmonics (8-64 frames of 327 words). Shape SINE / SAW / SQUARE / **PANEL** (the FZ's own SIN SYNTHESIS levels, read from its memory), Brightness, Odd / Even, Formant, Width, Comb, Frames, Sweep. EXT WAVETABLE builds the table first and loads ADDITIVE back when it is done, so the table's set-up is the same as WAVETABLE's.
- FZED: FZED 30-33 (ADDITIVE's Width, Comb, Frames, Sweep) kept with the disintegration settings. The program grows to 40 KB: disk sector 56 holds module 5. The low resident area is now full.
- Gills Core 132: with module 5 chosen, the FX EXT page becomes ADDITIVE's (P2-P5 CC113-116, P6-P9 FZED 30-33 in place of disintegration).
- Emulator: `ad5.py` (each control checked by the harmonic content of the frames it writes).

## Chops Let Go, Messages Kept (next, RH3)

- FZED: **a wavetable or preset wave made after a chop now plays from the keys.** The chop's slices stayed on the keys (the chop bank kept playing), so a new TABLE READY played the old chop. In voice mode, a finished wavetable or preset wave now lets the chop go and plays the edit voice, as Voice Select does. Bank mode is left alone.
- FZED: **Voice Pick and Voice Select reach the Gills.** With STATUS OUT on, the pick preview (`>05 NAME`) and the new edit voice (`V05 NAME`) go out as messages too; they were written to the FZ's line 2 only.
- Gills Core 131: **messages are no longer lost while a pot moves.** Core 129-130 dropped a message that arrived while the pot that caused it was still held, so instant answers (WAVE: REFUSED, BACKUP IN V05, the pick preview) never showed. Now it waits until the pot has been still for about 0.4 s.
- Note: WAVE: REFUSED is a real refusal: a preset wave needs a voice whose sample is at least 1808 words (an empty voice is given that); a short slice or a short wavetable is too small.
- Emulator: `rh3.py` (wavetable and preset wave after a chop, bank mode untouched, pick and select text).

## RH2: Chop Fixes, Rhythm Out (next)

- FZED: **SPREAD LOOP and LAST WIDE now loop.** The slice's loop ended exactly at its play end, so the FZ's generator stopped before it could loop (capture learnt this in PERF38S), and CHOP leaves every loop's repeat count at 0. The loop now ends 8 words before the play end, with no crossfade and held (1022), as capture's loop.
- FZED: **turning chop type no longer makes a sound.** RH1 moved CC96 / CC97 / CC99 into the wave overlay, so each turn read the disk, and on the FZ that sounded what capture had left. They are resident again, with no disk load; CC99 no longer shows CHOP nn SLICES on the LCD (for room; the Gills shows the count). CC97 still shows the chop mode.
- FZED: **capture RHYTHM (FZED 27) taken out.** It stepped on every pattern step and sounded far too busy; its room went to the two fixes above. Capture holds as before (RH1 with RHYTHM OFF already did).
- Gills Core 130: the RHYTHM pot (ENV STEPS P10) is gone again.
- Emulator: `layout41.py` checks the loop end, crossfade and repeat; chop type changes make no disk load (as RM1); `rhythm41.py` removed.

## Second Takes, FZ Messages, Bend Range, Chop Layouts, Capture Rhythm (next, RH1)

- FZED: **a second recording no longer plays silent or very quiet.** A finished take now sets the voice back to NORMAL with the sustain and end loops off and all 8 loops on the new take's start and end, and forgets Stretch's saved state. After Stretch or CHOP the voice's old loop addresses still pointed into the last sample's memory (on a shared wave the delete only cleared part of them), so a new take into the same voice could loop over silence.
- FZED: **FZ messages to the Gills.** With STATUS OUT on, each message FZED puts on the FZ's LCD also goes to MIDI OUT as CC9 on channel 16, one character a message, then 0; at most four a second, the latest winning. Matrix-caused messages stay quiet, as on the LCD.
- FZED: **BEND RANGE** (FZED 25, 0-127): the FZ's pitch bend depth (127 about 16 semitones), so the wheel can bend further, captures included. With glide on it sets the depth glide gives back.
- FZED: **CHOP LAYOUT** (FZED 26): ONE KEY (as before), SPREAD (each slice its own band of keys, up to 25, original pitch in the middle), SPREAD LOOP (as SPREAD, each slice looping over its whole length), LAST WIDE (one key a slice, the last one an octave either side and looping).
- FZED: **CAPTURE RHYTHM** (FZED 27): OFF, ARP UP, ARP DOWN, ARP RANDOM (one chord note at a time, a step each pattern step) and STRIKE (the whole chord struck again on high pattern steps), while a take is held.
- FZED, for room: CC96 / CC97 / CC99 (chop sensitivity, mode, slice count) and CHOP's finishing message moved into the wave overlay (disk sector 50), so changing them loads from disk and releases live FX, as CHOP does; CC98 and CC100 are unchanged. Both resident areas are now full (1 byte free each).
- Gills Core 129: KEY VELOCITY P10 BEND RANGE, ENV STEPS P5 CHOP LAYOUT (4 steps), ENV STEPS P10 CAPTURE RHYTHM (5 steps); FZ messages pop up as FZED and the message (held off while a pot moves).
- Emulator: `newtk41.py` (a second take after Stretch and after CHOP gets fresh loops), `status41.py` (messages as CC9 text), `bend41.py`, `layout41.py` (each layout's keys and loops), `rhythm41.py` (each arpeggio's note order and STRIKE on high steps only). Chop, capture, full suite, live FX and wave tests unchanged.

## Room For Messages And Bend Range (next)

- FZED: CC15's PERF bank placement (put the voice in the bank, re-arm, clear) moved out of resident memory into the start-up overlay (disk sector 51), loaded when CC15 is used. It works and reads as before; loading it releases live FX (as CHOP does) and it is refused while capturing. 261 bytes of resident code room are free again, for FZ messages on the Gills and a bend range control.
- Emulator: bank placement, new voice and wave bank tests, the full suite, live FX and wave tests unchanged.

## Capture Lengths To 10 Seconds (next)

- FZED: capture's 16 lengths are now 10, 16, 25, 40, 63, 100, 160, 250, 400, 630 ms, 1, 1.6, 2.5, 4, 6.3 and 10 s (was 10 ms to 4 s): each step about 1.585 times the last (the R5 series), so the pot feels even. The top step is 9990 ms, so the FZ's four-digit LCD shows it. Same CC103 bands; the capture overlay table only, no resident memory.
- Gills Core 127: CAPTURE LENGTH labels to match.

## Status Out While Recording (next)

- FZED: STATUS OUT now reaches the Gills while armed, waiting and recording. In those states the FZ's MIDI interrupts are off (FZED reads the MIDI port itself), so messages left in the ROM's queue were held back until afterwards; they now go straight to the MIDI port (8251, waiting for it to be ready, with a time limit). Idle, done and the other states still go through the ROM's MIDI call.
- Emulator: `status41.py` checks ARMED, WAIT and RECORDING go straight to the port and IDLE through the ROM again; `emu.py` learned LOOPZ / LOOPNZ.

## Gills Core 124: The Pots Reach The New Choices (next)

- Gills Core 124: Cores 121-123 labelled the new choices but left the pots' step counts as they were, so STRETCH NEXT / LEAD-IN could not reach JOIN, LFO2 MODE could not reach the SLOW modes and WINDOW SNAP could not reach FRAMES GLIDE. Now 6, 5 and 4 steps, each in the middle of FZED's band. Editor: LFO 2 Mode and Window Snap now offer the new choices too. No FZED change.

## Status Out To The Gills (next)

- FZED: STATUS OUT (FZED 24, off whenever FZED loads): the record state (idle, armed, waiting, recording, done, used, no memory), the record rate and the slice count go to MIDI OUT as CC3 on channel 16, each only when it changes. Channel 16 whatever the FZ's basic channel; the ROM's own copy of each message is taken back out of its internal queue, so the FZ never acts on it.
- FZED: CHOP's finishing steps (the bank's name, the slices' properties, playing the bank) moved into tools overlay 2 with its slice loop, for room; its message stays resident. Tools overlay 2 may now run up to its end signature (it keeps no scratch there).
- Gills Core 123: on the RECORD page the encoder press (after P1-P9; P10 keeps Exit) turns FZ STATUS OUT on / off, with a pop-up; while on, the Gills sends it again whenever RECORD opens, shows `ARMED 36K SL 08` on the page's line 1, and pops up FZ RECORD and the new state on any FZ page.
- Emulator: `status41.py`: off at start-up; on sends state, rate and slices once each as CC3 channel 16; nothing more without a change; each change one message; off sends nothing; on again sends all three again. Chop tests and the full suite unchanged.

## Stretch JOIN (next)

- FZED: Stretch NEXT has JOIN (and JOIN, CUT LEAD-IN): the loops sit back to back, each starting where the last one ends, a grain apart instead of a segment apart, closer to an old sampler's time stretch. The 8 loops cover the first N x Grain of the play range; with Stretch on and JOIN, moving Sample Start builds them again from the new start (from the disk; not for matrix or LFO moves of Sample Start). TRACE and SKIP are unchanged, and WAVETABLE still uses TRACE.
- FZED: NEXT is now six bands (value x 6 / 128): TRACE, JOIN, TRACE CUT LEAD-IN, SKIP, JOIN CUT LEAD-IN, SKIP CUT LEAD-IN. The Gills' and editor's band-centre values (16, 48, 80, 112) keep their old modes; a raw pot value of 22-42 (was TRACE) now gives JOIN, and 86-106 (was SKIP) JOIN, CUT LEAD-IN.
- FZED: Stretch's scratch moved above the overlay's end signature (still below the deepest FZ-call frame) to make room.
- Gills Core 122: NEXT / LEAD-IN shows the six choices. Editor: the six choices.
- Emulator: `join41.py`: the six bands, old values, joined loops a grain apart, Sample Start rebuilding them with JOIN and leaving them with TRACE. `leadin40m.py` now sends the band centres (48, 112). Full suite, live FX, wave, glide, disintegration and capture tests unchanged.

## Frames Glide, LFO 2 Slow, An 82-Word Wavetable (next)

- FZED: Window Snap has a fourth choice, FRAMES GLIDE (107-127; WHOLE FRAMES is now 86-106). On whole frames the loop window steps one frame at a time towards where it is sent, at most one frame each cycle of the frame at its original key, and carries on until it gets there. A sweep from the knob, LFO 2, the matrix or a pattern now plays every frame on the way instead of jumping several at once. EXT WAVETABLE sets it.
- FZED: LFO 2 Mode has FREE SLOW and RETRIGGER SLOW, a sixteenth of the speed (with the remainder carried, so even the slowest rate keeps moving). CC93 is now five bands: FREE 0-25, FREE SLOW 26-51, RETRIGGER 52-76, RETRIGGER SLOW 77-102, MIDI CLOCK 103-127; the values the Gills and the editor sent for the old three modes still give those modes.
- FZED: EXT WAVETABLE LENGTH has 82 words (A 440 Hz, original key A4) as the first of five choices (CC115 in bands of 26: 82, 164, 327, 655, 1309). The FZ plays a sampled voice only 3 octaves either side of its original key, so only 82 is in tune across the whole keyboard; the longer frames stop at A6, A5, A4 and A3.
- Gills Core 121: WINDOW SNAP shows FRAMES GLIDE, LFO2 MODE the five modes (rate shows clock divisions from 103), WAVETABLE LENGTH the five lengths. The editor shows the new Window Snap and LFO 2 Mode choices.
- Emulator: `glide41.py`: a 64-frame table glides 0 to 63 and back through every frame in turn, each step at least one frame cycle after the last; WHOLE FRAMES still jumps; the slow modes run at exactly a sixteenth; the old mode values keep their modes. `ext41.py` checks the 82-word table word for word. Full suite, live FX, wave, disintegration, capture and start-up tests unchanged.

## Room For What Comes Next (next)

- FZED: CHOP's slice loop (cutting each slice into its own voice) moved out of resident memory into tools overlay 3 (disk sector 47), which CHOP already loads for its bank choice. About 320 bytes of resident low memory are free again for the next features (FZED to Gills recording messages, capture refire, LFO2 slow mode). CHOP works and reads as before; no other change.
- Emulator: the chop tests and the full regression suite give the same results as the previous build; start-up unchanged.

## EXT BACKUP And EXT WAVETABLE (next)

- FZED: EXT BACKUP (module 3, FZED 19 = 24-31, disk sector 54): copies the edit voice into the first empty voice with its own copy of the sample, as a one-step undo before a render. The edit voice stays the edit voice. Shows BACKUP IN Vnn, BACKUP: NO SLOT or BACKUP: NO MEMORY.
- FZED: EXT WAVETABLE (module 4, FZED 19 = 32-39, disk sector 55): builds 8-64 single-cycle frames of 164-1309 words (A 220 to 27.5 Hz at 36 kHz, original key set to match) along a SYNC, PWM, FOLD or MORPH sweep, then sets loop 1 to the first frame, Window Snap to WHOLE FRAMES and Stretch to match (2, 4 or 8 segments, each loop one frame, Snap and Crossfade off).
- The program on disk is 39 KB (sectors 17-55). No change to FZED's code in memory.
- Gills Core 120: FX EXT view names modules 3 and 4, and with WAVETABLE shows TYPE, FRAMES, LENGTH and SWEEP with their choices.
- Emulator (`ext41.py`): BACKUP makes its own copy of every word, moves the start, end and loop addresses to it, leaves the edit voice and its sample untouched, and a render afterwards leaves the backup as it was; NO SLOT when every voice is taken. WAVETABLE matches a model word for word for each type (SYNC 64 x 327, PWM 32 x 164, FOLD 16 x 655, MORPH 8 x 1309); the voice, Window Snap and Stretch settings are as described; Window Position moves the loop by whole frames; Stretch On then gives 8 loops of exactly one frame, each at a segment's start; TOO BIG when the voice's memory is too small. Start-up and disintegration tests unchanged.

## A Different Dropout Pattern Each Run (next)

- FZED: the dropout pattern is seeded from the timer while the sample is new, and the seed is fixed as soon as it starts ageing. Each run (DECAY up from 0, each new capture take) loses a different set of stretches in a different order; within a run they stay the same, so nothing tears over it. Before, every sample lost the same stretches every time.
- FZED: for room, the render readout is the time alone (`012.3S`), and `RENDERING...` / `LIVE: COPYING..` lost their dots.
- Emulator: `dis41.py` checks that the seed changes while the sample is new, stays put while it ages, and differs the next time; the stage still matches its model word for word (`dis41.py`, `capdis41.py`); `ext41.py` passes; start-up unchanged.

## EVEN AGEING Range (next)

- FZED: EVEN AGEING (FZED 23) is a range: the age may take 2^(value / 16) steps each time the live engine has been round the sample (1-15 one, 16-31 two, ... 112-127 128); 0 is off. In the first version any value above 0 allowed one step a round, which was seamless but slow (several minutes for strong ageing on a 12 s sample).
- FZED: the refused-module message is now `BAD MODULE` (was `EXT: BAD MODULE`), for room.
- Gills Core 119: P9 sends the pot's value and shows OFF or 1/ROUND ... 128/ROUND.
- Emulator: `dis41.py` checks EVEN AGEING 8, 40 and 127 (each step after at least the sample's length divided by 1, 4 and 128 words through the stage) and that more EVEN AGEING ages faster, the timer alone fastest.

## Cheaper Live Hiss (next)

- FZED: hiss costs about 60% fewer clocks, so it is less likely to push the live engine behind the playhead (the tearing heard with HISS up). The noise is now a multiply-free xorshift, its level set by a shift, and it is added to every other word only (white noise with every other value 0 is still white). HISS now moves in 6 dB steps, every 16 on the knob, from about -57 dB to about -15 dB; 0 is none. Measured on the timing model, per 128 words: hiss about 7,000 clocks, against about 18,000 before.
- FZED: FZED 19 = 0 now shows `EXT 00` on the FZ LCD instead of `EXT OFF` (for room). The Gills still shows OFF.
- Emulator: `dis41.py` and `capdis41.py` pass with the new hiss model; start-up unchanged.

## Render Keeps Live FX, Fading Dropouts, EVEN AGEING (next)

- FZED: Render (CC118) with live FX on keeps what they give. The age stops, one sweep runs over every word through the FX Type and disintegration at that age, and live FX are released without the clean copy going back (RENDERED (LIVE)). Before this, Render with live FX on went back to the original and rendered the FX Type alone, so disintegration was lost. With live FX off, Render works as before.
- FZED: dropouts fade as the sample ages instead of switching off at once: a stretch's level is 256 - (threshold - its hash) / 16, so it fades over about 16 steps of age at DROPOUTS 127. In an emulator run at DECAY 127, DROPOUTS 127, the largest jump the playhead met between neighbouring words fell from 10436 to 2985.
- FZED: EVEN AGEING (FZED 23, above 0 = on): with live FX the age moves on only after the stage has had as many words as the clean copy holds since the last step. In the same emulator run it left no jumps beyond twice the test tone's own largest step (the age moved more slowly: 58 of 255 against 255). Capture always ages by time.
- FZED: the render readout after Render shows the time only (`TIME 000.0S`); the words-per-second figure went, to make room.
- Space afterwards: low 0 bytes, high 4, xt 1, lv 5, capture overlay 4.
- Gills Core 118: FX EXT view P9 = EVEN AGEING (OFF / ON, sends FZED 23 = 0 or 127).
- Emulator: `dis41.py` checks the fading dropouts word for word against the model, that each ageing step with EVEN AGEING on came after at least the clean copy's length of words, that off it is the timer alone again, and that Render with live FX on passes every 128-word piece through the stage at one age and the voice keeps exactly what came out. `capdis41.py` and `ext41.py` pass.

## Disintegration And EQ Fixes After The First Hardware Test (next)

- FZED: disintegration aged 256 times too slowly (DECAY 127 took about 43 minutes, not 10 seconds), which is why it sounded subtle. Fixed: DECAY 127 about 10 s, 64 about 40 s, 32 under 3 minutes, 8 about 45 minutes.
- FZED: dulling now falls steadily with age (about 5 kHz a quarter of the way, 1.8 kHz half way, 135 Hz at the end, for a 36 kHz voice) instead of staying faint until the last quarter. Hiss goes up to about -12 dB (was -24 dB).
- FZED: the stage runs as separate passes (dulling, dropouts, hiss), each only when it does something.
- FZED: EXT EQ renders about 1.5 times faster (32-bit shifts by count instead of bit by bit). Every render works through the sample piece by piece; EQ was slow enough that you could hear it moving through.
- Gills Core 117: on the FX EXT view, P2-P5 (CC113-116) are smooth 0-127 pots. In Core 116, P2 and P4 kept the FX view's steps, so EQ BASS bottomed out at 004.
- Emulator: `dis41.py`, `capdis41.py` and `ext41.py` pass with the new model (the age grows by DECAY^2 x 1024 each 4096 timer units).

## Disintegration, EXT EQ And Room For Them (next)

- FZED: disintegration, a live stage after the FX Type effect (FZED 20 HISS, FZED 21 DECAY, FZED 22 DROPOUTS). With live FX on, the sample ages with time: it gets duller (a one-pole low-pass down to about 380 Hz) and, with DROPOUTS, 57 ms stretches drop out, each faded over 3.5 ms; the same stretches go first and more join. DECAY sets the speed (127: about 10 s from new to fully aged; 8: about 45 minutes); DECAY 0 makes it new again. HISS adds noise on top. It works from live FX's clean copy, so turning live FX off brings the sample back. No LCD readout for the three values (no room). Source: `work/fzed/fx/dis1.asm`-`dis3.asm`.
- FZED: in capture, disintegration works on a held take in place, 64 words a main-loop pass, so each pass builds on the last; hiss is left out there (it would pile up); each new take starts new; a last part shorter than 64 words is left as it is.
- FZED: EXT EQ (module 2, sector 53): three-band EQ for Render with FZED 19 = 16-23. CC113 bass (about 300 Hz), CC114 mid, CC115 treble (about 3 kHz), CC116 output; 64 = unchanged, 0 removes the band, 127 about +12 dB.
- Room: capture's variables moved from the top of the capture overlay's window into LVBUF (free while capture runs), so CAPRE no longer copies them out and back (space audit item 3.2). NEW VOICE's voice search moved into tools overlay 3 (sector 47, beside COPY VOICE; audit item 3.3), so NEW VOICE now needs the FZED disk in the drive, as preset waves do; it also releases live FX before searching.
- Space afterwards: low area 6 bytes free, high 32, lv 5, xt 20, capture overlay 4, tools overlay 3 about 400. The program on disk is 37 KB (sectors 17-53).
- Emulator checks: every call of the disintegration stage matches a model of it word for word, in sweep and chase, at several ages, dropouts and hiss levels (`work/fzed/tests/dis41.py`); the age grows by exactly 4 x DECAY^2 per 4096 timer units; with every control 0 the stage changes nothing; live off restores the clean sample word for word. In capture (`capdis41.py`): every stage call over the take matches the model with no hiss and HISS kept as set, each chunk lands in the take, the place walks the take and goes round, nothing outside the take changes, a new take starts new, and with every CC sent while capturing no other code writes capture's variables. EXT EQ matches a model word for word at four settings (`ext41.py`). Start-up, every other emulator test (capture tests updated for the variables' new address), the preset waves and live FX output (430 cases) are unchanged; the one start-up byte that differs is a pointer to a message that moved.
- The Gills has the controls from Core 116 (FX page, FX EXT view: P2-P5 the module's controls, P6-P8 HISS, DECAY, DROPOUTS). Not yet in the editor.

## EXT Disk Modules And EXT NOISE (next)

- FZED: new FZED 19 (CC10 = 88, CC11 = 19, then CC10 = 89, CC11 = value) chooses an EXT disk module: 0-7 off, then blocks of 8 for modules 1-15 (module n is disk sector 51 + n). With a module chosen, Render (CC118) loads it, shows its name and runs it instead of the FX Type effect, on the edit voice and every chop slice. Live FX are unchanged. Choosing a module reads nothing from the disk.
- Modules are effects (rendered in chunks of up to 256 words) or tools (run once). Each records which FZED build it belongs to, and FZED refuses one from any other build (EXT: BAD MODULE). A missing module shows TOOLS NOT LOADED. Either way the sample is left alone. Format: `work/fzed/fx/ext.asm`.
- EXT NOISE (module 1, sector 52): adds noise; CC115 level, CC116 tone (127 white, lower darker); same noise on every render; peaks held at full scale.
- Space: the EXT code uses 177 resident bytes (low area 192 free, high 227, lv 18, xt 56). The program on disk is 36 KB (sectors 17-52).
- Emulator checks (`work/fzed/tests/ext41.py`): EXT NOISE gives exactly the words of a model of its code, including clipped peaks; level 0 leaves the sample unchanged; FZED 19 back to off renders the FX Type effect exactly as before; an empty module slot and a module from another build are refused with the sample untouched; a tool module runs once on the edit voice and renders nothing. Start-up, every other emulator test, the preset waves and live FX output (430 cases) are unchanged.
- Tested on the FZ-1 with Gills Core 114: EXT NOISE renders and changes with level and tone, FZED 19 off renders the FX Type effect again, and an empty module slot shows TOOLS NOT LOADED.
- The Gills has the control from Core 114 (FX page, turn the encoder for the FX EXT view). Not yet in the editor.

# v1.2 (19 November 2026)

Tested on a real FZ-1. Frees memory for the planned work (chop, capture re-strike, modules); behaviour unchanged.

## Room For New Work: Start-Up Overlay And Small Savings (v1.2)

- FZED: the code that runs only once, at start-up, now lives on the FZED disk in sector 51 instead of staying in memory. FZED loads it with the rest of the program, runs it once before the main loop, and the memory it used is free again for the live FX and the overlays. Moved unchanged: the start of `MAIN` and `MINIT`, `MXINIT`, `PINIT`, `SVINIT`, `FXINIT`, `FX5INIT`, `PBGET`, `CAPINIT` and the two start-up messages. If sector 51 is missing or wrong, start-up stops with LOAD ERR, as for the other program sectors.
- FZED: small savings with the same behaviour: 23 `add`/`sub` by 1 or 2 became `inc`/`dec` where nothing reads the carry afterwards (each place checked, including the routines' callers); one unused message removed (`S_VI`); trailing spaces removed from five messages that `NMSG` shows (it blanks the line first); three `call`/`ret` pairs became `jmp`, one `jmp` to a `ret` became `ret`, one `cmp dx,0` became `or dx,dx`.
- Space: low area 349 bytes free (was 0), high area 247 (was 2), lv 18 (was 13), xt 56 (was 0). The start-up overlay uses 627 of its sector's bytes. The program on disk is 35 KB (sectors 17-51); `mkimg.py` places sector 51, checks its signatures and marks it used. Audit and plan: `work/reviews/space_audit/SPACE_AUDIT.md`.
- Emulator checks: start-up on the old and new builds leaves FZED's variables and the FZ's RAM identical byte for byte, with the same ROM calls in the same order and the same LCD lines, for a voice in the edit buffer and for an empty one, and the first CCs afterwards act the same (`work/fzed/tests/startup41.py`). The FZ-call stack stayed above the start-up code. Every other emulator test gives the same output as the build before, the preset waves come out word for word as before (14 cases), and live FX sweep, chase and render output is identical in all 430 cases, for the small savings and again for the start-up overlay. Test changes: the emulator now also runs code in a loaded overlay sector when not in capture (start-up needs it), and `wave40.py --stack` compares the refusal message without its trailing spaces. Tested on the FZ-1: start-up with and without a voice loaded, FX, LFO, matrix, pattern, glide and NEW VOICE, a chop and a preset wave load, and leaving with ENTER and with ESC.

# v1.1 (16 November 2026)

Everything from here down to v1.0, tested on a real FZ-1. Live FX words-per-second readings from the measurement build are still to be taken; they are for the record, not a pass/fail test.

## MIDI Keeps Up With Fast Knob Sweeps (v1.1)

- FZED: a main-loop pass can now apply up to four CCs instead of one, from the MIDI review (`work/reviews/midi_capture/`, diff B1). With a live effect on, CCs no longer queue up behind the live FX: in the emulator, scaled to the FZ's measured speed, three knobs at 120 CCs a second all land with TapeHack on (worst wait 14 ms, was 705 ms) and 109 a second with Filter on (was 35).
- FZED: MIDI clock no longer waits behind queued CCs (diff B2). A clock byte behind 60 CCs is counted in the next pass instead of 61 passes later, so a clocked pattern stays even while you sweep.
- FZED: if FZED ever falls 200 or more bytes behind the FZ's 256-byte MIDI receive buffer, it now skips to the newest byte instead of letting the buffer wrap (diff C1). Nothing is misread; a burst too fast to follow drops about 65 CCs at once and the control jumps to its current value.
- With chop slices, a CC that copies its settings to every slice ends that pass's batch, so ESC, ENTER, the key check, the LFOs and the matrix keep today's timing (32 slices: at most about 145 ms between key checks; with four CCs it would have been about 575 ms). With slices the CC rate is limited by the copy to every slice either way.
- Checks (emulator): the same CCs, in the same order with the same values, and the same MIDI clock count as before on random streams (running status, realtime bytes inside messages, bursts, SysEx); start-up values unchanged and ESC still exits; the source voice and all 32 slices end with the same settings as before; live FX sweep, chase and render output identical in all 430 cases. Tested on the FZ-1: about 20 minutes of a MIDI sequence with polyphony and three CCs, across several live effects, with no glitches.
- Space: the low area is full (0 bytes free); the room came from tightening start-up writes, the key check and three paths in the MIDI parser (all checked above).

## XOver Fuzz No Longer Silences Quiet Material (v1.1)

- FZED: at the fuzz end of XOver Fuzz, the threshold is now the clip point instead of a gate. Below the threshold the signal rises in proportion to full fuzz level; above it, it is clipped at full fuzz level, as before. Before, everything quieter than the threshold came out as silence, so at middle and high thresholds most of a sample vanished (on an SU10 test sample at threshold 29%, 89% of the words were below it). The crossover end is unchanged (its dead zone is the effect), and CC116 still blends between the two. Live speed is unchanged: the curve is still one table.
- Emulator check: the curve FZED builds equals the new formula in every entry at eight threshold / blend settings, including threshold 0.
- Space: 26 bytes of the high area (2 left).
- Manual: the effects table explains the threshold at each end of XOver Fuzz, and says Tube2's Amount has most effect at lower Pad settings (higher Pad drives more of the signal into Tube2's output clamp). That is how Tube2 works, not a change.

## Linear Crush DeFreq Live; Tube2 Render Overflow Fixed (v1.1)

- FZED: Linear Crush's frequency reduction (DeFreq, CC114) now works live as well as on render. Live uses the decimator's block placement with the hold length render uses (from DeFreq and the voice's rate), and crushes each held word, so the live result is the render's word for word: emulator check at holds of 3, 12, 13 and 26 words, fully wet and mixed, at three voice rates. Cost per pass is about the same as before (fully wet 19,365 V50 clocks against 19,603 without the hold; mixed 31,367 against 29,411).
- FZED: Tube2's render no longer clicks at high Pad settings. A fast fall at high level overflowed the slew stage's 16 bits and flipped the word's sign (a full-scale click); it now saturates. On an SU10 test sample at Pad 100% / Amount 73% this changed 42 words; at Pad 74% / Amount 35% and 50% / 50% nothing changed. Live Tube2 is unchanged.
- How (space): the Tube2 slew stage is one routine (`TUPOST`, lv) shared by render and the live curve build; the DeFreq hold length is one routine (`FXFQ`) shared by render and live; the per-chunk setup Tube2 live no longer needed (`TUPREP`) is gone. Free: high area 28 bytes, lv 13.
- Emulator check: render gives the same words as before in all 150 cases except the one overflowing word in the Pad 110 / Amount 20 Tube2 case (fully wet and mixed); sweep and chase are unchanged in every case; live, render, live again on Tube2 at Pad 100/73 and 110/20 matches the fixed model word for word.
- The measurement build (`LVMEASURE=1`) no longer fits: the lv area has 13 bytes free.
- Manual: Linear Crush's frequency reduction is no longer listed as render-only.

## Tube2 Live Without The Slew Stage (v1.1)

- FZED: live Tube2 now leaves out the slew stage, the part that reacts to how fast the wave is moving. Render is unchanged and still runs it, the same way Linear Crush's frequency reduction is render-only. Live keeps the static curve together with the slew stage's effect at zero slew, its clamp and its gain, built into the curve table, so each live word is one table lookup (and the Wet/Dry mix). In the emulator a fully wet live pass drops from 108,810 to 29,841 clocks (3.6 times faster) and a mixed pass from 114,783 to 39,687. Measured on the FZ, Tube2 ran at about 2,700-2,800 words per second fully wet; it should now come out near TapeHack (about 9,500).
- The sound live: on an SU10 test sample the difference from the full render is 44-51 dB below the signal, a little less bite on bright, fast-moving material.
- How: the live curve has its own key (Tube2 + 32) while live runs, so a render (which turns live off first) builds the full curve and live builds its own on the next pass. The Tube2 entries in the fast-loop tables point to new loops that run FXLU when live is off. Space: 237 bytes of the lv area (116 left); the high area is unchanged.
- Emulator check: render gives the same words as before in all 150 cases; sweep and chase are unchanged in every mode except Tube2, whose live output matches a word-exact model of the new loop fully wet and at five Wet/Dry settings; live, then render, then live again gives the full render and the live curve each time.
- Manual: the effects table says the slew stage is render-only.

## Triangle Wave Starts At Zero (v1.1)

- FZED: the Triangle preset wave now starts a quarter cycle in, at zero going up, instead of at its lowest point. Starting at full level made a slight click at note-on. The wave's shape, level and loop are unchanged; only where the cycle starts moved. Checked on the FZ-1: no click.

## Live FX Chase Gets More Time (v1.1)

- FZED: live FX now give the work near the playing note more of the CPU. The chase (the 512 words just ahead of the playhead) runs every pass until it is 512 words ahead, then one pass goes to the sweep (the rest of the sample); at least one pass in eight always sweeps. Before, three passes in four chased and one swept, whatever the chase's lead. In the emulator a fast playhead gets 11-14% more chase chunks.
- The processed sound is the same in every mode except Karplus-Strong, whose live result depends on the order chunks are processed in by design.
- For testing: `LVMEASURE=1 sh build.sh` makes a measurement build that shows live words per second on line 3 (`LV nnnnnn W/S`), timed by the FZ's timer at the measured 3,240 interrupts per second.

## Faster Live FX (v1.1)

- FZED: live FX passes are shorter, from the live FX review's sets 1 and 2 (`work/reviews/live_fx/`): a faster read of each chunk into the live buffer, tighter inner loops, a one-multiply Wet/Dry mix, and fully wet loops for rectifier, decimator and echo / comb (in the space the wave overlay freed). The sound is unchanged: every mode and setting in the emulator comparison (sweep, chase and render) gives the same words as before.
- The faster read briefly changes a CPU segment register while interrupts can arrive (see the review's section on DS). Soak-tested on the FZ-1 with the MIDI test above: no glitches.

## Preset Waves From The FZED Disk (v1.1)

- FZED: the preset wave generator moved from resident memory into a disk overlay (sector 50), freeing about 495 bytes in the crowded lv code area for later work. The seven waves come out word for word as before, with the same messages and refusals (emulator check `work/fzed/tests/wave40.py`).
- Loading a wave now reads FZED's disk when the overlay isn't already in memory (after a render, capture, tool or buffer-using live effect): keep the FZED disk in the drive, or the FZ shows TOOLS NOT LOADED.
- Capture and bank mode are still refused with WAVE: REFUSED before the overlay loads. If the FZ's own calls ever push the stack into the overlay's end, the load is refused rather than run on damaged code.

## Loop Mode ORIGINAL Restores Loop Points (v1.1)

- FZED: Loop Mode ORIGINAL now also puts the voice's loop points back as they were when FZED took the voice (it already restored the loop times and the sustain / end loop). A preset wave's perfect loop comes back after Loop Start / End have moved it. Moving Loop Start / End afterwards works from the knob position as before. STRETCH OFF keeps the loop points you set before Stretch (with the voice's own loop times and sustain / end loop, as before); choose ORIGINAL after it for the voice's own points. Space: the three copies of the voice's loop table share one routine, which freed the bytes.
- Manual: leaving with ENTER (Keep Sound) while Stretch is on keeps the stretch loops but puts the start and end back (a Cut Lead-In start is not kept); Keep All Of Edit Voice or Keep All saves it as heard. The manual had said ENTER kept the moved start.

# v1.0

## Stretch Sustain At Names

- The Sustain At knob now names its positions the way FZED reads them: NO SUSTAIN, then HOLD SEGMENT 1 up to the last segment, and the choices follow Segments (9 positions at 8 segments). Before, the names came from a fixed three-way list, so at 8 segments the second and third positions said NO SUSTAIN while FZED held segments 1 and 2. The values sent were already right; only the names changed. Manual and Appendix A updated.

## README For Users

- FZED.zip's README is now for users: what's in the zip, how to put the FZED disk on the FZ (the .hfe on an HxC's SD card, or the .img written to a 3.5" HD floppy) and how to connect the editor. The developer notes moved to DEVELOPER.md, which stays in the repository.

## Manual: What Changes Live

- Section 1 now says which kinds of control change sounding notes and which apply from the next note.
- New Appendix B lists every control by page as live, next note or command, from FZED's code and hardware tests (LFO 1 confirmed live on the FZ).

## Output Lock

- Opening a preset (Open), a settings file or a USER_FZ.BIN bank no longer locks output: none of them sends anything, and the next control you move goes to the FZ as usual. Use a preset's Send to put the whole preset on the FZ.
- Output still locks when the MIDI set-up changes (IN, OUT or channel changed, a device added or removed) or a send fails.
- Moving a control while output is locked now flashes the Output locked button and says "Output is locked · press Output locked to send" (or asks you to connect MIDI and choose OUT).

## Loop And Play Mode On The FZ Screen

- FZED now names the loop mode (CC86: ONE-SHOT, ORIGINAL, LOOP) and the play mode (CC70: ORIGINAL, REVERSE, CUE) on line 3, instead of only echoing the value; the editor's FZ SCREEN shows the same.
- To make room, FZED blanks line 3 with a full-width blank before every message, so its messages no longer carry trailing spaces. (The first build of this blanked from the message's end by passing a column to the ROM text routine; that argument is really the inverse-video attribute, so the FZ drew black squares. Fixed.) Messages that were shorter than the line (CAPTURE OFF, FADE, NOT ARMED and others) no longer leave old characters behind.
- Checked in the emulator against the released FZED: of 2,082 screen outputs, all are unchanged or only lose leftover characters, apart from the new names; every Loop / Play and Chop control changes the same voice settings as before. Needs a hardware test.

## File Names

- Disk images drop the size suffix: `FZ1_FZED.img` and `A FZ1_FZED.hfe` (were `_33S`, the program's 33 disk sectors). Later versions keep plain names.

## FZED Checkpoint

- The optional software is now called **FZED** on the FZ (title line and disk name) and on the editor's FZ SCREEN. The code is FZED40N's: only the name bytes differ (the title is padded, so no address moves); the emulator boots it showing FZED.
- Disk images: `FZ1_FZED_33S.img` and `A FZ1_FZED_33S.hfe` (the HFE converts back to the same image). Source and build: `work/fzed/` (`fzed.asm`, `fx/`, `build.sh`, `mkimg.py`), the starting point for later versions; emulator checks in `work/fzed/tests/`.
- The FZED40N and PERF40N images are no longer in the repository's outputs (they stay in its history and on the Mac).

## Inputs For FZED Users

- INPUT VALUES: **Plain 0-127** is the default. **FZED** is renamed **FZED messages (as sent)**: for anything that already sends what FZED receives (Appendix A), such as a sequencer replaying the editor's output. **Remote SL** is offered only when the editor is opened as `FZED.html?remotesl` (and stays offered once chosen).
- IN: new **All inputs** choice, so several controllers can be used at once; learned controls keep their own input and channel. The input named like OUT is left out to avoid feedback.
- FZED.zip leaves out the ReMOTE SL templates and notes (they stay in the repository). New check `test_fakedom/inputs.cjs`.

## ReMOTE SL: Chop Count Stuck At 4

- The SL templates sent each control to USB 1 and MIDI OUT 1. Wherever that raw NRPN reached the FZ, its CC99 (NRPN MSB 0-7) set FZED's chop count to 4 and its CC98 (NRPN LSB) acted as CHOP MAKE PLAY, right before FZED's own translated MAKE SLICES: CHOP 04/04 OK whatever the count (reproduced in the emulator). The controls now go to USB 1 only. Reload FZED_SL_1_SOUND.syx, FZED_SL_2_MOD.syx and FZED_SL_3_SAMPLE.syx.

## Three-Way Check: Manual, Editor, FZED40N

- Manual: new Appendix A, every MIDI message by menu page in the editor's order (CCn, Pn = CC10/CC11, FZED k = CC10 88/89), with the value ranges FZED receives. Built from the editor by `make_cc_appendix.py`.
- Every editor control was sent to FZED40N in the emulator (`work/perf39c/tests/RXCHECK.md`): all reach the setting they name, and every step of a stepped control is a different setting.
- Fixed: AMP+FLT RELEASE (Capture) sent CC81 = 0 with CC85 = value, so it zeroed the amp release; it now sends the value on both.
- Fixed: the FX Filter's TYPE control (CC94: low, band or high-pass) was missing from the FX page. Its CUTOFF and RESONANCE now show 000-127 instead of the tape dB scale.
- FZ SCREEN now draws what FZED40N draws, checked against the emulator's LCD: the C=ccc vvv / P=ppp vvv echo is on line 4 (line 3 keeps FZED's last message); FX values, capture and chord settings show FZED's own text (MIX 050%, INPUT x02.9, RING 0021.3HZ, C0010 x4 +00 F, 5+8  SAM 0000MS, FADE 0050MS) with no echo, as FZED does. CC98 shows > PLAY SLICES / > PLAY VOICE on line 3 (the editor's note) with FZED's echo on line 4.
- Manual: preset waves are Off and seven waves on CC111 0-63 (the list of 16 was wrong); Load sends CC9 = 0 then 127; Chop / Pattern lists its DCF Cutoff; FZ SCREEN description updated; a leftover controller page reference removed.

## Manual For FZED Users

- The manual covers FZED (the optional software and this editor) only: no Gills or ReMOTE SL sections or references, and the optional software is called FZED throughout (EXIT FZED, not EXIT PERF). 25 sections.
- Editor wording: the bank messages no longer mention the Gills SD card.

## FZED40N

- The optional software now shows FZED40N (title line and the name on disk) instead of PERF40N; the code is otherwise PERF40N unchanged. FZ SCREEN shows FZED40N on line 1.

## Expected FZ Screen

- FZ SCREEN: CHOP MAKE PLAY shows PERF's text (CHOPPING... or the C=098 echo) and, on line 5, which it is: > CREATE SLICES, > PLAY SLICES or > PLAY VOICE.
- ReMOTE SL SAMPLE template: ST SUS steps through 9 settings (none and hold segments 1-8; the extra presses repeat when there are fewer segments). SLICE moves to a pot (spans 4-32 slices); CAP REL becomes an 8-step button. Reload FZED_SL_3_SAMPLE.syx.

- FZ SCREEN follows every change made in the editor (mouse, keys), with or without MIDI input and with output locked.
- New check `test_fakedom/fzscreen.cjs`.

- FZ SCREEN shows BANK ADD / CLEAR as PERF does: VOICE ADDED, CHnn CLEARED.

- CREATE SLICES now sends the re-arm (CC98 = 0) and then CC98 = 127 150 ms later, from the editor, the SL and learned controls, so PERF has finished going back to the voice before it chops.

- New **FZ SCREEN** beside each page title: a 16 x 8 copy of the FZ's screen showing what PERF40N should display for each message FZED sends or receives from the controller (PERF's message line, the C= / P= echo, the record lines and state such as ARMED). Worked out from the messages, not read back; it follows the controller even when FZED is not forwarding (FOLLOW = Display only).
- MIDI monitor shows outgoing (OUT) messages as well as incoming.

## ReMOTE SL Fix

- New **MIDI monitor** (left panel): open it to see every message from the input port (IN) and every message FZED sends to the FZ (OUT), with Copy.
- Channel 16 CC100 / CC101 (RPN select or null) are no longer passed to the FZ as DELETE UNUSED / NORMALISE; the SL's FX DEL and FX NORM buttons now send NRPN 7/100 and 7/101.

- Fixed: buttons and knobs that send NRPN (chop mode, slice count, pattern, slice, stretch, grain, matrix, controllers, FX P2-P5 and more) did nothing. The SL sends the templates on channel 1, not 16, so FZED passed CC99 / CC98 / CC6 straight to the FZ. With INPUT VALUES = Remote SL, FZED now reads every CC from the SL's port, on any channel (CC99, CC98, then the value on CC6, as captured from the SL).

## Novation ReMOTE SL

- Three linked ReMOTE SL (MkI) templates, FZED 1 SOUND, 2 MOD and 3 SAMPLE (`FZED_SL_*.syx`), with PERF names on the SL's screens. Direct PERF CCs go out as themselves; parameters and PERF controls go as NRPN and FZED turns them into CC10 / CC11 and 88 / 89. Stepped settings are STEP buttons; selections (controller source, matrix route, current effect's parameters) are picked on the SL.
- New INPUT VALUES choice **Remote SL**: reads the templates' messages and forwards them on the FZ channel.
- Manual: new section 22, Novation ReMOTE SL (27 sections). `FZED_REMOTE_SL.md` has setup and the full layout.
- New check `test_fakedom/remotesl.cjs` (15 checks).

## Gills Core 110 Layout

- Profile regenerated from Gills Core 110, which lays the FZ pages out by function on its two rows of five. The editor's rows now match the pots: top row P1-P5, bottom row P6-P10.
- Moved pots: Filter / Keys, Envelope stages, LFO 1, LFO 2 (rate, shape, delay, fade-in, mode, as LFO 1), Key / Velocity, Controllers, Play / Loop, Record. ADSR, Matrix, Stretch, Chop / Pattern, FX, Slices, Capture and Bank builder unchanged.
- MIDI Learn assignments saved by earlier versions follow their control to its new position.
- Manual: Capture 2 Release is P5 (was listed as P8).

## Knobs, Switches and Preset Building

- New FZ panel look: matte black panel, backlit aquamarine LCD readouts with navy dot text and title bars (5x7 dot font, built in, works offline), FZED title with a block white FZ and outlined ED, light-blue cursor-key primary buttons, red LEDs for the active page, toggles and switches, fader-style sliders, black knurled pots.
- Pages are laid out by function, not by the Gills' pots per page: each page has labelled groups in balanced rows (for example Filter / Speed above Keys: original, lowest, highest).
- Stepped controls are now pots (drag, wheel, arrow keys, Page Up/Down, Home/End); two-choice settings are switches.
- User presets: Save as preset (name, slot, this page / pattern only / whole voice), Rename, Delete, Download USER_FZ.BIN, New empty bank, Bundled bank. The bank is kept in the browser until downloaded.
- Each editing page has a Presets bar with its page presets (Open, Send, Save as preset).
- 21 new bundled presets: ST TIMESTRCH, ST REVERSE, ST SHUFFLE, ST STUTTER, ST SLOWDOWN, ST FREEZE, ST PINGPONG; PT 8THS GATE, PT TRANCE, PT GALLOPFLT, PT RAMPPITCH, PT BROKEN; FX TAPE SOFT, FX TAPEDRIVE, FX FOLD, FX TUBE, FX RING LOW, FX KS PLUCK; LF VIBRATO, LF TREMOLO, LF WOBBLE.
- Stretch settings are saved in the slot's spare bytes; Gills Core 109 replays them.
- New check `test_fakedom/presets40.cjs` (21 checks); pages40 now 23 checks.

## PERF40N / Core108 Editor Update

- Profile regenerated from Gills Core 108 for PERF40N: 400 controls, each with its held steps where it has distinct steps.
- New pages: **Stretch**, **Slices** and **Bank builder** (with the build sequence). Filter / Keys no longer carries the bank controls.
- New PERF commands: VOICE SELECT, NEW VOICE, COPY VOICE, EXIT PERF (discard / keep sound / keep all of edit voice / keep all), CHOP INTO own / target bank, FREEZE CHOP.
- Capture On now sends PERF control 7 (parameter 88 = 7, 89 = 127), as PERF40K requires; Capture Off is CC108 0.
- Follow decodes PERF's multiplexed controls (parameter 88 chooses, 89 sets): stretch, voice pick, per slice, capture on.
- Stepped controls (keys, lists, stretch times, order, skew, slice keys) are lists of exactly the Gills steps; SUSTAIN AT follows the segment count and SLICE the slice count.
- Gills-only controls are left out: GO TO page, MIDI OUT, bank latch, FZ MIDI channel confirm.
- Manual: new sections Stretch, Slices and Bank Builder (26 sections), Record Auto / Capture On, Exit PERF, one-shot, held steps. Rendered with the Python fallback (`render_manual.py`); the marked package wasn't reachable.
- New check `test_fakedom/pages40.cjs` (20 checks, three passes); the 13 input-value and 31 follow checks still pass.

## Input Values and CC10/CC11 Fixes

- Added **INPUT VALUES**: FZED (the controller sends FZED values and CC10/CC11 pairs) or Plain 0-127 (any controller; values are scaled to each setting).
- Fixed: a learned FZED CC with compressed values (LFO 1 waveform, key range, sustain/end steps) was read as 0-127, so the LFO 1 waveform stayed on SIN. FZED values now land on the right setting.
- Fixed: a plain 0-127 CC50 in Follow and forward was passed raw to the FZ (an invalid waveform value) and displayed as RND above 5. It is now scaled and sent as the FZED value.
- Fixed: MIDI Learn could bind CC10 from a controller that sends a parameter pair, which then hijacked every CC10/CC11 pair. With FZED input values, Learn now ignores CC10/CC11 (and cancels), and stale CC10/CC11 learns are ignored.
- Fixed: a bare CC11 after one CC10 was ignored; it now keeps editing the selected parameter, as FZED does.
- Plain 0-127 controllers can learn one CC onto any indexed parameter (for example LFO2 destination 2); the editor sends the CC10/CC11 pair or macro FZED expects.
- Notes / bend thru no longer forwards CC11, which FZED reads as a parameter value.
- New checks run the editor with a small DOM stand-in (no jsdom available): 13 input-value checks and the 27 existing follow checks, three passes each.

## Follow Mode and Current Controls

- Added Off, Display only, and Follow and forward input modes. Display-only changes never echo to MIDI; forward mode sends each original incoming CC message exactly once and requires enabled output.
- Follow resolves ordinary CCs on any page, routes context-sensitive FX and Capture controls from current editor state, and decodes indexed CC10/CC11 writes for voice parameters, envelope steps, controllers and matrix values.
- Added optional page following, enabled by default and rate-limited to one page change per 300 ms. MIDI Learn keeps priority on the visible page.
- Regenerated the editor profile and metadata from Gills Core80, including its current parameter/helper mappings, Capture RELEASE and Chop/Pattern assignments.
- Added a default-off, confirmation-gated MIDI Actions switch and per-command MIDI Learn. Learned commands trigger on a rising edge only; each selectable action command is learned independently.
- A single learned CC mapped to an indexed parameter now emits the target CC10/CC11 pair in Follow and forward mode without forwarding the source CC too.
- Added regression checks for full 0-127 key-range input, LFO1 waveform following, single-CC indexed mapping, and opt-in record commands.
- Added automated tests for display-only, exactly-once forwarding, indexed values, contextual CCs, learned-control priority and page-follow behavior.
- Current profile details carried forward: RELEASE offers TOGETHER / TOP FIRST; CC110 has five recording-filter bands; FX unused pots are omitted and context labels follow the selected effect; CC71 is TAPE SPEED; Core80 moves Chop/Pattern to P6-P8 and RELEASE to Capture 2 P5. The Gills-only MIDI OUT selector is not presented as an FZED control.

## PERF39A / Core77 Editor Update

- Rebuilt the editor profile from Core77 and aligned it with PERF39A.
- Kept the five CC110 filter/cutoff bands on Record only; Capture omits Norm Filter.
- Added the current Capture RELEASE (CC41) with the two modes implemented by PERF39A: TOGETHER and TOP FIRST.
- Updated the manual for persistent CC110 choice, ascending strums, widened capture key range, octave-rounded PASSES holds and fairer capture length/rate matrix updates.
- User-facing manual now describes only the available Release choices, without implementation-history notes.

## Record-Only Norm Filter

- The browser presents CC110 on Record only. Its selected recording filter remains in effect during Capture, without duplicating the control on the Capture page.

## Norm Filter Documentation Verification

- Confirmed from recording ROM bytes that 36 kHz bypasses the switchable input anti-aliasing filter, while both 18 and 9 kHz enable it. The service manual's NORM table independently groups 18/9 apart from 36.
- Documented the earlier binary's CC110 on/off behaviour and its lack of cutoff control or persistent capture override. This description is superseded by PERF39A's five-band CC110 control.
- Three isolated bytecode passes, 96 state/rate/switch cases each, passed. These do not measure analogue response or constitute a hardware recording test.

## Browser Capture Consolidation

- One browser Capture page combines thirteen recording/hold/chord/transition controls, without tabs. Pattern controls and Delete Unused/Normalise remain only on Chop/Pattern. The hardware controller's encoder views and the optional-software binary are unchanged.
- Preserved existing capture parameter and Learn identities. Learn assignments are exclusive across the combined page, and a legacy duplicate incoming mapping can no longer trigger two capture parameters at once.
- Manual explicitly warns that Live FX may not work above 9 kHz, short samples may still work at higher rates, and Render is more reliable but destructive.

- Renamed the editor FZED; retained existing version-38X settings-file compatibility and the 26-preset USER_FZ.BIN.
- Browser and Gills: Record, Capture (1/2), Chop/Pattern, FX, User. Gills uses the encoder to select Capture 1/2.
- Matrix view order: Source, Destination, Amount. Parameter IDs and values are unchanged.
- Gills: expanded physical page count and selection storage, distinguished ordinary/capture aliases with explicit view context, updated OLED titles and entry-cache invalidation. New SRAM3 marker: 4753F047h.
- Browser: separate Capture-view MIDI Learn handling and unlearning; grouped navigation never starts capture.
- Added the FZED user manual as HTML and Markdown, covering all menu groups and important state/processing limitations.

Historical verification: three host-compiled Core71 menu passes and three editor DOM/MIDI passes. Those checks covered the previous Core71/PERF38X revision only.

Limits: no full revised target-firmware build or hardware test; browser screenshots blocked by the macOS Chromium Mach bootstrap restriction. Host/DOM checks are not substitutes for those tests. The FZ optional-program source and disk remain unchanged.
# PERF39C / Core81 bank builder

- Add This Voice now adds the currently edited voice to the selected/available bank for the incoming MIDI channel. Clearing removes only that channel's entry.
- Selecting a bank also selects the add target; without an explicit target, FZED uses the existing PERF BANK or names the first empty bank.
- Adding leaves the program in voice-edit mode rather than starting bank playback.
- CC16 remains BANK VOICE for preset-wave writes. No new voice-selection action was added.
- PERF39C and Core81 have not been tested on hardware.

## PERF39C Seven Waves / New Voice

- PERF39C retains the seven original preset waveforms and uses CC16 for NEW VOICE.
- NEW VOICE selects the first empty voice after a low-value re-arm; it is refused during recording/capture and inactive in bank-play mode.
- Core82 labels the CC16 action and limits preset-wave selection to OFF plus the seven retained waveforms.
- The browser editor confirms NEW VOICE and sends the re-arm edge before the trigger. Its manual now lists the available waveform set.
- The voice-selection fields are grounded in the FZ ROM Voice Edit path at 0x787B-0x7892; hardware testing is still required.

