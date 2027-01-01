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

(sec-envelope)=
(sec-envelopes)=
# Envelopes

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import numpy as np
import matplotlib.pyplot as plt

def env(levels, times, curves=-4, release_node=None, gate=None, sr=2000, tail=0.0):
    """Compute an envelope like EnvGen does (curves given as numbers or names)."""
    n = len(times)
    curves = curves if isinstance(curves, list) else [curves]*n
    def seg(a, b, d, c):
        x = np.arange(max(int(round(d*sr)), 1))/max(int(round(d*sr)), 1)
        if c == 'lin' or c == 0:
            return a + (b - a)*x
        if c == 'exp':
            return a*(b/a)**x
        if c == 'sin':
            return a + (b - a)*(0.5 - 0.5*np.cos(np.pi*x))
        return a + (b - a)*(1 - np.exp(x*c))/(1 - np.exp(c))
    if release_node is None:
        y = np.concatenate([seg(levels[i], levels[i+1], times[i], curves[i]) for i in range(n)])
    else:
        r = release_node
        y = np.concatenate([seg(levels[i], levels[i+1], times[i], curves[i]) for i in range(r)])
        g = int(round(gate*sr))
        y = y[:g] if len(y) >= g else np.concatenate([y, np.full(g - len(y), levels[r])])
        start = y[-1]
        for i in range(r, n):
            y = np.concatenate([y, seg(start, levels[i+1], times[i], curves[i])])
            start = levels[i+1]
    y = np.concatenate([y, np.full(int(tail*sr) + 1, levels[-1])])
    return np.arange(len(y))/sr, y
```

What is the difference between a piano and an organ?
Part of the answer is the waveform.
But a large part is something else: the sound of a piano starts suddenly and fades away, while the sound of an organ stays until the finger leaves the key.

A curve that describes how something changes during a note is called an *envelope*.
Almost every synth in this book has one, and most of the interesting ones have several.
On this page we look at them more closely.

## One Wave, Five Sounds

The following function plays the same dull sawtooth wave each time.
Only the envelope is different.

```isc
(
~listen = { |env|
    {
        var sig = LPF.ar(Saw.ar(220 * [1, 1.003], 0.6), 1800);
        sig * EnvGen.ar(env, doneAction: Done.freeSelf);
    }.play(fadeTime: 0);
};
)

