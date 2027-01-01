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
```

(sec-dice-music)=
# Dice Music

The Musikalisches Würfelspiel (German for *musical dice game*) was popular in the 18th century for adding an element of chance to music composition.
Typically, composers would prepare a set of musical phrases and use dice to randomly put them in sequence.

```{prf:algorithm} Dice Music
:label: alg-dice-music

**Inputs:** The desired length of the piece $n \in \mathbb{N}$.

**Output:** A musical piece consisting of $n$ phrases.

1. Prepare a palette of musical phrases or notes which we can choose from.
2. Start with an empty piece.
3. If the song is shorter than your desired length:
    1. Randomly select a piece of music from the palette, and add it to the piece.
    2. Repeat step 3.
	
4. return the piece.
```

We can do something like this quite easily, by using ``SuperCollider`` to randomly pick out a sequence of notes to construct a piece.
Of course, even if we constrain the process by using only notes from a certain scale, the result sounds quite random.

```isc
(
Pbind(
    \instrument, \default,
    \degree, Pwhite(0, 7),
    \root, 3,
    \scale, Scale.minor,
    \dur, 0.15
).play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/dice-music-ex1.mp3'
ipd.Audio(audio_path)
```

This example, however, is not really what the composers of the 18th century had in mind.
They did not roll the dice for each note but for whole phrases, usually one bar long.
Let us see why this makes a difference.

## From Notes to Phrases

First, we need a palette of phrases.
Here I wrote down 18 short phrases for a piece in C major with three beats per bar.
Each phrase consists of a list of degrees and a list of durations which add up to 3 beats.
I already sorted them by the chord they outline, that is, the tonic (I), the subdominant (IV), and the dominant (V), see section [Chords](sec-chords).

```isc
(
~palette = (
    I: [
        [[0, 2, 4], [1, 1, 1]],
        [[4, 2, 0], [1, 1, 1]],
        [[2, 4, 7], [1, 1, 1]],
        [[7, 4], [2, 1]],
        [[0, 1, 2, 3, 4], [0.5, 0.5, 0.5, 0.5, 1]],
        [[4, 3, 2, 1, 0], [0.5, 0.5, 0.5, 0.5, 1]]
    ],
    IV: [
        [[3, 5, 7], [1, 1, 1]],
        [[7, 5, 3], [1, 1, 1]],
        [[5, 4, 3], [1.5, 0.5, 1]],
        [[5, 7], [2, 1]],
        [[3, 4, 5, 6, 7], [0.5, 0.5, 0.5, 0.5, 1]],
        [[7, 6, 5, 4, 3], [0.5, 0.5, 0.5, 0.5, 1]]
    ],
    V: [
        [[4, 6, 8], [1, 1, 1]],
        [[8, 6, 4], [1, 1, 1]],
        [[6, 7, 8], [1.5, 0.5, 1]],
        [[6, 4], [2, 1]],
        [[4, 5, 6, 7, 8], [0.5, 0.5, 0.5, 0.5, 1]],
        [[8, 7, 6, 5, 4], [0.5, 0.5, 0.5, 0.5, 1]]
    ]
);

// turns a list of phrases into a melody
~melody = { |phrases|
    Pbind(
        \instrument, \default,
        \scale, Scale.major,
        \degree, Pseq(phrases.collect({ |phrase| phrase[0] }).flat),
        \dur, Pseq(phrases.collect({ |phrase| phrase[1] }).flat),
        \stretch, 0.4, // 0.4 seconds per beat
        \amp, 0.15
    )
};
)
```

If we follow the {prf:ref}`alg-dice-music` literally, we ignore the chords and pick any of the 18 phrases for each of the 8 bars:

```isc
~melody.(Array.fill(8, { ~palette.values.flatten(1).choose })).play;
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/dice-music-phrases.mp3'
ipd.Audio(audio_path)
```

This sounds less random than our first attempt.
Within a bar, we hear the decisions of a composer; chance only decides what comes next.
But the piece still leads nowhere, and it stops instead of coming to an end.

## The Harmony Behind the Dice

The trick of the musical dice games is that the composer did not offer the same phrases for every bar.
Instead, there was a table with one column for each bar, and all phrases within a column fit the same harmony.
The player could roll whatever they wanted: the chord progression, and therefore the tension and its resolution, was already composed.

Let us do the same.
We define the chord of each of the 8 bars and roll one die per bar to select one of the six phrases that belong to this chord.
Only the last bar is fixed such that we always arrive at the tonic.
In addition, we let a second voice play the chords.

```isc
(
~progression = [\I, \IV, \I, \V, \I, \IV, \V];
~chords = (I: [0, 2, 4], IV: [0, 3, 5], V: [-1, 1, 4]);

~diceMusic = {
    var rolls = ~progression.collect({ rrand(1, 6) }); // one die per bar
    var phrases = ~progression.collect({ |chord, i| ~palette[chord][rolls[i]-1] });

    rolls.postln;
    phrases = phrases.add([[7], [3]]); // the last bar is always the same

    Ppar([
        ~melody.(phrases),
        Pbind(
            \instrument, \default,
            \scale, Scale.major,
            \octave, 4,
            \degree, Pseq((~progression ++ [\I]).collect({ 
                |chord| ~chords[chord] 
            })),
            \dur, 3,
            \stretch, 0.4,
            \amp, 0.06
        )
    ])
};
)

~diceMusic.().play;
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/dice-music-harmony.mp3'
ipd.Audio(audio_path)
```

Evaluate the last line multiple times.
Each time we get a different melody, but each of them sounds like a complete little piece with a beginning and an end.
The less we leave to chance, the more it sounds like music we already know.

## How Many Pieces Are There?

We have 7 bars with 6 options each.
Since the rolls are independent of each other, our small palette already contains

$$6^7 = 279\,936$$

different pieces.

The most famous musical dice game was published in the 1790s under the name of *Wolfgang Amadeus Mozart*, although it is not certain that he is really its author.
It generates a waltz of 16 bars, and each bar is determined by the sum of two dice.
This sum is a number between 2 and 12, thus there are 11 options for each bar and

$$11^{16} = 45\,949\,729\,863\,572\,161 \approx 4.6 \cdot 10^{16}$$

possible sequences of rolls.
If each waltz took only 30 seconds, it would take more than 40 billion years to listen to all of them.
However, do we really hear that many **different** pieces?
All of them share the same harmony, the same meter, and the same style.
A huge number of possibilities does not imply a huge variety.

## One Die or Two Dice?

There is another subtle difference between our game and the one attributed to Mozart.
If we roll one die, each option is equally likely.
If we roll two dice and add them up, this is no longer the case.
There are $6 \cdot 6 = 36$ equally likely outcomes but only one of them leads to a sum of 2, while six of them lead to a sum of 7.
In general, the probability of the sum $s$ is

$$P(s) = \frac{6 - |s - 7|}{36}, \quad s = 2, 3, \ldots, 12.$$

| Sum         | 2    | 3    | 4    | 5    | 6    | 7    | 8    | 9    | 10   | 11   | 12   |
| ----------- | ---- | ---- | ---- | ---- | ---- | ---- | ---- | ---- | ---- | ---- | ---- |
| Probability | 1/36 | 2/36 | 3/36 | 4/36 | 5/36 | 6/36 | 5/36 | 4/36 | 3/36 | 2/36 | 1/36 |

We can check this by an experiment:

```isc
(
var n = 36000;
var sums = Array.fill(n, { rrand(1, 6) + rrand(1, 6) });

// approximately [ 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 ]
(2..12).collect({ |s| sums.occurrencesOf(s) / n * 36 }).round(0.1).postln;
)
```

For a composer, this is an opportunity: the most convincing phrases belong in the middle of the table, while the more surprising ones belong at its edges.
In SuperCollider, we do not need dice for that.
We can define any probabilities we like by using ``wchoose`` or the pattern [Pwrand](https://doc.sccode.org/Classes/Pwrand.html):

```isc
// the first phrase is chosen in half of the cases
~palette[\I].wchoose([5, 1, 1, 1, 1, 1].normalizeSum);
```

## Summary

Dice music shows us where the composition happens if we leave decisions to chance.
The dice do not compose.
The composer does so by writing the palette, by choosing the harmony, and by defining the probabilities.

The dice also have no memory: which phrase we roll for a bar does not depend on the phrases we rolled before.
A phrase might end on a high note while the next one starts on a low note, and the dice will not care.
If we want the next event to depend on the current one, we have to replace the dice with something slightly more sophisticated, that is, a [Markov chain](def-dtmc).
