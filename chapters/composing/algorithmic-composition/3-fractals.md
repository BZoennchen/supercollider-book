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

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import matplotlib.pyplot as plt
```

(sec-fractal-music)=
# Fractal Music

A *fractal* is a structure that is *self-similar*: if we zoom in, we find the same shape, or at least a similar one, again and again.
A twig looks like a small branch, and a branch looks like a small tree.
The length of a coastline has no definite value because each bay consists of smaller bays.

Music also unfolds on many time scales at once: notes form motifs, motifs form phrases, and phrases form whole pieces.
In *fractal music*, the same principle shapes several of these levels.
A mathematical fractal repeats itself infinitely often, while a piece of music only has a few levels.
But as we will hear, a few levels are enough.

This gives us something the methods of the previous sections lack.
[Dice](1-dice-music.md) have no memory, and a [Markov chain](2-markov-chains.md) only knows the recent past.
Neither of them knows anything about the large structure, so we had to define it by hand.
In a self-similar piece, the large structure follows from the small one.

## An Instrument

Let us first define a bell-like instrument and some reverb:

```isc
(
SynthDef(\bell, {
    var freq = \freq.kr(440), rel = \rel.kr(2);
    var sig = [1, 2, 4, 10].collect({ |ratio, i|
        var env = Env.perc(0.002, rel * [1, 0.6, 0.35, 0.12][i], curve: -5).ar;
        SinOsc.ar(freq * ratio * [1, 1.001]) * env * [1, 0.35, 0.25, 0.08][i];
    }).sum;
    sig = Balance2.ar(sig[0], sig[1], \pan.kr(0)) * \amp.kr(0.1);
    DetectSilence.ar(sig, doneAction: Done.freeSelf);
    Out.ar(\out.kr(0), sig);
}).add;

SynthDef(\space, {
    var dry = In.ar(\out.kr(0), 2);
    var wet = FreeVerb2.ar(dry[0], dry[1], mix: 1, room: 0.85, damp: 0.4);
    ReplaceOut.ar(\out.kr(0), dry + (wet * 0.4));
}).add;

TempoClock.default.tempo = 76/60;
)
```

The reverb is an effect that runs behind all other synths.
We start it once and keep it running for all examples of this section:

```isc
~reverb = Synth.after(s.defaultGroup, \space);
```

If you stop all sounds, you also stop the reverb and have to start it again.

## A Self-similar Melody

We start with a motif of four notes, written as degrees of a scale:

$$0, 2, 1, -1$$

Now we replace **each note** of the motif with a copy of the **whole motif**, transposed to that note:

$$\underbrace{0, 2, 1, -1}_{0} \quad \underbrace{2, 4, 3, 1}_{2} \quad \underbrace{1, 3, 2, 0}_{1} \quad \underbrace{-1, 1, 0, -2}_{-1}$$

We can repeat this as often as we like.
After $d$ steps, the four notes have grown into a melody of $4^d$ notes.
This is a perfect case for a [function](sec-functions) that calls itself, i.e., for *recursion*:

```isc
(
~fractal = { |motif, depth|
    if(depth == 0, { [0] }, {
        ~fractal.(motif, depth-1).collect({ |note| note + motif }).flat;
    });
};
)

