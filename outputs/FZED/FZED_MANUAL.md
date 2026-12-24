# FZED
## User Manual

FZED optional software for Casio FZ hardware, operated through the FZED browser editor.

## 1. What FZED Is

FZED is optional software that runs on the Casio FZ and turns it into a more immediate, MIDI-controlled sampling instrument. The FZED browser editor sends parameter changes to FZED over MIDI. The FZ supplies the sample memory, sound generators, filters, envelopes, converters and audio outputs.

The FZED optional software combines voice editing with performance tools: MIDI-controlled envelopes and loop windows, two LFO systems, a modulation matrix, sample-processing effects, slicing, rhythmic patterns, and an alternating record/play capture engine. It is not a replacement operating system, a plug-in hosted by the browser, or a new audio engine running on the computer. The FZED browser editor controls the hardware; it does not produce the FZ's audio.

A stored voice is a sound definition. An active generator is one of the FZ's eight simultaneous playback resources. Editing a voice, changing a running generator and processing sample memory are different operations: they need not become audible at the same moment. Some changes affect held notes; others depend on a new note, a new capture, the voice's configuration or a render. As a rule, the filter, envelopes, loop points, tape speed, LFO 2, the mod matrix and patterns change notes that are already sounding, while key ranges, play and loop mode, sample start, velocity and key-follow settings, and stretch apply from the next note you play. Appendix B lists every control.

This manual describes the FZED optional software and the FZED browser editor, not a claim that every combination has been proved on hardware. The browser editor's controls and MIDI output have automated tests; visual browser checks and hardware testing remain necessary. Use a known-working voice and verify each new sound path on the FZ.

## 2. Getting Started

1. Back up your samples and voices. Processing, recording, deleting unused data, slicing and rendering wavetables can change memory.
2. Load a working sample/voice and verify it from the FZ keyboard in the normal operating system.
3. Load and execute the FZED optional software on the FZ. Entering optional software cuts existing audio; do not rely on holding a note while entering it.
4. Choose the startup option on the FZ: retain the loaded voice's settings, or initialise them. Retain is the usual choice for an already prepared sound. When there is no usable voice, the program follows its no-voice/init path.
5. Open the FZED browser editor and select the MIDI output connected to the FZ and the correct MIDI channel.
6. Enable browser output explicitly, then test one control, such as cutoff, while playing a note. The browser starts locked and never sends a patch automatically. While output is locked, moving a control makes the **Output locked** button flash: press it to start sending.

### Connecting The Browser Editor

Use a MIDI interface whose output reaches the FZ's MIDI input. If you want to play from an external MIDI keyboard through the browser editor, select that keyboard as the input and enable Notes / bend thru. Alternatively, audition with the browser editor's keyboard or the FZ keyboard.

Use a browser with Web MIDI support, such as Chrome or Edge. Grant MIDI access when requested. If opening the HTML file does not provide MIDI access, open the editor through localhost. Avoid sending the same notes through two parallel MIDI routes.

### Getting A Voice From The FZ (RH33)

**Get voice from FZ** (sidebar) copies the FZ's edit voice into the editor over MIDI, and saves it as a **WAV** (the sample from its start to its end, at its own rate) or an **FZED voice file** (`.fzedv`: the voice's settings and its whole memory area, for loading back later). It needs a second MIDI cable: the FZ's MIDI OUT to the editor's chosen input, as well as the editor's output to the FZ. The first time, the browser asks to allow System Exclusive messages: allow it. (RH38d: Connect MIDI a second time only refreshes the port lists; the editor keeps a single MIDI connection, and a message heard twice counts once.)

The button sends **FZED 45 MIDI SEND**; the FZ shows MIDI SEND... and then MIDI SEND: DONE. It sends FZED's own System Exclusive: 7 data bytes in every 8 MIDI bytes and no reply to wait for, about 2,400 bytes a second, nearly twice the FZ's own MIDI dump (a 1-second 36 kHz sample takes about 30 seconds; at 9 kHz, under 8). It runs in the background, so the FZ keeps playing while it sends. STATUS OUT waits until it is done; notes from the FZ's own keyboard still go out, between the messages. Not while recording is armed or running. Pressing it again (FZED 45 below 64, then 120-127) while it sends cancels it. Every message is numbered and checksummed: if one goes missing or is damaged, the editor saves nothing and says so; try again, with nothing else sending on that MIDI cable. RH41: MIDI SEND's start runs from an overlay, so live FX are turned off when it starts (as with the other tools), and in capture mode the FZ shows TOOLS NOT LOADED instead.

### Chop And Batch (RH38)

**Chop** (sample view): choose Transients (SENSITIVITY 1-100: higher finds more) or Even grid (SLICES), then **Find cuts**. The cuts show as dashed lines: Alt-click adds one, drag moves one, right-click removes one, double-click plays the slice under the pointer. **Slices to batch** puts each slice in the batch (named after the sound, 01, 02 ...).

**Batch to FZ** (sidebar) collects sounds to send together: **Add files**, **Add folder**, drop files or folders anywhere on the editor, or a chop's slices. Choose the RATE for all, the LAYOUT, the BANK NAME, and whether to **Normalise each** or **Strip silence**; the list shows each sound's length and keys, with play and remove buttons, and the total size and sending time. **Send all to FZ** sends them one after another as new voices; with **Make a bank** on, they are then laid out as a new bank, as CHOP lays out its slices:

- **One key each**: C2, C#2, D2 ...
- **Spread**: the keyboard shared out, each sound in the middle of its own range of keys.
- **Spread, looped**: the same, each sound looping.
- **Last wide, looped**: one key each, the last an octave either side and looping.

The bank is the first empty one on the FZ; a bank holds 64 places. If something stops the batch, what was not sent stays in the list.

### FZ Voices (RH37)

**Sequencer** (sidebar, RH44) opens the sequencer's settings (section 18). **Loop time** (sidebar, RH42) asks the FZ for FZED 48 LOOP TIME: its display shows the main loop's longest pass and the longest MIDI clock wait since the last look. **Rate convert** (RH43): pick a rate and press it; the FZ copies its edit voice into a new voice at that rate and shows the new voice's number. **Auto root** (RH43): the FZ finds the edit voice's pitch and sets its original key. **Loop crossfade** (RH43): pick an amount and press it; the FZ smooths the loop's join (A/B undoes it).

Names (RH43): a finished take is named `TAKE001 36K ` unless the voice already has a name of its own; CHOP's slices are named after their source and their number (`BREAKBEAT 03`).

**FZ voices** (sidebar) lists all 64 of the FZ's voices: name, play mode word, loops, memory area and size, play range, key range and centre, rate, and a state: holds a sound, counted as a voice but holding no memory, or empty. **Save as text** keeps the list. It sends FZED 46 VOICE TABLE and needs both MIDI cables.

RH40: the voices that hold a sound are listed with a tick box each (the full 64-slot table is folded below them). Tick some (or **Select all**), then:
- **Open in sample view**: the first one ticked, as Get voice does, and the view remembers which voice it came from.
- **Save selected**: one zip, FZED_voices.zip, with each voice as an FZED voice file (.fzedv) and a WAV, named by voice number and name.
- **Selected to Batch**: into the Batch list, to lay out as a bank and send back.
The editor asks for each voice in turn with FZED 47 SEND WHICH, then MIDI SEND, so the FZ's edit voice is not changed. This needs FZED RH40 or later on the FZ.

**Send as** (sample view, RH40): **New voice** adds the sound in the first empty voice, as before. For a voice that came from the FZ, **Replace Vnn** (chosen by default) puts the edited sound in that voice's place: it is sent as a new voice, then moved into Vnn, and the new voice's slot is emptied again. Banks that play Vnn play the new sound. If Vnn shares its wave memory with other voices (COPY VOICE or chops), they keep theirs. Needs FZED RH40; with an older FZED the sound stays as the new voice.

### The Sample View (RH36)

Every sound you open (**Open sound / Send to FZ**) and every voice you get from the FZ opens in the **sample view**; **Sample view** in the sidebar opens it again.

- **Play** plays from START, looping LOOP START to LOOP END when PLAY is Loop, at the key chosen in PLAY AT (as the FZ would play it there). **Stop** stops.
- **Loop play** (RH39): plays round the loop between the L markers at the PLAY AT key, from a second before the loop's end, even when PLAY is One-shot; drag the markers while it plays to find the join. Stop ends it. A voice sent back to the FZ always becomes a new voice (the first empty one); the original stays.
- **Number keys** (RH38c): on the computer, 1-8 play the white keys C to C of the keyboard's octave, 9 and 0 the D and E above; - and + (or =) move the octave. They play the FZ, or the sample while this view is open. With cuts, 1-0 play slices 1-10 and - / + step ten slices at a time.
- **Slices on keys** (RH38c): with cuts, the keyboard plays the slices where the FZ will have them after Batch, as SLICES ON KEYS sets (One key each from C2, Spread, Spread looped, Last wide looped); Slices to batch takes the same layout.
- **The keyboard** (RH38b): while the view is open, the editor's on-screen keys and a MIDI keyboard on its input play the sample, pitched from the root key, with velocity (the FZ is not played meanwhile). Whatever is playing follows every edit at once.
- **Markers**: drag S, E and the two L markers on the waveform (they snap to a rising zero crossing; hold Shift to place them freely), or type the word numbers. The mouse wheel zooms around the pointer, Shift-wheel scrolls, **Fit** shows it all. **Snap to zero** moves all four to the nearest crossings.
- **Root key**: found from the sound's pitch when it opens (**Find** looks again); a sound with no clear pitch, such as a drum, gets C4. Choose any key yourself.
- **Rate** converts the sound to 36, 18, 9 or 4.5 kHz (from the original file until you edit it). **Play**: Loop (the default) or One-shot. **Name**: 12 characters.
- **Normalise** (to 98 %), **Gain** (dB), **Reverse**, **Fade in** / **Fade out** and **Loop crossfade** (ms), **Crop to start-end**, **Strip silence** (below the dB level; a short tail and fade kept). **Undo** steps back and **Redo** forward (Ctrl / Cmd-Z, Shift-Ctrl / Cmd-Z), for edits and for the rate, Loop / One-shot, root key and cuts.
- **Send to FZ**, **Save WAV** (start to end), **Save FZED voice**.

A sound file goes with whole-keyboard span, the root key, Loop or One-shot, its start, end and loop; its envelopes, filter, LFO and the rest come from the FZ's edit voice (or the first voice that holds a sound). A voice that came from the FZ, or an FZED voice file, keeps all its own settings; only the points, loop on / off, root key, rate and name are the view's.

### Sending A Voice To The FZ (RH34)

**Send voice to FZ** (sidebar) puts a file into the FZ as a new voice, the first empty one, over the same two MIDI cables. Choose:

- an **FZED voice file** (`.fzedv`, from Get voice from FZ): it comes back exactly as it was, settings, start, end and loops included; or
- a **sound file** (WAV, AIFF, MP3, FLAC ... whatever your browser can open): it is mixed to mono and converted to the FZ rate you choose (36, 18, 9 or 4.5 kHz; 18 kHz is offered first). Its name becomes the voice's name (12 characters). Its other settings (envelopes, filter, play mode ...) are copied from the FZ's edit voice, or, if that is empty, from the first voice that holds a sound (RH35); start, end and every loop are set to the whole sample.

The FZ shows MIDI RECEIVE... and then MIDI RECEIVE: Vnn; the editor says which voice it became. It moves about 2,300 bytes a second (a 1-second 18 kHz sound takes about 16 seconds). Every message is checked and answered: a damaged or lost one is simply sent again. Live FX turn off while it receives. Not while recording; no memory or no empty voice is reported. Cancel in the editor leaves what arrived as an unfinished voice; the next send replaces it.

### Follow Controls From MIDI

**Follow** has three choices. **Off** keeps the existing MIDI Learn behavior. **Display only** follows incoming controls without sending those changes back to the FZ; use this when your controller already reaches the FZ directly. **Follow and forward** updates the editor and passes each incoming CC to the FZ once; use this when the controller reaches the computer but is not otherwise connected to the FZ. Output must be enabled for forwarding, and input and output must be separate MIDI ports.

**Input values** says what your controller sends. **Plain 0-127** (the default) suits any controller: each knob's full travel is spread across a control's settings, and in **Follow and forward** the editor sends the converted FZED message, including the CC10/CC11 pair an indexed parameter such as LFO 2 Destination 2 needs. Choose **FZED messages (as sent)** when the input already sends exactly what FZED receives, as listed in Appendix A: FZED's own values (for example 0-5 for the LFO 1 waveform) and CC10/CC11 parameter pairs. That fits a sequencer or DAW replaying what it recorded from the editor's output, or a controller set up with those numbers; the editor follows the messages and passes them on unchanged. With FZED messages, MIDI Learn ignores CC10/CC11 because Follow already tracks those controls; with Plain 0-127 they are ordinary CCs you can learn.

**IN** can be one MIDI input or **All inputs**, so several controllers can be used together. Learned controls remember the input and channel they were learned from. All inputs leaves out the input of the interface chosen as OUT, so the FZ's own messages are not fed back to it.

Follow listens on the selected MIDI channel and identifies controls across every page, including CC10/CC11 parameter pairs, envelope steps and matrix values. A CC10 message selects an FZ parameter ID; its following CC11 supplies that parameter's value, and later CC11 messages keep editing it until another CC10 arrives, as on the FZ. Follow keeps that pair's context separate by MIDI input and channel. Context-sensitive CCs follow the editor's current FX selection or Capture On/Off setting. **Follow pages** is on by default and switches to the relevant page, at most about once every 300 ms; turn it off to keep the current page visible while values continue updating in the background. Where FZED offers the same setting in two places, both update the one control in the editor.

## 3. Reading The Browser

The large value is a named or formatted value. The small numeric field is the raw **0-127** MIDI input value. These are not always identical: stage selectors become indexes 0-7 on MIDI, and key controls become note numbers.

Controls with distinct steps (lists, notes, semitones, stretch hold times) are stepped pots: drag up or down, use the mouse wheel or the arrow keys, one step at a time. Two-choice settings are switches. **FZ SCREEN** (beside the page title) shows what the FZ's own screen should show for every change: made in FZED with the mouse or keys (output enabled or not), or received from the controller (FOLLOW must not be Off): the lines are the FZ's own. Line 3 is FZED's message line (CHOP 08 SLICES, FX TAPEHACK, MIX 050%, the capture settings line C0010 x4 +00 F and so on). Line 4 is FZED's echo of the last message, C=ccc vvv for a controller or P=ppp vvv for a parameter; FZED leaves it out after the FX value, capture and chord messages. Lines 5-6 are the record settings and state. Lines starting with **>** (> PLAY SLICES, > PLAY VOICE) are the editor's own note of what CC98 asked for; the FZ shows only the echo for those. The screen is worked out from the messages, not read back from the FZ, so anything that depends on the FZ's contents is not shown: the voice name, whether a bank is empty, slice notes and results, stretch timing and the outcome of Render, Normalise or Delete Unused. Each page groups its controls by function (FILTER, KEYS, AMP, LOOP and so on). Related settings line up in columns, such as the amp settings above the filter ones. For stepped settings the editor sends the middle of each step, so a choice never lands on a border.

A dash means **no local value is known**. It does not mean zero or the FZ's default. There is no FZ voice-parameter readback. The editor remembers local values, not the actual current contents of the FZ.

| Browser control | Function |
| --- | --- |
| Connect MIDI / IN / OUT / CH | Grant MIDI access and select the source (one input or All inputs), destination and output channel |
| Output locked/enabled | Allow or stop outgoing parameter edits and audition notes |
| Follow | Off, display incoming controls without echo, or follow and forward incoming CCs once |
| Follow pages | Switch to the page of a followed control; values still update when this is off |
| Input values | Plain 0-127 values scaled for each control, or FZED messages (FZED values and CC10/CC11 pairs) passed through |
| Radio icon on a parameter | Learn an incoming CC for that control on the current view |
| MIDI actions | Separately confirm whether learned command CCs are allowed to run |
| Unlearn | Remove learned assignments from the current view |
| Send view | Confirm and send only stored, non-action values on the visible view |
| Save/Open settings | Export/import editor JSON; importing sends nothing and runs no actions |
| Notes / bend thru | Forward notes, bend, aftertouch and selected performance CCs to the selected output channel |
| Clock thru | Independently forward MIDI clock and transport messages |
| Keyboard / octave / velocity | Audition notes without automatic note triggering on startup |
| Panic | Release owned notes, turn sustain off, and send CC120 and CC123 |

MIDI Learn listens only on the chosen input. Parameter assignments operate on the visible page/view. Capture's recording and chord controls are all on the same page; assigning an incoming CC to a different capture control replaces its previous assignment on that page. Learning consumes its first assignment message without sending a parameter. A single learned CC can control an indexed FZ parameter: in **Follow and forward**, FZED sends the mapped CC10 parameter ID and CC11 value pair, and does not also forward the source CC. In **Display only**, the editor follows without sending anything.

Explicit command buttons also have their own MIDI Learn control next to each command choice. Learned commands are disabled by default. Turn on **MIDI actions** and confirm to allow learned command CCs; a rising value of 64 or higher triggers the chosen command once, and another trigger requires the CC to return below 64 first. This opt-in can start recording or change sample data, so keep Output locked until ready and turn MIDI actions off when finished. On-screen command buttons continue to ask for confirmation each time.

Changing a port or channel, or a MIDI device appearing or disappearing, locks output and releases notes and sustain at their original destination. ESC in the browser releases its notes and cancels Learn. It does not operate the FZ's physical ESC key. Avoid MIDI feedback and simultaneous indexed CC10/11 edits from two controllers on the same channel.

