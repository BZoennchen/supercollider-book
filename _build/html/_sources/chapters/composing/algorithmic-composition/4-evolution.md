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

(sec-evolutionary-music)=
# Evolutionary Music

Evolution has no plan.
It copies, makes mistakes, and keeps what works.
Yet, it brought forth birds that sing.
*Evolutionary music* imitates this process: we do not compose a piece directly but let a whole *population* of pieces compete, reproduce, and mutate.

The method behind it is called a *genetic algorithm*.
We need the following ingredients:

+ a **genome**, that is, a list of values that describes a melody, a rhythm, or a sound,
+ a **fitness function** that tells us how good an individual is,
+ **selection**: fitter individuals are more likely to become parents,
+ **crossover**: a child inherits one part from each of its two parents, and
+ **mutation**: now and then, a gene changes at random.

[Dice](1-dice-music.md) and [Markov chains](2-markov-chains.md) generate something and are done.
A genetic algorithm generates, **judges**, and tries again.
The interesting question is, therefore, not how to generate music but who judges it, and how.

## The Algorithm

Let us implement selection, crossover, and the loop that connects them.
A genome is an [array](sec-array), and a population is an array of genomes.

```isc
(
// three random candidates compete, the best one becomes a parent
~select = { |population, scores|
    var candidates = { population.size.rand } ! 3;
    population[candidates.maxItem({ |i| scores[i] })];
};

// the child gets the beginning of one parent and the end of the other
~crossover = { |mother, father|
    var cut = rrand(1, mother.size-1);
    mother.keep(cut) ++ father.drop(cut);
};

~evolve = { |population, fitness, mutate, generations|
    var history = [];
    (generations+1).do {
        var scores = population.collect({ |melody| fitness.(melody) });
        var best = population[scores.maxIndex];
        history = history.add((melody: best, score: scores.maxItem));
        population = [best] ++ ({
            mutate.(~crossover.(
                ~select.(population, scores),
                ~select.(population, scores)
            ));
        } ! (population.size-1));
    };
    history;
};
)
```

The best individual always survives unchanged, which is called *elitism*.
Thus, the best score never gets worse.
The function returns the best melody of each generation such that we can listen to the progress afterwards.
Note that ``~evolve`` does not know anything about music.
The first population, the fitness, and the mutation are arguments.

## Evolving a Known Melody

Let us first try an example for which we know the perfect solution: the beginning of Beethoven's *Ode to Joy* in a slightly simplified rhythm.
A genome consists of 16 degrees, each a number from 0 to 10.
The closer the notes are to the original, the higher the fitness:

```isc
(
~target = [2, 2, 3, 4,  4, 3, 2, 1,  0, 0, 1, 2,  2, 1, 1, 1];

~history = ~evolve.(
    population: { { 11.rand } ! 16 } ! 100,
    fitness: { |melody| (melody - ~target).abs.sum.neg },
    mutate: { |melody| 
        melody.collect({ |note| if(0.03.coin, { 11.rand }, { note }) }) 
    },
    generations: 60
);
)
```

There are $11^{16}$ possible melodies.
This is exactly the number of pieces in the [dice game](1-dice-music.md) attributed to Mozart, about 46 quadrillion.
If we rolled dice until we hit the right melody by chance, we would wait forever.
Evolution only needed 30 generations of 100 melodies in the following run, that is, about 3000 attempts:

| Generation | Best melody                     | Fitness |
| ---------- | ------------------------------- | ------- |
| 0          | 2 6 2 4 1 2 7 1 4 7 0 1 4 1 1 4 | -32     |
| 5          | 2 2 2 1 3 3 2 1 0 0 3 4 2 1 1 4 | -12     |
| 10         | 2 2 2 5 3 3 2 1 0 0 3 4 2 1 1 0 | -8      |
| 20         | 2 2 2 4 3 3 2 1 0 0 3 2 2 1 1 1 | -4      |
| 30         | 2 2 3 4 4 3 2 1 0 0 1 2 2 1 1 1 | 0       |

