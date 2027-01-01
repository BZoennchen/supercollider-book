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

(sec-granular)=
# Granular Synthesis

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import numpy as np
import matplotlib.pyplot as plt
```

A beach looks like a smooth surface.
Only if we get very close do we see that it consists of grains of sand.
In the 1940s, the physicist Dennis Gabor suggested looking at sound in the same way: as a large number of tiny sounds, each of them only a few hundredths of a second long.
Iannis Xenakis turned this idea into music, and Curtis Roads made one of the first computer programs for it.

This view gives us two new abilities.
We can build sounds like a painter who works with dots instead of lines.
And we can take a recording apart and put it together in a different way, for example, to make it slower without making it lower, or to stop time altogether.

## A Single Grain

A grain is a very short sound with a soft beginning and a soft end.
It has a content, a length, a pitch, a position between left and right, and a loudness.
That is all.

How short can a tone be?
Let us listen to a sine wave with 440 Hz that lasts 200, 50, 20, 5, and 1 milliseconds, three times each:

```isc
(
SynthDef(\dot, {
    arg out = 0, freq = 440, size = 0.05, pan = 0, amp = 0.3;
    var env = EnvGen.ar(Env.sine(size), doneAction: Done.freeSelf);
    Out.ar(out, Pan2.ar(SinOsc.ar(freq) * env, pan, amp));
}).add;
)