## 4. Menu Order

| Page | Name | Browser subviews |
| --- | --- | --- |
| 1 | Filter / Keys | One view |
| 2 | ADSR | One view |
| 3 | Envelope Stages | Stages 1-8 |
| 4 | LFO 1 | One view |
| 5 | LFO 2 | One view |
| 6 | Key / Velocity | One view |
| 7 | Controllers | Mod wheel / Foot / Aftertouch |
| 8 | Mod Matrix | Source / Destination / Amount |
| 9 | Play / Loop | One view |
| 10 | Stretch | One view |
| 11 | Record | One view |
| 12 | Capture | One page: recording, hold, chord and transition controls |
| 13 | Chop / Pattern | One view |
| 14 | Slices | One view |
| 15 | FX | Effect-dependent controls |
| 16 | Bank Builder | One view, with the build sequence |
| 17 | User Presets | Preset list |

Page navigation changes the controls you see, **not the FZ's recording/capture state**. In particular, selecting Capture does not start recording, and selecting Record does not leave capture.

## 5. Filter / Keys

| Function | What it does |
| --- | --- |
| DCF Cutoff | Sets the voice filter's cutoff. Use high values for an open starting point |
| DCQ Resonance | Sets the filter resonance/Q; high settings can make the sound much louder or more concentrated |
| Tape Speed (CC71) | Changes how fast the FZ reads the sample already stored in memory: 36K, 18K, 9K or 4.5K words per second. It changes the voice playback-rate setting only; the sample data is untouched. |
| Original Key | Sets the sample's reference/root key (named notes, C2 = 36) |
| Highest / Lowest Key | Set the playable range. The firmware keeps it within three octaves of the original key; the browser cannot read back any clamping |

Choosing a voice to edit, bank selection and bank adds are on **Bank Builder** (section 21). Play Mode is on Play / Loop.

**Tape Speed (CC71)** is playback speed, not recording quality. Each step down halves playback speed, so the sample plays one octave lower, lasts twice as long and sounds duller. Each step up doubles speed, raising it one octave and halving its duration. The four CC71 bands are 0-31 = 36K, 32-63 = 18K, 64-95 = 9K and 96-127 = 4.5K words per second. Changing Tape Speed does not rewrite or resample the stored audio.

## 6. ADSR

There is one simplified envelope for amplitude (DCA) and one for the filter (DCF).

| Function | Meaning |
| --- | --- |
| Attack | Time/rate control for reaching the initial peak after note-on |
| Decay | Time/rate control for moving from peak to sustain |
| Sustain Level | Level maintained while a note is held, subject to the voice's envelope state |
| Release | Time/rate control for moving towards the final level after note-off |
| Velocity > Amp Level | Signed sensitivity of amplitude level to note velocity |
| Velocity > Filter Level | Signed sensitivity of filter-envelope level to note velocity |

Lower time controls are faster and higher controls slower. Sustain is a level, not a duration. These controls arrange the underlying eight-stage envelope into a simpler shape; they are not an independent envelope layered over the stage editor. FZED's ADSR handling establishes sustain at stage 2 and end at stage 3.

The browser graph is a local schematic, not measured envelope timing or audio. Changing an envelope's sustain/end stages after setting ADSR can change how note release behaves. Do not send an ADSR view and a contradictory raw-stage view expecting both to coexist independently.

## 7. Envelope Stages

Choose stage 1-8, then edit its DCA rate/level and DCF rate/level. The other controls choose the sustain and end stages for each envelope.

| Function | Meaning |
| --- | --- |
| Amp Rate / Filter Rate | How quickly the envelope travels during this stage; FZED presents a time-oriented control, preserving the stored direction bit |
| Amp Level / Filter Level | Target level for that stage |
| Amp / Filter Sustain Step | Stage used as the held-note sustain point |
| Amp / Filter End Step | Stage at which that envelope ends |

Displayed stages 1-8 are transmitted as indexes 0-7. A stage rate sent through FZED is not a raw memory byte: the firmware preserves direction, reverses the control's rate encoding and prevents the zero-movement endpoint in this path. Do not infer that an arbitrary byte value zero in an old voice is a safe release.

For a dependable amplitude release, arrange a final target of zero and a reachable end stage after the sustain stage. Conflicting stage order, levels or direction can create sustained/looping behaviour even when MIDI note-offs arrive correctly. Changing a stage may require a fresh note to assess it reliably.

## 8. LFO 1

| Function | Meaning |
| --- | --- |
| Rate | Speed of the FZ's first LFO |
| Waveform | Sine, saw up, saw down, triangle, square or random |
| Pitch Depth | Amount applied to oscillator pitch |
| Amp Depth | Amount applied to amplitude |
| Filter Depth | Amount applied to DCF |
| Resonance Depth | Amount applied to resonance |
| Delay | Wait after note-on before the LFO envelope develops |
| Attack | LFO depth build-up control |

Controller assignments can add wheel, foot or aftertouch influence to these destinations. They are separate from setting a fixed LFO depth. Voices can carry different modulation behaviour: test with a known-working voice rather than assuming every imported sample has the same setup.

## 9. LFO 2

LFO 2 is FZED's additional modulation source. It can drive one direct destination and an additional matrix-based destination. Its **Warble** shape attempts to emulate tape warble.

| Function | Meaning |
| --- | --- |
| Rate / Division | Free-running rate, or a MIDI-clock division when Mode is set to MIDI Clock |
| Depth | Amount applied to the primary destination |
| Shape | Triangle, sine, saw up, saw down, square, random sample-and-hold, one-shot ramp or warble |
| Destination | Off, cutoff, pitch, LFO1 pitch depth, LFO1 amp depth, LFO1 filter depth, tremolo, or bend/Cue scrub |
| Mode | Free, free slow, note retrigger, retrigger slow, or MIDI clock. The slow modes run at a sixteenth of the speed, for drifts over many seconds (a cycle takes up to well over a minute) |
| Delay | Time after note-on before modulation starts |
| Fade-in | Time for the modulation to grow |
| Destination 2 | An additional destination implemented using matrix route 10 |
| Depth 2 | Signed amount for route 10 |

When Mode is set to Free, Note Retrigger or either Slow mode, Rate / Division sets the free-running speed. In MIDI Clock mode, it selects 4 bars, 2 bars, 1 bar, half, quarter, eighth or sixteenth. MIDI clock must actually reach the FZ. Enabling a clock label does not generate clock in the browser.

**Destination 2 reserves matrix route 10:** it sets that route's source to LFO 2 and changes its destination. Editing route 10 directly changes the same routing. It is not an eleventh matrix slot. The browser shares the local state between these controls.

### Disintegration on / off (RH32)

**FZED 44 DISINTEGRATE**: OFF 0-63 (the default when FZED starts), ON 64-127. HISS, DECAY, DROPOUTS and EVEN AGEING (FZED 20-23) keep their values either way; while it is off, live FX and capture leave the sound alone and it does not age. On the Gills (Core 150) it is P5 of the DISINTEGRATE view (FX page, third view); FX EXT P6-P9 no longer send disintegration.

### LFO 3 (RH29)

**LFO 3** is a second LFO 2 with its own settings: **FZED 39 RATE, 40 DEPTH, 41 SHAPE, 42 DESTINATION, 43 MODE** take the same values and do the same as CC89-93 (rate / division, depth, shape, destination, FREE / FREE SLOW / RETRIGGER / RETRIGGER SLOW / MIDI CLOCK). On the Gills (Core 149) it is a second view of the LFO 2 page: turn the encoder, and the pots are where LFO 2's are (P1 rate, P2 shape, P5 mode, P6 destination, P7 depth). There is one LFO 3 for FZED, on the voice being edited (in bank mode, the voice the CCs are editing); it has no delay or fade-in. It is also a matrix source: **14 LFO 3** and **15 LFO 3 UNIPOLAR** (before its depth, as LFO 2's), so it can reach any matrix destination; with its own destination OFF it runs for the matrix alone. Given the same destination as LFO 2, it only feeds the matrix (two LFOs writing one place would fight). Leaving FZED takes its effect off.

## 10. Key / Velocity

These controls change how a sound responds across the keyboard and to playing strength.

| Function | Meaning |
| --- | --- |
| Velocity > Resonance | Velocity influence on resonance |
| Amp Key Follow | Amplitude-envelope level change with key position |
| Amp Rate Scale | Amplitude-envelope speed change with key position |
| Filter Key Follow | Filter-envelope level change with key position |
| Filter Rate Scale | Filter-envelope speed change with key position |
| Velocity > Amp Level / Rate | Velocity influence on amplitude-envelope level/speed |
| Velocity > Filter Level / Rate | Velocity influence on filter-envelope level/speed |

The signed controls use raw 64 as neutral; below and above it request opposite directions. The FZED browser editor displays the FZ scaling, twice the offset from 64, rather than an unsigned 0-127 percentage. The raw-0 edge displays -128; that edge remains a known range caveat rather than a newly calibrated musical unit. Large sensitivities can make particular keys or velocities nearly silent. Use moderate values when checking for missed notes.

### Unison And Dual

**Unison** (FZED 35; on the Gills, Core 138, ENV STEPS P10, 15 steps) stacks the edit voice on several generators, so every note plays it more than once: **OFF**, **DUAL** (below), **DUAL SUB / 5TH / MIN7 / MAJ7 / OCT**, **2** (4 notes at once), **4** (2 notes), **4 SUB / 5TH / MIN7 / MAJ7 / OCT**, **MONO** (all 8 generators on one note). Over MIDI, the step is the value x 15 / 128 (OFF 0-8, DUAL 9-17 ... MONO 120-127).

**Intervals** move the second voice of DUAL, or the upper two layers of 4, by SUB (an octave down), 5TH (+7 semitones), MIN7 (+10), MAJ7 (+11) or OCT (+12), through the bank area's key centre, so neither voice is changed. 4 with an interval is a detuned pair on the note and a detuned pair on the interval. Notes far above a voice's original key are held at 36 semitones above it by the FZ. FZED copies the edit voice into empty voices (the copies share its sample memory, as COPY VOICE does), puts one area for each layer on this MIDI channel in the FZED bank, each on its own generators, and plays that bank. The FZ shows UNISON 2 / 4 / 8.

**Detune** (FZED 36, 0-127; Gills LFO 2 P8) spreads the copies' pitch: the outermost layer is up to about 50 cents from the edit voice (127 = 127/256 of a semitone), the others in between, half up and half down. Detune 0 is a plain stack, louder and fuller but not chorused.

The copies follow the edit voice: FZED copies the edit voice's settings into them in its main loop, so filter, envelope, loop and wavetable-window changes reach every layer and the layers scan a wavetable together. A table made in the edit voice while unison is on (RH25) moves the whole stack onto the table's keys, intervals kept. Only their pitch (plus Detune) and name differ. The copies are named as the edit voice; the last two characters of a copy's name hold its detune.

**Dual**: pick a voice with Voice Pick (do not select it), then set Unison to DUAL. The second layer is the picked voice instead of a copy, so two different voices play on every note (4 notes at once). The picked voice keeps its own settings and is not detuned or synced, so filter moves reach only the edit voice. With no voice picked, the FZ shows DUAL: NO PICK and nothing changes. Unison 2 never uses a picked voice.

**Level.** Every layer is turned down through its bank area's output level, which the FZ takes off the amp envelope's level: none for 2 and DUAL, 16 for 4, 20 for MONO (RH13), so a stack does not overload the FZ's output when the filter opens or the window moves. If a stack is still too loud, or too quiet on soft notes, Velocity > Amp Level changes it too.

**Glide in MONO.** Glide moves the FZ's pitch bend, which the FZ passes on to its generators one at a time, so with 8 layers on one note you can hear them slide one after another. UNISON 4, a faster glide or some Detune makes it less obvious.

**Off** removes the areas, empties the copies and goes back to voice mode on the edit voice. The edit voice and a dual voice are left as they were. Unison is refused in a bank of your own (UNISON:BANK ON) and while armed or recording (silently; a kept take does not count, RH27a); this channel's own area in the FZED bank, if it has one, is replaced. With fewer empty voices than layers, fewer layers are made. Save the copies as voices only if you want them; Unison Off empties them.

## 11. Controllers

Select Mod Wheel, Foot or Aftertouch. Each view provides the same seven destinations:

| Assignment | Effect |
| --- | --- |
| LFO Pitch / Amp / Filter / Resonance | Controller influence on LFO1 depth to that destination |
| Amp Offset | Controller influence on amplitude offset |
| Filter Offset | Controller influence on filter offset |
| Resonance Offset | Controller influence on resonance offset |

Mod wheel is CC1, foot is CC4, and aftertouch is MIDI pressure. Breath CC2 is also a modulation-matrix source. Do not confuse a controller-to-LFO assignment with changing the LFO's base depth.

The remaining controls are:

| Function | Meaning |
| --- | --- |
| Glide Time | Speed/time of FZED's mono pitch transition |
| Glide Mode | Off, legato (overlapping notes), or always |
| Voice INIT | Deliberately initialise the current voice's settings; this is not the User bank's INIT preset |

Glide uses the FZ bend path. FZED temporarily expands the bend range for it and scales the player's bend contribution. It is not independent polyphonic portamento, and it does not widen the pitch wheel's own range: use Bend Range for that.

**Bend Range** (FZED 25, 0-127) sets the FZ's pitch bend depth directly; 127 is about 16 semitones. It reaches capture too, so the pitch wheel can bend a held capture further. With glide on, it sets the depth glide gives back when glide goes off. On the Gills (Core 129) it is KEY VELOCITY P10. Voice INIT can replace useful voice settings; save first and use its confirmation.

## 12. Mod Matrix: Source, Destination, Amount

There are ten routes. In the FZED browser editor, select Source, then Destination, then Amount. Each view presents the same ten numbered routes: the control for route 1 always edits route 1, through route 10.

### Sources

| Source | Meaning |
| --- | --- |
| Off | Disable the route |
| Velocity | Note-on velocity |
| Aftertouch | MIDI pressure |
| Mod Wheel | CC1 |
| LFO 2 | Bipolar LFO2 signal |
| LFO 2 Unipolar | One-sided LFO2 signal |
| Random | Random modulation |
| Key | Played note/key position |
| Pitch Bend | Player's bend input |
| Breath / CC3 / Foot | CC2, CC3, CC4 respectively |
| Pattern | Rhythmic pattern signal |
| Pattern + | Pattern-derived positive/ramping signal |
| LFO 3 | Bipolar LFO 3 signal (RH29; value 112-119) |
| LFO 3 Unipolar | One-sided LFO 3 signal (RH29; 120-127) |

### Destinations