The difference is that evolution keeps each small success and builds on it.
To play these five generations one after another, I use the instrument ``\bell`` and the reverb from the section [Fractal Music](sec-fractal-music).
Evaluate the first two code blocks of that section first.

```isc
(
TempoClock.default.tempo = 100/60;
Pbind(
    \instrument, \bell,
    \root, 2,
    \degree, Pseq([0, 5, 10, 20, 30].collect({ |i|
        ~history[i][\melody] ++ [Rest()]
    }).flat),
    \dur, Pseq([Pseq([0.5], 16), 1.5], 5),
    \amp, 0.2
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/evolution-ode.mp3'
ipd.Audio(audio_path)
```

We can hear Beethoven emerging from the noise.
However, this evolution creates nothing new since we already put the result into the fitness function.
It gets interesting if we do not know the result.

## Evolving a New Melody

Now, let us evolve a melody of eight bars for a given chord progression.
Each bar has eight eighth notes, so we need 64 genes.
A gene is either a degree from 0 to 10 or -1, which means that the previous note is held.
In this way, the rhythm evolves together with the pitches.

```isc
(
// [start, degree, duration] of each note, measured in eighth notes
~toNotes = { |melody|
    var notes = [];
    melody.do { |gene, i|
        if(gene >= 0, {
            notes = notes.add([i, gene, 1]);
        }, {
            if(notes.notEmpty, { notes.last[2] = notes.last[2] + 1 });
        });
    };
    notes;
};

~randomMelody = { { if(0.4.coin, -1, { 11.rand }) } ! 64 };

~mutate = { |melody|
    melody.collect({ |gene|
        if(0.02.coin, {
            [-1, 11.rand, (gene + [-1, 1].choose).clip(0, 10)].choose;
        }, { gene });
    });
};
)
```

Most mutations of a melody are harmful.
Therefore, one of the three possible mutations is a gentle one that moves a note to its neighbor.

### What Is a Good Melody?

Now we have to answer this question in code!
I use six simple rules, each of which returns a value between 0 and 1:

```isc
(
~roots = [0, 5, 1, 4, 0, 3, 4, 0]; // I vi ii V I IV V I

~rules = (
    // notes on the beat belong to the chord
    harmony: { |melody, notes|
        var onBeat = notes.select({ |note| note[0].even });
        var good = onBeat.count({ |note|
            [0, 2, 4].includes((note[1] - ~roots[note[0] div: 8]) % 7);
        });
        good / max(1, onBeat.size);
    },
    // the melody moves in steps and small skips
    motion: { |melody, notes|
        var intervals = notes.collect(_[1]).differentiate.drop(1).abs;
        intervals.count({ |x| (x == 1) || (x == 2) }) / max(1, intervals.size);
    },
    // about 36 notes in 8 bars
    density: { |melody, notes| 1 - ((notes.size - 36).abs / 36) },
    // each bar has the rhythm of the bar two bars earlier
    rhythm: { |melody|
        var hits = melody.collect({ |gene| gene >= 0 });
        (16..63).count({ |i| hits[i] == hits[i-16] }) / 48;
    },
    // many different pitches, but the highest note appears only once
    contour: { |melody, notes|
        var degrees = notes.collect(_[1]);
        var climax = degrees.occurrencesOf(degrees.maxItem) == 1;
        (min(degrees.asSet.size, 8) / 16) + if(climax, 0.5, 0);
    },
    // a long tonic at the end
    ending: { |melody, notes|
        var last = notes.last ? [0, 1, 0];
        if(last[1] % 7 == 0, 0.5, 0) + (min(last[2], 4) / 8);
    }
);
)
```

Of course, these rules do not define good music.
They describe **my** idea of a simple, singable tune.
How much each rule counts is also an aesthetic decision, so we combine them by weights:

