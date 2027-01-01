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

(sec-loop-to-piece)=
# From a Loop to a Piece

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import numpy as np
import matplotlib.pyplot as plt
import librosa
```

Everybody who makes music with a computer knows this situation.
After an hour, you have a wonderful loop of eight bars.
You listen to it, again and again, add another layer, and listen again.
The next day, you start a new loop.

A loop is a state, but a piece is a journey: it begins somewhere, something happens, and it comes to an end.
On this page we take a single loop and turn it into a piece of less than two minutes, without writing much new material.
That is the first lesson: most of the time, you do not need more ideas but a better order for the ones you have.

## The Loop

We need five instruments.
The drums come from our [drum kit](sec-drum-kit), so evaluate the definitions of ``\bd``, ``\sd``, ``\hh``, and ``\cp`` as well.

```isc
(
SynthDef(\pad, {
    arg out = 0, freq = 220, cutoff = 900, attack = 0.8, release = 1.5, gate = 1, amp = 0.1;
    var env, sig;
    env = EnvGen.kr(Env.asr(attack, 1, release), gate, doneAction: Done.freeSelf);
    sig = VarSaw.ar(freq * [0.996, 0.999, 1.002, 1.005], { Rand(0, 1) } ! 4, 0.1);
    sig = Splay.ar(LPF.ar(sig, cutoff), 0.8);
    Out.ar(out, sig * env * amp);
}).add;

SynthDef(\pluck, {
    arg out = 0, freq = 440, length = 0.3, cutoff = 1500, pan = 0, amp = 0.1;
    var env, sig;
    env = EnvGen.kr(Env.perc(0.003, length), doneAction: Done.freeSelf);
    sig = VarSaw.ar(freq * [0.998, 1.002], { Rand(0, 1) } ! 2, 0.2).sum;
    sig = LPF.ar(sig, (cutoff * (0.3 + env)).min(16000));
    Out.ar(out, Pan2.ar(sig * env, pan, amp));
}).add;

SynthDef(\lead, {
    arg out = 0, freq = 440, cutoff = 2500, gate = 1, amp = 0.1;
    var env, vibrato, sig;
    env = EnvGen.kr(Env.adsr(0.02, 0.3, 0.6, 0.3), gate, doneAction: Done.freeSelf);
    vibrato = SinOsc.kr(5, 0, Line.kr(0, 0.12, 0.8)).midiratio;
    sig = Pulse.ar(freq * vibrato * [0.999, 1.001], 0.3);
    Out.ar(out, LPF.ar(sig, cutoff) * env * amp);
}).add;

SynthDef(\riser, {
    arg out = 0, length = 8, amp = 0.2;
    var env, sig;
    env = EnvGen.kr(Env([0, 1, 0], [length, 0.05], [3, 0]), doneAction: Done.freeSelf);
    sig = BPF.ar(PinkNoise.ar(1 ! 2), XLine.kr(300, 7000, length), 0.5);
    Out.ar(out, sig * env * amp * 3);
}).add;

SynthDef(\crash, {
    arg out = 0, length = 3, amp = 0.1;
    var env = EnvGen.kr(Env.perc(0.002, length, curve: -5), doneAction: Done.freeSelf);
    Out.ar(out, HPF.ar(WhiteNoise.ar(1 ! 2), 4000) * env * amp);
}).add;

SynthDef(\room, {
    var dry = In.ar(0, 2), wet;
    wet = FreeVerb2.ar(*(HPF.ar(dry, 300) ++ [1, 0.85, 0.4]));
    ReplaceOut.ar(0, Limiter.ar(dry + (wet * 0.35), 0.9));
}).add;
)
```

``\room`` is not an instrument but adds a little [reverb](sec-reverb) to everything.
Start it before you play, and again whenever you have stopped all sounds with ``CMD`` + ``.`` or ``CTRL`` + ``.``:

```isc
Synth.tail(s, \room);
```

Now the loop.
Each layer is a ``Pdef``, i.e., a pattern with a name, and all of them repeat after four bars of four beats or earlier.

```isc
(
~tempo = 112/60;
~chords = [[-2, 0, 2, 4], [-1, 1, 3, 5], [0, 2, 4, 6], [-1, 1, 3, 4]];

Pdef(\pad, Pbind(
    \instrument, \pad, \scale, Scale.minor,
    \degree, Pseq(~chords, inf),
    \dur, 4, \legato, 0.95, \amp, 0.13
));
Pdef(\arp, Pbind(
    \instrument, \pluck, \scale, Scale.minor, \octave, 6,
    \degree, Pseq(~chords.collect({ |c| c[[0, 2, 3, 1, 2, 3, 1, 2]] }).flat, inf),
    \dur, 0.5, \pan, Pseq([-0.5, 0.5], inf), \amp, 0.09
));
Pdef(\bass, Pbind(
    \instrument, \pluck, \scale, Scale.minor, \octave, 3,
    \degree, Pseq([-2, -1, 0, -3].stutter(3), inf),
    \dur, Pseq([1.5, 1.5, 1], inf),
    \length, 0.8, \cutoff, 700, \amp, 0.3
));
Pdef(\melody, Pbind(
    \instrument, \lead, \scale, Scale.minor,
    \degree, Pseq([4, 2, 3, 4,  3, 1, 1,  2, 0, 1, 2,  1, -1, -3], inf),
    \dur, Pseq([1.5, 0.5, 1, 1,  1.5, 0.5, 2,  1.5, 0.5, 1, 1,  2, 1, 1], inf),
    \legato, 0.95, \amp, 0.12
));
Pdef(\kick, Pbind(\instrument, \bd, \dur, 1, \amp, 0.3));
Pdef(\clap, Pbind(\instrument, \cp, \vel, Pseq([Rest(0), 1], inf), \dur, 1, \amp, 0.3));
Pdef(\hat, Pbind(\instrument, \hh, \vel, Pseq([0.4, 0.2, 1, 0.3], inf), \dur, 0.25, \amp, 0.3));
)