| Destination | What changes |
| --- | --- |
| Off | No destination |
| Cutoff / Resonance / Level / Pitch | Filter, Q, amplitude or pitch |
| LFO1 > Pitch / Amp / Filter | LFO1 depth to the named target |
| Sample Start | Sample start-position modulation |
| Loop Window | Position of the loop window |
| Loop Start / Capture Length | Loop start normally; capture duration while capture runs |
| Loop End / Capture Rate | Loop end normally; capture rate while capture runs |
| LFO2 Rate / Depth | Modulate the second LFO itself |
| FX Mix | Effect mix (RH28b: no longer the filter's resonance: the filter is render-only) |
| FX Parameter | Effect parameter (RH28b: no longer the filter's cutoff) |

**Destination order** (RH46c): the editor and the Gills step through the destinations as Off, Cutoff, Resonance, Level, Pitch, LFO1 > Pitch / Amp / Filter, Loop Window, LFO2 Rate, LFO2 Depth, FX Mix, FX Parameter, and last **Sample Start, Loop Start, Loop End**, so turning a destination control towards Loop Window or the FX no longer passes the ones that move a wavetable's start and loop. Each destination still has its own value (a destination sent from other gear: value / 8 in the order of the table above).

Turning a route's **destination** (LFO 2 Dest 2 is route 10) silences the route at once, so the destination it had goes back to its own value; the new one is taken about a quarter of a second after the control stops moving (RH44). Destinations passed on the way are not touched: turning to Loop Window no longer moves Sample Start.

Amount is signed, with raw 64 neutral. The display uses -64 to +63 as controller units, not semitones, milliseconds or a universal percentage. Several routes can influence a target, so begin with one route and small amounts. Avoid self-modulation or overlapping routes until the basic result is understood.

Capture length and rate are relatively slow destinations. Their updates now take turns: with LFO 2 moving both over one second, the earlier scheduler produced 49 length updates and 3 rate updates; the current scheduler produced 25 and 19. If three or more slow routes move together, a later route can still be kept waiting. Capture widens the voice key range before playing chord notes; the FZ still applies its own generator limits.

## 13. Play / Loop

| Function | Meaning |
| --- | --- |
| Sample Start / End | Requested sample playback bounds, scaled to the voice's available data |
| Loop Mode | One-shot, original voice behaviour, or loop; the FZ shows ONE-SHOT, ORIGINAL or LOOP. Original puts the voice's own loops back exactly as they were when FZED took the voice: loop points, loop times and the sustain / end loop, so a preset wave's perfect loop returns after Loop Start / End have moved it. One-shot stays one-shot when Sample End, Loop Start / End or the window move afterwards; those positions are remembered for Loop |
| Loop Start / End | Requested loop bounds |
| Loop Crossfade | The FZ sample crossfade setting, useful for changing loop/playback character; not the capture fade or an external audio crossfader |
| Window Position | Move the loop window while retaining its window relationship |
| Window Snap | Free movement, zero-cross snapping, whole frames, or frames glide. Whole frames jumps straight to the frame. Frames glide steps one frame at a time towards where the window is sent, at most one frame each cycle of the frame (at its original key), so a sweep from the knob, LFO 2, the matrix or a pattern plays every frame on the way and never skips one; it carries on until it gets there. EXT WAVETABLE sets frames glide The mod matrix moves the window as often as its value changes (about every 1.2 ms; RH10), not in the 15 ms turns the other slow destinations share, so glide follows a fast LFO closely; glide itself still moves at most one frame per cycle of the frame, so shorter frames (327 or 164 words) sweep faster and 64 frames make smaller steps. |
| Play Mode | Original, Reverse or Cue; the FZ shows ORIGINAL, REVERSE or CUE. Cue enables the bend/Cue sample-position scrub path; it is not an extra sample slot |

These position controls are not absolute sample-number entry or a waveform editor with point readback. Firmware may constrain the result, and sample/loop validity matters. Zero-cross snapping can reduce discontinuities but cannot guarantee an inaudible edit in every sample. Capture guards refuse loop-window position/snap changes during capture.

**Preset waves (removed in RH16).** The seven single cycles (saw, square, pulse 25% and 12%, triangle, sine, double sine) are now made as wavetables: MORPH gives sine, triangle, saw and square along its frames (Window Position picks one), PWM the pulses, ADDITIVE the sine and, with harmonics 1 and 2 (or PANEL), the double sine. CC111 and CC9 do nothing now.

**Window moves without a click (RH16-RH18).** A step down (the window moving to an earlier frame or place) is made in two: first the loop's new start with its old end, so every playing note plays on to the old end and wraps into the lower frame without a jump; then, as soon as no playing note is in the part being dropped (FZED asks the FZ's sound chip where each note is), the new end. Both steps are sent to the playing notes as they happen (RH17: RH16 sent only the second), the second to each note on its own as soon as it has jumped into the new frame (RH18), so chords and high notes step cleanly too. That takes at most a cycle (never more than about 40 ms). A step up needs nothing: the notes play on into it. Every MORPH frame now starts at 0, as the other types do (BYTEBEAT and CHAOS start at nearly the same value in every frame), so a step one way or the other no longer jumps in level either.

## 14. Stretch

Stretch cuts the voice's play range (start to end) into 2-8 back-to-back segments and gives each one of the FZ's loops. Each loop holds for its loop time, then the note moves on to the next; the last segment is the end loop. Nothing is copied or recorded, so it uses no memory. Loop changes are heard from the next note.

| Function | Meaning |
| --- | --- |
| Segments | 2-8 segments |
| Stretch (Time) | How long each segment holds: 32 steps from 0.02 s to 19.5 s (about 19.8 ms per loop-time step, the same on every key) |
| Grain | The length of each segment's loop, as a share of the segment. Each hold also includes roughly one and a half passes of the grain, which follow the key played |
| Crossfade | The loops' crossfade |
| Snap | Loop points at the nearest zero crossing |
| Sustain At | The segment that holds while the key is down. The choices follow Segments: the lowest position is NO SUSTAIN, then HOLD SEGMENT 1 up to the last segment (9 positions at 8 segments, 3 at 2) |
| Next / Lead-In | TRACE: after a loop's time, play on through the material to the next loop. SKIP: jump straight to it. A loop earlier in the sample is always a jump. JOIN: the loops sit back to back, each starting where the last one ends (Grain apart, not a segment apart), so the sound moves on without gaps or jumps; it then plays on as TRACE. The 8 loops cover only the first N x Grain of the play range, and **Sample Start sets where they begin**: moving it builds the joined loops again from there (from the disk, so set it, then play; matrix and LFO moves of Sample Start don't rebuild them). Grain stays a share of the segment, so a later Sample Start (a shorter range) gives slightly shorter grains. On a wavetable, JOIN plays frames 1 to N in a row: the same as now on an 8-frame table, only the first 8 frames on bigger ones (TRACE, which WAVETABLE sets, sweeps them all). CUT LEAD-IN: start the note at the first loop instead of the sample start |
| Order | Forward, Reverse, There + Back (for example 1 3 5 7 8 6 4 2) or Shuffle 1-8 (each one a fixed order) |
| Skew | Even in the middle. Below: earlier segments hold longer and later ones shorter (speeding up); above: the reverse |
| Stretch On/Off | On builds the loops. Off puts the loops back as they were before Stretch: your loop points as you last set them, with the voice's own loop times and sustain / end loop (and its start, if Cut Lead-In moved it). Loop Mode Original then gives the voice's own loop points |

With Cut Lead-In and Reverse or Shuffle, the voice's start point moves to the first loop. The software keeps your own start point and works the segments out from it; it is put back by Play, Forward or Stretch Off. If you move the start yourself meanwhile, that becomes the new start. Leaving with ENTER (Keep Sound) while Stretch is on keeps the stretch loops, but puts the voice's own start and end back, so after Cut Lead-In the saved voice plays the lead-in before the loops. To save it exactly as heard, leave with Keep All Of Edit Voice or Keep All.

## 15. Record

Record contains ordinary recording controls. The next page, Capture, contains the alternating record/play engine.

| Function | Meaning |
| --- | --- |
| Record Rate (CC102) | Selects the rate/quality at which new audio is recorded: 36K, 18K, 9K or 4.5K |
| Record Length | Requested allocation/duration; display depends on recording rate |
| Input Gain | 0 dB or -20 dB input gain state |
| Auto Trigger Level | Threshold for armed auto-trigger recording |
| Record Arm | Prepare recording. On a voice that already has a sample, only 120-127 arms (replacing it); lower shows USED: ARM 120+ |
| Record Start | Start an armed recording |
| Record Auto | Armed: wait for the input threshold. Not armed: shows NOT ARMED (capture is entered from the Capture page) |
| Record Stop | Stop ordinary recording |
| Norm Filter | Select filter bypass or one of four recording-input cutoff choices with CC110 |
| Exit FZED | Leave the optional software: Discard (as ESC: edits are put back), Keep Sound (as ENTER: sound edits kept, loops, start / end and play mode put back), Keep All Of Edit Voice, or Keep All (bank voices too) |

Ordinary length uses `(raw + 1) x 0.1 seconds`, doubled for each halving of the recording rate. This is different from Capture's fixed 16-duration menu.

### Status Out: Recording State To The Gills