(
Pbind(
    \instrument, \dot,
    \freq, 440,
    \size, Pseq([0.2, 0.05, 0.02, 0.005, 0.001].stutter(3)),
    \dur, Pseq([0.4, 0.4, 0.8], inf),
    \amp, 0.4
).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-size.mp3')
```

The long ones are notes.
The short ones are only clicks, though they contain the same sine wave.
Our ears need several vibrations to recognize a pitch, and in 5 milliseconds there are only two.
This is not a weakness of our hearing but a law: the more precisely we know *when* something happens, the less precisely we know its *frequency*, see [short-time Fourier transform](sec-stft).

Most grains are between 10 and 200 milliseconds long, exactly in the region where a click becomes a tone.

## From Dots to a Surface

One grain is nothing special.
It becomes interesting if there are many.
[GrainSin](https://doc.sccode.org/Classes/GrainSin.html) plays a grain with a sine wave whenever it receives a trigger.
Here, the number of grains per second, the **density**, rises from 2 to 200, and each grain picks a random frequency:

```isc
(
{
    var density, trig, freq, sig;
    density = XLine.kr(2, 200, 14);
    trig = Dust.ar(density);
    freq = TExpRand.ar(300, 3000, trig);
    sig = GrainSin.ar(2, trig, 0.08, freq, TRand.ar(-1, 1, trig));
    sig * 0.35 / (density * 0.08).max(1).sqrt;
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-density.mp3')
```

First we hear drops, then rain, and finally a surface, in which we can no longer make out a single grain.
Not only the density decides about this but also the length.
Their product is the **overlap**, i.e., the number of grains we hear on average at the same time:

$$\text{overlap} = \text{density} \cdot \text{length}$$

With 200 grains per second and a length of 0.08 seconds, the overlap is 16.

| Overlap | What we hear |
|:--------|:-------------|
| far below 1 | single points with silence between them |
| about 1 | a rough, restless texture |
| 4 to 20 | a smooth, continuous sound |
| much more | not much changes, only your computer gets tired |

The more grains overlap, the louder the sum becomes.
If the grains are independent of each other, the level grows with the *square root* of the overlap, and this is what the last line of the code compensates for.

## Under the Microscope

A grain can also contain a tiny piece of a **recording**.
We use the short recording of speech that comes with SuperCollider and which we already know from the [robots](sec-voices-machines).
Your own recordings are much more interesting, but they have to be **mono**:

```isc
~voice = Buffer.read(s, Platform.resourceDir ++ "/sounds/a11wlk01.wav");
```

```isc
// if your file is in stereo, read only the left channel:
~voice = Buffer.readChannel(s, "/path/to/your/file.wav", channels: [0]);
```

The following instrument is all we need for the rest of this page:

```isc
(
SynthDef(\cloud, {
    arg out = 0, buf = 0,
        from = 0, to = 1, length = 4,        // way through the recording, in seconds
        rate = 1, density = 40, size = 0.1,  // pitch, grains per second, length of a grain
        scatter = 0, spread = 0, width = 0.7,
        attack = 0.05, release = 0.1, amp = 0.7;
    var trig, pos, env, sig;

    trig = Impulse.ar(density);
    pos = Line.ar(from, to, length) + (TRand.ar(-1, 1, trig) * scatter);
    sig = GrainBuf.ar(
        numChannels: 2,
        trigger: trig,
        dur: size,
        sndbuf: buf,
        rate: rate * (TRand.ar(-1, 1, trig) * spread).midiratio,
        pos: pos / BufDur.kr(buf),
        pan: TRand.ar(-1, 1, trig) * width
    );
    env = EnvGen.kr(
        Env.linen(attack, length - attack - release, release), 
        doneAction: Done.freeSelf
    );
    Out.ar(out, sig * env * amp / (density * size).max(1).sqrt);
}).add;
)
```

The heart of it is [GrainBuf](https://doc.sccode.org/Classes/GrainBuf.html).
For each grain, it looks at two values:

+ **pos**: *where* in the recording does the grain begin? 0 is the beginning, and 1 is the end.
+ **rate**: *how fast* is the grain played?

On a tape, these two are the same thing.
If you play it at half speed, everything takes twice as long **and** sounds an octave lower.
With grains, time and pitch are independent of each other.

### Stretching Time

Here is one and a half seconds of the original, then the same at half speed as on a tape, and then with grains:

```isc
// the original
Synth(\cloud, [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 1.5, \scatter, 0.004]);

// tape: half as fast and an octave lower
{ PlayBuf.ar(1, ~voice, 0.5, startPos: 0.4 * 44100) * EnvGen.kr(
    Env.linen(0.05, 2.85, 0.1), 
    doneAction: Done.freeSelf) * 0.4 ! 2 }.play;

// grains: half as fast at the same pitch
Synth(\cloud, [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 3, \scatter, 0.004]);

// grains: the same length but a fifth higher
Synth(
    \cloud, 
    [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 1.5, \scatter, 0.004, \rate, 1.5]
);

// grains: eight times slower
Synth(\cloud, [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 12, \scatter, 0.01]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-stretch.mp3')
```

How is this possible?
Each grain is played at normal speed, so it has the normal pitch.
But the starting points of the grains move through the recording more slowly, so many grains play nearly the same moment.

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-grains
    caption: Each line is a grain. The horizontal axis is the time at which we hear it, and the vertical axis the time at which it was recorded. The slope of a line is the pitch, and the direction of the whole cloud is the tempo.
---
rng = np.random.default_rng(3)
size = 0.16
panels = [('normal', 1, 1, 0), ('twice as long', 0.5, 1, 0), ('same length, higher', 1, 2, 0), ('frozen', 0, 1, 0.03), ('scattered', 0.5, 1, 0.5)]
fig, axs = plt.subplots(1, 5, figsize=(13, 3), sharex=True, sharey=True)
for ax, (title, speed, rate, scatter) in zip(axs, panels):
    start = np.arange(0, 1.85, 0.08)
    origin = (0.8 if speed == 0 else 0) + speed*start + scatter*rng.uniform(-1, 1, len(start))
    for t, p in zip(start, origin):
        ax.plot([t, t + size], [p, p + rate*size], color='tab:blue', linewidth=2, alpha=0.8)
    ax.set_title(title, fontsize=11)
    ax.set_xlim(0, 2)
    ax.set_ylim(-0.1, 2)
    ax.set_xlabel('Time we hear it (s)', fontsize=9)
axs[0].set_ylabel('Time in the recording (s)', fontsize=9)
fig.tight_layout();
```

### Freezing a Moment

What if the position does not move at all?
Then we stay in the same moment forever, and a vowel of a tenth of a second becomes a surface.

But there is a trap.
If all grains are identical and follow each other at regular intervals, we hear this regularity as a tone of its own, like the engine of a small motorcycle.
A little chance helps: we **scatter** the positions.

```isc
// 40 identical grains per second: the vowel, and a buzz with 40 Hz
Synth(\cloud, [
    \buf, ~voice, \from, 0.83, \to, 0.83, \length, 4, 
    \density, 40, \size, 0.05, \width, 0, \amp, 0.5]
);

// scattered by 30 milliseconds
Synth(\cloud, [
    \buf, ~voice, \from, 0.83, \to, 0.83, \length, 4, 
    \density, 40, \size, 0.05, \width, 0, \scatter, 0.03, \amp, 0.5]
);

// longer grains, in the whole room
Synth(\cloud, [
    \buf, ~voice, \from, 0.8, \to, 0.8, \length, 6, 
    \density, 40, \size, 0.15, \scatter, 0.03, \attack, 1, \release, 2]
);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-freeze.mp3')
```

The buzz is not always a mistake.
If you raise the density to more than about 50 regular grains per second, it becomes a note, whose pitch is the density.
Curtis Roads calls this *synchronous* granular synthesis, and it is a close relative of the way our [voice](sec-voices-machines) works.

### Dissolving

Now we turn up the chance.
``scatter`` mixes up the order of time, and ``spread`` the pitch, by up to the given number of semitones.
With each example we understand less, but we still hear that it was a voice:

```isc
Synth(\cloud, [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 3, \scatter, 0.05]);
Synth(\cloud, [\buf, ~voice, \from, 0.4, \to, 1.9, \length, 3, \scatter, 0.2]);
Synth(\cloud, [
    \buf, ~voice, \from, 0.4, \to, 1.9, \length, 3, 
    \scatter, 0.5, \size, 0.06, \density, 60]
);
Synth(\cloud, [
    \buf, ~voice, \from, 0.9, \to, 1.4, \length, 4, 
    \scatter, 0.5, \size, 0.04, \density, 90, \spread, 12]
);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-scatter.mp3')
```

## A Choir from One Vowel

The frozen moment has a pitch.
In our recording, it is about 431 Hz around 0.83 seconds, a clear vowel with little noise.
You can find it out with ``Pitch.kr``, or by playing along with a sine wave.
So we can calculate the ``rate`` for each note we want to have, and play chords:

```isc
(
~vowel = { |note| (note - 431.cpsmidi).midiratio };

~choir = Pbind(
    \instrument, \cloud,
    \buf, ~voice,
    \from, 0.81, \to, 0.81, \scatter, 0.02,
    \rate, Pseq([
            [45, 52, 59, 60, 64], 
            [41, 48, 55, 57, 64], 
            [48, 55, 59, 62, 64], 
            [40, 47, 55, 59, 62]
        ].collect({ |chord| chord.collect(~vowel)})
    ),
    \density, 40, \size, 0.15, \spread, 0.12, \width, 0.9,
    \dur, 6, \length, 8, \attack, 2, \release, 2.5,
    \amp, 0.35
);

~choir.play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-choir.mp3')
```

Nobody has ever sung this.
The low voices sound like giants because the grains are played more slowly, and with the pitch the whole vowel moves down, as if the throat was larger.
The tiny value of ``spread`` gives each grain a slightly different pitch, just as real singers never agree completely, see [Pads and Strings](sec-pads-strings).

## A Small Piece

A voice says something, the time slows down, the words dissolve and become a landscape, and at the end, somebody continues to speak as if nothing had happened.

We need two more synths, one for bright dots and a [reverb](sec-reverb) for everything:

```isc
(
SynthDef(\glitter, {
    arg out = 0, length = 20, amp = 0.1;
    var density, trig, note, sig;
    density = EnvGen.kr(Env(
        [0.5, 25, 0.5], 
        [length * 0.6, length * 0.4], 
        \exp
    ), doneAction: Done.freeSelf);
    trig = Dust.ar(density);
    note = Select.ar(TIRand.ar(0, 5, trig), K2A.ar([81, 83, 86, 88, 91, 95]));
    sig = GrainSin.ar(2, trig, 0.07, note.midicps, TRand.ar(-1, 1, trig));
    Out.ar(out, sig * amp);
}).add;

SynthDef(\hall, {
    var dry = In.ar(0, 2), wet;
    wet = FreeVerb2.ar(*(HPF.ar(dry, 150) ++ [1, 0.95, 0.3]));
    ReplaceOut.ar(0, Limiter.ar(dry + (wet * 0.6), 0.9));
}).add;
)
```

```isc
Synth.tail(s, \hall);

(
Ptpar([
    // the voice, first at normal speed, then more and more slowly
    0, Pbind(
        \instrument, \cloud, \buf, ~voice, \scatter, 0.004,
        \from, Pseq([0.4, 1.0, 1.4]), \to, Pseq([1.0, 1.4, 1.75]),
        \length, Pseq([0.7, 2.5, 14]), \dur, Pseq([0.6, 2.3, 14]),
        \attack, Pseq([0.02, 0.1, 0.2]), \release, Pseq([0.1, 0.2, 9]), 
        \amp, 0.9
    ),
    // a dark ground, three octaves lower
    3, Pbind(
        \instrument, \cloud, \buf, ~voice, \from, 0.81, \to, 0.81, \scatter, 0.02,
        \rate, ~vowel.(33), \density, 20, \size, 0.4, \dur, Pseq([34]), \length, 34,
        \attack, 10, \release, 10, \amp, 0.4
    ),
    // the choir
    8, ~choir,
    // dust in the light
    14, Pbind(
        \instrument, \glitter, \dur, Pseq([22]), \length, 22, \amp, 0.12
    ),
    // fragments of words, far away
    20, Pbind(
        \instrument, \cloud, \buf, ~voice, \from, Pwhite(0.4, 1.4, 7), 
        \to, Pkey(\from) + 0.3, \length, 1.8, \size, 0.05, 
        \scatter, 0.1, \rate, Prand([1, 1.5, 2], inf), 
        \spread, 0.2, \dur, Pwhite(1.2, 2.2), \attack, 0.5, 
        \release, 0.8, \amp, 0.35
    ),
    // back to normal
    37, Pbind(
        \instrument, \cloud, \buf, ~voice, \from, 1.95, \to, 4.0, 
        \scatter, 0.004, \dur, Pseq([2.05]), \length, 2.05, 
        \width, 0.2, \amp, 0.8
    )
]).play(TempoClock(1));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/gran-piece.mp3')
```

Apart from the bright dots, all sounds of this piece come from the same four seconds of speech.

## Live

Grains do not have to come from a file.
[GrainIn](https://doc.sccode.org/Classes/GrainIn.html) cuts the signal of your microphone into pieces while you are speaking.
**Use headphones**, otherwise the loudspeakers feed the microphone, and it begins to howl:

```isc
(
{
    var trig, sig;
    trig = Dust.ar(MouseX.kr(5, 100, 1));
    sig = GrainIn.ar(
        2, trig, 
        MouseY.kr(0.01, 0.2, 1), 
        SoundIn.ar(0), 
        TRand.ar(-1, 1, trig)
    );
    FreeVerb2.ar(sig[0], sig[1], 0.4, 0.8) * 0.5;
}.play;
)
```

## Where to Turn

| You want | Then |
|:---------|:-----|
| a smooth surface | long grains (0.1 to 0.3 s), an overlap of 5 or more, a little ``scatter`` |
| a sparkling, nervous texture | short grains (0.01 to 0.04 s), a low overlap, a lot of ``spread`` and ``width`` |
| clear, understandable speech | grains of about 0.05 to 0.1 s, nearly no ``scatter`` |
| no buzz | random triggers with ``Dust``, more ``scatter``, or longer grains |
| a tone out of anything | very regular grains, with the pitch as the density |

And if something goes wrong:

+ **You hear nothing:** the recording is in stereo, but ``GrainBuf`` only reads mono files. Or the position lies outside the recording.
+ **``Too many grains!``** appears in the post window: the overlap is larger than 512, the maximum if you do not specify ``maxGrains``. You do not need that many.
+ **It clicks:** the grains have a soft envelope, so look for the click somewhere else, e.g., in the envelope of the whole sound.

The choice of the recording is at least as important as all of these numbers.
Try water, a creaking door, a bow on a cymbal, or a single note of a piano.
Sounds that change a lot within a short time are especially rewarding.

## Exercises

1. Record yourself saying your name. Stretch it to one minute.
2. Freeze five different moments of your recording, and play a melody in which each note is another vowel.
3. Replace ``Impulse`` in ``\cloud`` by ``Dust``. In which examples does it become better, and in which worse?
4. Control ``from`` with the mouse, so that you can walk through the recording by hand. *Hint:* replace the ``Line`` by ``MouseX.kr(0, BufDur.kr(buf))`` and use a gate instead of a length.
5. Build a rainstorm without any recording, only with ``GrainSin``. Compare it with the one in [Soundscapes](sec-soundscapes).