// [ 0, 2, 1, -1, 2, 4, 3, 1, 1, 3, 2, 0, -1, 1, 0, -2 ]
~fractal.([0, 2, 1, -1], 2);
```

Adding a number to an [array](sec-array) adds it to each element.
Therefore, ``note + motif`` is the transposed motif.
Let us listen to the melody after three steps, that is, to 64 notes:

```isc
(
Pbind(
    \instrument, \bell,
    \scale, Scale.majorPentatonic,
    \root, 5,
    \degree, Pseq(~fractal.([0, 2, 1, -1], 3)),
    \dur, 0.25,
    \amp, 0.2
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-melody.mp3'
ipd.Audio(audio_path)
```

The next figure shows the first three generations.
Each generation has the same outline, but the notes of one generation become the starting points of the motifs in the next.

```{code-cell} python3
:tags: [remove-input]
def fractal(motif, depth):
    if depth == 0:
        return [0]
    return [note + m for note in fractal(motif, depth-1) for m in motif]

fig, axes = plt.subplots(3, 1, figsize=(9, 5.5), sharex=True, sharey=True)
for depth, ax in enumerate(axes, start=1):
    notes = fractal([0, 2, 1, -1], depth)
    dur = 64 / len(notes)
    for i, note in enumerate(notes):
        color = 'tab:orange' if i % 4 == 0 else 'tab:blue'
        ax.hlines(note, i*dur, (i+0.9)*dur, color=color, linewidth=5)
    ax.set_ylabel('degree')
    ax.set_yticks([-2, 0, 2, 4, 6])
    ax.set_title(f'{len(notes)} notes', loc='left')
    ax.grid(alpha=0.3)
axes[-1].set_xlabel('time')
fig.tight_layout()
plt.show()
```

The orange notes are the first notes of each group of four.
If we only look at these, we see the notes of the generation above.

## Playing All Levels at Once

This observation is worth a closer look.
Let $x_i$ be the $i^{\text{th}}$ note of the melody, starting with $i = 0$.
Since our motif starts with 0, taking every fourth note gives us the same melody again:

$$x_{4i} = x_i.$$

So if one voice plays the melody four times slower than another, both voices meet on the same degree each time the slow voice moves.
Canons in which the voices sing the same melody at different speeds are much older than the word fractal.
In the 15th century, Johannes Ockeghem built his *Missa prolationum* on this idea.

Let us write such a canon for three voices with note durations of 4, 1, and 1/4 beats:

```isc
(
~voice = { |melody, dur, octave, start|
    var notes = melody.keep((64/dur).asInteger); // the piece lasts 64 beats
    notes = notes.drop((start/dur).asInteger);   // the voice enters later
    Pbind(
        \instrument, \bell,
        \scale, ~scale,
        \root, 5,
        \octave, octave,
        \degree, Pseq(notes ++ [0]), // everyone ends on the root
        \dur, Pseq((dur ! notes.size) ++ [6]),
        \rel, dur.linlin(0.25, 4, 1.8, 7),
        \amp, dur.linlin(0.25, 4, 0.11, 0.24) * Pwhite(0.85, 1.1),
        \pan, dur.linlin(0.25, 4, 0.3, -0.1)
    );
};

~canon = { |melody|
    Ptpar([
        0,  ~voice.(melody, 4, 3, 0),
        16, ~voice.(melody, 1, 4, 16),
        32, ~voice.(melody, 0.25, 5, 32)
    ]);
};
)
```

The voices enter one after another such that we can hear each level on its own.
A voice that enters later does not start from the beginning, but at the position it would have reached by then.
Otherwise, the voices would no longer meet.

```isc
(
~scale = Scale.majorPentatonic;
~canon.(~fractal.([0, 2, 1, -1], 4)).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-canon.mp3'
ipd.Audio(audio_path)
```

The whole piece, about 200 notes and their form, grew out of four numbers!
Change the motif, but let it start with 0 and keep four notes.
For a motif of three notes, each voice has to be three times faster than the previous one.

## The Infinity Series

The Danish composer Per Nørgård discovered a particularly beautiful self-similar melody around 1960.
He called it the *infinity series* and used it, for example, in *Voyage into the Golden Screen* (1968) and in his second symphony (1970).
It starts with $x_0 = 0$ and continues according to two rules:

$$x_{2n} = -x_n, \quad x_{2n+1} = x_n + 1.$$

In code, this is again a function that calls itself:

```isc
(
~infinity = { |i|
    case
    { i == 0 }  { 0 }
    { i.even }  { ~infinity.(i div: 2).neg }
    { ~infinity.(i div: 2) + 1 };
};
)

// [ 0, 1, -1, 2, 1, 0, -2, 3, -1, 2, 0, 1, 2, -1, -3, 4 ]
16.collect(~infinity);
```

In contrast to our first melody, there is no motif that simply gets repeated.
The series keeps surprising us, and its range grows slowly without limit.
Yet, it is self-similar.
If we apply the first rule twice, we get

$$x_{4n} = -x_{2n} = x_n.$$

Every fourth note gives us the series again.
Every second note gives us its *inversion*, i.e., the melody mirrored at the root.

Because $x_{4n} = x_n$ is exactly the property our canon relies on, we can reuse it.
Nørgård originally used semitones.
Here, I use the dorian scale:

```isc
(
~scale = Scale.dorian;
~canon.(256.collect(~infinity)).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-infinity.mp3'
ipd.Audio(audio_path)
```

## Self-similar Rhythms

So far, only the pitches were self-similar.
We can also grow rhythms.
To do so, we use a *rewriting system*, also called an *L-system* after the biologist Aristid Lindenmayer, who used it to describe the growth of plants.
Our system has two symbols, L for a long and S for a short note, and two rules:

$$L \rightarrow L\,S, \quad S \rightarrow L$$

In each generation, we apply the rules to all symbols at once:

| Generation | Rhythm                | Notes |
| ---------- | --------------------- | ----- |
| 0          | L                     | 1     |
| 1          | L S                   | 2     |
| 2          | L S L                 | 3     |
| 3          | L S L L S             | 5     |
| 4          | L S L L S L S L       | 8     |

The number of notes follows the Fibonacci sequence.
The rhythm never settles into a simple loop, but it never sounds random either.

```isc
(
~rules = (L: [\L, \S], S: [\L]);

~grow = { |n|
    var word = [\L];
    n.do { word = word.collect({ |symbol| ~rules[symbol] }).flat };
    word;
};
)

~grow.(4); // [ L, S, L, L, S, L, S, L ]
```

Again, we can play multiple generations at once.
Let L last 3 and S last 2 units of time.
In the previous generation, L stands for L S, which lasts $3 + 2 = 5$ units, and S stands for L, which lasts 3 units.
One generation earlier, we get $5 + 3 = 8$ and 5 units.
With these durations, all generations have the same total length, and each note of a slower voice coincides with a note of the faster ones:

```isc
(
~layer = { |n, long, short, octave, degrees, amp|
    Pbind(
        \instrument, \bell,
        \scale, Scale.minorPentatonic,
        \root, 2,
        \octave, octave,
        \dur, Pseq(~grow.(n).collect({ |symbol| 
            (L: long, S: short)[symbol]
        })) * 0.25,
        \degree, Pseq(degrees, inf),
        \rel, 2.5,
        \amp, amp * Pwhite(0.85, 1.1)
    );
};

Ppar([
    ~layer.(8, 3, 2, 5, [0, 2, 3, 4, 6], 0.13),
    ~layer.(7, 5, 3, 4, [4, 3, 1], 0.16),
    ~layer.(6, 8, 5, 3, [0, 0, 2, 3], 0.24)
]).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-rhythm.mp3'
ipd.Audio(audio_path)
```

``sclang`` also offers a pattern for such systems, called [Prewrite](https://doc.sccode.org/Classes/Prewrite.html).

## Music from Noise

A coastline is not self-similar in the strict sense.
We never find an exact copy of the whole, but each part has the same *character*.
Such structures are called *statistically self-similar*.

In the 1970s, Richard Voss and John Clarke analyzed recordings of music and found that the fluctuations of loudness and pitch behave approximately like $1/f$ noise {cite}`voss:1975`, the same kind of noise we know as [pink noise](sec-pink-noise).
It is made of slow and fast changes, and no time scale is preferred.
They also went the other way and turned noise into melodies {cite}`voss:1978`.
Let us repeat this experiment with three kinds of [noise](sec-noise):

+ **White:** each note is chosen independently of all others, like in the simplest [dice music](1-dice-music.md).
+ **Brown:** each note is, at most, one step away from the previous one. This is a random walk and a simple [Markov chain](2-markov-chains.md).
+ **Pink:** something in between.

To get a pink melody, we can use an idea of Voss that only requires dice.
We roll four dice and add up the results.
The first die is rolled again for each note, the second for every second note, the third for every fourth note, and the last for every eighth note.
The slow dice determine the region in which the melody moves, and the fast dice add the details:

```isc
(
~white = { |n| { 13.rand } ! n };

~brown = { |n|
    var note = 6;
    { note = (note + [-1, 0, 1].choose).fold(0, 12) } ! n;
};

~pink = { |n|
    var dice = { 4.rand } ! 4; // four dice with the numbers 0 to 3
    n.collect { |i|
        dice = dice.collect({ |value, k|
            if(i % (2 ** k) == 0, { 4.rand }, { value });
        });
        dice.sum;
    };
};

~playNoise = { |melody|
    Pbind(
        \instrument, \bell,
        \scale, Scale.majorPentatonic,
        \octave, 4,
        \root, 5,
        \degree, Pseq(melody),
        \dur, 0.25,
        \amp, 0.2
    ).play;
};
)
```

All three melodies use the degrees 0 to 12.

```isc
~playNoise.(~white.(64));
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-white.mp3'
ipd.Audio(audio_path)
```

```isc
~playNoise.(~brown.(64));
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-brown.mp3'
ipd.Audio(audio_path)
```

```isc
~playNoise.(~pink.(64));
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/fractal-pink.mp3'
ipd.Audio(audio_path)
```

The white melody jumps around without any connection.
The brown melody is connected, but it creeps along and gets stuck in one region.
The pink melody combines both: it moves locally, sometimes leaps, and shifts its region over time.
Most listeners of Voss and Clarke preferred it, too.

This does not mean that $1/f$ noise **is** good music.
It has neither harmony nor motifs.
But it tells us that a good balance between surprise and expectation should exist on more than one time scale.

## Summary

Fractal music applies one principle on several time scales.
We have seen three ways to achieve this:

+ replacing each note with a transposed copy of the motif,
+ rewriting symbols by simple rules, and
+ adding up random processes of different speeds.

The first two are deterministic, that is, the same rules always lead to the same piece.
The third one is random, and only its character is self-similar.

Self-similarity gives us coherence for free: the parts fit together because they stem from the same source.
However, we still make the important decisions.
We choose the motif, the scale, the speed of the voices, and the moment they enter.