~listen.(Env.perc(0.002, 0.15));             // plucked and muted
~listen.(Env.perc(0.005, 2));                // plucked, fades away
~listen.(Env.linen(0.03, 1.2, 0.08));        // an organ
~listen.(Env([0, 1, 0], [1.2, 0.8], \sin));  // bowed
~listen.(Env.perc(1.5, 0.01, curve: 4));     // played backwards
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-one-wave.mp3')
```

Our ears pay great attention to the first moments of a sound.
A fast start tells us that something was *hit* or *plucked*, a slow one that something was *bowed* or *blown*.

Without ``fadeTime: 0``, SuperCollider would add a small envelope of its own, because ``{ ... }.play`` fades in for 0.02 seconds.
This is good for our ears but would soften the attack we want to listen to.

## Env and EnvGen

Two classes work together:

+ [Env](https://doc.sccode.org/Classes/Env.html) is the **shape**. It is only a description, like a drawing on paper.
+ [EnvGen](https://doc.sccode.org/Classes/EnvGen.html) is the **machine**, a [unit generator](sec-ugens) that runs along the shape and outputs the current value.

A shape consists of *levels*, the *times* it takes to get from one level to the next, and *curves*:

```isc
Env([0, 1, 0.3, 0], [0.1, 0.2, 0.7], [0, -4, -4]).plot;
```

There is always one more level than there are times: four points are connected by three segments.
Start with ``plot`` whenever you are not sure what your envelope looks like.

There are two ways to write the same thing.
Both of them appear in this book:

```isc
EnvGen.kr(Env.perc(0.01, 1), doneAction: Done.freeSelf);
Env.perc(0.01, 1).kr(doneAction: Done.freeSelf);
```

An envelope at control rate, i.e., ``kr``, is cheaper and good enough most of the time.
At audio rate, i.e., ``ar``, it can be more precise.
Use ``ar`` if the attack is only one or two milliseconds long.

## Ready-made Shapes

You rarely have to write down the levels yourself, because the common shapes have names:

| Shape | Arguments | Good for |
|:------|:----------|:---------|
| ``Env.perc`` | attack, release | drums, bells, plucked strings |
| ``Env.linen`` | attack, sustain **time**, release | notes of a known length |
| ``Env.sine`` | duration | soft swells, grains |
| ``Env.asr`` | attack, sustain **level**, release | organs, pads |
| ``Env.adsr`` | attack, decay, sustain **level**, release | nearly everything played on a keyboard |

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-env-shapes
    caption: Six envelopes. For the last three, a key is held during the gray area. When it is released, the envelope falls to zero.
---
shapes = [
    ('Env.perc(0.01, 1)', dict(levels=[0, 1, 0], times=[0.01, 1]), None),
    ('Env.linen(0.2, 0.6, 0.4)', dict(levels=[0, 1, 1, 0], times=[0.2, 0.6, 0.4], curves='lin'), None),
    ('Env.sine(1.2)', dict(levels=[0, 1, 0], times=[0.6, 0.6], curves='sin'), None),
    ('Env.asr(0.2, 1, 0.5)', dict(levels=[0, 1, 0], times=[0.2, 0.5], release_node=1, gate=0.9), 0.9),
    ('Env.adsr(0.05, 0.3, 0.5, 0.5)', dict(levels=[0, 1, 0.5, 0], times=[0.05, 0.3, 0.5], release_node=2, gate=0.9), 0.9),
    ('the same, key released early', dict(levels=[0, 1, 0.5, 0], times=[0.05, 0.3, 0.5], release_node=2, gate=0.12), 0.12)]
fig, axs = plt.subplots(2, 3, figsize=(10, 4.6), sharex=True, sharey=True)
for ax, (title, args, gate) in zip(axs.flat, shapes):
    if gate:
        ax.axvspan(0, gate, color='0.9')
    ax.plot(*env(**args, tail=0.1), linewidth=2)
    ax.set_title(title, fontsize=10)
    ax.set_xlim(-0.05, 1.5)
for ax in axs[1]:
    ax.set_xlabel('Time (seconds)')
for ax in axs[:, 0]:
    ax.set_ylabel('Level')
fig.tight_layout();
```

The most common envelope has four stages, and its name ``adsr`` consists of their first letters:

1. **Attack** is the **time** it takes to rise from zero to the peak. It begins when the key is pressed.
2. **Decay** is the **time** it takes to fall from the peak to the sustain level.
3. **Sustain** is the **level** that is held until the key is released.
4. **Release** is the **time** it takes to fall from there to zero after the key is released.

```{figure} ../../../figs/sounddesign/terms/adsr-env.png
---
width: 400px
name: fig-adrs-env
---
ADSR envelope with an attack of 1 second, a decay of 2 seconds, a sustain level of 0.6, and a release of 4 seconds.
```

Be careful with the word *sustain*.
For ``linen`` it is a **time**, for ``asr`` and ``adsr`` it is a **level**.

If none of the shapes fits, draw your own.
This one hits the note again and again, a little softer each time:

```isc
(
{
    var env, sig;
    env = EnvGen.ar(
        Env([0, 1, 0.1, 0.7, 0.07, 0.5, 0.05, 0.3, 0], [0.005, 0.25, 0.005, 0.25, 0.005, 0.25, 0.005, 1], -4),
        doneAction: Done.freeSelf
    );
    sig = LPF.ar(Saw.ar(midicps([57, 60, 64, 67]), 0.5), 2500);
    Splay.ar(sig) * env;
}.play(fadeTime: 0);
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-own-shape.mp3')
```

### Imitating an Instrument

If we want to recreate the sound of a real instrument, we have to match at least its envelope.
A violin has a long attack: the sound grows while the bow gets faster.
A piano has a very short attack (only a few milliseconds).
After that, the sound fades away, first quickly and then slowly, and it ends soon after the key is released.

The following code is a first sketch of a piano.
It combines a [sawtooth wave](sec-sawtooth-wave), a [low-pass filter](sec-lowpass-filter) to eliminate the harshness, and an envelope with three stages.
There is no sustain because the key is only struck briefly.

```isc
{
    var sig, attack, decay, release;
    attack = 0.01;
    decay = 0.07;
    release = 0.3;
    sig = LPF.ar(LFSaw.ar(69.midicps), 2 * 69.midicps) ! 2;
    sig * EnvGen.kr(Env([0, 1, 0.5, 0], [attack, decay, release]), doneAction: Done.freeSelf) * 0.5;
}.play(fadeTime: 0);
```