```isc
(
~judge = { |weights|
    { |melody|
        var notes = ~toNotes.(melody);
        weights.keys.asArray.sum({ |name|
            weights[name] * ~rules[name].(melody, notes);
        }) / weights.values.sum;
    };
};

~compose = { |weights, generations=300|
    ~evolve.(
        population: { ~randomMelody.() } ! 100,
        fitness: ~judge.(weights),
        mutate: ~mutate,
        generations: generations
    );
};
)
```

To listen to the result, we add a simple accompaniment that consists of a bass note and an arpeggio for each chord:

```isc
(
~playSong = { |melody|
    var notes = ~toNotes.(melody);
    Ppar([
        Pbind(
            \instrument, \bell,
            \root, 2,
            \degree, Pseq([Rest()] ++ notes.collect(_[1])),
            \dur, Pseq([notes[0][0]] ++ notes.collect(_[2])) * 0.5,
            \rel, Pkey(\dur).linlin(0.5, 2, 1.8, 4),
            \amp, 0.2,
            \pan, 0.15
        ),
        Pbind(
            \instrument, \bell,
            \root, 2,
            \octave, 4,
            \degree, Pseq(~roots.collect({ |root|
                var chord = ((root + [0, 2, 4]) % 7).sort;
                [root - 7] ++ chord ++ chord[[1, 2, 1, 0]];
            }).flat),
            \dur, 0.5,
            \rel, 2.5,
            \amp, Pseq([0.17, 0.06, 0.06, 0.07, 0.06, 0.07, 0.06, 0.06], inf),
            \pan, -0.15
        )
    ]).play;
};
)
```

### Evolution Finds Loopholes

Let us start with only two rules: notes on the beat belong to the chord, and the melody moves in small intervals.
This sounds reasonable, doesn't it?

```isc
(
~history = ~compose.((harmony: 1, motion: 1));
~playSong.(~history.last[\melody]);
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/evolution-loophole.mp3'
ipd.Audio(audio_path)
```

The fitness is 0.99, almost perfect.
But the melody just runs up and down the scale almost without taking a breath.
It has no phrases and no ending, because we never asked for them.
Evolution does not optimize what we **mean** but what we **measure**.
This problem is not limited to music.
It is known as *Goodhart's law*: when a measure becomes a target, it ceases to be a good measure.

### All Rules Together

Now we use all six rules.
The rhythm counts twice because repetition holds the melody together:

```isc
(
~history = ~compose.((
    harmony: 1, motion: 1.5, density: 1, rhythm: 2, contour: 1, ending: 1
));
)
```

For the following recordings, I started the evolution five times and kept the run with the highest fitness.
First, we listen to the best melody of its first, purely random generation.
Its fitness is 0.60:

```isc
~playSong.(~history.first[\melody]);
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/evolution-first.mp3'
ipd.Audio(audio_path)
```

After 300 generations, the fitness has increased to 0.98:

```isc
~playSong.(~history.last[\melody]);
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/evolution-last.mp3'
ipd.Audio(audio_path)
```

The accompaniment is the same in both cases, only the melody has evolved.
The following figure shows the best fitness of each generation in this run:

```{code-cell} python3
:tags: [remove-input]
best = [
    0.602, 0.745, 0.767, 0.819, 0.84, 0.859, 0.866, 0.874, 0.892, 0.913,
    0.927, 0.929, 0.938, 0.944, 0.944, 0.95, 0.951, 0.951, 0.957, 0.961,
    0.961, 0.961, 0.961, 0.961, 0.961, 0.961, 0.961, 0.961, 0.961, 0.961,
    0.961, 0.967, 0.967, 0.967, 0.967, 0.968, 0.969, 0.969, 0.978, 0.978,
    0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978,
    0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978, 0.978,
    0.978,
]
fig, ax = plt.subplots(figsize=(9, 3.5))
ax.plot(range(0, 301, 5), best, color='tab:orange', linewidth=3)
ax.set_xlabel('generation')
ax.set_ylabel('best fitness')
ax.grid(alpha=0.3)
fig.tight_layout()
plt.show()
```

