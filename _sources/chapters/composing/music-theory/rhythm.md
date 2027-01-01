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

(sec-rhythm)=
# Rhythm

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import numpy as np
import matplotlib.pyplot as plt
```

So far, we have talked about *which* notes to play.
Now we ask *when* to play them.
This is at least as important, as a small experiment shows.

We need two simple instruments, a short tone and a wood block:

```isc
(
SynthDef(\stab, {
    arg out = 0, freq = 440, length = 0.4, cutoff = 1200, pan = 0, amp = 0.2;
    var env, sig;
    env = EnvGen.kr(Env.perc(0.004, length), doneAction: Done.freeSelf);
    sig = VarSaw.ar(freq * [0.998, 1.002], { Rand(0, 1) } ! 2, 0.1).sum;
    sig = LPF.ar(sig, cutoff * (1 + (3 * env)));
    Out.ar(out, Pan2.ar(sig * env, pan, amp));
}).add;

SynthDef(\tick, {
    arg out = 0, tune = 800, vel = 1, decay = 0.09, pan = 0, amp = 0.5;
    var env, sig;
    env = EnvGen.ar(Env.perc(0.0005, decay), doneAction: Done.freeSelf);
    sig = SinOsc.ar(tune) + (SinOsc.ar(tune * 2.71) * 0.5 * vel);
    Out.ar(out, Pan2.ar(sig * env * vel, pan, amp));
}).add;
)
```

The first line plays a [major scale](sec-diatonic-scale) from top to bottom.
The second line plays the same eight notes in the same order:

```isc
(
Pseq([
    Pbind(\instrument, \stab, \degree, Pseq((7..0)), \dur, 1, \length, 1, \amp, 0.25),
    Event.silent(1),
    Pbind(\instrument, \stab, \degree, Pseq((7..0)), \dur, Pseq([1, 0.75, 0.25, 1.5, 0.5, 1, 1, 2]), \length, 1, \amp, 0.25)
]).play(TempoClock(108/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-scale.mp3')
```

The first is an exercise, the second a Christmas carol.
Nothing but the rhythm has changed.

(sec-tempo)=
## Pulse and Tempo

If we listen to music and tap with our foot, we have found the **beat**, or pulse.
It is a regular grid in time, and most of the time nobody plays it.
We construct it ourselves while listening.

The **tempo** tells how fast the beats follow each other, usually in *beats per minute* (bpm).
A [TempoClock](sec-clocks) wants beats per *second*, so we divide by 60:

```isc
TempoClock.default.tempo = 120/60;  // 120 bpm
```

We measure the length of the notes in beats, and this is what ``\dur`` expects.
In the most common case, one beat is a quarter note:

| Note | Beats, i.e., ``\dur`` | Dotted (one and a half times as long) |
|:-----|:-----------|:-------|
| whole note | 4 | 6 |
| half note | 2 | 3 |
| quarter note | 1 | 1.5 |
| eighth note | 0.5 | 0.75 |
| sixteenth note | 0.25 | 0.375 |
| eighth note of a triplet | 1/3 | |

## Rhythm as a Grid

Writing down lists of durations is tedious.
In the section about the [drum kit](sec-drum-kit), we used a grid instead: each character is a step, a dot is a rest, and a digit from 1 to 9 is a stroke with this strength.
We do the same here:

```isc
(
~line = { |instrument, grid, step = 0.25, repeats = inf, extra = #[]|
    var strokes = grid.collectAs({ |char|
        if(char == $.) { Rest(0) } { char.digit / 9 }
    }, Array);

    Pbind(*([
        \instrument, instrument,
        \vel, Pseq(strokes, repeats),
        \dur, step,
        \amp, 0.5
    ] ++ extra));
};
)

~line.(\tick, "9.6.6.6.").play;
```

The arguments are the instrument, the grid, the length of a step in beats, how often the grid is repeated, and further pairs for the ``Pbind``, which can also replace the ones we already have.

(sec-meter)=
## Meter

A clock ticks evenly, but we hear *tick, tock, tick, tock*.
We can not help it, we form groups.
Music supports this by making some beats stronger than others.
A group of beats is a **bar**, and the way the beats are grouped is the **meter**.

A meter is written like a fraction.
In 3/4, a bar consists of three quarter notes, in 6/8 of six eighth notes.
Listen to four of them.
All strokes are eighth notes, and only the accents differ:

```isc
(
Pseq([
    ~line.(\tick, "93637363", 0.5, 2), Event.silent(1),   // 4/4
    ~line.(\tick, "936363", 0.5, 3), Event.silent(1),     // 3/4
    ~line.(\tick, "933733", 0.5, 3), Event.silent(1),     // 6/8
    ~line.(\tick, "9373733", 0.5, 3)                      // 7/8
]).play(TempoClock(132/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-meters.mp3')
```

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 700px
  figure:
    name: fig-meters
    caption: One bar of each meter in eighth notes. The higher the bar, the stronger the accent. 3/4 and 6/8 have the same length but are grouped differently.
---
meters = {'4/4': '93637363', '3/4': '936363', '6/8': '933733', '7/8': '9373733'}
fig, axs = plt.subplots(4, 1, figsize=(8, 4), sharex=True)
for ax, (name, grid) in zip(axs, meters.items()):
    vel = np.array([int(c) for c in grid])
    ax.bar(np.arange(len(vel)), vel, width=0.8, color=['tab:red' if v == 9 else 'tab:blue' if v > 5 else '0.75' for v in vel])
    ax.set_ylabel(name, rotation=0, ha='right', va='center')
    ax.set_yticks([])
    ax.set_xticks(range(8))
    ax.set_xticklabels(range(1, 9))
    ax.set_xlim(-0.6, 7.6)
    for side in ('top', 'right', 'left'):
        ax.spines[side].set_visible(False)
axs[-1].set_xlabel('Eighth note')
fig.tight_layout();
```

+ **4/4** is the meter of nearly all pop, rock, and electronic music. The third beat is a little weaker than the first.
+ **3/4** is the waltz: *one*, two, three.
+ **6/8** has six eighth notes, just like 3/4. But they form two groups of three instead of three groups of two, and this makes it sway.
+ **7/8** can not be divided into equal groups. Here it is 2 + 2 + 3. Meters of this kind are common on the Balkans, where people dance to them without counting.

In a lot of popular music, the drums turn the accents around.
The snare drum or the clap plays the weak beats two and four, the **backbeat**.

(sec-syncopation)=
## Syncopation

If all strokes fall on strong beats, the result is stable, clear, and soon boring.
A **syncopation** puts a stroke where we do not expect it, and leaves the place empty where we do.

But an expectation needs a beat.
Listen to this line, first alone, and then together with the beat:

```isc
(
Ppar([
    ~line.(\tick, "..9..9..9..9..9.", 0.25, 6, [\tune, 900, \pan, 0.3]),
    Pseq([Event.silent(8), ~line.(\tick, "9...6...7...6...", 0.25, 4, [\tune, 300, \pan, -0.3])])
]).play(TempoClock(100/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-syncopation.mp3')
```

Alone, it is a slow and almost even row of strokes.
As soon as the beat enters after two bars, the same strokes begin to pull and push.
The tension is not in the line itself but in the relation between the two.

Therefore, be careful when you remove the beat: too many syncopations without something to hold on to and we lose the grid, or rather hear a different one.
This can be a wonderful effect if you do it on purpose.

One of the most famous syncopated rhythms is the **son clave** from Cuba.
It has three strokes in the first half and two in the second, and it holds together the whole band:

```isc
~line.(\tick, "9..9..9...9.9...", 0.25, 4).play(TempoClock(100/60));
```

(sec-swing)=
## Swing

Until now, all steps had the same length.
But if we divide a beat into two notes, the first may be longer than the second.
This is called **swing** or *shuffle*.

The following example uses the bass drum ``\bd``, the snare drum ``\sd``, and the hi-hat ``\hh``.
Evaluate their synth definitions in the section [A Drum Kit](sec-drum-kit) first.
The argument ``long`` is the part of the beat that belongs to the first note:

```isc
(
~groove = { |long|
    Ppar([
        Pbind(\instrument, \hh, \vel, Pseq([1, 0.6], 8), \dur, Pseq([long, 1 - long], inf), \amp, 0.8),
        ~line.(\bd, "9.9.", 1, 2, [\amp, 0.5]),
        ~line.(\sd, ".8.8", 1, 2, [\amp, 0.4])
    ]);
};

Pseq([
    ~groove.(0.5),   // straight
    ~groove.(0.58),  // light swing
    ~groove.(2/3),   // triplet swing
    ~groove.(0.75)   // hard shuffle
]).play(TempoClock(126/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-swing.mp3')
```

With ``2/3``, the two notes are the first and the last note of a triplet, the typical textbook swing.
Real musicians rarely play exactly this.
The faster the piece, the more even the notes become, and each drummer has their own ratio.
Try the values in between!

You can also swing sixteenth notes instead of eighth notes.
Hip hop and house do this all the time, and so does the last groove in the section about the [drum kit](sec-drum-kit).

(sec-polyrhythm)=
## Two Rhythms at Once

A **polyrhythm** divides the same time into different numbers of equal parts.
The easiest is three against two:

```isc
(
~against = { |a, b, repeats = 4|
    Ppar([
        Pbind(\instrument, \tick, \tune, 900, \pan, 0.5, \dur, Pn(2/a, a * repeats), \amp, 0.3),
        Pbind(\instrument, \tick, \tune, 500, \pan, -0.5, \dur, Pn(2/b, b * repeats), \amp, 0.35)
    ]);
};

Pseq([~against.(3, 2), Event.silent(1), ~against.(4, 3)]).play(TempoClock(84/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-polyrhythm.mp3')
```

Both hands start together, drift apart, and meet again at the beginning of the next round.
Try to follow only the high strokes, then only the low ones, and then both.

In a **polymeter**, the steps are equally long, but the *loops* are not.
Here, a loop of three steps runs against a loop of four.
They meet again after 12 steps, the *least common multiple* of 3 and 4:

```isc
(
Ppar([
    ~line.(\tick, "96.", 0.25, 16, [\tune, 900, \pan, 0.5]),
    ~line.(\tick, "9...", 0.25, 12, [\tune, 400, \pan, -0.5])
]).play(TempoClock(110/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-polymeter.mp3')
```

This is a cheap trick with a great effect.
Loops of 5, 7, and 16 steps need 560 steps until they repeat, and you have written only 28 characters.

### From Rhythm to Harmony

What happens if we play three against two faster and faster?

```isc
(
{
    var rate, sig;
    rate = XLine.kr(1, 110, 16);
    sig = LPF.ar(Impulse.ar([2, 3] * rate), 2500);
    sig = LeakDC.ar(sig) * rate.linexp(1, 110, 3, 2.5);
    Splay.ar(sig, 0.6);
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-to-harmony.mp3')
```

At first there are two and three clicks per second.
At about 20 clicks per second, we can no longer hear them one by one, and they melt into a tone.
In the end there are 220 and 330 clicks per second, and we hear a [perfect fifth](sec-intervals), because its frequency ratio is 3 : 2.
In the same way, four against three becomes a perfect fourth.

Rhythm and harmony are the same relation of numbers, only at a different speed.

(sec-euclidean-rhythms)=
## Euclidean Rhythms

How can we distribute 3 strokes over 8 steps as evenly as possible?
We already met this question, and the surprising answer, in the chapter about [algorithms](../../preamble/algorithms.md): one of the oldest algorithms of the world generates rhythms that are played all over the world {cite}`toussaint:2005`.
Now we make music with it.

There is a very short way to compute them.
We go through the steps $i = 0, 1, \ldots, n-1$ and play a stroke whenever

$$(i \cdot k) \bmod n < k,$$

where $k$ is the number of strokes and $n$ the number of steps.
Imagine a bucket that receives $k$ drops in each step.
Whenever it contains $n$ drops or more, we empty $n$ of them and play a note.

```isc
(
~euclid = { |k, n, shift = 0|
    n.collectAs({ |i|
        if((i + shift) * k % n < k) { $9 } { $. }
    }, String);
};
)

~euclid.(3, 8);     // -> 9..9..9.
```

The function returns a grid, so we can pass it directly to ``~line``.
The rhythm is the same as the one of Bjorklund's algorithm, but it may start at a different step.
Think of the rhythm as a circle: ``shift`` tells where on the circle we begin.

```isc
(
Pseq([
    ~line.(\tick, ~euclid.(3, 8), 0.25, 4), Event.silent(1),
    ~line.(\tick, ~euclid.(5, 8, 2), 0.25, 4), Event.silent(1),
    ~line.(\tick, ~euclid.(5, 16), 0.25, 2), Event.silent(1),
    ~line.(\tick, ~euclid.(7, 12, 7), 0.25, 3)
]).play(TempoClock(110/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-euclid.mp3')
```

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-euclidean-rhythms
    caption: Four Euclidean rhythms as circles. Start at the top and go clockwise.
---
rhythms = [('3 in 8: 9..9..9.', 3, 8, 0), ('5 in 8: 9.99.99.', 5, 8, 2), ('5 in 16: 9...9..9..9..9..', 5, 16, 0), ('7 in 12: 9.9.99.9.9.9', 7, 12, 7)]
fig, axs = plt.subplots(1, 4, figsize=(12, 3.4))
for ax, (title, k, n, shift) in zip(axs, rhythms):
    hit = np.array([(i + shift)*k % n < k for i in range(n)])
    assert ''.join('9' if h else '.' for h in hit) == title.split(': ')[1]
    phi = np.pi/2 - 2*np.pi*np.arange(n)/n
    x, y = np.cos(phi), np.sin(phi)
    ax.plot(np.cos(np.linspace(0, 2*np.pi, 200)), np.sin(np.linspace(0, 2*np.pi, 200)), color='0.8', zorder=0)
    ax.fill(x[hit], y[hit], alpha=0.15, color='tab:blue')
    ax.plot(np.append(x[hit], x[hit][0]), np.append(y[hit], y[hit][0]), color='tab:blue')
    ax.scatter(x[~hit], y[~hit], s=50, facecolor='white', edgecolor='0.5', zorder=2)
    ax.scatter(x[hit], y[hit], s=90, color='tab:blue', zorder=3)
    ax.set_title(title, fontsize=11)
    ax.set_aspect('equal')
    ax.set_xlim(-1.2, 1.2)
    ax.set_ylim(-1.2, 1.2)
    ax.axis('off')
fig.tight_layout();
```

| Strokes | Steps | Where you hear it |
|:--------|:------|:------------------|
| 3 | 8 | the *tresillo*, the heart of a lot of Latin American music and of countless pop songs |
| 5 | 8 | the *cinquillo* from Cuba |
| 5 | 16 | with another start, the bossa nova |
| 7 | 12 | a bell pattern from West Africa |

Look closely at the last circle.
The gaps between the strokes are 2, 2, 1, 2, 2, 2, 1.
If you read them as semitones, this is the [major scale](sec-diatonic-scale)!
The white keys are distributed over the keys of the piano in the same way as the strokes over the steps of the bell pattern: seven out of twelve, as evenly as possible.
What about 5 in 12?
It gives you the black keys, a pentatonic scale.

## All Together

We combine what we have learned:

+ The **kick** and the **bass** share one rhythm, the son clave. This glues them together.
+ The **clap** plays the backbeat. It is the only layer that is not syncopated, so it holds everything in place.
+ The **chords** play a Euclidean rhythm, 3 in 8.
+ The **hi-hat** plays 11 in 16, with a random strength.
+ The **wood block** plays 5 in 12, a polymeter: its loop is shorter than a bar, so it falls on a different place each time.

You need ``\bd``, ``\cp``, and ``\hh`` from the [drum kit](sec-drum-kit).

```isc
(
var clave = "9..9..9...9.9...";
var enter = { |beat, pattern| Pseq([Event.silent(beat), Pfindur(64 - beat, pattern)]) };

Ppar([
    Pfindur(64, ~line.(\bd, clave, 0.25, inf, [\amp, 0.3])),
    enter.(8, ~line.(\cp, "....8.......8...", 0.25, inf, [\amp, 0.35])),
    enter.(8, ~line.(\hh, ~euclid.(11, 16), 0.25, inf, [\amp, Pwhite(0.15, 0.5)])),
    enter.(16, ~line.(\stab, clave, 0.25, inf, [
        \scale, Scale.dorian,
        \degree, Pstep([0, 3], 8, inf) + Pseq([0, 0, 0, 0, 0, 0, 7, 0, 0, 0, 4, 0, 6, 0, 0, 0], inf),
        \octave, 3, \length, 0.35, \cutoff, 400, \amp, 0.22
    ])),
    enter.(32, ~line.(\stab, ~euclid.(3, 8), 0.25, inf, [
        \scale, Scale.dorian,
        \degree, Pstep([[0, 2, 4, 6], [-1, 0, 3, 5]], 8, inf),
        \octave, 5, \length, 0.3, \cutoff, 900, \pan, 0.2, \amp, 0.1
    ])),
    enter.(48, ~line.(\tick, ~euclid.(5, 12), 0.25, inf, [\tune, 1100, \pan, -0.5, \amp, 0.16]))
]).play(TempoClock(104/60));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../../sounds/rhythm-piece.mp3')
```

There are only two chords in this piece and hardly a melody.
It moves because of its rhythm.
How to turn such a loop into a piece with a beginning and an end is the subject of the section [From a Loop to a Piece](sec-loop-to-piece).

Some ideas to go on:

+ Change the numbers of the Euclidean rhythms while listening. Put each layer into its own ``Pdef``, as we did in [First Sounds](sec-first-sounds).
+ Let the number of strokes grow slowly, e.g., from 2 to 9 in 16. This is a simple and effective way to build up tension.
+ Remove the kick for four bars and bring it back. What does the clap do in the meantime?
+ Use a [Markov chain](../algorithmic-composition/2-markov-chains.md) or [fractals](sec-fractal-music) to generate the grids.

## Exercises

1. Write down the grid of a song you like. Tap the beat with your foot, and clap the rhythm of the melody. Which strokes are syncopated?
2. Take the scale from the beginning of this page and find a third rhythm that turns it into something new.
3. Write a beat in 5/4 in which the listener can always hear where the *one* is.
4. Add swing to ``~line``. *Hint:* ``\dur`` can be a ``Pseq`` with two values whose sum is ``2 * step``.
5. Play ``~euclid.(k, 16)`` for all ``k`` from 1 to 16. Which ones do you like, and which are boring? Can you find a reason?