## Curves

How do we get from 1 to 0?
In a straight line, or fast at first and then slower and slower?
The third argument of ``Env`` decides, either for all segments at once or, if you use a list, for each of them.

A number bends the line:

+ ``0`` is a straight line,
+ a **negative** number changes fast at first and slowly at the end,
+ a **positive** number changes slowly at first and fast at the end.

There are also names such as ``\lin``, ``\sin``, and ``\exp``.

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-env-curves
    caption: Left, a decay with different curves. Right, the same decays in decibels, which is closer to what we hear.
---
decays = [('4', 0, 4), ('0, i.e., \\lin', 0, 'lin'), ('-4', 0, -4), ('-8', 0, -8), ('\\exp, from 1 to 0.001', 0.001, 'exp')]
fig, axs = plt.subplots(1, 2, figsize=(10, 3.4))
for label, end, c in decays:
    t, y = env([1, end], [1], c)
    axs[0].plot(t, y, linewidth=2, label=label)
    axs[1].plot(t, 20*np.log10(np.maximum(y, 1e-5)), linewidth=2, label=label)
axs[0].set_ylabel('Level')
axs[1].set_ylabel('Level (dB)')
axs[1].set_ylim(-62, 3)
axs[1].legend(title='curve', fontsize=8, loc='lower left')
for ax in axs:
    ax.set_xlabel('Time (seconds)')
fig.tight_layout();
```

Listen to the same tone with three different decays of two seconds:

```isc
(
~decay = { |env|
    {
        var sig = SinOsc.ar(440 * [1, 2, 3, 4], 0, [0.2, 0.1, 0.06, 0.04]).sum;
        sig * EnvGen.ar(env, doneAction: Done.freeSelf) ! 2;
    }.play(fadeTime: 0);
};
)

~decay.(Env([0, 1, 0], [0.005, 2], \lin));
~decay.(Env([0, 1, 0], [0.005, 2], -4));
~decay.(Env([0.001, 1, 0.001], [0.005, 2], \exp));
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-curves.mp3')
```

The straight line does not sound straight at all.
The tone seems to stay for a long time, and then it is suddenly gone.
The reason is that we hear *ratios*: going from 1 to 0.5 is as big a step for us as going from 0.02 to 0.01.
The right side of {numref}`Fig. {number} <fig-env-curves>` shows it, the straight line falls off a cliff at its end.

The ``\exp`` curve is the opposite, in decibels it is a straight line.
Strings, bells, and drums decay roughly like this.
The value ``-4``, which ``perc``, ``asr``, and ``adsr`` use if you do not say otherwise, is a compromise between the two.

```{admonition} No zeros for exponential curves
:class: attention
``\exp`` multiplies the level by the same factor again and again, and in this way you can never reach 0 or leave it.
Use a small number such as ``0.001`` instead.
```

(sec-gate)=
## How Long Is a Note?

``perc``, ``linen``, and ``sine`` have a **fixed length**.
As soon as the note starts, its end is determined, which is right for a drum.

But if you press a key of an organ, no one knows how long you will hold it.
For this, we need a *gate*.
The gate is open, i.e., 1, as long as the key is held.
The envelope waits at its sustain level.
When the gate closes, i.e., becomes 0, the release begins.

``Env.asr`` and ``Env.adsr`` need a gate, so our synth gets an argument for it:

```isc
(
SynthDef(\held, {
    arg freq = 220, amp = 0.2, gate = 1;
    var sig, env;
    env = EnvGen.kr(Env.adsr(0.02, 0.3, 0.5, 0.6), gate, doneAction: Done.freeSelf);
    sig = LPF.ar(Pulse.ar(freq * [1, 1.004], 0.4), freq * 6);
    Out.ar(0, sig * env * amp);
}).add;
)

~note = Synth(\held);   // press the key ...
~note.release;          // ... and release it

