# Original audio, before loudness normalisation

These are the files exactly as they shipped before the loudness pass. They are
kept so nothing is lost, and they are not part of the build: no Gradle source
set and no Flutter asset entry points at this folder.

The files that ship live in two places, and both were replaced with the same
normalised audio:

- `android/app/src/main/res/raw/` - what the adhan receiver plays (alarm stream)
- `assets/audio/adhan/` - what the in-app preview plays (media stream)

## What the normalisation did

Two-pass ffmpeg `loudnorm`, then MP3 re-encoded with libmp3lame, mono at 32 kbps
and stereo at 48 kbps, sample rate and channel count kept exactly as they were.

- the twelve adhan files: -14 LUFS integrated, true peak held at -1.5 dBTP
- `prayer_reminder_call.mp3` and `pre_adhan_ela_salati.mp3`: about -12 LUFS,
  true peak at or below -1.5 dBTP
- `pre_adhan_cut1.mp3` is unchanged. Its crest factor is about 14 dB, so at a
  true peak of -1.5 dBTP the loudest it can be is roughly -15.8 LUFS, and every
  attempt to push it louder only squashed its attack and made it quieter. It is
  left as it was rather than distorted.

Durations were checked against the originals after encoding; none moved by more
than 0.13 s.