At first, the melody improves quickly.
Then the progress slows down because the population becomes more and more alike.
Crossover of two similar melodies does not lead to anything new, so only rare, lucky mutations help.
More mutations keep the population diverse, but too many of them destroy what has already been achieved.

Each run leads to a different melody.
Change the weights, write your own rules, or use another chord progression!

## The Listener as Fitness Function

Instead of writing rules, we can also judge by ear.
In 1994, John Biles presented *GenJam*, a genetic algorithm that learns to improvise jazz {cite}`biles:1994`.
While it plays, a human mentor tells it which parts are good or bad.
This approach has a disadvantage called the *fitness bottleneck*: a computer can check thousands of melodies per second, but we have to listen to each of them.
Hence, we need small populations, few generations, and short examples.

Sounds are well suited for this since we can judge them in a second.
Moreover, a genome does not have to consist of notes.
Let us evolve the parameters of an [FM synthesizer](../../sounddesign/fm.md):

```isc
(
SynthDef(\creature, {
    var freq = \freq.kr(220), rel = \rel.kr(1);
    var env = Env.perc(\atk.kr(0.01), rel).ar;
    var modEnv = Env.perc(0.001, rel * \bite.kr(0.5)).ar;
    var mod = SinOsc.ar(freq * \ratio.kr(1) * [1, 1.003]) * modEnv * \index.kr(3);
    var breath = BPF.ar(PinkNoise.ar(1!2), freq * 4, 0.5) * \breath.kr(0);
    var sig = SinOsc.ar(freq * [1, 1.002], mod) + breath;
    sig = sig * env * \amp.kr(0.15);
    DetectSilence.ar(sig, doneAction: Done.freeSelf);
    Out.ar(0, sig);
}).add;

// each gene is a number between 0 and 1 that is mapped to one parameter
~genes = [
    [\ratio,  [0.25, 8, \lin, 0.25]],
    [\index,  [0.2, 12, \exp]],
    [\atk,    [0.001, 0.3, \exp]],
    [\rel,    [0.3, 3, \exp]],
    [\bite,   [0.05, 1, \exp]],
    [\breath, [0, 0.8]]
];

~express = { |genome|
    ~genes.collect({ |gene, i| [gene[0], gene[1].asSpec.map(genome[i])] }).flat;
};

~hear = { |genome|
    {
        [50, 57, 62, 65].do { |note|
            Synth(\creature, [freq: note.midicps] ++ ~express.(genome));
            0.2.wait;
        };
    }.fork(SystemClock);
};

~family = { { 1.0.rand } ! ~genes.size } ! 6;
)
```

Listen to all six individuals, one at a time:

```isc
~hear.(~family[0]); // then 1, 2, 3, 4, and 5
```

Then choose the ones you like.
They become the parents of the next generation:

```isc
(
~breed = { |chosen|
    var parents = ~family[chosen];
    ~family = parents ++ ({
        ~genes.size.collect({ |i|
            // each gene comes from one of the parents and changes slightly
            (parents.choose[i] + 0.07.sum3rand).clip(0, 1);
        });
    } ! (6 - parents.size));
};
)

~breed.([0, 3]); // I like the individuals 0 and 3
```

Listen again, choose again, and so on.
In the following recording, we hear six random sounds and, after a pause, the family that emerges from number 0 and number 3.
The first two sounds of the new family are the parents:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/evolution-sounds.mp3'
ipd.Audio(audio_path)
```

You do not have to know what each parameter does.
You only need to know what you like.
In this way, evolution becomes a tool for exploring sounds you would not have thought of.

## Summary

A genetic algorithm searches a huge space of possibilities by copying, varying, and selecting.
It works for melodies, rhythms, and sounds, for anything we can write down as a list of values.

But evolution does not relieve us of our decisions.
It only moves them to another place.
In dice music, we composed the phrases; for Markov chains, we chose the transitions or a corpus; in fractal music, we chose the motif.
Here, we compose the fitness function, or we listen and choose ourselves.
Either way, someone has to decide what is worth keeping.