With **Status Out** on (FZED 24 = 64-127), FZED sends the recording state on the FZ's MIDI OUT whenever it changes, for a controller such as the Gills to show: the record state (idle, armed, waiting for the level, recording, done, used, no memory), the record rate and the slice count. Each is one CC3 message on MIDI channel 16, whatever the FZ's own channel, sent only when it changes. They go straight to the MIDI port (RH4: before RH4 they went through the FZ's own MIDI-out call, which also acted on them inside the FZ and briefly sounded the edit voice). A device listening on channel 1 (the FZ, an Akai) ignores them. If the FZ is sending its own MIDI at the same moment (its keys, MIDI thru), the two can garble for a moment.

It is off whenever FZED loads. On the Gills (Core 123), press the encoder on the RECORD page after moving any of P1-P9 to turn it on or off (P10 keeps its press for Exit FZED); while it is on, the Gills sends it again each time its RECORD page opens, shows the state on line 1 of that page (`ARMED 36K SL 08`), and pops up FZ RECORD and the new state on any FZ page. If anything else on your MIDI chain reacts to CC3 on channel 16, turn it off.

While Status Out is on, FZED also sends each message it puts on the FZ's LCD (TABLE READY, CHOP 08/08 OK, RENDERED (LIVE) ...) as CC9 messages on channel 16, one character each, then 0; at most four a second, the latest one winning. The Gills (Core 129) pops it up as FZED and the message. Messages caused by matrix moves stay quiet. If anything else reacts to CC9 on channel 16, turn Status Out off. Keep the FZ's MIDI OUT from reaching its own MIDI IN (a merge or thru on an interface): FZED would read its own messages back.

### Norm Filter: Recording-Input Anti-Aliasing

The FZ's normal recording setup **bypasses the switchable anti-aliasing filter at 36 kHz** and **applies it at both 18 kHz and 9 kHz**. **18 kHz has been checked explicitly:** its record-start ROM path enables the filter and programs its cutoff; it is not treated like the 36 kHz bypass path. This describes the switchable recording filter, not an assertion that the analogue input has no other bandwidth limits.

| Recording rate | Normal recording-input filter state |
| --- | --- |
| 36 kHz | Bypassed |
| 18 kHz | Enabled |
| 9 kHz | Enabled, with a lower cutoff setting than 18 kHz |
| 4.5 kHz extension | Enabled; FZED additionally lowers the programmed cutoff. This is an extension, not a stock recording rate |

**CC110 selects both the input-filter state and cutoff at every recording rate.** The five value bands are:

| CC110 value | Display | Filter and cutoff |
| --- | --- | --- |
| 0-63 | OFF | Filter bypassed; rate's cutoff is left as set by recording setup |
| 64-79 | ON 18K CUT | Filter on; 18 kHz cutoff (7Ch) |
| 80-95 | ON 9K CUT | Filter on; 9 kHz cutoff (6Ch) |
| 96-111 | ON 4.5K CUT | Filter on; 4.5 kHz cutoff (5Ch) |
| 112-127 | ON RATE CUT | Filter on; cutoff selected by the recording rate |

The named cutoffs can be selected at any recording rate. The 4.5 kHz cutoff is an FZED extension. The categories do not mean that every intermediate cutoff value is available.

This affects audio **as it is recorded**, not PCM already stored in a sample. It is not sample normalisation, the playable voice's DCF cutoff, or the FX-page software filter.

For ordinary recording:

1. Select the recording rate and length.
2. Activate **Record Arm** and confirm that recording is armed.
3. After arming, set the desired **Norm Filter** choice with CC110.
4. Activate **Record Start**, or **Record Auto** if you want threshold-triggered recording.

Once CC110 has been set, the optional software reapplies that choice after record setup and each automated capture take. It remains active through ordinary recording and capture until you leave FZED; it is not a persistent override after exit. The browser provides this control on Record only; it is not part of the Capture page. Before the first CC110 message, the FZ's rate-dependent defaults apply. A live change affects audio recorded after the change; it cannot alter PCM already recorded.

The browser has no hardware readback. Its selected CC110 value records the last value sent by this editor, not an independently confirmed FZ state.

**Record Auto never enters capture.** Without an armed recorder it only shows NOT ARMED. Capture On (on the Capture page) enters capture; it is refused while an ordinary recording is armed or running. Leave capture explicitly before returning to ordinary recording.

## 16. Capture

Capture records a short take, stops recording, restores playback/output, plays it as a note or chord, waits, and records again. It is **alternating recording and playback**, not simultaneous input recording with uninterrupted output. Very short takes are subject to service-loop overhead; requested milliseconds are not a guarantee of exact hardware timing.

The Capture page groups recording settings, playback hold, chord arrangement and transition controls. Use Capture On/Off to enter or leave capture. Opening the page only displays its controls; it does not start recording.

### Recording And Hold

| Function | Meaning |
| --- | --- |
| Rate | Rate for the next capture |
| Length | Duration of the next take |
| Input Gain | Input gain setting, applied safely for the next capture |
| Hold | How long the captured audio/chord plays before another take |
| Transpose | -24 to +24 semitones, raw centre near zero |
| Sync | Free running, or align captures to incoming MIDI-clock divisions |
| Capture On/Off | Enter with the ordinary recorder idle, or explicitly leave capture |
| Recapture | End the current hold and request the next take, subject to sync |

Lengths: **10, 16, 25, 40, 63, 100, 160, 250, 400, 630 ms, 1, 1.6, 2.5, 4, 6.3, 10 seconds**: each step about 1.6 times the last, so the pot feels even end to end. Below about 20 ms the loop is heard as a pitch (10 ms repeats at 100 Hz). 10 s at 36k needs about 720 KB free; at 18k half that.

Hold: **1, 2, 4 or 8 passes; 2, 4 or 8 seconds; until recapture**. Sync: free, 1/16, 1/8, 1/4, 1/2, 1 bar, 2 bars or 4 bars.

Transpose uses CC23 and Sync uses CC33. These safe aliases do not arm/start ordinary recording outside capture. Length, rate and other shared controls still depend on capture state. A rate/gain change during a take is queued for the next capture; changing the length during a take does not retroactively change that take's latched hold calculation.

### Chord And Transition

| Function | Meaning |
| --- | --- |
| Intervals | Chord/interval set played from each take |
| Velocity | Same velocity (100), random, falling or rising across chord notes |
| Stagger | Delay between chord-note starts |
| Fade | Wait after note-offs before recording again so the release can play |
| Release | TOGETHER or TOP FIRST note-off order for the current chord |

Intervals: original only; octaves +12/-12; root/fifth/octave; major; minor; major seventh; minor seventh; fifth/octave below; wide spread.

Stagger: together, **20, 40, 60, 80, 120, 160, 200, 300, 400, 500, 600, 800 ms, 1.2, 1.8 or 2.4 s**. The FZED optional software latches stagger per chord, so changing it during a chord affects the next chord rather than moving already scheduled notes.

Chord notes always start in ascending pitch order, from the lowest note to the highest, when Stagger is enabled. This also means OCTAVES and 5TH + OCT BELOW now start on the lowest note rather than the root.

Release (CC41): **TOGETHER** releases every chord note at once. **TOP FIRST** releases the highest note first, then steps down through the chord at the selected Stagger interval. The wait set by Fade begins after the final note-off, allowing each note's amp release to sound.

Fade: cut, **50, 100, 200, 400, 800 ms, 1.2 or 1.6 s**. It uses safe alias CC34, not the destructive ordinary Chop action. Fade provides release time before recording; it is not simultaneous crossfading of recorded input and playing output.

Capture widens the voice key range before playing a chord, reducing silent notes caused by a narrow preset range. The FZ's own generator limits still apply. Capture reuses allocations where possible and explicitly stops shorter takes within a larger allocation; timing still has polling overhead. Many normal FX, wave-load and loop operations are refused during capture.

For PASSES holds, FZED rounds the transpose to the nearest octave when calculating hold duration. This does not change pitch; octave transposes retain the same hold behaviour as before. Other transposes can make a pass hold slightly shorter or longer than an exact whole number of sample loops.

Leave capture explicitly before returning to ordinary recording or sample-processing operations. A selected page is not a recording-state indicator.

## 17. Chop / Pattern

| Function | Meaning |
| --- | --- |
| Chop Sensitivity | Detection sensitivity for transient-based slicing |
| Chop Mode / Snap | Even slices, even slices with snapping, or transient detection |
| Slice Count | 4, 8, 16 or 32 requested slices |
| Create Slices | Deliberately generate the slice arrangement |
| Play Slices | Switch to the created slice playback arrangement |
| Return to Voice | Leave slice playback and restore ordinary voice playback |
| Output (Choke) | Off: slices overlap. 1-8: every slice on that mono output, so each slice cuts off the last |
| Chop Into | Own Bank: a chop goes into its own CHOP bank. Target Bank: into the bank being built, after its places, on the editor's MIDI channel |
| Freeze Chop | Let the chop go: its slices stay as ordinary bank voices and the next chop starts new |
| DCF Cutoff | The voice filter cutoff (CC74), also here so slices can be shaped while chopping |
| Pattern | Choose a rhythmic gate/pattern source |
| Pattern Rate | Raw 0-63 selects free speed in milliseconds per step; raw 64-127 selects a MIDI-clock division |
| Pattern Smooth | Slew between pattern changes, approximately 1-152 ms in the source mapping |

Patterns: Open/No Gate, Eighths, Sixteenth Pulse, Quarters, 3-3-2, Offbeats, Trance, Gallop, Half Bar, Stutter End, Syncopated, Build, Sparse, Broken, Ramp Up and Ramp Down.

Pattern is a rhythmic sequence of steps that can trigger or modulate sound; select a pattern, set its rate (free milliseconds per step or a MIDI-clock division), and route it where wanted in the Mod Matrix. Pattern Rate uses raw 0-63 for free speed and raw 64-127 for MIDI-clock divisions: 1/32, 1/16 triplet, 1/16, 1/8 triplet, 1/8, 1/4 triplet, 1/4 or 1/2.

The pattern signal can feed the modulation matrix; selecting a pattern alone is not a guarantee of an audible amplitude gate without the relevant route. MIDI-clock timing requires clock to reach the FZ.

**Layout** (FZED 26) sets how the next chop lays its slices on the keyboard:

| Choice | Keys |
| --- | --- |
| ONE KEY | One key a slice from C2 up, as before |
| SPREAD | Each slice gets its own band of keys (61 keys shared out, up to 25 each), its original pitch in the middle, so a slice can be played up and down |
| SPREAD LOOP | As SPREAD, and each slice loops over its whole length while held |
| LAST WIDE | One key a slice, but the last slice takes two octaves above the others with its original pitch in the middle, so it plays an octave either side; it loops |

On the Gills (Core 129) it is ENV STEPS P5. SPREAD LOOP and LAST WIDE loop each looped slice while its key is held (a sustain loop ending just before the slice's end, no crossfade); on release the slice plays out to its end. Changing Slice Count (CC99) no longer shows CHOP nn SLICES on the FZ's LCD; the Gills shows the count.

The browser confirms destructive actions and rearms slice creation before repeating it. Samples and voices need enough available memory and valid bounds. A normalised sample is not recovered merely by lowering the volume afterwards.

## 18. Sequencer

The FZ plays an arpeggio or a pattern itself (RH44), on MIDI clock or its own tempo. Open **Sequencer** in the editor's sidebar; every setting is an FZED number (52-73), so a sequencer or controller can send them too (CC10 = 88, CC11 = the number, CC10 = 89, CC11 = the value). The FZ shows `SEQ ARP` (the mode) when it starts and `SEQ 53 048` (the FZED number and the value) for each setting changed while it is off. While it plays, settings and FX values aren't shown on the FZ (each line written holds the FZ's clock up; the Gills and the editor show them), apart from STEP REC's own lines; `SEQ OFF` shows when it stops (RH46i). After CC10 = 89, further CC11 messages keep setting the same FZED number until another CC10 arrives, so a controller only needs to send the CC11 while the number is unchanged.

**Where its notes come from.** The FZ's own keys play the FZ directly, so they cannot feed the sequencer. Play it from MIDI notes on **SEQ IN**, a channel the FZ itself does not play (16 to start with; set the FZ's MIDI to listen on its basic channel only). Up to 8 notes are held. **Latch** keeps them after you let go; the next key after all are up starts a new chord. EUCLID, TURING and WOLFRAM need no notes: with none held they play SCALE up from the voice's original key; with notes held, those notes (and their octaves above) are their scale.

**Clock.** It follows MIDI clock as soon as one comes (24 a beat; MIDI Start puts it back to step 1). Before that, and after you move **Tempo**, it runs at its own tempo (61-187 BPM; from RH46g it adds back the time the FZ's clock loses while notes start, stop and sound, so the tempo set is the tempo heard, within about 1 %). **MIDI clock only** (Tempo at the bottom) waits for a clock. When the clock stops, the note sounding stops after 0.4 s. **Clock** (RH46c) chooses how its tempo and an incoming clock work together: **Auto** (as described), **Auto + fallback** (back to its own tempo 0.4 s after the clock stops, and to the clock when it comes again), **Internal** (the clock and MIDI Start are ignored, so a drum machine can keep clocking other gear) and **MIDI clock only**.

**Start/Stop** (SEQ IN, RH44b) makes it obey your sequencer's transport: it plays only from a MIDI Start or Continue to the next MIDI Stop, even if the clock keeps running while stopped, and the note sounding stops on the Stop. Start goes back to step 1; Continue carries on. It also works with the FZ's own tempo. Turned on, it waits for the next Start or Continue. Changing only Start/Stop keeps the notes held.

**The matrix and the sequencer** (RH45c). Every matrix source and destination is taken, so the sequencer borrows two destinations that do nothing while it plays (live FX can't run with it): **Matrix A** chooses a setting that follows **FX MIX** (CC117) and **Matrix B** one that follows **FX PARAMETER** (CC94), their knobs and any matrix route to them, so LFO 2 (Dest 2 = FX Mix), LFO 3, the mod wheel, velocity or aftertouch can sweep the rate, gate, hits, density, range and so on. The setting takes that value outright (not added to its own) while chosen. **Step out** sends the other way: the matrix's **Pattern** sources then carry each step's place in its range (0 for the first note, rising to 127), held between steps, so a route from Pattern can move the cutoff, the loop window or a sample start with the notes. While Step out is on, Pattern Smooth is held at its top (so the pattern itself barely moves the value). LFO 2's own destination list (CC92) has no sample start or loop window; its Dest 2 is matrix route 10, which already takes its destination only once the control rests (RH44).

**Humanise** (RH44d) loosens the playing: **velocity** moves each note's velocity at random (around the played or fixed velocity), **timing** plays each note a little late at random. A late note keeps its gate length (within about half a MIDI clock tick). Both work in every mode and with MIDI clock or the FZ's own tempo.

**Timing while you turn controls.** While it plays, the FZ does not show a control's value on its screen (RH46f): writing a line to the screen holds up the FZ's own clock for a moment, so with a knob turning, its tempo dragged by a few per cent. Its own messages (mode, STEP REC, a step shown) still appear. From RH46b a knob turned faster than the FZ can take its values no longer queues up: when newer values of the same control are already waiting, the FZ skips to the newest (for value controls: CC50-95 and CC113-117, never buttons, modes or FZED settings), so the sound follows the knob and the steps keep time. MIDI clock bytes are counted again just before each sequencer turn, between CCs too, so a step on an external clock plays within a few ms of its clock. FZED 48 LOOP TIME shows how long the FZ's longest pass takes, if you want to measure it: look once to start it, play and turn controls for a few seconds, then look again. A pass that read from the disk (choosing a mode, a render tool, sending a voice) shows as a long one (a disk read takes tens to hundreds of ms). From RH44c a look reads nothing from the disk while the sequencer plays, and leaves itself out of the next.

| Setting | FZED | Values |
| --- | --- | --- |
| Mode | 52 | OFF 0-15, ARP 16-31, EUCLID 32-47, TURING 48-63, WOLFRAM 64-79 (and 96-127), STEP 80-95 (RH46) |
| Rate | 53 | value x 13 / 128: 1/32T, 1/32, 1/16T, 1/16, 1/8T, 1/8, 1/4T, 1/4, 1/2T, 1/2, 1 bar, 2 bars, 4 bars |
| Tempo | 54 | 0 MIDI clock only; 1-127 = 61-187 BPM |
| Gate | 55 | how long each note plays: (value + 1) / 128 of the step; 127 TIE (each note runs into the next) |
| Shape | 56 | ARP order (value / 16): UP, DOWN, UP-DOWN, DOWN-UP, UP + DOWN (the ends twice), RANDOM, AS PLAYED. EUCLID: hits (value x (steps + 1) / 128). TURING: the chance a bit flips as it goes round (0 locked). WOLFRAM: the rule (value / 8): 30, 45, 57, 60, 73, 86, 89, 90, 101, 105, 110, 124, 135, 150, 165, 225 |
| Length | 57 | steps 1-16 (value / 8 + 1): EUCLID's pattern, TURING's loop, WOLFRAM's cells (at least 3) |
| Rotate | 58 | EUCLID: rotation (value / 8 steps). TURING: density (a rest when the register is below it; 0 every step). WOLFRAM: the seed (below 8 one cell in the middle, else a pattern) |
| Scale | 59 | value / 8: CHROMATIC, MAJOR, MINOR, DORIAN, PHRYGIAN, LYDIAN, MIXOLYDIAN, HARMONIC MINOR, PENTATONIC MAJOR, PENTATONIC MINOR, BLUES, WHOLE TONE, OCTAVES, FIFTHS, MAJOR TRIAD, MINOR TRIAD |
| Range | 60 | EUCLID / TURING / WOLFRAM: notes of the scale used, 1-16 (value / 8 + 1). ARP: octaves 1-4 (value / 32 + 1) |
| SEQ IN | 61 | MIDI channel 1-16 (0-15); add 32 for START/STOP (RH44b), add 64 for LATCH |
| Output | 62 | 0-31 NOTES, 32-63 CUE, 64-95 NOTES + REVERSE steps, 96-127 CUE + REVERSE steps |
| Velocity | 63 | 0 as played (100 before anything is played); 1-127 fixed |
| Humanise velocity | 64 | RH44d: 0 off; 1-127: each note's velocity moved at random by up to plus or minus this (kept within 1-127) |
| Matrix A (SEQ MOD A) | 66 | RH45c: value / 8 = the setting that follows FX MIX (CC117) while the sequencer plays: 0 none, 1 Rate, 2 Tempo, 3 Gate, 4 Shape, 5 Length, 6 Rotate, 7 Scale, 8 Range, 10 Output, 11 Velocity, 12 Humanise velocity, 13 Humanise timing (9, 14, 15 none) |
| Matrix B (SEQ MOD B) | 67 | RH45c: the same, following FX PARAMETER (CC94) |
| Step out (SEQ OUT) | 68 | RH45c: 64-127: the matrix's Pattern sources carry each step's place in its range (0-127) |
| Humanise timing | 65 | RH44d: 0 off; 1-127: each note played late at random by up to value x 0.31 ms (127: about 39 ms). Never early, so the steps keep their tempo on average |
| Step rec (STEP REC) | 69 | RH46, STEP: 64-127 records and edits (the sequence is kept); 0-63 plays |
| Step type | 70 | RH46e, STEP recording: below 16 REST, 48-79 NOTE (the middle), 112 up TIE: a rest or a tie at Position each time the value gets to that end (back past the middle to add another) |
| Position | 71 | RH46e, STEP recording: 0-126 = step 1-127 (the FZ shows it, a chord / rest / tie there replaces it and Position moves on); 127 END (added after the last) |
| Delete | 72 | RH46e, STEP recording: below 16 deletes the step at Position (END: the last; the steps after close up); 112 up held for 3 s (CLEAR 1, 2, 3) clears them all |
| Clock | 73 | RH46c: 0-31 AUTO (its tempo until a MIDI clock comes, then the clock; when the clock stops it waits), 32-63 AUTO + FALLBACK (the same, but 0.4 s after the clock stops it plays on at its own tempo), 64-95 INTERNAL (MIDI clock and Start ignored: always its own tempo; SEQ IN's START/STOP option still applies if on), 96-127 MIDI CLOCK ONLY |

**ARP** plays the notes held, in the order chosen, over 1-4 octaves. Hold **one** note and choose a scale other than CHROMATIC, and it runs up that scale from the note instead (Range: octaves). A chord is played as you hold it; its notes are not moved into the scale.

**EUCLID** spreads its hits as evenly as it can over the steps (3 of 8: x..x..x.), each hit the next note of Range.

**TURING** is a looping shift register: each step the bit leaving the loop comes back in, flipped with the Shape chance. At 0 the loop of Length steps repeats exactly; turned up, it changes a little each time round; at the top it is random. Its low bits give the note.

**WOLFRAM** reads a row of cells one by one: a live cell plays, the cells after it give the note; after the last cell the row's next generation is worked out by the rule. Rules 30, 45 and 110 keep changing; 90 and 150 make patterns that repeat.

**STEP** (RH46) is a step sequencer in the manner of the SH-101 and the KeyStep, with chords: up to 128 steps (RH46e) of up to 4 notes each.

- **Recording and editing.** Choose STEP and turn **Step rec** on; the FZ shows `STEP REC nnn`, the number of steps. Play a note or a chord on SEQ IN (Latch off): you hear it as you play it, and when its last key is let go it becomes a step, with the velocity you played. Keys pressed while another is still held join the same chord, however unevenly they are played; a note is a step of its own only when every key was up before it. With **Position** at END the step is added after the last; with Position on a step, the FZ shows that step (`003 D4`, `001 E4 C4 G4`, `004 REST`, `005 TIE`) and what you play replaces it, then Position moves on to the next. **Step type** turned to its REST end adds a rest, to its TIE end a tie (a step that carries the step before it on), at Position in the same way. **Delete** turned to its left end deletes the step at Position (or the last); held at its right end it counts `CLEAR 1`, `2`, `3` and clears the whole sequence (let go before 3 to keep it). Turning Step rec on keeps the sequence: clear it to start again.
- **Playing.** Turn Step rec off: the steps play in turn at Rate, each for Gate (a tied step keeps the notes before it sounding and ends them at its own gate). Hold a key on SEQ IN to transpose: the sequence starts again from its first step, moved by the distance from its first note (the lowest note of the first chord), and stays there when you let go. Velocity 0 plays each step at its recorded velocity; 1-127 plays them all at that. Humanise, Matrix A / B and Step out work as in the other modes (Step out: each step's place in the sequence); Shape, Length, Rotate, Scale, Range, Output CUE and Reverse steps do not apply.
- **Where the steps are kept.** In a small voice named `SEQ STEPS` (400 words of sample memory, room for 128 steps), made in the first empty voice the first time you record, and used again after that. It is saved and loaded with the bank like any voice, so the sequence comes back with its bank; it is in no key area, so it never sounds. Delete it like any voice to remove the sequence. A SEQ STEPS made by RH46 to RH46d has room for 64 steps (`STEP FULL` after that); delete it for one with room for 128. With no empty voice or no memory left, the FZ shows `NO ROOM`. When the FZ moves other voices' samples to make room, FZED follows the voice being edited (RH46d).

**Output CUE** uses the FZ's CUE play mode: each step jumps to a place in the sample (the note's degree of Range, from the start to the end) and plays the voice's first note there, so one sample is sliced into steps without chopping it. The sequencer puts the voice in CUE play mode itself. **Reverse steps** play some steps backwards: ARP and EUCLID every other note, TURING and WOLFRAM where their flip bit is set. Stopping puts the play mode (and the bend) back.

The sequencer and live FX share the FZ's memory: choosing a mode turns live FX off, and turning a live FX on, or capturing, stops the sequencer. Using a render tool, or sending a voice from the editor, makes it read its code from the disk again (a short pause). Notes are played one at a time (STEP: up to 4 at once), inside the voice's key range. Each mode's own code is in its own disk sector (RH46), read when the mode is chosen; STEP reads another while recording.

## 19. Slices

Slices edits the result of the last chop.

| Function | Meaning |
| --- | --- |
| Slice | Choose a slice (follows the slice count) |
| Slice Move | Move the slice's original key: named notes C-1 to B3 |
| Slice Lowest / Highest | The slice's key range, in semitones below / above its original key (0-36) |
| Slice Output | This slice's output (Off or 1-8) |
| Output (Choke) | Every slice's output, as on Chop / Pattern |
| Filter / Env / LFO1 | Shared: filter, envelope and LFO 1 edits go to every slice. Per Slice: to the slice chosen with Slice |
| Loop Mode | The slices' loop mode |
| Copy Voice | Copy the edit voice into the first empty voice, sharing its sample memory; the copy becomes the edit voice |

Slices stay on one MIDI channel. A shared sample is protected: Delete Unused is refused on it, and recording into a copy gives it new memory.

## 20. FX

Choose the effect before editing its context-dependent controls. The FZED browser editor changes labels and MIDI bindings with the selected effect. Because there is no device readback, select the effect explicitly if it has been changed outside the editor.

Common controls are effect selection, resolution/crush, frequency reduction, two effect-specific controls, wet mix, live enable, supplementary ring/filter controls and render. Some controls are unused or render-only for certain algorithms. Live effects are constrained sample-memory processing, not a modern unlimited streaming plug-in rack.

Delete Unused and Normalise are separate FX-page commands, not parameters of the selected effect. They change sample data. Each command can be used from its on-screen button or learned to a CC; learned command triggers require the separate MIDI actions confirmation described above.

**Undo and A/B (RH28).** Before Render (CC118, FZED 34 RENDER FX, and EXT EQ) or Normalise changes the edit voice, FZED copies the words it will change into the first empty voice, named **UNDO**. **FZED 38 A/B** (120 or more; below 64 to press it again) swaps the edit voice's words with the UNDO copy's, so you hear what it was before (**A/B: BEFORE**) or the render again (**A/B: RENDER**), as often as you like. On the Gills (Core 148): hold **SHIFT** and turn the **RENDER** pot up past 120; each turn up (or each new SHIFT) is one swap. Each new Render or Normalise replaces the copy with one of the sound as it is then, and leaving FZED (ENTER or ESC) deletes it: what the edit voice holds then is what you keep. With live FX on, the copy is the clean sound (before the live FX), and Render keeps what you hear as before. EXT tools (BACKUP, the wavetables, LIBRARY, SAMPLE, BAND TEST) make no copy. The copy takes as much memory as the part of the voice rendered, and a voice slot; with no empty voice or not enough memory the FZ shows **NO UNDO: MEMORY** and nothing is done: press again to go ahead without an undo. A/B shows **NO UNDO** when there is no copy, a different voice is being edited, or the voice's memory has changed so the copy no longer fits it. A/B works on the edit voice's own words, so its loops, start and end stay as they are.

### Live FX And Sample Rate

**Live FX may not work reliably on samples above 9 kHz.** Treat 9 kHz and 4.5 kHz as the practical starting points for live processing, not a guarantee that every effect or workload will succeed. At 18 kHz or 36 kHz the processing may not keep up or may have no useful audible result.

**Short samples may still work at higher sampling rates.** Sample length as well as rate matters, so the warning is not an absolute ban above 9 kHz. A short sample working does not prove that a longer file at the same rate will work. Test the actual sample and algorithm before relying on them live.

**Render is more reliable than Live FX, but it is destructive.** It processes the sample rather than depending on the live processing workload keeping up. When Live FX is ineffective or unreliable, use Render on a saved copy and audition the processed result. Rendering does not offer guaranteed undo, so keep an untouched sample or disk backup. More reliable does not mean every algorithm or setting is guaranteed to succeed.

| Effect | Purpose and principal controls |
| --- | --- |
| TapeHack | Coloured nonlinear sample processing; input drive and output level |
| Wavefolder | Fold the waveform for added harmonics; fold drive and output. **Fold Bias** (RH31, CC114 64-127, after Mutable Instruments' folders): an offset folded with the sound brings in even harmonics, a hollower, more Buchla-like tone; what the bias alone folds to is taken off again, so silence stays silent |
| Xover Fuzz | Crossover dead-zone/fuzz character; threshold and crossover-to-fuzz blend. At the crossover end the threshold is a dead zone, so material quieter than it drops out; at the fuzz end it is the clip point, so a lower threshold gives more fuzz and quiet material is never silenced |
| Rectifier | Partial/full half- or full-wave rectification; rectify and DC trim |
| Decimator | Sample-and-hold style coarsening; hold in sample words; second effect control unused |
| Linear Crush | Reduce effective amplitude resolution; bits control; frequency reduction (DeFreq) works live and on render; two effect controls unused |
| Bit Mangle | XOR masks applied to high and low sample bits; intentionally abrupt/digital results |
| Echo / Comb | Delayed/reflected sample combination; delay in words, signed gain; one echo or three reflections. **Feedback** (RH30): CC113 above 0 feeds each echo back in, so with ONE ECHO the repeats die away (long delays) or ring as a tuned resonator (short delays: the pitch follows the keyboard); CC116 is then the feedback amount (+ or −; near ±100% it sustains), CC113 the damping (each round trip loses more top: bright metal at 1, string or pipe further up). A soft limiter squeezes the level 3 : 1 above −6 dB instead of clipping. Live and Render; Render keeps it exactly. Turn the mix down for a resonance on top of the dry sound |
| Position | Reorder sample windows; reverse, stutter or scramble, plus window size |
| Ring Mod | Multiply by a modulation waveform; ring frequency and sine/square shape |
| Tube2 | Nonlinear saturation character; pad and tube amount (Amount has most effect at lower Pad settings, about 30-60%: higher Pad drives more of the signal into Tube2's output clamp, which sounds the same whatever the Amount); the slew stage, which adds bite on fast-moving, bright material, is render-only, so Tube2 live is a little smoother than its render |
| Filter | Software effect filter, separate from the FZ DCF; cutoff, resonance, low/band/high-pass type and filter mix. **Render-only** (RH28b): it was too slow to be useful live, and it now loads from the FZED disk when you render (sector 69), which freed room for LFO 3. Live FX on shows RENDER ONLY. **Models** (RH45b, CC114 MODEL): **SVF** (0-31, the clean state-variable filter as before), **LADDER** (32-63: a Moog-style 4-pole, 24 dB, its input saturating; resonance up to self-oscillation; CC94 low / band / high-pass from its four stages), **MS-20** (64-95: a Korg35-style 2-pole with the band fed back through a saturator: it screams at high resonance), **SEM** (96-127: an Oberheim-style state-variable filter with soft integrators; CC94 sweeps low-pass, notch at 64, high-pass). **CC113 DRIVE** pushes the signal into the character models (x 1 to x 4). Each model loads from its own disk sector (82-84) when you render. |
| TapeHack > Pockey2 | Combined processing chain; render-only live setting |
| Pockey2 | Resolution/frequency-reduction character; render-only (Live FX on shows RENDER ONLY); two effect controls unused |

### EXT Disk Modules

EXT modules are extra effects and tools kept on the FZED disk rather than in memory, so new ones can be added without taking room from FZED. Seven are included: **EXT EQ** (module 1), **EXT BACKUP** (2), **EXT WAVETABLE** (3), **EXT WAVETABLE 2** (4), **EXT ADDITIVE** (5), **EXT LIBRARY** (6) and **EXT SAMPLE** (7) (RH24; 8 and 9 in RH20-RH23). Sectors 8, 9 and 10 hold FZED's own unison, wavetable and SAMPLE code, so choosing modules 8, 9 or 10 shows BAD MODULE. EQ is an effect that changes the sample; the others are tools that do one job and render nothing. (EXT NOISE, module 1 before RH6, is gone.) RH45 adds six more: **EXT PING-PONG** (module 8), **EXT REGION** (9), **EXT SATURATE** (10), **EXT TRANSIENT** (13), **EXT SWELL** (14) and **EXT STRETCH** (15). Module 11 is not used yet (TOOLS NOT LOADED).

**Choosing a module.** Send FZED 19: CC10 = 88, CC11 = 19, then CC10 = 89, CC11 = the value. 0-7 is EXT OFF; then each block of 8 picks the next module: 8-15 module 1, 16-23 module 2 and so on up to module 15. Line 3 shows EXT 00 (off) or EXT 01 and so on. Choosing a module reads nothing from the disk.

**Running it.** Render (CC118) runs the chosen module instead of the FX Type effect. **FZED 34 RENDER FX** (any value from below 64 to 120 or more, as CC118) renders the FX Type effect whatever module is chosen, and leaves the module chosen: on the Gills (Core 134), Render on the FX page sends it, and only Render on the FX EXT page runs the module. FZED loads the module from the disk, shows its name, then renders the edit voice and every chop slice, as an ordinary render does. Set FZED 19 back to 0-7 to render the FX Type effect again. Live FX are not affected: they always use FX Type.

**The FZED disk must be in the drive** when you render with a module. If the module isn't on the disk, line 3 shows TOOLS NOT LOADED; if it belongs to a different FZED version, BAD MODULE. In both cases the sample is left as it was.

| Module | Controls |
| --- | --- |
| 1 EXT EQ | A three-band EQ: CC113 bass (below about 300 Hz), CC114 mid, CC115 treble (above about 3 kHz), CC116 output level. 0 removes the band, 64 leaves it unchanged, 127 is about +12 dB. The band edges are for a 36 kHz voice: an 18 kHz voice halves them, 9 kHz quarters them. With every control at 64 the sample comes back as it was, less its lowest bit. Peaks that would go past full scale are held at full scale |
| 2 EXT BACKUP | A tool: copies the edit voice into the first empty voice **with its own copy of the sample** (Copy Voice shares the sample, so a render would change both). The edit voice stays the edit voice: render on it, and if you don't like the result, pick the backup with Voice Select. The FZ shows BACKUP IN V05 (the backup's number), or BACKUP: NO SLOT (no empty voice) / NO MEMORY. The copied range is the one Render works on (the start to the end as FZED took the voice); the backup's settings are the voice's as they are now. No controls |
| 3 EXT WAVETABLE | A tool: builds a wavetable in the edit voice: a row of single cycles, each a step further along a sweep, for the loop window or Stretch to play. **CC113 TYPE:** SYNC (a sine hard-synced at 1 to 8 times its pitch), PWM (pulse 50% narrowing to 4%), FOLD (a sine folded harder and harder), MORPH (sine > triangle > saw > square). **CC114 FRAMES:** 8, 16, 32 or 64, or **SMOOTH** 129, 257 or 513 (below). **CC115 LENGTH:** 82, 164, 327, 655 or 1309 words a cycle at 36 kHz: A 440, 220, 110, 55 or 27.5 Hz, with the voice's original key set to match and its pitch word set to take out the rounding (in tune to under a cent). **FZED 37 RATE** (below) halves the words for each step down. The FZ plays a sampled voice only 3 octaves either side of its original key, so the in-tune range on the keyboard (C2-C7) is: 82 all of it, 164 C2-A6, 327 C2-A5, 655 C2-A4, 1309 C2-A3; above that the top pitch repeats. **CC116 SWEEP:** how far along the sweep the last frame goes (0: every frame the same). An empty edit voice gets new memory (RH17: also straight after FZED starts with nothing in memory; before, NEW VOICE was needed first); a voice with a sample uses its memory if it holds the table, else **TOO BIG:NEWVOICE** (NEW VOICE first). **TOO BIG: MEMORY** (RH19): the table is more than the FZ has free; a 1 MB FZ-1 holds about 512 K words, so SMOOTH 513 fits at 655 words, or at 1309 with RATE 18k, and SMOOTH 257 fits at 1309. Afterwards: loop 1 is the first frame, Window Snap is FRAMES GLIDE (so Window Position, the matrix's LOOP WINDOW or LFO 2 Dest 2 scan the frames), and Stretch is set to match: Segments 2, 4 or 8 stay (others become 8), Grain so each loop is exactly one frame, Snap off, Crossfade 0; Stretch is switched off, as its loops were replaced, and Stretch On builds them on the frames. The FZ shows TABLE READY |
| 4 EXT WAVETABLE 2 | A tool: EXT WAVETABLE's table with four other types; FRAMES, LENGTH, SWEEP and everything it sets up afterwards are the same. **CC113 TYPE:** **FEEDBACK FM** (a sine modulating itself: a plain sine at the start of the sweep, then rasp, then chaos), **CZ RESONANCE** (Casio CZ phase distortion: a sine at 1 to 16 times the pitch, restarted every cycle and faded across it: the resonant-filter sweep without a filter), **BYTEBEAT** (binary logic on the sample count, ((t x a) xor (t x b / 4)), with the numbers changing along the sweep: glitchy 8-bit buzzes), **CHAOS** (the logistic map, r from 3.5 to 4 along the sweep: repeating waveforms, then frozen noise with a pitch). FEEDBACK FM and CHAOS start again at every frame. The FZ shows TABLE READY |
| 5 EXT ADDITIVE | A tool: builds a wavetable from up to **96 harmonics**: 8, 16, 32 or 64 single cycles, or SMOOTH 129, 257 or 513, of 327 words (A2, 110 Hz at 36 kHz; in tune C2-A5, as WAVETABLE's 327; RATE halves the words for each step down and leaves out the harmonics that would no longer fit). EXT WAVETABLE (module 3) makes the table first (memory, loops, keys, FRAMES GLIDE, Stretch: TABLE READY shows), then ADDITIVE writes every frame again from its harmonics and shows ADDITIVE OK; the disk is read twice. **CC113 SHAPE:** SINE, SAW, SQUARE, **PANEL** (the 48 harmonic levels last set on the FZ's own SIN SYNTHESIS page, as harmonics 1-48; a triangle is SQUARE at Brightness 32) or **PARTIALS** (below). **CC114 BRIGHTNESS:** 64 as the shape; down to 12 dB / octave darker, up to 12 dB / octave brighter. **CC115 ODD / EVEN:** 64 both; lower takes the even harmonics down (0 removes them), higher the odd ones from the 3rd up (127 removes them). **CC116 FORMANT:** 0 off; otherwise a +24 dB peak from harmonic 1 to 96. **FZED 30 WIDTH:** the peak's width, 1/16 to 2 octaves either side. **FZED 31 COMB:** off, or keep only every Nth harmonic from the 1st or the 2nd (N = 2 to 9). **FZED 32 FRAMES:** 8, 16, 32, 64, SMOOTH 129, 257, 513. **FZED 33 SWEEP:** 64 none; across the frames the formant moves (by up to 64 places) and brightness (by up to 32), down below 64, up above. Every frame (with SMOOTH, every key frame) is scaled to the same peak. **A render is slow: about 0.6 s a frame (8 frames about 7 s, 64 about 40 s); the FZ shows ADDITIVE 01, 02 ... as it goes and does nothing else meanwhile, so wait for ADDITIVE OK before sending anything else.** PANEL with no levels set on the SIN SYNTHESIS page gives a silent table. On the Gills (Core 132) choosing module 5 turns the FX EXT page into ADDITIVE's: P6-P9 become Width, Comb, Frames and Sweep until another module is chosen |
| 6 EXT LIBRARY | A tool (RH20; module 8 before RH24): loads a wavetable kept **on the FZED disk** into the edit voice, made the same way as WAVETABLE's (memory, loops, keys, FRAMES GLIDE, Stretch; TABLE READY). Nineteen tables (RH23; seven before), each 64 single cycles drawn by WaveEdit users (public domain, CC0: see the NOTICE in the FZED download), two cycles to a disk sector (RH24), so they take half the FZED disk's spare room: **CC113 TABLE:** 1 CLASSIC MORPH (the classic waves morphing), 2 BASS, 3 QUANT FM (quantised and FM), 4 VOX FORMANT (vocal formants), 5 HARMONICS (a harmonic sweep), 6 BITNOISE, 7 SUPERSAW, 8 PPG WAVE 24 and 9 PPG WAVE 28 (PPG-style tables), 10 PLEASANT, 11 SPECTRAL, 12 SPECTRAL 3, 13 SINE N, 14 TELEPHONE, 15 RADIUS, 16 VIRAL, 17 VIRUS SA, 18 SOHLER 97, 19 PISTON HONDA; line 3 shows its name as it loads. If another voice shares the edit voice's wave (unison's layers, or a COPY VOICE), the table goes into new memory and the voice keeps its envelopes, filter and other settings (RH22; the same in WAVETABLE and WAVETABLE 2). **CC114 FRAMES:** 8, 16, 32 or 64 take every 8th, 4th or 2nd of the table's 64 cycles, or all of them; **SMOOTH 129, 257, 513** use all 64 as key frames (every 2nd, 4th or 8th frame) and crossfade the rest, so a library table keeps every cycle it was drawn with. **CC115 LENGTH** and **FZED 37 RATE** as WAVETABLE: the table's cycles are 256 samples, stretched to 327, 655 or 1309 words (smoother, but no brighter: they hold up to 128 harmonics) or averaged down to 164 or 82 (the top harmonics go). CC116 does nothing. Loading reads the names' sector, then the disk once a frame (64 frames about the same as 64 sectors, a few seconds). On the Gills (Core 143), choosing module 6 names the FX EXT page's TABLE (19 steps), FRAMES and LENGTH steps; P6 is RATE |
| 7 EXT SAMPLE | A tool (RH21; module 9 before RH24): makes a wavetable **from the edit voice's sample**, into the first empty voice, which becomes the edit voice; the sample's own voice is kept as it was, as a backup. The frames are single cycles taken evenly from the start of the sample to its end (the whole sample, even if it has been chopped), each starting where the wave rises through zero, stretched or squeezed to LENGTH, then set up as any table (TABLE READY). **CC113 PITCH:** 0-63 **AUTO** finds the cycle's length from the sample itself (it compares a stretch from the sample's middle with later stretches, from 2 kHz down to 40 Hz at 36k); 64-127 **KEY** takes it from the voice's original key and rate (A4 = 440 Hz), for samples AUTO can't read. **CC114 FRAMES**, **CC115 LENGTH** and **FZED 37 RATE** as WAVETABLE (SMOOTH uses 33 key frames). A sample that changes (a sweep, a vowel, an evolving pad) makes a moving table; a steady one, a table of near-identical frames. **SAMPLE: NO PITCH:** AUTO found no repeating wave (silence, noise or a drum): use KEY, or pick another sample. **SAMPLE:TOO SHORT:** under two cycles left beyond the frames' places. **SAMPLE: NO SLOT**, **TOO BIG: MEMORY:** no empty voice, or no room. On the Gills (Core 143), module 7 names the FX EXT page's PITCH, FRAMES and LENGTH steps; P6 is RATE |
| 8 EXT PING-PONG | A tool (RH45): the sound, then the sound backwards, into the first empty voice (twice the memory), so a loop over it goes back and forth; the FZ has no alternating loop of its own. Its start and end are the whole, and **loop 1 is set over the whole**: with Loop Mode LOOP the note plays forwards and backwards for as long as the key is held. The source's other loops move with the forward half; the name is the source's first 7 characters and PP. The FZ shows PINGPONG IN V05. No settings. |
| 9 EXT REGION | A render effect (RH45d): something done to **part** of the sound only, with undo as every render. **CC113 FROM** and **CC114 TO**: where the part starts and ends, value / 128 of the voice's start to end (TO: (value + 1) / 128, so 0 and 127 take the whole); TO at or before FROM changes nothing. **CC115 ACTION**: 0-31 SILENCE, 32-63 GAIN, 64-95 FADE IN (silence at FROM rising to the sound at TO), 96-127 FADE OUT. **CC116 GAIN** (for GAIN): 0 silent, 64 unchanged, 127 about +12 dB. SILENCE and GAIN reach their level over the part's first 32 words and leave it over its last 32, so there are no clicks. With chop slices, the places count through them in order. |
| 10 EXT SATURATE | A render effect (RH45d): three saturation characters. **CC113 SHAPE**: 0-42 TUBE (asymmetric: the negative half saturates sooner, adding even harmonics), 43-85 TAPE (soft, with its highs rolled off), 86-127 CONSOLE (gentle warmth, never hard). **CC114 DRIVE**: x 1 to x 8 into it. **CC115 CHARACTER**: TUBE how much sooner the negative half saturates (0: the same as the positive), TAPE how much of the highs go (0: none); CONSOLE ignores it. **CC116 OUTPUT**: as EQ's. Render only: the live FX curve engine has no memory left for more shapes. |
| 12 EXT BAND TEST | A tool (RH27), a trial of a band-pass made by the FZ's own filters: copies the edit voice into the first empty voice with its polarity turned over, picks that copy and sets Unison to DUAL, so every note plays the voice and its inverted copy. With the same cutoff and resonance the two cancel to near silence; move the **edit voice's** cutoff (the copy keeps its own) and the band between the two cutoffs comes through. The copy takes as much memory as the voice; it shows as BAND TEST V05 (the copy's number), then UNISON DUAL. Unison OFF ends it; delete the copy when done |
| 13 EXT TRANSIENT | A render effect (RH45), a transient shaper and compressor for drums and one-shots. **CC113 ATTACK**: 64 unchanged; up makes each attack louder (about +7 dB on a hard hit), down softens it (silent at the hit's peak at 0). **CC114 SUSTAIN**: 64 unchanged; up raises the body and tail that follow the attack (to about twice), down shortens them. **CC115 COMPRESS**: 0 off; up levels the sound (a soft compressor: about -6 dB at -18 dBFS and -19 dB at full scale at 127). **CC116 OUTPUT**: 0 silent, 64 unchanged, 127 about +12 dB (as EQ); peaks that would pass full scale are held at full scale. With ATTACK and SUSTAIN at 64 and COMPRESS at 0 the sound comes back exactly as it was. Four envelope followers, as in hardware transient designers: a fast and a slower attack for the attack part, a fast and a slow release for the sustain part. |
| 14 EXT SWELL | A tool (RH45): a **reverse swell**, the reverb rising INTO the sound, as made by reversing a sound, adding reverb and reversing it back. The edit voice is copied into the first empty voice with the swell ahead of it (the edit voice is left as it was). **CC113 TAIL**: how long the swell is, (value + 1) x 512 words at 36 kHz (14 ms to 1.8 s; the same time at the other rates). **CC114 SIZE**: the reverb's delay, 7 to 233 ms. **CC115 DAMP**: 0 bright, 127 dark. **CC116 DECAY**: how long the reverb rings (feedback 0.5 to 0.965). **CC117 MIX**: how loud the reverb is (0: the sound with silence ahead of it; 127 about four times the diffused level, so lower it if the swell clips). The new voice's start is the swell's start, its end the sound's end; the sound's loops come with it. The reverb is two allpass diffusers and a damped feedback comb (its own code). The FZ shows SWELL IN V05. |
| 15 EXT STRETCH | A tool (RH45): **time stretch**, the sound made longer or shorter at the same pitch, into the first empty voice (the edit voice is left as it was). **CC113 LENGTH** (value / 8): x 0.5, 0.625, 0.75, 0.8, 0.875, 0.94, 1, 1.125, 1.25, 1.33, 1.5, 1.75, 2, 2.5, 3, 4. **CC114 GRAIN**: the hop between grains, 1.8 to 30 ms at 36 kHz (each grain two hops long); short grains suit drums and speech, long ones pads. **CC115 LOCK**: 0 off; up keeps attacks whole: where the sound gets suddenly louder (a 32-word block more than twice as loud as the one before, and louder than a level that falls as LOCK rises), a grain starts exactly there, at full level instead of fading in, and the grains after it never go back into it, so drums keep their hits instead of smearing or doubling them. Granular overlap-add. The loops are scaled to the new length. The FZ shows STRETCH IN V05. |

#### SMOOTH, RATE and PARTIALS (RH14)

**SMOOTH** (FRAMES bands 5-7; CC114 for WAVETABLE / WAVETABLE 2, FZED 32 for ADDITIVE; over MIDI, the band is the value x 7 / 128): the module makes 33 key frames, every 4th, 8th or 16th frame of 129, 257 or 513, and the frames between them are crossfaded from their two key frames. A table then changes in many small steps, and FRAMES GLIDE, which moves one frame a cycle and never skips one, sweeps through all of them: the stepping heard on 64-frame tables becomes much finer. The window's own position (0-127) still reaches only 128 places, so glide does the smoothing. More frames take longer to cross (one frame a cycle): short frames (82 or 164 words) cross 513 frames in about a second, 1309-word frames many times slower. Memory: frames x words; 513 x 1309 is too big (TOO BIG), 513 x 164 or 257 x 327 is about the size of 64 x 1309.

**RATE** (FZED 37: 0-31 36K, 32-63 18K, 64-95 9K, 96-127 4.5K; on the Gills, Core 139, P6 of the FX EXT page with WTABLE or WTABLE2 chosen; it stays set for ADDITIVE): the table is made for a voice at that rate. The pitch is the same (the same original key), the frame holds half the words for each step down (1309 > 655 > 327 > 164, 82 > 41 > 20 > 10), so the table takes half the memory, or SMOOTH can have twice the frames in the same space. The sound changes with it: a lower rate holds less top (about 9 kHz at 18K, 4.5 kHz at 9K, 2.2 kHz at 4.5K), and notes above the original key pick up the FZ's low-rate grain. Very short frames (10 or 20 words) are as coarse as they sound; their rounding is taken out with the pitch word.

**PARTIALS** (ADDITIVE's fifth SHAPE): equal-level partials, one more each key frame: frame 1 holds the fundamental, frame 2 the first two, and so on (with SMOOTH each new partial fades in across the frames between). COMB and ODD / EVEN choose the family the partials are added from, as the rows of Scott Jaeger's Lucifer additive tables: all harmonics, the odd ones only (COMB band 1, or ODD / EVEN 0), every 3rd and so on. BRIGHTNESS still tilts them and FORMANT still adds its peak.

### Disintegration

Disintegration ages the sample as it plays, in the spirit of William Basinski's *Disintegration Loops*: the longer it runs, the duller it sounds, and parts of it drop out. It is a stage after the live effect, so it needs live FX on (CC119) and works with any FX Type. It acts on whatever the effect gives, so set FX Mix (CC117) wherever you like; turning it right down only lets you hear disintegration on its own.

| Control | Send | Meaning |
| --- | --- | --- |
| HISS | FZED 20 | Noise added on top, in 6 dB steps (every 16 on the knob) from about -57 dB at 1 to about -15 dB at 113-127. 0 is none |
| DECAY | FZED 21 | How fast the sample ages. 127 takes it from new to fully aged in about 10 seconds, 64 in about 40 seconds, 32 in under 3 minutes, 16 in about 11 minutes, 8 in about 45 minutes. **0 makes it new again** |
| DROPOUTS | FZED 22 | How many 57 ms stretches drop out as it ages. A stretch doesn't vanish at once: it fades away as the sample ages (over about a sixteenth of the full ageing at 127, longer at lower settings), and its ends always fade over 3.5 ms. Which stretches go first is picked afresh each time the sample starts ageing from new (when DECAY goes up from 0, and with each new capture take), then stays fixed while it ages, so a run never tears over it but no two runs lose the same stretches. More join as it ages. At 127 and fully aged, nearly all of it is gone |
| EVEN AGEING | FZED 23 | 0 = off: the age moves with time alone (fast, can tear). 1-127 = on: the age may only take 2^(value ÷ 16) steps each time the live engine has been round the sample: 1-15 one step a round (seamless, slowest), 16-31 two, 32-47 four, and so on up to 128 at 112-127 (close to time alone). The more steps a round, the faster it ages and the more the pieces at a join can differ, so set the balance by ear. With live FX the time per round depends on the sample's length and the effect; capture always ages by time |

Send FZED 20-23 as CC10 = 88, CC11 = 20 (or 21, 22, 23), then CC10 = 89, CC11 = the value. The FZ's LCD doesn't show these values (there was no room); the Gills does.

- The original stays safe. Live FX keep a clean copy, and disintegration works from it, so turning live FX off brings the sample back as it was.
- **To keep what you hear, press Render (CC118) while live FX are on.** Render then doesn't go back to the original: the age stops, and one sweep runs from the first word to the last, through the FX Type and disintegration at that one age. Live FX are then released without the clean copy going back, and RENDERED (LIVE) shows. Every part of the result is at the same age, so there are no seams. The hiss is fresh noise, so it isn't bit-for-bit what was playing. To render an EXT disk module, or to render the FX Type on the original, turn live FX off first.
- **Why fast DECAY can tear.** The live engine keeps re-processing the sample 128 words at a time, just ahead of where it is playing, from the clean copy and at the age of that moment. So the voice is always a patchwork of pieces processed at slightly different ages. At slow rates the pieces match; at fast rates neighbouring pieces can differ, and where the playhead runs from one into another you hear a tear (the same sound live FX make when they can't keep up). EVEN AGEING stops it; Render keeps a seamless result.
- Dulling follows the age steadily: at a quarter of the way the top end is going (about 5 kHz), at half way it is muffled (about 1.8 kHz), and at the end only a low rumble is left (about 135 Hz). These are for a 36 kHz voice; at 18 kHz they are half. Dropouts follow the age too; hiss doesn't. With DECAY at 0 the sample is new: only the hiss, if any, is added. While disintegration is on, the lowest bit of each word is 0.
- The stretch timings are for a 36 kHz voice; at lower rates they are longer.
- **In capture** (a take held until RECAPTURE suits it best), disintegration works on the take itself, 64 words at a time as it plays. Each pass builds on the last, as a real tape loop wears, rather than starting again from a clean copy. Hiss is left out in capture, because it would pile up pass after pass. Each new take starts new. Leaving capture keeps the take as it sounds then. The last few words of a take (fewer than 64) are left as they are.

### Remaining FX Controls

| Function | Meaning |
| --- | --- |
| Bits / DeRez / Crush | Effective bit resolution; the scale depends on algorithm |
| DeFreq | Hold/reduce sample changes; its displayed effective rate depends on the locally known sample-rate setting |
| Tape Input / Output | Drive and output gains for applicable algorithms; extreme drive can clip strongly |
| Dry/Wet Mix | Balance/control for the effect result, with algorithm-specific behaviour |
| Live FX | Enable incremental processing where supported; may not work above 9 kHz, although short samples may work; unavailable for render-only modes |
| Ring Frequency / Shape | Supplementary ring controls; on Ring, the effect-specific controls also use the corresponding CC94/95 bindings |
| Render | More reliable than Live FX, but destructively processes the sample; save an untouched copy first |

Echo delay and window sizes are shown in **sample words**, not universal milliseconds. Their audible timing changes with sample rate and pitch. Resonant filter and comb settings can be loud or persistent. Start with low mix and conservative feedback; protect your monitoring level.

Changing a live effect or rendering can alter sample memory. There is no promised non-destructive undo or unlimited CPU headroom. The current engine may not respond like a high-rate modern effects unit, particularly while multiple modulation routes are active.

## 21. Bank Builder

Bank Builder gathers the controls for building a bank of sounds without leaving the optional software, in the order you use them.

| Function | Meaning |
| --- | --- |
| Voice Pick | Preview a voice (the FZ shows it on line 2, and the Gills with STATUS OUT on); Voice Select makes it the edit voice (and lets a playing chop go). Voice Select is refused in bank mode, while recording and in capture |
| New Voice | Move editing to the first empty voice, so voices already in a bank are kept |
| Copy Voice | Copy the edit voice into the first empty voice (sharing its sample memory) |
| Bank Select | Voice mode, or play bank 1-8. The bank chosen is also the target for adds |
| Bank Add / Clear | Add This Voice: put the edit voice in the target bank on the editor's MIDI channel, with its own key range. Clear This MIDI Channel: remove that channel's place |
| Chop Into / Freeze Chop | As on Chop / Pattern: chops into the target bank, and letting a chop go |

### Build Sequence

1. **Choose the target bank (optional).** Bank Select plays a bank and makes it the target. Return it to Voice Mode before recording or editing. With no bank chosen, adds go to a bank named FZED BANK, created in the first empty bank if needed.
2. **Set the MIDI channel.** CH in the top bar is the channel the voice is added on. One voice per channel: adding again on that channel replaces its place.
3. **Make a sound.** New Voice, then record, render a wavetable or chop. Or Copy Voice, or Voice Pick and Voice Select for an existing voice.
4. **Shape it** on the other pages.
5. **Add it** with Add This Voice.
6. **Chops into the bank:** Chop Into Target Bank, chop, then Freeze Chop before the next one.
7. **Repeat** with another channel and New Voice.
8. **Play and keep it.** Bank Select plays the bank. Leave with Exit FZED: Keep All keeps every edit, bank voices included.

Recording, New Voice and capture are refused while a bank is playing. A bank holds 64 places.

## 22. User Presets And Saving

The editor keeps a preset bank in the same format as `USER_FZ.BIN`: 100 slots. It starts with the supplied 26 whole-voice presets (INIT, modulation examples, effects, echo / position and pattern examples) and 21 page presets: seven stretches, five patterns, six effects and three LFO 1 settings. These are **parameter presets**, not samples or complete FZ voice dumps.

**Page presets.** Every editing page has a Presets bar: the presets that hold only that page's settings (a pattern preset may bring its matrix route), with Open, Send and **Save as preset…**. A page preset changes only its own page's settings, so it layers onto the current sound.

**Saving.** Save as preset asks for a name (12 characters, shown in capitals), a slot and what to save: this page only, the pattern only (on Chop / Pattern), or the whole voice (every page). Only settings that have a value in the editor are saved. Commands are never stored: record, render, chop, bank actions and preset wave replacement.

| Operation | Meaning |
| --- | --- |
| Open | Apply a preset to the editor's controls only; nothing is sent (use Send to put it on the FZ). Output stays enabled, so the next control you move goes to the FZ on its own |
| Send | Confirm, then replay the settings to the current voice (the matrix is cleared first when the preset asks for it) |
| Save as preset… | Store the editor's settings in a slot |
| Rename / Delete | Change a slot's name, or empty it |
| Open USER_FZ.BIN | Read another compatible bank; nothing is sent |
| Download USER_FZ.BIN | Save the editor's bank as a file, to keep, move to another browser or share |
| Bundled bank / New empty bank | Go back to the supplied bank, or start from 100 empty slots |
| Save Settings | Save edited values and Learn assignments as JSON (a different format) |

The editor's bank lives in this browser until you download it; changing it does not change a file until then. **Stretch settings** are stored in a part of each slot that older banks do not have; a preset without them simply leaves stretch as it is. BIN replay never sends wave replacement, recording, voice INIT, bank routing, chop, normalise or render. Parameter 120, which clears the current voice's matrix, is kept and sent first.

**User preset INIT** resets FZED additions such as matrix routes, LFO2 and effects; it intentionally does not reset all the sample's envelopes, filter or bounds. **Voice INIT** is a separate explicit voice-initialisation command. **Startup Init/Retain** is another decision on the FZ itself. These three operations are not interchangeable.

Use the FZ's Enter/ESC workflow to accept and leave the FZED optional software as appropriate, then verify the voice in the normal OS and save it normally. Browser JSON does not preserve sample audio. Additional FZED facilities such as LFO2/matrix/live-engine state are not ordinary FZ voice fields and should not be assumed to survive as part of a stock voice file. Save the FZED browser editor's settings separately.

## 23. Three Practical Starting Points

### Playable Looped Instrument

1. Load a voice that sounds reliably, then retain it at startup.
2. Establish its root key and a sensible range. Confirm the loop sounds before adding modulation.
3. Use ADSR for an immediate attack, audible sustain and finite release.
4. Choose one modulation route, for example wheel to cutoff, or use the wheel's LFO-filter assignment.
5. Test note-on and note-off from both the FZ keyboard and your external keyboard before adding more routes.

### Lower-Rate Texture For Resampling

1. Keep a backup of the original sample.
2. Explore playback rate, pitch/bend, loop mode and crossfade on a known-working voice.
3. Add one effect with a low mix before increasing its drive or feedback.
4. Above 9 kHz, do not rely on Live FX without testing the actual sample. Short samples may work; otherwise use the more reliable, destructive Render on a backup copy.
5. Record the FZ audio output into your other sampler. The browser does not record that audio.

### Repeating Capture Texture

1. Stop ordinary recording; begin with a conservative monitor level.
2. On Capture choose a moderate length such as 500 ms, free sync and a short fixed hold.
3. Enter capture explicitly and verify the record/play cycle before shortening it.
4. On that same page add intervals, stagger and a finite fade. Check the voice's key range.
5. Leave capture explicitly before trying ordinary chop or render.

## 24. Troubleshooting And Limits

| Symptom | Check |
| --- | --- |
| Nothing reacts | Correct software running, output enabled, port/channel selected, pickup waiting, or command refused in capture |
| Browser shows a value but sound differs | Local value is not readback; voice may have clamped a bound or another controller changed it |
| Note missing at certain velocities/keys | Key range, velocity sensitivity, envelope level, generator use and chord transposition |
| Note sustains after release | Sustain pedal, envelope sustain/end/target settings, feedback effects and note routing; do not assume note-off velocity is the cause |
| Browser note sticks after changing ports | Use Panic; note ownership/release is tracked at the original endpoint, but disconnected hardware cannot receive a release |
| One-shot still loops | Turn Loop Mode once more; the current software keeps one-shot through end and loop moves |
| Stretch starts with silence | The first segments may be the silent start of the sample: trim the start, or use a shorter hold |
| Capture timing is longer than requested | Record polling/service-loop overhead and allocation; short takes are not exact hardware timers |
| Capture sync waits | Incoming clock/transport absent or not forwarded |
| FX/wave/loop changes refused | Many are intentionally blocked during capture |
| Live FX ineffective above 9 kHz | Try a shorter sample or a lower rate; short high-rate samples may work. Render is more reliable, but destructive: use a saved copy |
| A second take plays silent or very quiet | Fixed in RH1: a new recording now resets the voice's loops to the new take. On older builds, use a new voice for each take after Stretch or CHOP |
| Unison does nothing | Unison needs an edit voice with sound, empty voices for its copies, no bank of your own (BANK ON) and not armed or recording (before RH27a it also did nothing after any take was kept: update); a pot within one band (for example 40 to 50) changes nothing |
| Need to recover a valuable sample | Reload a backup; processing and recording do not provide guaranteed undo |

Do not treat successful menu or MIDI tests as proof of an audible hardware result. For a new sound path, use one change at a time, a known-good sounding voice, and a verified clean exit. Keep a known-working FZED optional-software disk and backups of your samples available as a fallback.

## Appendix A: MIDI CC Reference

Every FZED control, page by page in menu order and, within a page, in the order the editor shows it. All messages go on the FZ's MIDI channel. The **Message** column uses three forms:

- **CCn**: an ordinary MIDI control change n carrying the value.
- **Pn**: FZ parameter n. Send CC10 = n, then CC11 = the value. Further CC11 messages keep editing parameter n until another CC10 arrives.
- **FZED k**: FZED's own control k. Send CC10 = 88, CC11 = k, then CC10 = 89, CC11 = the value.

The **Values** column gives the value FZED receives and what it means. Where a range is shown for each setting, any value in the range selects it; the editor sends the middle of the range. A few CCs mean different things on different pages: CC96, 97 and 99 are Chop controls until capture is on, then chord controls; CC102-110 are Record controls until capture is on, then capture controls; CC113-116 and CC94/95 follow the effect chosen with CC112. Commands (Make Slices, Render, Record Start and similar) act when their value enters the command range and must return to the re-arm range before they act again.

### A.1 Filter / Keys

| Control | Message | Values |
| --- | --- | --- |
| DCF Cutoff | CC74 | 0-127 |
| DCQ Resonance | CC75 | 0-127 |
| Tape Speed | CC71 | 36K 0-31; 18K 32-63; 9K 64-95; 4.5K 96-127 |
| Original Key | CC68 | 36-96 (C2 to C7) |
| Lowest Key | CC67 | 36-96 (C2 to C7) |
| Highest Key | CC66 | 36-96 (C2 to C7) |

### A.2 ADSR

| Control | Message | Values |
| --- | --- | --- |
| DCA Attack | CC78 | 0-127 |
| DCA Decay | CC79 | 0-127 |
| DCA Sustain Level | CC80 | 0-127 |
| DCA Release | CC81 | 0-127 |
| Vel > Amp Level | P62 | 0-127 (-128 to +126) |
| DCF Attack | CC82 | 0-127 |
| DCF Decay | CC83 | 0-127 |
| DCF Sustain Level | CC84 | 0-127 |
| DCF Release | CC85 | 0-127 |
| Vel > Filter Level | P64 | 0-127 (-128 to +126) |

### A.3 Envelope stages

| Control | Message | Values |
| --- | --- | --- |
| Amp Rate Step 1-8 | P14-P21 (step n = P13+n) | 0-127 (RATE 000 to RATE 127) |
| Amp Level Step 1-8 | P22-P29 (step n = P21+n) | 0-127 (LEVEL 000 to LEVEL 254) |
| Amp Sustain Step | CC12 | STEP 1 0; STEP 2 1; STEP 3 2; STEP 4 3; STEP 5 4; STEP 6 5; STEP 7 6; STEP 8 7 |
| Amp End Step | CC13 | STEP 1 0; STEP 2 1; STEP 3 2; STEP 4 3; STEP 5 4; STEP 6 5; STEP 7 6; STEP 8 7 |
| Filter Rate Step 1-8 | P32-P39 (step n = P31+n) | 0-127 (RATE 000 to RATE 127) |
| Filter Level Step 1-8 | P40-P47 (step n = P39+n) | 0-127 (LEVEL 000 to LEVEL 254) |
| Filter Sustain Step | CC30 | STEP 1 0; STEP 2 1; STEP 3 2; STEP 4 3; STEP 5 4; STEP 6 5; STEP 7 6; STEP 8 7 |
| Filter End Step | CC31 | STEP 1 0; STEP 2 1; STEP 3 2; STEP 4 3; STEP 5 4; STEP 6 5; STEP 7 6; STEP 8 7 |

### A.4 LFO 1

| Control | Message | Values |
| --- | --- | --- |
| LFO Rate | CC73 | 0-127 |
| LFO Waveform | CC50 | SIN 0; SAW UP 1; SAW DWN 2; TRI 3; SQR 4; RND 5 |
| LFO1 Delay | P0 | 0-127 (0.00 S to 10.75 S) |
| LFO Attack | CC51 | 0-127 |
| LFO Pitch Depth | CC53 | 0-127 |
| LFO Amp Depth | CC54 | 0-127 |
| LFO Filter Depth | CC55 | 0-127 |
| LFO Res Depth | CC56 | 0-127 |

### A.5 LFO 2

| Control | Message | Values |
| --- | --- | --- |
| LFO2 Rate Div | CC89 | 0-127 (RATE/DIV 000 to RATE/DIV 127) |
| LFO2 Shape | CC91 | TRIANGLE 0-15; SINE 16-31; SAW UP 32-47; SAW DOWN 48-63; SQUARE 64-79; RANDOM S&H 80-95; ONE-SHOT RAMP 96-111; WARBLE 112-127 |
| LFO2 Delay | P1 | 0-127 (0.00 S to 9.95 S) |
| LFO2 Fade-in | P2 | 0-127 (0.00 S to 9.95 S) |
| LFO2 Mode | CC93 | FREE 0-25; FREE SLOW 26-51; RETRIGGER 52-76; RETRIGGER SLOW 77-102; MIDI CLOCK 103-127 |
| LFO2 Dest | CC92 | OFF 0-15; FILTER CUTOFF 16-31; PITCH +/-2 ST 32-47; LFO>PITCH 48-63; LFO>AMP 64-79; LFO>FILTER 80-95; TREMOLO 96-111; BEND (CUE SCRUB) 112-127 |
| LFO2 Depth | CC90 | 0-127 |
| LFO2 Dest 2 | P99 = 32, then P119 | OFF 0-7; CUTOFF 8-15; RESONANCE 16-23; LEVEL 24-31; PITCH 32-39; LFO1 > PITCH 40-47; LFO1 > AMP 48-55; LFO1 > FILTER 56-63; SAMPLE START 64-71; LOOP WINDOW 72-79; LOOP ST/CAP LEN 80-87; LOOP END/CAP RATE 88-95; LFO2 RATE 96-103; LFO2 DEPTH 104-111; FX MIX/RESO 112-119; FX PARAM/CUT 120-127 |
| LFO2 Depth 2 | P109 | 0-127 (-064 to +063) |

### A.6 Key / Velocity

| Control | Message | Values |
| --- | --- | --- |
| Vel > Amp Level | P62 | 0-127 (-128 to +126) |
| Vel > Amp Rate | P63 | 0-127 (-128 to +126) |
| Vel > Filter Level | P64 | 0-127 (-128 to +126) |
| Vel > Filter Rate | P65 | 0-127 (-128 to +126) |
| Vel > Res | P57 | 0-127 (VALUE 000 to VALUE 127) |
| Amp Key Follow | P58 | 0-127 (-128 to +126) |
| Amp Rate Scale | P59 | 0-127 (-128 to +126) |
| Filter Key Follow | P60 | 0-127 (-128 to +126) |
| Filter Rate Scale | P61 | 0-127 (-128 to +126) |

### A.7 Controllers

| Control | Message | Values |
| --- | --- | --- |
| LFO Pitch | P66 mod wheel, P73 foot, P80 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| LFO Amp | P67 mod wheel, P74 foot, P81 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| LFO Filter | P68 mod wheel, P75 foot, P82 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| LFO Res | P69 mod wheel, P76 foot, P83 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| Glide Time | P5 | 0-127 (VALUE 000 to VALUE 127) |
| Voice Init | P7 | REARM 0-63; INACTIVE 64-119; INIT VOICE 120-127 |
| Amp Offset | P70 mod wheel, P77 foot, P84 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| Filter Offset | P71 mod wheel, P78 foot, P85 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| Res Offset | P72 mod wheel, P79 foot, P86 aftertouch | 0-127 (DEPTH 000 to DEPTH 127) |
| Glide Mode | P6 | GLIDE OFF 0-42; LEGATO 43-85; ALWAYS 86-127 |
| Bend Range | FZED 25 | 0-127 (the FZ's bend depth; 127 about 16 semitones) |
| Unison | FZED 35 | step = value x 15 / 128: OFF, DUAL, DUAL SUB, 5TH, MIN7, MAJ7, OCT, 2, 4, 4 SUB, 5TH, MIN7, MAJ7, OCT, MONO (8) |
| Detune | FZED 36 | 0-127 (outermost layer 0 to about 50 cents) |
| Rate | FZED 37 | the next wavetable's rate: 36K 0-31, 18K 32-63, 9K 64-95, 4.5K 96-127 |

### A.8 Mod matrix

| Control | Message | Values |
| --- | --- | --- |
| Route 1-10 Source | P90-P99 (route n = P89+n) | OFF 0-7, 112-127; VELOCITY 8-15; AFTERTOUCH 16-23; MOD WHEEL 24-31; LFO 2 32-39; LFO 2 UNIPOLAR 40-47; RANDOM 48-55; KEY 56-63; PITCH BEND 64-71; CC2 BREATH 72-79; CC3 80-87; CC4 FOOT 88-95; PATTERN 96-103; PATTERN + 104-111 |
| Route 1-10 Destination | P110-P119 (route n = P109+n) | OFF 0-7; CUTOFF 8-15; RESONANCE 16-23; LEVEL 24-31; PITCH 32-39; LFO1 > PITCH 40-47; LFO1 > AMP 48-55; LFO1 > FILTER 56-63; SAMPLE START 64-71; LOOP WINDOW 72-79; LOOP ST/CAP LEN 80-87; LOOP END/CAP RATE 88-95; LFO2 RATE 96-103; LFO2 DEPTH 104-111; FX MIX/RESO 112-119; FX PARAM/CUT 120-127 |
| Route 1-10 Amount | P100-P109 (route n = P99+n) | 0-127 (-064 to +063) |

### A.9 Play / Loop

| Control | Message | Values |
| --- | --- | --- |
| Sample Start | CC76 | 0-127 |
| Sample End | CC77 | 0-127 |
| Play Mode | CC70 | ORIGINAL 0-31; REVERSE 32-63; CUE 64-127 |
| Window Position | P4 | 0-127 (POSITION 000 to POSITION 127) |
| Window Snap | P3 | FREE 0-42; ZERO-CROSS 43-85; WHOLE FRAMES 86-106; FRAMES GLIDE 107-127 |
| Loop Mode | CC86 | ONE-SHOT 0-42; ORIGINAL 43-84; LOOP 85-127 |
| Loop Start | CC87 | 0-127 |
| Loop End | CC88 | 0-127 |
| Loop Crossfade | CC72 | 0-127 |

### A.10 Stretch

| Control | Message | Values |
| --- | --- | --- |
| Segments | FZED 0 | 2 SEGMENTS 0-18; 3 SEGMENTS 19-36; 4 SEGMENTS 37-54; 5 SEGMENTS 55-73; 6 SEGMENTS 74-91; 7 SEGMENTS 92-109; 8 SEGMENTS 110-127 |
| Stretch (time) | FZED 1 | 0-127 (HOLD 0.02 S to HOLD 19.5 S) |
| Grain | FZED 2 | 0-127 (GRAIN 000% to GRAIN 100%) |
| Crossfade | FZED 3 | 0-127 (XFADE 0000 to XFADE 1000) |
| Snap | FZED 4 | SNAP OFF 0-63; ZERO-CROSS 64-127 |
| Sustain At | FZED 5 | 0-127 in Segments + 1 equal bands: the lowest is NO SUSTAIN, then HOLD SEGMENT 1 to the last segment (at 8 segments: NO SUSTAIN 0-14, HOLD SEGMENT 1 15-28, 2 29-42 ... 8 114-127) |
| Next / Lead-in | FZED 16 | TRACE 0-21; JOIN 22-42; TRACE, CUT LEAD-IN 43-63; SKIP 64-85; JOIN, CUT LEAD-IN 86-106; SKIP, CUT LEAD-IN 107-127 |
| Order | FZED 17 | FORWARD 0-31; REVERSE 32-63; THERE + BACK 64-95; SHUFFLE 01 96-99; SHUFFLE 02 100-103; SHUFFLE 03 104-107; SHUFFLE 04 108-111; SHUFFLE 05 112-115; SHUFFLE 06 116-119; SHUFFLE 07 120-123; SHUFFLE 08 124-127 |
| Skew | FZED 18 | 0-127 (FIRST LONGER 100% to LAST LONGER 98%) |
| Stretch ON/OFF | FZED 9 | OFF (OWN LOOPS) 0-63; STRETCH ON 64-127 |

### A.11 Record

| Control | Message | Values |
| --- | --- | --- |
| Record Rate | CC102 | RATE 36K 0-31; RATE 18K 32-63; RATE 9K 64-95; RATE 4.5K 96-127 |
| Record Length | CC103 | 0-127 (0.1 S to 12.8 S at 36K; 2x at 18K, 4x at 9K, 8x at 4.5K) |
| Input Gain | CC104 | GAIN 0 DB 0-63; GAIN -20 DB 64-127 |
| Auto Trig Level | CC105 | 0-127 (LEVEL 000 to LEVEL 254) |
| Norm Filter | CC110 | OFF 0-63; ON 18K CUT 64-79; ON 9K CUT 80-95; ON 4.5K CUT 96-111; ON RATE CUT 112-127 |
| Record Arm | CC106 | INACTIVE 0-63; TRIGGER 64-127 |
| Record Start | CC107 | INACTIVE 0-63; TRIGGER 64-127 |
| Record Auto | CC108 | INACTIVE 0-63; TRIGGER 64-127 |
| Record Stop | CC109 | INACTIVE 0-63; TRIGGER 64-127 |
| Status Out | FZED 24 | OFF 0-63; ON 64-127 (sends CC3 on channel 16: 0-6 record state IDLE, ARMED, WAIT, REC, DONE, USED, NO MEMORY; RH32: 8 / 9 input gain 0 dB / -20 dB; 16-19 rate 36K, 18K, 9K, 4.5K; RH32: 32-63 trigger level, 32 + T / 8; 64 + slice count. Gills Core 150 or later needed from RH32) |
| MIDI Send | FZED 45 | below 64 arms; 120-127 sends the edit voice to MIDI OUT as FZED System Exclusive (again while sending: cancel). See Getting A Voice From The FZ (RH33) |
| Send Which | FZED 47 | RH40: 0 the edit voice; 1-64 that voice, for the next MIDI SEND only (then the edit voice again) |
| Loop Time | FZED 48 | RH42: 64-127 shows 'L012.3  C004.5MS': the main loop's longest pass and the longest wait of a MIDI clock byte (ms) since the last look, then starts both again (RH44c: the look's own pass is left out) |
| Rate Convert | FZED 49 | RH43: below 64 arms; 64-79 36K, 80-95 18K, 96-111 9K, 112-127 4.5K: the edit voice copied into a new voice at that rate (start, end and loops kept in place, named 'NAME 18K'); the source is left as it was |
| Auto Root | FZED 50 | RH43: below 64 arms; 64-127 finds the edit voice's pitch and sets its original key to the nearest note ('ROOT: A_3'); no clear pitch: left alone |
| Loop Xfade | FZED 51 | RH43: below 64 arms; 64-127 (1/64 .. all of what fits) blends the loop's end into the words before its start; undo copy first (A/B) |
| Sequencer | FZED 52-63 | RH44: Mode, Rate, Tempo, Gate, Shape, Length, Rotate, Scale, Range, SEQ IN, Output, Velocity (section 18) |
| Render FX | FZED 34 | below 64 arms, 120-127 renders the FX Type effect, whatever EXT module is chosen (the module stays chosen) |
| Exit FZED | FZED 14, then FZED 13 | FZED 13 = 0-63 leaves as ESC (edits put back). To leave as ENTER, first set FZED 14 to what is kept (0-42 the sound edits, 43-85 all of the edit voice, 86-127 everything, bank voices too), then FZED 13 = 64-127 |

### A.12 Capture

| Control | Message | Values |
| --- | --- | --- |
| Capture ON/OFF | FZED 7 to enter, CC108 to leave | FZED 7 = 64-127 enters capture; CC108 = 0-63 leaves it |
| Recapture | CC109 | INACTIVE 0-63; CAPTURE NOW 64-127 |
| Sync | CC33 | FREE 0-15; 1/16 CLOCK 16-31; 1/8 CLOCK 32-47; 1/4 CLOCK 48-63; 1/2 CLOCK 64-79; 1 BAR CLOCK 80-95; 2 BARS CLOCK 96-111; 4 BARS CLOCK 112-127 |
| Capture Rate | CC102 | RATE 36K 0-31; RATE 18K 32-63; RATE 9K 64-95; RATE 4.5K 96-127 |
| Capture Length | CC103 | 10 MS 0-7; 16 MS 8-15; 25 MS 16-23; 40 MS 24-31; 63 MS 32-39; 100 MS 40-47; 160 MS 48-55; 250 MS 56-63; 400 MS 64-71; 630 MS 72-79; 1.0 S 80-87; 1.6 S 88-95; 2.5 S 96-103; 4.0 S 104-111; 6.3 S 112-119; 10 S 120-127 (FZED41M: each step x1.585; 10 S fits more easily at 18k or with memory free) |
| Input Gain | CC104 | GAIN 0 DB 0-63; GAIN -20 DB 64-127 |
| Hold | CC105 | 1 PASS 0-15; 2 PASSES 16-31; 4 PASSES 32-47; 8 PASSES 48-63; 2 SECONDS 64-79; 4 SECONDS 80-95; 8 SECONDS 96-111; UNTIL RECAPTURE 112-127 |
| Transpose | CC23 | 0-127 (-24 SEMITONES to +24 SEMITONES) |
| Amp+flt Release | CC81 + CC85 (same value) | 0-127 |
| Intervals | CC96 | ORIGINAL ONLY 0-14; OCTAVES +12 -12 15-28; ROOT 5TH OCTAVE 29-42; MAJOR 43-56; MINOR 57-71; MAJOR 7TH 72-85; MINOR 7TH 86-99; 5TH OCT BELOW 100-113; WIDE SPREAD 114-127 |
| Velocity | CC97 | SAME (100) 0-31; RANDOM 32-63; FALLING 64-95; RISING 96-127 |
| Stagger | CC99 | TOGETHER 0-7; 20 MS APART 8-15; 40 MS APART 16-23; 60 MS APART 24-31; 80 MS APART 32-39; 120 MS APART 40-47; 160 MS APART 48-55; 200 MS APART 56-63; 300 MS APART 64-71; 400 MS APART 72-79; 500 MS APART 80-87; 600 MS APART 88-95; 800 MS APART 96-103; 1.2 S APART 104-111; 1.8 S APART 112-119; 2.4 S APART 120-127 |
| Fade | CC34 | OFF (CUT) 0-15; 50 MS FADE 16-31; 100 MS FADE 32-47; 200 MS FADE 48-63; 400 MS FADE 64-79; 800 MS FADE 80-95; 1.2 S FADE 96-111; 1.6 S FADE 112-127 |
| Release | CC41 | TOGETHER 0-63; TOP FIRST 64-127 |

### A.13 Chop / Pattern

| Control | Message | Values |
| --- | --- | --- |
| Chop Sensitivity | CC96 | 0-127 (SENS 000 to SENS 127) |
| Chop Mode Snap | CC97 | EVEN 0-42; EVEN + SNAP 43-85; TRANSIENT 86-127 |
| Chop Slice Count | CC99 | SLICES 004 0-31; SLICES 008 32-63; SLICES 016 64-95; SLICES 032 96-127 |
| Chop Make Play | CC98 | VOICE 0-63; PLAY SLICES 64-119; MAKE SLICES 120-127 |
| Output (choke) | P121 | OFF (OVERLAP) 0-14; OUT 1 (CHOKE) 15-28; OUT 2 (CHOKE) 29-42; OUT 3 (CHOKE) 43-56; OUT 4 (CHOKE) 57-71; OUT 5 (CHOKE) 72-85; OUT 6 (CHOKE) 86-99; OUT 7 (CHOKE) 100-113; OUT 8 (CHOKE) 114-127 |
| Pattern | P8 | OPEN (NO GATE) 0-7; 8THS 8-15; 16TH PULSE 16-23; QUARTERS 24-31; 3-3-2 32-39; OFFBEATS 40-47; TRANCE 48-55; GALLOP 56-63; HALF BAR 64-71; STUTTER END 72-79; SYNCOPATED 80-87; BUILD 88-95; SPARSE 96-103; BROKEN 104-111; RAMP UP 112-119; RAMP DOWN 120-127 |
| Pattern Rate | P9 | 0-127 (FREE 012 MS/STEP to MIDI CLOCK 1/2) |
| Pattern Smooth | P87 | SLEW 001 MS 0-15; SLEW 002 MS 16-31; SLEW 004 MS 32-47; SLEW 010 MS 48-63; SLEW 019 MS 64-79; SLEW 038 MS 80-95; SLEW 076 MS 96-111; SLEW 152 MS 112-127 |
| Chop Into | FZED 6 | OWN BANK 0-63; TARGET BANK 64-127 |
| Freeze Chop | FZED 15 | 64-127 lets go of the current chop; its slices stay in the bank as plain voices |
| Layout | FZED 26 | ONE KEY 0-31; SPREAD 32-63; SPREAD LOOP 64-95; LAST WIDE 96-127 |
| DCF Cutoff | CC74 | 0-127 |

### A.14 Slices

| Control | Message | Values |
| --- | --- | --- |
| Slice | P122 | SLICE 01 OF 08 0-15; SLICE 02 OF 08 16-31; SLICE 03 OF 08 32-47; SLICE 04 OF 08 48-63; SLICE 05 OF 08 64-79; SLICE 06 OF 08 80-95; SLICE 07 OF 08 96-111; SLICE 08 OF 08 112-127 |
| Slice Move | P123 | 0-47 (C-1 to B2) |
| Slice Lowest | P124 | 0-36 (-00 SEMITONES to -36 SEMITONES) |
| Slice Highest | P125 | 0-36 (+00 SEMITONES to +36 SEMITONES) |
| Slice Output | P127 | OFF (OVERLAP) 0-14; OUT 1 (CHOKE) 15-28; OUT 2 (CHOKE) 29-42; OUT 3 (CHOKE) 43-56; OUT 4 (CHOKE) 57-71; OUT 5 (CHOKE) 72-85; OUT 6 (CHOKE) 86-99; OUT 7 (CHOKE) 100-113; OUT 8 (CHOKE) 114-127 |
| Output (choke) | P121 | OFF (OVERLAP) 0-14; OUT 1 (CHOKE) 15-28; OUT 2 (CHOKE) 29-42; OUT 3 (CHOKE) 43-56; OUT 4 (CHOKE) 57-71; OUT 5 (CHOKE) 72-85; OUT 6 (CHOKE) 86-99; OUT 7 (CHOKE) 100-113; OUT 8 (CHOKE) 114-127 |
| Filter/Env/LFO1 | FZED 10 | SHARED 0-63; PER SLICE 64-127 |
| Loop Mode | CC86 | ONE-SHOT 0-42; ORIGINAL 43-84; LOOP 85-127 |
| Copy Voice | P126 | REARM 0-63; WAIT 64-119; COPY VOICE 120-127 |

### A.15 FX

| Control | Message | Values |
| --- | --- | --- |
| FX Type | CC112 | TAPEHACK 0-8; WAVEFOLDER 9-17; XOVER FUZZ 18-25; RECTIFIER 26-34; DECIMATOR 35-42; LINEAR CRUSH 43-51; BIT MANGLE 52-59; ECHO / COMB 60-68; POSITION 69-76; RING MOD 77-85; TUBE2 86-93; FILTER 94-110 (RH26: 94-102 was Karplus-Strong, removed for room); TAPEHACK > POCKEY2 111-119; POCKEY2 120-127 |
| Dry/Wet Mix | CC117 | 0-127 (WET 000% to WET 100%) |
| Live FX | CC119 | LIVE OFF 0-63; LIVE ON 64-127 |
| Render | CC118 | REARM 0-63; INACTIVE 64-119; RENDER 120-127 |
| Delete Unused (button) | CC100 | REARM 0-63; INACTIVE 64-119; DELETE UNUSED 120-127 |
| Normalise (button) | CC101 | REARM 0-63; INACTIVE 64-119; NORMALISE 120-127 |
| A/B (undo) | FZED 38 | REARM 0-63; A/B 120-127: swap the edit voice with the UNDO copy (Gills: SHIFT + RENDER) |

Effect parameters, by effect (in FX Type order):

| Effect | Control | Message | Values |
| --- | --- | --- | --- |
| Tapehack | Tape Input | CC115 | 0-127 (-INF DB to +20.0 DB) |
| Tapehack | Tape Output | CC116 | 0-127 (-INF DB to -0.7 DB) |
| Wavefolder | Fold Drive | CC115 | 0-127 (-INF DB to +20.0 DB) |
| Wavefolder | Fold Output | CC116 | 0-127 (-INF DB to -0.7 DB) |
| Wavefolder | Fold Bias | CC114 | 0-63 BIAS OFF (as before); 64-127 a bias of 0 to about half scale before the fold (RH31). The FZ shows F BIAS nnn (RH32) |
| Xover Fuzz | Xover Threshold | CC115 | 0-127 (THRESHOLD 000% to THRESHOLD 098%) |
| Xover Fuzz | Xover > Fuzz | CC116 | 0-127 (CROSSOVER to FUZZ) |
| Rectifier | Rectify | CC115 | OFF 0-3; PART HALF-WAVE 4-59; HALF-WAVE 60-67; PART FULL-WAVE 68-123; FULL-WAVE 124-127 |
| Rectifier | DC Trim | CC116 | 0-127 (100% TRIM to 000% TRIM) |
| Decimator | Hold | CC115 | 0-127 (HOLD 001 WORDS to HOLD 064 WORDS) |
| Linear Crush | Bits Derez Crush | CC113 | 2 BITS 0-33; 3 BITS 34-48; 4 BITS 49-58; 5 BITS 59-67; 6 BITS 68-75; 7 BITS 76-83; 8 BITS 84-89; 9 BITS 90-96; 10 BITS 97-101; 11 BITS 102-107; 12 BITS 108-112; 13 BITS 113-117; 14 BITS 118-122; 15 BITS 123-126; 16 BITS 127 |
| Linear Crush | Defreq | CC114 | 0-127 (DEFREQ CC 000 to DEFREQ CC 127) |
| Bit Mangle | Mangle High Bits | CC115 | 0-127 (XOR 0000 to XOR FE00) |
| Bit Mangle | Mangle Low Bits | CC116 | 0-127 (XOR 0000 to XOR 01FC) |
| Echo / Comb | Feedback / Damping | CC113 | 0 FEEDBACK OFF (one echo of the clean sound, as before); 1-127 FEEDBACK with damping 1 (bright) to 127 (dark); ONE ECHO only (RH30). The FZ shows FEEDBK nnn (RH32) |
| Echo / Comb | Echo Taps | CC114 | ONE ECHO 0-63; 3 REFLECTIONS 64-127 (the FZ shows TAPS nnn, RH32) |
| Echo / Comb | Echo Delay | CC115 | 0-127 (DELAY 001 WORDS to DELAY 8002 WORDS) |
| Echo / Comb | Echo Gain | CC116 | 0-127 (-100% to +100%) |
| Position | Position Type | CC115 | REVERSE 0-42; STUTTER 43-85; SCRAMBLE 86-127 |
| Position | Window | CC116 | 0-127 (WINDOW 016 WORDS to WINDOW 3968 WORDS) |
| Ring Mod | Ring Frequency | CC94 | 0-127 (RING CC 000 to RING CC 127) |
| Ring Mod | Ring Shape | CC95 | SINE 0-63; SQUARE 64-127 |
| Tube2 | Tube Pad | CC115 | 0-127 (000% to 100%; 127 = no pad) |
| Tube2 | Tube Amount | CC116 | 0-127 (000% to 100%) |
| Filter | Filter Type | CC94 | LOW-PASS 0-42; BAND-PASS 43-85; HIGH-PASS 86-127 |
| Filter | Cutoff | CC115 | 0-127 (CUTOFF 000 to CUTOFF 127) |
| Filter | Resonance | CC116 | 0-127 (RESONANCE 000 to RESONANCE 127) |
| Filter | Model (RH45b) | CC114 | SVF 0-31 (as before); LADDER 32-63; MS-20 64-95; SEM 96-127. SEM's CC94 sweeps LOW-PASS (0) through NOTCH (64) to HIGH-PASS (127) |
| Filter | Drive (RH45b) | CC113 | 0-127: x 1 to x 4 into LADDER, MS-20 and SEM (the SVF ignores it) |
| Tapehack > Pockey2 | Bits Derez Crush | CC113 | 4 BITS 0-9; 5 BITS 10-19; 6 BITS 20-29; 7 BITS 30-39; 8 BITS 40-49; 9 BITS 50-59; 10 BITS 60-68; 11 BITS 69-78; 12 BITS 79-88; 13 BITS 89-98; 14 BITS 99-108; 15 BITS 109-118; 16 BITS 119-127 |
| Tapehack > Pockey2 | Defreq | CC114 | 0-127 (DEFREQ CC 000 to DEFREQ CC 127) |
| Tapehack > Pockey2 | Tape Input | CC115 | 0-127 (-INF DB to +20.0 DB) |
| Tapehack > Pockey2 | Tape Output | CC116 | 0-127 (-INF DB to -0.7 DB) |
| Pockey2 | Bits Derez Crush | CC113 | 4 BITS 0-9; 5 BITS 10-19; 6 BITS 20-29; 7 BITS 30-39; 8 BITS 40-49; 9 BITS 50-59; 10 BITS 60-68; 11 BITS 69-78; 12 BITS 79-88; 13 BITS 89-98; 14 BITS 99-108; 15 BITS 109-118; 16 BITS 119-127 |
| Pockey2 | Defreq | CC114 | 0-127 (DEFREQ CC 000 to DEFREQ CC 127) |

### A.16 Bank builder

| Control | Message | Values |
| --- | --- | --- |
| Voice Pick | FZED 11 | one step per voice that holds a sound, every two values as the Gills counts PICK 01-64 (RH39): values 0-1 the first, 2-3 the next ... (past the last: the last; RH37). Empty slots are skipped. The picked voice shows on line 2 |
| Voice Select | FZED 12 | 64-127 selects the picked voice (voice mode only) |
| New Voice | CC16 | REARM 0-63; WAIT 64-119; NEW VOICE 120-127. Keep the FZED disk in the drive: the voice search is read from it (otherwise TOOLS NOT LOADED) |
| Copy Voice | P126 | REARM 0-63; WAIT 64-119; COPY VOICE 120-127 |
| Bank Select | CC14 | VOICE MODE 0-14; PLAY BANK 1 15-28; PLAY BANK 2 29-42; PLAY BANK 3 43-56; PLAY BANK 4 57-71; PLAY BANK 5 72-85; PLAY BANK 6 86-99; PLAY BANK 7 100-113; PLAY BANK 8 114-127 |
| Bank Add/Clear | CC15 | ADD THIS VOICE 0-31; REARM 32-95; CLEAR CHANNEL 96-127 |
| Chop Into | FZED 6 | OWN BANK 0-63; TARGET BANK 64-127 |
| Freeze Chop | FZED 15 | 64-127 lets go of the current chop; its slices stay in the bank as plain voices |

## Appendix B: What Changes Live

**Live** means a note that is already sounding changes as you move the control. **Next note** means the setting is stored straight away, but you hear it from the next note you play; a held note keeps what it started with. Commands act at once when triggered.

| Page | Live | Next note | Notes |
| --- | --- | --- | --- |
| Filter / Keys | DCF Cutoff, DCQ Resonance, Tape Speed | Original Key, Lowest Key, Highest Key | Tape Speed shifts held notes by octaves |
| ADSR | DCA and DCF Attack, Decay, Sustain Level, Release | Vel > Amp Level, Vel > Flt Level | A rate change is heard while that stage is still running; once a stage has finished there is nothing left to change |
| Envelope Stages | Amp and Flt Rate and Level for every step, Sustain Step, End Step | | Held notes that haven't been released re-enter their sustain step |
| LFO 1 | Rate, Waveform, Attack, Pitch, Amp, Filter and Res Depth | LFO1 Delay | The delay is counted from the start of each note |
| LFO 2 | Rate / Division, Shape, Mode, Destination, Depth, Destination 2, Depth 2 | Delay, Fade-In | Delay and fade-in start again with each note (or each retrigger) |
| Key / Velocity | | Every control | Velocity, key follow and rate scaling are worked out when a note starts |
| Controllers | | | Mod wheel, foot and aftertouch depths and the Amp, Filter and Res offsets take effect the next time that wheel, pedal or aftertouch moves. Glide Time and Glide Mode apply to the next glide |
| Mod Matrix | Every source, destination and amount | | |
| Play / Loop | Sample End, Loop Start, Loop End, Loop Crossfade, Window Position | Sample Start, Play Mode, Loop Mode | Window Snap applies to later window moves. |
| Stretch | | Every setting, and Stretch On/Off | A stretch is a set of loops, and like any loop-mode change it is heard from the next note |
| Record | | Rate, Length, Input Gain, Auto Trig Level, Norm Filter | They apply to the next recording. Arm, Start, Auto and Stop are commands |
| Capture | Amp+Flt Release | Rate, Length, Input Gain, Hold, Transpose, Sync, the chord settings and Fade | Capture settings apply to the next take. Capture On/Off and Recapture are commands |
| Chop / Pattern | Pattern, Pattern Rate, Pattern Smooth, DCF Cutoff | Output (Choke) | Sensitivity, Mode/Snap and Slice Count apply when you next make slices. Make / Play, Chop Into and Freeze Chop are commands |
| Slices | | Slice Move, Lowest, Highest, Output, Loop Mode | Slice chooses which slice the other controls edit; Filter/Env/LFO1 chooses where those edits go. Copy Voice is a command |
| FX | Every effect setting, while Live FX is on | | With Live FX off, the settings are used when you Render. Render, Normalise and Delete Unused are commands that change the sample |
| Bank Builder | | | Voice Pick, Voice Select, New Voice and Bank Add/Clear are commands; bank selection changes what the next note plays |

## Software And Data

**FZED optional software** runs on the FZ hardware and performs the sound, editing, modulation and capture operations. **The FZED browser editor** runs on the computer and sends MIDI instructions to it. Both parts are needed for the browser controls to operate the hardware as described.

The optional-software disk, audio samples, FZ voice files, browser settings JSON and USER_FZ.BIN preset bank are different resources. A browser settings file is not a replacement for a saved sample or voice. Keep separate backups of the sounds and the settings needed to recreate them.

## Credits And Licence

### Airwindows

FZED's Airwindows-derived effects processing, including the adapted Pockey2 and Tube2 algorithms, credits **Chris Johnson / Airwindows**. The FZED optional software adapts that processing for the Casio hardware; these are not unmodified desktop plug-ins, and identical output is not guaranteed. The FZED browser editor controls the hardware over MIDI and does not run these audio algorithms itself.

Airwindows publishes its code under the **MIT License**. The repository licence is copyright (c) 2018 Chris Johnson. The Pockey2 and Tube2 processing files additionally state: **Copyright (c) 2016 airwindows, Airwindows uses the MIT license**. Both attributions are retained here. This is not an official Airwindows release and does not imply endorsement.

Sources: [Airwindows licence](https://github.com/airwindows/airwindows/blob/master/LICENSE), [Pockey2 source](https://github.com/airwindows/airwindows/blob/master/plugins/WinVST/Pockey2/Pockey2Proc.cpp), [Tube2 source](https://github.com/airwindows/airwindows/blob/master/plugins/WinVST/Tube2/Tube2Proc.cpp).

The complete upstream repository licence follows. It is also supplied as `LICENSE_AIRWINDOWS.txt`. Its copyright and permission notice must accompany copies or substantial portions of the Airwindows-derived software. This notice applies to those portions; it does not declare all unrelated FZED code to be MIT-licensed.

```text
MIT License

Copyright (c) 2018 Chris Johnson

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