Ppar([\pad, \arp, \bass, \melody, \kick, \clap, \hat].collect({ |name| Pdef(name) })).play(TempoClock(~tempo));
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/form-loop.mp3')
```

The four [chords](sec-chords) are VI, VII, i, and v in C minor.
Remember that the loop does not begin at home, i.e., with the C minor chord.
It passes it in the third bar and leaves immediately.
This keeps the loop running, and we will use it later.

## Repetition, Variation, Contrast

After four rounds at the latest, we know the loop by heart.
Now our brain does what it always does with things it can predict: it stops listening.

There are three things we can do with an idea:

+ **Repeat** it. Without repetition nothing becomes familiar, and we can not expect anything.
+ **Vary** it. We recognize it, but something is different, so we keep listening.
+ **Contrast** it with something else. When it returns, we are glad to see it again.

Too much repetition is boring, but too much contrast is, too: if everything is always new, nothing is surprising.
Every form is an answer to the question of how to balance the three.
Some answers have been so successful that they got a name:

| Form | Order | Where you find it |
|:-----|:------|:------------------|
| ternary form | A B A | minuets, many piano pieces, jazz tunes as A A B A |
| rondo | A B A C A | the last movement of many classical sonatas |
| theme and variations | A A' A'' A''' | Bach's Goldberg variations |
| verse and chorus | V C V C B C | pop songs, where B, the *bridge*, comes only once |
| build and drop | intro, build, drop, break, build, drop, outro | electronic dance music |
| arc | slowly up, slowly down | [drones](sec-drones), ambient |

## A Score for Sections

The simplest way to get contrast out of a loop is to **take something away**.
If all layers play all the time, we have already used up everything we have.

In the section about [rhythm](sec-rhythm), we wrote a bar as a grid.
Now we do the same with the whole piece, but this time each character stands for a *section* of four bars, i.e., 16 beats.
A dot means that the layer is silent, and a digit from 1 to 9 tells how loud it plays:

```isc
(
~arrange = { |rows, from = 0, beats = 16|
    Ppar(rows.clump(2).collect({ |row|
        Pseq(row[1].drop(from).as(Array).collect({ |char|
            if(char == $.) {
                Event.silent(beats)
            } {
                Psync(Pbindf(Pdef(row[0]), \amp, Pkey(\amp) * (char.digit / 9)), beats, beats)
            }
        }))
    }))
};
)
```

``Psync`` makes sure that each section has exactly the right length: it cuts off a pattern that is too long and fills up one that is too short.
``Pbindf`` changes the loudness of an existing pattern, and ``Pseq`` puts the sections of a layer one after another.
The argument ``from`` lets us start in the middle.
Believe me, you do not want to listen to the first minute each time you change something in the second.

Let us try it with an introduction that adds layer by layer:

```isc
(
~arrange.([
    \pad,    "7777",
    \arp,    ".999",
    \melody, "..99",
    \kick,   "...9",
    \hat,    "...9"
]).play(TempoClock(~tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/form-layers.mp3')
```

## Transitions

A new section needs a door.
If the drums simply start, it works, but nobody was waiting for them.
A good transition tells us that *something* is about to happen, and lets us wait for it.
These are the most common tools:

+ **Rising:** noise whose frequency goes up, a filter that opens, a melody that climbs.
+ **Getting denser:** a snare roll whose strokes come faster and faster.
+ **Taking away the ground:** bass and kick disappear.
+ **A hole:** complete silence just before the new section. It costs nothing, and it is the strongest of them all.
+ **A landmark:** a cymbal on the first beat, which tells us that we have arrived.

Each of them becomes another layer.
``\arpRise`` is a *variant* of a layer we already have, which only replaces the cutoff frequency:

```isc
(
Pdef(\riser, Pbind(\instrument, \riser, \dur, Pseq([16]), \length, 15 / ~tempo, \amp, 0.7));
Pdef(\roll, Pbind(
    \instrument, \sd,
    \dur, Pseq([Pn(1, 8), Pn(0.5, 8), Pn(0.25, 12), Rest(1)]),  // 8 + 4 + 3 + 1 beats
    \vel, Pseg([0.2, 0.9], 15), \amp, 0.45
));
Pdef(\arpRise, Pfindur(15, Pbindf(Pdef(\arp), \cutoff, Pseg([300, 8000], 15, \exp))));
Pdef(\crash, Pbind(\instrument, \crash, \dur, Pseq([16]), \amp, 0.25));
)
```

All of them end after 15 beats, so the last beat of the section is the hole.
Compare the same change, first without and then with a transition:

```isc
(
Pseq([
    ~arrange.([
        \pad,     "79",
        \arp,     "99",
        \melody,  "9.",
        \bass,    ".9",
        \kick,    ".9",
        \clap,    ".9",
        \hat,     ".9"
    ]),
    Event.silent(4),
    ~arrange.([
        \pad,     "7.9",
        \arp,     "9.9",
        \melody,  "9..",
        \arpRise, ".9.",
        \roll,    ".9.",
        \riser,   ".9.",
        \crash,   "..9",
        \bass,    "..9",
        \kick,    "..9",
        \clap,    "..9",
        \hat,     "..9"
    ])
]).play(TempoClock(~tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/form-transition.mp3')
```

Not a single note of the last section has changed, but the second time it feels like a reward.
How strong a passage is depends on what comes before it.
If you want something to sound big, do not make it louder, make the bars before it smaller.

## Variations

When a section returns, it should have learned something in the meantime.
A small change is enough.
Here are some that need only one line, because we can calculate with patterns:

```isc
(
// the melody as chords: a third and a sixth below
Pdef(\melodyWide, Pbindf(Pdef(\melody), \degree, Pkey(\degree) + [0, -2, -5], \octave, 6, \amp, 0.07));

// half as fast: one round lasts eight bars, so we hear only its first half
Pdef(\melodySlow, Pbindf(Pdef(\melody), \dur, Pkey(\dur) * 2, \octave, 6, \cutoff, 1200));

// the same rhythm, but the contour is turned upside down
Pdef(\melodyMirror, Pbindf(Pdef(\melody), \degree, 4 - Pkey(\degree)));
)

~arrange.([
    \pad,          "7777",
    \melody,       "9...",
    \melodyWide,   ".9..",
    \melodySlow,   "..9.",
    \melodyMirror, "...9"
]).play(TempoClock(~tempo));
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/form-variations.mp3')
```

Composers have always worked like this.
Turning a melody upside down, stretching it, or doubling it are techniques Bach used in his fugues.
Not all of them succeed with each melody.
Listen, keep what works, and throw away the rest.

## How to End

A loop has no end, it can only be switched off.
You have three choices:

+ **Come to rest.** Go home to the first chord of the key, and stay there.
+ **Disappear.** Take away one layer after the other, or fade out.
+ **Stop.** A sudden end at the climax is a statement, but it only works once in a while.

Remember that our loop always leaves its home chord immediately.
So at the end, it is enough to play this chord and *not* to go on:

```isc
(
Pdef(\end, Ppar([
    Pbind(\instrument, \pad, \scale, Scale.minor, \degree, Pseq([[-7, 0, 2, 4, 8]]),
        \dur, 8, \release, 4, \amp, 0.09),
    Pbind(\instrument, \pluck, \scale, Scale.minor, \octave, 6, \degree, Pseq([0, 2, 4, 7]),
        \dur, 0.5, \length, 3, \amp, 0.1)
]));
)
```

## The Piece

Now we only have to write the score:

```isc
(
~score = [
    //             +---------------- intro
    //             |+--------------- theme
    //             ||+-------------- groove
    //             |||+------------- build
    //             ||||++----------- climax I
    //             ||||||+---------- break
    //             |||||||+--------- build
    //             ||||||||++------- climax II
    //             ||||||||||+------ outro
    //             |||||||||||+----- end
    \pad,         "567.777.886.",
    \arp,         ".57.99..996.",
    \arpRise,     "...9...9....",
    \melody,      ".79.9.......",
    \melodyWide,  ".....9..99..",
    \melodySlow,  "......9...7.",
    \bass,        "..6.89..99..",
    \kick,        "..6.89..99..",
    \clap,        "....99..99..",
    \hat,         "..5.79..99..",
    \roll,        "...6...9....",
    \riser,       "...6...9....",
    \crash,       "....7...9.5.",
    \end,         "...........9"
];

~arrange.(~score).play(TempoClock(~tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/form-piece.mp3')
```

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-arrangement
    caption: The score of our piece and the loudness of the recording. The two builds are the valleys in front of the climaxes.
---
score = {'pad': '567.777.886.', 'arp': '.57.99..996.', 'arpRise': '...9...9....', 'melody': '.79.9.......',
         'melodyWide': '.....9..99..', 'melodySlow': '......9...7.', 'bass': '..6.89..99..', 'kick': '..6.89..99..',
         'clap': '....99..99..', 'hat': '..5.79..99..', 'roll': '...6...9....', 'riser': '...6...9....',
         'crash': '....7...9.5.', 'end': '...........9'}
names = ['intro', 'theme', 'groove', 'build', 'climax I', '', 'break', 'build', 'climax II', '', 'outro', 'end']
grid = np.array([[0 if c == '.' else int(c) for c in row] for row in score.values()])
y, sr = librosa.load('../../sounds/form-piece.mp3', sr=22050)
section = 16*60/112
fig, axs = plt.subplots(2, 1, figsize=(10, 6), sharex=True, height_ratios=[2.4, 1])
axs[0].pcolormesh(np.arange(13), np.arange(len(score) + 1), np.ma.masked_equal(grid, 0), cmap='Blues', vmin=0, vmax=11, edgecolors='white', linewidth=2)
axs[0].set_yticks(np.arange(len(score)) + 0.5)
axs[0].set_yticklabels(score.keys())
axs[0].invert_yaxis()
axs[0].tick_params(length=0)
for i, name in enumerate(names):
    axs[0].text(i + (1 if name.startswith('climax') else 0.5), -0.3, name, ha='center', va='bottom', fontsize=9)
for side in ('top', 'right', 'left', 'bottom'):
    axs[0].spines[side].set_visible(False)
rms = librosa.feature.rms(y=y, frame_length=22050, hop_length=2048)[0]
axs[1].plot(librosa.frames_to_time(np.arange(len(rms)), sr=sr, hop_length=2048)/section, 20*np.log10(rms + 1e-4))
axs[1].set_ylim(-45, -8)
axs[1].set_xlim(0, 12)
axs[1].set_xticks(range(13))
axs[1].set_ylabel('Loudness (dB)')
axs[1].set_xlabel('Section (4 bars each)')
fig.tight_layout();
```

{numref}`Fig. {number} <fig-arrangement>` shows the form at a glance.
It is worth looking at some of the decisions:

+ The first eight bars have no drums at all. When the kick enters, it is an event.
+ The first climax does not show everything. The full melody with its chords comes in its second half, and it is loudest in the second climax.
+ The break is the only place for the slow melody. It returns in the outro, as a memory.
+ The greatest density is reached after about two thirds of the piece. This is a good place for it: early enough to calm down afterwards, late enough to wait for it.
+ The outro takes the layers away in one step, and the end finally rests on the chord the loop has always run away from.

You can change the layers while the piece is playing, because each of them is a ``Pdef``.
If you want to work on the second climax, start at the break before it with ``~arrange.(~score, 6)``.

The layers still get in each other's way a little.
We take care of this in the next section, [Mixing and Exporting](sec-mixing).

## Forms That Decide for Themselves

Our score is fixed, each performance is the same.
But the form can also be a set of rules.
A ``Pspawner`` is a function that plays patterns one after another, and between them it can calculate, throw dice, or ask you.
``sp.seq`` plays a pattern and waits until it is over:

```isc
(
var quiet = ~arrange.([\pad, "7", \melodySlow, "9"]);
var groove = ~arrange.([\pad, "7", \arp, "7", \bass, "9", \kick, "9", \hat, "7"]);
var full = ~arrange.([\pad, "8", \arp, "9", \bass, "9", \kick, "9", \clap, "9", \hat, "9", \melodyWide, "9"]);
var build = ~arrange.([\arpRise, "9", \roll, "8", \riser, "9"]);

Pspawner({ |sp|
    sp.seq(quiet);
    rrand(2, 4).do({
        rrand(1, 3).do({ sp.seq(groove) });
        if(0.7.coin) { sp.seq(build) };
        sp.seq(full);
        if(0.4.coin) { sp.seq(quiet) };
    });
    sp.seq(Pdef(\end));
}).play(TempoClock(~tempo));
)
```

Each performance has a different length and a different order, but all of them make sense because the rules do.
This is the step from composing a piece to composing a *space of pieces*, the subject of the chapter about [algorithmic composition](sec-algorithmic-composition).

## If You Are Stuck

+ **Start with the climax.** Your loop is probably the climax already. Everything else is this section with something missing.
+ **Listen to a piece you admire with a pencil in your hand.** Write down its grid: which layer plays when? You may keep the form, because forms belong to nobody.
+ **Change something every four or eight bars**, even if it is only a hi-hat. But let something always stay the same.
+ **Do not hide mistakes under new layers.** If a section does not work, first try to remove something.
+ **Finish it.** You learn more from ten short pieces with an end than from a hundred loops.

## Exercises

1. Turn the loop into an A B A form of 24 bars. What do you need for the B?
2. Use the same 14 layers to write a completely different piece: start with the climax and let it fall apart.
3. Write a transition that uses none of the tools above.
4. Take the beat, the bass, and the chords from the end of the section about [rhythm](sec-rhythm), put each layer into a ``Pdef``, and arrange them with ``~arrange``.
5. Change the ``Pspawner`` such that the full section becomes more likely the longer it has not been played.
