---
jupytext:
  formats: md:myst
  text_representation:
    extension: .md
    format_name: myst
kernelspec:
  display_name: Python 3
  language: python
  name: python3
---

(sec-pads-strings)=
# Pads and Strings

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import librosa
import librosa.display
import IPython.display as ipd
```

A *pad* is a sound that fills the space behind everything else.
It carries the harmony, has a soft beginning and a soft end, and it never draws too much attention.
But if it were completely static, we would get tired of it after a few seconds.
So the art of making pads is to create a sound that stays the same **and** is always changing.

In this section, we look at four recipes, each with its own answer to the question of where the movement comes from:

1. **many detuned voices** (supersaw and warm pad),
2. **delay lines** that wobble (string ensemble),
3. **partials** that come and go (evolving pad), and
4. **random phases** (frozen sound).

In contrast to [drones](drones.md), pads are played with chords.
Therefore, each recipe is a ``SynthDef`` with a ``gate``: it starts when we press the key and fades out after we release it.

## Supersaw

A single [sawtooth wave](sec-sawtooth-wave) is bright, but it sounds thin and lifeless because every period looks exactly like the last one.
In the 1990s, the Roland JP-8000 synthesizer became famous for a simple solution: it plays seven sawtooth waves at once, all slightly out of tune.

We already know the effect of two detuned oscillators from the section about [drones](drones.md): a regular *beating*.
With seven voices there are 21 pairs, and each of them beats at its own speed.
We no longer hear individual beats but a rich, shimmering sound.

```isc
(
SynthDef(\supersaw, {
    arg out = 0, 
        freq = 220, 
        detune = 0.2, 
        cutoff = 7000, 
        attack = 0.02, 
        release = 0.5, 
        gate = 1,
        amp = 0.1;

    var offsets, sig, env;

    // seven voices, detune is the maximal deviation in semitones
    offsets = [-1, -0.7, -0.25, 0, 0.41, 0.59, 0.94];
    sig = Saw.ar(freq * (offsets * detune).midiratio);

    // a different tiny delay for each voice, otherwise they all start in phase
    sig = DelayN.ar(sig, 0.02, { Rand(0.0, 0.02) }!7);

    sig = Splay.ar(sig);           // spread the voices from left to right
    sig = HPF.ar(sig, freq * 0.7); // remove the rumble below the fundamental
    sig = LPF.ar(sig, cutoff);

    env = EnvGen.kr(Env.asr(attack, 1, release), gate, doneAction: Done.freeSelf);
    Out.ar(out, sig * env * amp);
}).add;
)
```

Note that the offsets are neither evenly spaced nor symmetric.
If they were, many pairs would beat at the same speed, and we would hear a regular pulse again.

Listen to the same note with a ``detune`` of 0, 0.1, 0.3 and 1 {term}`semitone <Semitone>`:

```isc
(
Pbind(
    \instrument, \supersaw,
    \midinote, 45,
    \detune, Pseq([0, 0.1, 0.3, 1]),
    \dur, 3,
    \legato, 0.8,
    \amp, 0.25
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-supersaw-detune.mp3')
```

The spectrum shows what happens.
Each partial of the single sawtooth becomes a group of seven neighboring partials, and since detuning is a multiplication, the groups get wider for higher partials:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-supersaw-spectrum
    caption: Spectrum of the first eight partials of a note at 110 Hz without detuning and with a detuning of 0.3 semitones.
---
y, sr = librosa.load('../../../sounds/pad-supersaw-detune.mp3', sr=None)
fig, axs = plt.subplots(2, 1, figsize=(10, 5), sharex=True, sharey=True)
for ax, start, label in zip(axs, [0.3, 6.3], ['detune: 0', 'detune: 0.3']):
    part = y[int(start*sr):int((start+2.1)*sr)]
    n_fft = 2**19
    Y = np.abs(np.fft.rfft(part*np.hanning(len(part)), n_fft))
    f = np.fft.rfftfreq(n_fft, 1/sr)
    m = (f > 50) & (f < 930)
    ax.plot(f[m], 20*np.log10(Y[m]/np.max(Y) + 1e-6))
    ax.set_ylim(-60, 3)
    ax.set_title(label)
    ax.set_ylabel('Magnitude (dB)')
axs[1].set_xlabel('Frequency (Hz)')
fig.tight_layout();
```

A small ``detune`` sounds warm, a medium one wide, and a large one simply out of tune.
Of course, the supersaw wants to be played with chords:

```isc
(
Pbind(
    \instrument, \supersaw,
    \midinote, Pseq([
        [45, 57, 64, 69, 72],  // Am
        [41, 57, 65, 69, 72],  // F
        [48, 55, 64, 67, 72],  // C
        [43, 55, 62, 67, 71]   // G
    ]),
    \dur, 2,
    \legato, 0.95,
    \detune, 0.25,
    \amp, 0.16
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-supersaw-chords.mp3')
```

## A Warm Pad

The supersaw is loud and shiny.
For a pad in the background we want the opposite: dark, soft, and slow.
We keep the idea of detuned voices but change three things:

+ **Drift:** The tuning of each voice wanders slowly and randomly, as if the oscillators of an old analog synthesizer were warming up.
+ **Filter:** A resonant [low-pass filter](sec-lowpass-filter) removes most of the high frequencies. It opens more slowly than the volume rises, so the sound "blooms".
+ **Time:** Attack and release take seconds instead of milliseconds. Consecutive chords overlap and melt into each other.

```isc
(
SynthDef(\warmPad, {
    arg out = 0, 
        freq = 220, 
        cutoff = 1400, 
        attack = 2, 
        release = 3, 
        gate = 1, 
        amp = 0.1;

    var drift, sig, bloom, breathe, env;

    drift = { LFNoise1.kr(Rand(0.1, 0.4)).range(-0.1, 0.1) }!4;
    sig = Saw.ar(freq * drift.midiratio);
    sig = sig + (SinOsc.ar(freq * [1, 1, 0.5, 0.5]) * 0.4); // a solid foundation

    bloom = EnvGen.kr(Env.adsr(attack * 1.7, 3, 0.5, release), gate);
    breathe = SinOsc.kr(Rand(0.05, 0.12), Rand(0, 2pi)).range(0.75, 1.25);
    sig = RLPF.ar(sig, (bloom * breathe * cutoff + 200).clip(100, 12000), 0.7);

    sig = Splay.ar(sig, 0.8);

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

How should we choose the chords?
For a pad, it is best if the notes move as little as possible.
In the following progression, most notes are shared by neighboring chords or move by a single step, while only the bass jumps.
The same chords as jumping [triads](sec-triads) in root position would sound clumsy.

```isc
(
Pbind(
    \instrument, \warmPad,
    \midinote, Pseq([
        [45, 60, 64, 67, 71],  // Am9
        [41, 60, 64, 67, 69],  // Fmaj9
        [48, 59, 62, 64, 67],  // Cmaj9
        [43, 59, 62, 64, 69]   // G6/9
    ]),
    \dur, 5.5,
    \legato, 1,
    \amp, 0.12
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-warm.mp3')
```

## String Ensemble

How do you turn one violin into an orchestra?
If many violins play the same note, they are never exactly in tune, and never exactly in time.
In the 1970s, *string machines* such as the ARP Solina imitated this with a clever and cheap trick.
They did not use many oscillators but only **one** signal, and sent it through three delay lines whose delay times change periodically.

Why does this work?
If the delay time gets shorter, we read the signal faster than it was written, so the pitch rises.
If it gets longer, the pitch falls.
It is the Doppler effect: the siren of an ambulance is higher when it approaches and lower when it moves away.
So each delay line gives us a copy with its own *vibrato*, and the copies are always slightly out of tune with each other.
This effect is called *chorus* or *ensemble*.

Each delay is modulated by two sine waves, a slow one (0.6 Hz) and a fast one (6 Hz).
The three delay lines are shifted by a third of a period relative to each other such that they never move in the same direction:

```isc
(
SynthDef(\strings, {
    arg out = 0, 
        freq = 440, 
        ensemble = 1, 
        attack = 0.4, 
        release = 0.9, 
        gate = 1, 
        amp = 0.1;

    var dry, wet, sig, env;

    dry = Saw.ar(freq) + (Saw.ar(freq * 2) * 0.4);  // a note and its octave
    dry = LPF.ar(HPF.ar(dry, 250), 5500) * 0.5;

    wet = 3.collect({ |i|
        var phase = i * 2pi / 3;
        var time = 0.01
            + SinOsc.kr(0.6, phase, 0.0024)
            + SinOsc.kr(6, phase, 0.0003);
        DelayC.ar(dry, 0.05, time);
    });
    wet = Splay.ar(wet, 0.9) * 1.4;

    sig = XFade2.ar(dry!2, wet, ensemble * 2 - 1);

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

First you hear the plain oscillators, and then the same chords with the ensemble effect:

```isc
(
Pbind(
    \instrument, \strings,
    \midinote, Pseq([[50, 62, 65, 69], [48, 64, 67, 72]], 2),
    \ensemble, Pseq([0, 0, 1, 1]),
    \dur, 3,
    \legato, 0.9,
    \amp, 0.14
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-strings.mp3')
```

## Evolving Partials

So far, we started with a rich waveform and made it move.
With [additive synthesis](sec-additive-synthesis) we can control each partial individually.
In this recipe, each partial gets its own slow random volume, position, and a tiny random detuning.
The sound never repeats itself: one moment the third partial glows, the next it is gone, and the seventh takes over.

```isc
(
SynthDef(\partials, {
    arg out = 0, 
        freq = 110, 
        speed = 0.3, 
        attack = 3, 
        release = 4, 
        gate = 1, 
        amp = 0.1;
    var sig, env;
    sig = Mix.fill(16, { |i|
        var n = i + 1;
        var partial = SinOsc.ar(freq * n * Rand(0.998, 1.002), Rand(0, 2pi));
        // squaring makes the quiet moments longer
        var volume = LFNoise1.kr(speed * Rand(0.6, 1.6)).range(0, 1).squared;
        Pan2.ar(partial, LFNoise1.kr(0.1), volume / (n ** 0.6));
    });

    env = EnvGen.kr(
        Env.asr(attack, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );

    Out.ar(out, sig * env * amp);
}).add;
)
```

Since all partials belong to a [harmonic series](sec-harmonic-series), even two notes, here a fifth, are enough to create a whole landscape:

```isc
(
Pbind(
    \instrument, \partials,
    \midinote, Pseq([[45, 52]]),
    \dur, 12,
    \legato, 1,
    \amp, 0.18
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-partials.mp3')
```

Try ``speed: 4`` for a nervous, glittering version.

## Freezing a Sound

The last recipe can turn **any** sound into a pad: we stop the time.

Remember that the [short-time Fourier transform](sec-stft) cuts a signal into short frames and describes each of them by magnitudes and phases.
The magnitudes tell us which frequencies are present, that is, they contain the *timbre*.
So we take the magnitudes of one single frame and use them again and again.

But what about the phases?
If we repeated them too, we would hear the same short snippet in a loop, like a broken CD player.
Instead, we use **random** phases for each frame.
We simply take them from white noise:

1. ``PV_MagFreeze`` holds the magnitudes as soon as its second argument is greater than zero.
2. ``PV_CopyPhase`` combines the magnitudes of the first signal with the phases of the second.

Here, the sound we freeze is a plucked string made by [Pluck](https://doc.sccode.org/Classes/Pluck.html), see section [Physical Modeling](sec-pm).
We do everything twice with independent noise, one time for each speaker, which gives us a wide stereo image for free:

```isc
(
SynthDef(\frozen, {
    arg out = 0, 
        freq = 440, 
        hold = 1, 
        release = 3, 
        gate = 1, 
        amp = 0.1;
    var pluck, frozen, env, rise;

    pluck = Pluck.ar(PinkNoise.ar, Impulse.kr(0), 0.05, freq.reciprocal, 5, 0.3);
    pluck = LeakDC.ar(pluck);

    frozen = {
        var chain, noise;
        chain = FFT(LocalBuf(8192), pluck, 0.25, 1);
        chain = PV_MagFreeze(chain, Line.kr(0, 1, 0.4) >= 1); // freeze after 0.4 seconds
        noise = FFT(LocalBuf(8192), WhiteNoise.ar, 0.25, 1);
        IFFT(PV_CopyPhase(chain, noise), 1);
    }!2;

    rise = EnvGen.kr(Env([0, 0, 1], [0.4, 1.5], \sine));

    env = EnvGen.kr(
        Env.asr(0.001, 1, release, \sine), 
        gate, 
        doneAction: Done.freeSelf
    );
    
    Out.ar(out, (pluck + (frozen * rise * hold)) * env * amp * 3);
}).add;
)
```

First you hear the strings alone, and then a second time with the frozen sound:

```isc
(
Pbind(
    \instrument, \frozen,
    \midinote, Pseq([[57, 64, 71, 72]], 2),
    \hold, Pseq([0, 1]),
    \strum, 0.15,
    \dur, Pseq([5, 9]),
    \legato, 1,
    \amp, 0.3
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-frozen.mp3')
```

In the spectrogram, the partials of the first chord fade away, the higher ones first.
In the second one, they continue as horizontal bands:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 800px
  figure:
    name: fig-frozen
    caption: Spectrogram of a plucked chord (left) and of the same chord frozen after 0.4 seconds (right).
---
y, sr = librosa.load('../../../sounds/pad-frozen.mp3', sr=None)
C = np.abs(librosa.stft(y, n_fft=4096, hop_length=512))
fig, ax = plt.subplots(figsize=(10, 4))
librosa.display.specshow(librosa.amplitude_to_db(C, ref=np.max, top_db=70), sr=sr, hop_length=512, x_axis='time', y_axis='linear', cmap='magma', ax=ax)
ax.set_ylim(0, 4000)
ax.set_xlabel('Time (s)')
ax.set_ylabel('Frequency (Hz)')
fig.tight_layout();
```

The size of the frames matters.
With 8192 samples, i.e., about 0.19 seconds, we have a fine frequency resolution and the result is smooth.
Try 512 and the frozen strings turn into colored noise.
Of course, you can replace the string by a recording of your voice, a piano, or a door.

## A Small Piece

Let us combine the recipes to a miniature.
Three layers are enough:

+ the warm pad carries the chords,
+ frozen strings add a few single notes above it, and
+ a string ensemble enters for the last two chords.

All of them share the same room.
We use a separate synth for this which reads the sum of all sounds from the bus, adds reverberation, and writes the result back.
A few [all-pass filters](sec-all-pass) in front of the reverb smear the sound even more.

```isc
(
SynthDef(\hall, {
    arg out = 0, mix = 0.35;
    var dry, wet;
    dry = In.ar(out, 2);
    wet = HPF.ar(dry, 150);
    [0.0437, 0.0317, 0.0191].do({ |delay|
        wet = AllpassN.ar(wet, 0.1, delay * [1, 1.07], 2);
    });
    wet = FreeVerb2.ar(wet[0], wet[1], 1, 0.95, 0.4);
    ReplaceOut.ar(out, (dry * (1 - (mix * 0.5))) + (wet * mix * 1.5));
}).add;
)
```

It is important that this synth comes **after** all the others, so we add it to the tail of the group.
Remember to free it at the end, e.g. by pressing *Cmd* + *.* (or *Ctrl* + *.*).

```isc
(
Synth(\hall, addAction: \addToTail);

Ppar([
    Pbind(
        \instrument, \warmPad,
        \midinote, Pseq([
            [45, 60, 64, 67, 71],
            [41, 60, 64, 67, 69],
            [48, 59, 62, 64, 67],
            [43, 59, 62, 64, 69],
            [45, 60, 64, 67, 71]
        ]),
        \dur, Pseq([6, 6, 6, 6, 8]),
        \legato, 1,
        \amp, 0.09
    ),
    Pbind(
        \instrument, \frozen,
        \midinote, Pseq([\rest, 76, 83, 79, 72, 76, 74, 67, 71, 69, 74, 76]),
        \dur, Pseq([2, 2, 3, 2.5, 3, 3, 2.5, 3.5, 2.5, 2, 2, 4]),
        \legato, 1.2,
        \amp, Pwhite(0.25, 0.35)
    ),
    Pbind(
        \instrument, \strings,
        \midinote, Pseq([\rest, [71, 76], [72, 76]]),
        \dur, Pseq([18, 6, 8]),
        \attack, 3,
        \release, 4,
        \amp, 0.035
    )
]).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/pad-miniature.mp3')
```

Some ideas to go on:

+ Exchange the roles: what happens if the frozen strings carry the chords and the warm pad plays the melody?
+ Let the chords come from a [Markov chain](../../composing/algorithmic-composition/2-markov-chains.md).
+ Put a [soundscape](sec-soundscapes) underneath. A pad and a bit of rain are half an ambient album.
+ Control ``cutoff`` with a mouse or a MIDI controller. A pad comes to life if you *play* its filter.