~note = Synth(\held, [\freq, 330]);
~note.release(4);       // release it slowly, within 4 seconds
```

``~note.release`` does the same as ``~note.set(\gate, 0)``.
Always call this argument ``gate``: this is the name that ``release`` and the patterns look for.

Patterns open and close the gate for you.
``\dur`` tells how long to wait for the next note and ``\legato`` which part of this time the key is held.
A value of ``0.2`` gives short, separate notes.
With ``1`` the key is held until the next note starts, and with larger values the notes overlap.

```isc
(
Pbind(
    \instrument, \held,
    \scale, Scale.minor,
    \degree, Pseq([0, 2, 4, 7, 6, 4, 2, 1], 3),
    \octave, 4,
    \dur, 0.3,
    \legato, Pstep([0.2, 1, 2.5], 8 * 0.3),
    \amp, 0.2
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-legato.mp3')
```

It is the same melody three times, first with ``0.2``, then with ``1``, and finally with ``2.5``.
The first notes are so short that they never reach the sustain level.
In this case the release starts from wherever the envelope is at that moment, see the last panel of {numref}`Fig. {number} <fig-env-shapes>`.

```{admonition} Which shape goes with which note?
:class: remark
+ An envelope **without** gate determines the length by itself. In a ``Pbind``, ``\legato`` and ``\sustain`` have no effect. Use an argument for the time instead.
+ An envelope **with** gate needs someone who closes the gate. Otherwise the note never ends.
```

(sec-done-action)=
## Cleaning Up: doneAction

What happens to the synth when its envelope has reached zero?
Nothing!
It stays on the server and computes silence, forever.
Let us watch this, with a synth that lacks something:

```isc
(
SynthDef(\leaky, {
    arg freq = 440;
    var env = EnvGen.kr(Env.perc(0.005, 0.2));
    Out.ar(0, SinOsc.ar(freq, 0, 0.1) * env ! 2);
}).add;
)

s.plotTree;
Pbind(\instrument, \leaky, \degree, Pwhite(0, 7, 50), \dur, 0.1).play;
```

After a few seconds, everything is quiet, but the window still shows 50 synths.
You also find them in the status line at the bottom right of the window, together with the rising CPU usage.
In a long piece the server chokes sooner or later.
Remove them with ``CMD`` + ``.`` or ``CTRL`` + ``.``.

The ``doneAction`` tells the server what to do when the envelope is finished.
There are more than a dozen of them, but you need only a few:

| Name | Number | What it does |
|:-----|:-------|:-------------|
| ``Done.none`` | 0 | nothing, this is the default |
| ``Done.pauseSelf`` | 1 | pauses the synth, it can be resumed later |
| ``Done.freeSelf`` | 2 | removes the synth, almost always what you want |
| ``Done.freeGroup`` | 14 | removes the group and all synths within it |

In older code you will often find ``doneAction: 2``, which is the same as ``Done.freeSelf``.

```{admonition} Only one envelope should clean up
:class: attention
If a synth has several envelopes, the **first** one that finishes with ``Done.freeSelf`` removes the whole synth, no matter what the others do.
Give it only to the envelope that controls the loudness.
```

## Clicks

If a sound starts or stops in the middle of a wave, the loudspeaker has to jump, and we hear a click.
Compare these two:

```isc
(
~click = { |ramp|
    {
        var sig = SinOsc.ar(110, 0.5pi, 0.4) ! 2;
        sig * EnvGen.ar(Env.linen(ramp, 0.4, ramp), doneAction: Done.freeSelf);
    }.play(fadeTime: 0);
};
)

~click.(0);      // jumps
~click.(0.01);   // fades in and out
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-click.mp3')
```

Ten milliseconds are too short to be heard as a fade, but long enough to avoid the click.
Low notes need a little more than high ones, because their waves are longer.
Of course, a click is not always bad: the [kick drum](sec-drum-kit) needs one.

## An Envelope for the Filter

Up to now, our envelopes have only changed the loudness.
But an envelope is a signal like any other, and you can use it to control whatever you like.

When a string is plucked, its high frequencies die away sooner than the low ones.
The note starts bright and becomes darker.
We can imitate this by moving the cutoff frequency of a [low-pass filter](sec-lowpass-filter):

```isc
(
SynthDef(\wow, {
    arg freq = 110, cutoff = 250, sweep = 4, attack = 0.005, decay = 0.4, length = 1.2, amp = 0.2;
    var sig, ampEnv, filterEnv;
    ampEnv = EnvGen.kr(Env.linen(0.005, length, 0.15), doneAction: Done.freeSelf);
    filterEnv = EnvGen.kr(Env.perc(attack, decay));
    sig = Saw.ar(freq * [1, 1.004]);
    sig = RLPF.ar(sig, cutoff * (2 ** (sweep * filterEnv)), 0.3);
    Out.ar(0, sig * ampEnv * amp);
}).add;
)

Synth(\wow, [\sweep, 0]);                    // the filter does not move
Synth(\wow, [\sweep, 4, \decay, 0.15]);      // a pluck
Synth(\wow, [\sweep, 4, \decay, 1]);         // a slow "pew"
Synth(\wow, [\attack, 0.8, \decay, 0.3]);    // "wow"
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-filter.mp3')
```

All four notes have the same loudness envelope, but their character is completely different.
This sound made the synthesizers of the seventies famous, and you will find it in many [basses and leads](sec-basses-leads).

Look at the line with the filter.
The argument ``sweep`` is measured in **octaves**: if the envelope is at 1, the cutoff is $250 \cdot 2^4 = 4000$ Hz.
You could also write ``cutoff + (4000 * filterEnv)``, and it works.
But we hear frequencies as ratios, just like loudness, so multiplying sounds more even.

## An Envelope for the Pitch

If the envelope moves the frequency, tiny changes are enough to give a sound a new identity.
Here, ``bend`` tells how many {term}`semitones <Semitone>` above the actual note the pitch starts, or below if the number is negative:

```isc
(
SynthDef(\bend, {
    arg freq = 440, bend = 12, time = 0.1, length = 0.5, amp = 0.3;
    var sig, env, pitch;
    env = EnvGen.kr(Env.perc(0.002, length), doneAction: Done.freeSelf);
    pitch = EnvGen.ar(Env([1, 0], [time], -4));
    sig = SinOsc.ar(freq * (bend * pitch).midiratio);
    Out.ar(0, sig * env * amp ! 2);
}).add;
)

Synth(\bend, [\freq, 440, \bend, 0]);                               // no bend: a beep
Synth(\bend, [\freq, 50, \bend, 30, \time, 0.08, \amp, 0.6]);       // a drum
Synth(\bend, [\freq, 1200, \bend, 24, \time, 0.2, \length, 0.3]);   // a laser
Synth(\bend, [\freq, 900, \bend, -12, \time, 0.12, \length, 0.15]); // a drop of water
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-pitch.mp3')
```

The drum and the beep are the same synth!
In the chapter on [percussive sound](sec-percussive-sound) this trick becomes a whole drum kit.

Filter and pitch are only the most popular targets.
An envelope for the *index* of [frequency modulation](sec-fm) makes bells and electric pianos.
Others open the stereo image, fade in a vibrato, or add a little noise to the beginning of a note.

## Playing an Envelope Again

A synth can play its envelope more than once.
Each time the gate changes from 0 (or less) to a positive number, the envelope starts again.
We can use any trigger for this, for example the pulses of ``Impulse``:

```isc
(
{
    var trig, env, freq, sig;
    trig = Impulse.kr(8);
    env = EnvGen.kr(Env.perc(0.005, 0.3), trig, timeScale: SinOsc.kr(0.1, -0.5pi).range(0.15, 1.5));
    freq = Demand.kr(trig, 0, Dseq([45, 57, 60, 64, 67, 64, 60, 57], inf)).midicps;
    sig = LPF.ar(Saw.ar(freq * [1, 1.004], 0.3), 300 + (3000 * env));
    sig * env;
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-retrigger.mp3')
```

There is only one synth, and it plays the whole arpeggio.
That is why we need no ``doneAction`` here: it would remove the synth after the first note.

The example uses another argument of ``EnvGen``: ``timeScale`` stretches the whole envelope.
It slowly moves between 0.15 and 1.5, so the notes grow longer and shorter again.
Its sibling ``levelScale`` does the same for the levels.

If a new note begins before the old one is over, the envelope starts from its **current** level and does not jump back to 0.
Therefore, it does not click.

## All Together

To see how far we can go, we build a single instrument out of a sawtooth wave, a filter, and three envelopes: for loudness, filter, and pitch.
All times are arguments.

```isc
(
SynthDef(\chameleon, {
    arg freq = 220, amp = 0.1, pan = 0, gate = 1,
        attack = 0.005, decay = 0.2, level = 0.5, release = 0.3,
        cutoff = 300, sweep = 3, sweepAttack = 0.005, sweepDecay = 0.3,
        bend = 0, bendTime = 0.05;
    var sig, ampEnv, filterEnv, pitchEnv;
    ampEnv = EnvGen.ar(Env.adsr(attack, decay, level, release), gate, doneAction: Done.freeSelf);
    filterEnv = EnvGen.kr(Env.perc(sweepAttack, sweepDecay));
    pitchEnv = EnvGen.ar(Env([1, 0], [bendTime], -4));
    sig = Saw.ar(freq * (bend * pitchEnv).midiratio * [0.997, 1, 1.003]);
    sig = RLPF.ar(sig, (cutoff * (2 ** (sweep * filterEnv))).clip(30, 15000), 0.5);
    sig = Splay.ar(sig, 0.6, 1, pan);
    Out.ar(0, sig * ampEnv * amp);
}).add;
)
```

The bass, the chords, the arpeggio, and the drum of the following piece are all played by this one instrument.
Only the numbers differ:

```isc
(
TempoClock.default.tempo = 96/60;
Ppar([
    Pbind(                                            // chords: everything is slow
        \instrument, \chameleon, \scale, Scale.minor,
        \degree, Pseq([[0, 2, 4, 6], [-2, 0, 2, 4], [2, 4, 6, 8], [-1, 1, 3, 4]], 3),
        \octave, 4, \dur, 4, \legato, 0.9,
        \attack, 0.8, \level, 0.8, \release, 1.5,
        \cutoff, 300, \sweep, 2, \sweepAttack, 1.2, \sweepDecay, 2,
        \amp, 0.1
    ),
    Pbind(\dur, Pseq([16, Pseq([0.75, 0.75, 0.5], 16)]), // bass: a short filter sweep
        \type, Pseq([\rest, Pn(\note, 48)]),
        \instrument, \chameleon, \scale, Scale.minor,
        \degree, Pseq([0, Pseq([0, -2, 2, -1].stutter(6), 2)]),
        \octave, 3, \legato, 0.7,
        \level, 0.6, \release, 0.1,
        \cutoff, 150, \sweep, 3, \sweepDecay, 0.2,
        \amp, 0.3
    ),
    Pbind(\dur, Pseq([16, Pn(0.25, 128)]),            // arpeggio: plucked, no sustain
        \type, Pseq([\rest, Pn(\note, 128)]),
        \instrument, \chameleon, \scale, Scale.minor,
        \degree, Pseq([0, 4, 7, 9, 11, 9, 7, 4], inf), \octave, 5,
        \level, 0, \decay, 0.25, \release, 0.1,
        \cutoff, 400, \sweep, 3, \sweepDecay, 0.12,
        \pan, Pseq([-0.6, 0.6], inf), \amp, Pwhite(0.06, 0.12)
    ),
    Pbind(\dur, Pseq([32, Pn(1, 16)]),                // drum: the pitch falls
        \type, Pseq([\rest, Pn(\note, 16)]),
        \instrument, \chameleon, \freq, 48,
        \level, 0, \decay, 0.3, \legato, 0.5, \release, 0.05,
        \cutoff, 120, \sweep, 2, \sweepDecay, 0.05,
        \bend, 30, \bendTime, 0.08,
        \amp, 0.8
    )
]).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/env-chameleon.mp3')
```

This is how a classic synthesizer works.
It has hundreds of presets, but the circuit is always the same.
A preset is nothing but a list of numbers, and many of them describe envelopes.

## When Something Is Wrong

| What you notice | Likely reason |
|:----------------|:--------------|
| The note never ends. | The envelope has a gate, but no one closes it: the argument is missing, it is not called ``gate``, or it is not passed to ``EnvGen``. |
| The synth count grows and grows. | The ``doneAction`` is missing. |
| The note is cut off. | Another, shorter envelope has a ``doneAction``. |
| ``\legato`` has no effect. | The envelope has a fixed length, e.g., ``Env.perc``. |
| There is a click at the beginning or the end. | Attack or release is too short. |
| An ``\exp`` envelope does not work. | One of its levels is 0. |
| The first note is fine, and then there is silence. | A retriggered envelope has a ``doneAction``. |

## Exercises

1. Use ``~listen`` to imitate a door bell, a heartbeat, and a passing car. Plot each envelope first.
2. Give ``\bend`` a gate, so that a ``Pbind`` with ``\legato`` can control the length of the notes.
3. Play ``\wow`` with a ``Pbind`` in which louder notes are also brighter. *Hint:* ``Pkey(\amp)`` gives you the loudness of the current note.
4. Find four new presets for ``\chameleon`` and let them play your own piece.
