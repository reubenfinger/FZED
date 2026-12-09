# Regression (RH41)

    sh ../build.sh BASE.img          # the build: fzedflat.bin, fzed.map, FZ1_FZED.img in work/fzed
    python3 regress.py ..            # every test, two at a time (about 10 minutes on two cores)
    python3 regress.py .. --smoke    # the quick set (about 2 minutes)
    python3 regress.py .. --only pick37,rep40

- The list is `TESTS` in regress.py. Tests that compare against an older build use the fixed builds in `baselines/`
  (RH28, RH28 with the filter overlay, RH30).
- Each test runs with its own TMPDIR. regress.py copies the build's fzedflat.bin / fzed.map here first, for the tests
  that read them from this folder (VER=fzed); those copies are not kept in git.
- The emulator (emu.py, uart.py, t8g2.py) runs the idle delay loop (L6398: nop / loop) in one go and takes the
  commonest opcodes from a table; both give exactly the same results as before (the whole list was run both ways).
