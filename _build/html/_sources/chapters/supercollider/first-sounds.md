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

(sec-first-sounds)=
# First Sounds

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
```

This page is for you if you have never used SuperCollider before.
In one sitting, we go from an empty window to a small piece of music that you can change while it is playing.

We will not explain everything.
You do not have to understand each word of the code, and you do not need to know how to program or how to read music.
Type, listen, change a number, and listen again.
The explanations follow in the next chapters.

## Preparation

1. Download [SuperCollider](https://supercollider.github.io/downloads), install it, and start it.
2. You see a window with three parts: an empty document on the left, where you write your code, the documentation on the right, and the *post window* below it, where SuperCollider talks to you.
3. Write the following line into the document, place your cursor on it, and press ``CMD`` + ``RETURN`` on a Mac or ``CTRL`` + ``RETURN`` on Windows and Linux:

```isc
s.boot;
```

We call this *evaluating* or *executing* a line.
``s`` is the audio {term}`server <Server>`, the part of SuperCollider that makes the sound, and we have just started it.
The numbers at the bottom right of the window turn green as soon as it is ready.

Now protect your ears.
SuperCollider does what you tell it to do, no matter how loud it is.
Take off your headphones or turn them down, and evaluate this line, which makes everything quieter:

```isc
s.volume = -10;
```

```{admonition} The two most important shortcuts
:class: attention
+ ``CMD`` + ``RETURN`` (Mac) or ``CTRL`` + ``RETURN`` (Windows, Linux) **evaluates** code.
+ ``CMD`` + ``.`` (Mac) or ``CTRL`` + ``.`` (Windows, Linux) **stops** all sound.

Learn the second one before you go on!
```

## Your First Tone

Evaluate this line, and then stop the sound:

```isc
{ SinOsc.ar(440, 0, 0.2) ! 2 }.play;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-tone.mp3')
```

That was a [sine wave](sec-sine-wave), the simplest of all tones.
Let us take the line apart:

| Code | Meaning |
|:-----|:--------|
| ``{ ... }.play`` | play whatever is between the braces |
| ``SinOsc.ar`` | a sine wave |
| ``440`` | its frequency, i.e., how high it is: 440 vibrations per second |
| ``0`` | the point of the wave where it starts, not important for now |
| ``0.2`` | its loudness, a number between 0 and 1 |
| ``! 2`` | twice, for the left and the right speaker |

**Try it:** Change ``440`` to ``220``, then to ``880``.
Evaluate the line several times without stopping: each time you start *another* tone.

## Play It

Numbers do not have to stay fixed.
Here, your mouse controls the frequency.
Move it from left to right:

```isc
{ SinOsc.ar(MouseX.kr(200, 1000, 1), 0, 0.2) ! 2 }.play;
```

You have built an instrument!
The next one sounds richer.
It starts with a bright, buzzing sound called a [sawtooth wave](sec-sawtooth-wave), and a {term}`filter <Filter>` removes the high frequencies.
The mouse determines how many of them survive:

```isc
{ LPF.ar(Saw.ar([110, 110.5], 0.3), MouseX.kr(150, 5000, 1)) }.play;
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-filter.mp3')
```

In the recording, the mouse moves slowly to the right and back again.
A rich sound and a filter: this is how countless synthesizers work, and you will meet this pair again and again.

Did you notice how wide it sounds?
The left speaker plays 110 Hz, the right one 110.5 Hz.
Two sounds that are almost the same are more alive than one.

## From a Tone to a Note

A tone goes on forever, but a note begins and ends.
We need an {term}`envelope <Envelope>`, a curve that controls the loudness.
And we want to give our sound a **name** so that we can use it again.

The following code consists of several lines.
The parentheses around it hold it together: place your cursor anywhere between them, and evaluate the whole block at once.

```isc
(
SynthDef(\pling, {
    arg freq = 440, length = 1, amp = 0.2;
    var env, sig;
    env = EnvGen.kr(Env.perc(0.005, length), doneAction: Done.freeSelf);
    sig = Saw.ar(freq * [1, 1.003]);
    sig = LPF.ar(sig, freq + (3000 * env));
    Out.ar(0, sig * env * amp * 2);
}).add;
)
```

You hear nothing!
We have not played a sound but only written its recipe, a *synth definition*.
Now SuperCollider knows an instrument named ``\pling``.
Evaluate the following lines one after the other:

```isc
Synth(\pling);
Synth(\pling, [\freq, 330]);
Synth(\pling, [\freq, 220, \length, 4]);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-notes.mp3')
```

``freq``, ``length``, and ``amp`` are the knobs of our instrument.
If we do not touch a knob, it stays at the value from the definition.
The envelope ``Env.perc`` jumps up within 0.005 seconds and then falls for ``length`` seconds.
It also moves the filter, so each note starts bright and becomes darker, as if a string was plucked.

**Try it:** Change ``0.005`` to ``0.5``, evaluate the block again, and play a note. What happened to the pluck?

## A Melody

We could play a melody by evaluating many lines very quickly.
It is easier to let SuperCollider do it, with a {term}`pattern <Pattern>`:

```isc
(
Pbind(
    \instrument, \pling,
    \degree, Pseq([4, 2, 1, 2, 4, 5, 4, 1]),
    \dur, Pseq([1, 1, 0.5, 1.5, 1, 1, 0.5, 1.5]),
    \amp, 0.2
).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-melody.mp3')
```

Read it line by line:

+ Which **instrument** plays?
+ Which **notes** does it play? The numbers are the steps of a {term}`scale <Scale>`: 0 is the first note (C), 1 the second (D), and so on. 7 is the C above, and negative numbers go below. In other words, 0 to 7 is *do, re, mi, fa, sol, la, ti, do*.
+ How long, in {term}`beats <Beat>`, do we wait until the next note? The abbreviation stands for *duration*.
+ How loud is it? The abbreviation stands for {term}`amplitude <Amplitude>`.

``Pseq`` plays a list from the beginning to the end.

**Try it:** Write your own melody. Any numbers between 0 and 7 will do.

## A Loop You Can Change

Now we build a piece with four layers: melody, chords, bass, and beat.
And we want to change each of them **while the music is playing**.
Stop everything, and evaluate these two lines:

```isc
TempoClock.default.tempo = 100/60;  // 100 beats per minute
Pdef.defaultQuant = 8;              // changes wait for the next group of 8 beats
```

A ``Pdef`` is a pattern with a name.
We start with the chords.
A chord is just several notes at the same time, i.e., a list within the list:

```isc
(
Pdef(\chords, Pbind(
    \instrument, \pling,
    \degree, Pseq([[0, 2, 4], [-3, -1, 1], [-2, 0, 2], [-4, -2, 0]], inf),
    \dur, 2,
    \length, 3,
    \amp, 0.08
)).play;
)
```

``inf`` stands for *infinite*: the list starts again and again.
These four chords have carried hundreds of pop songs.
While they are playing, add the bass:

```isc
(
Pdef(\bass, Pbind(
    \instrument, \pling,
    \degree, Pseq([0, 0, 0, -3, -3, -3, -2, -2, -2, -4, -4, -4], inf),
    \octave, 3,
    \dur, Pseq([0.75, 0.75, 0.5], inf),
    \length, 0.6,
    \amp, 0.25
)).play;
)
```

It might take a few seconds until you hear it, because it waits for the beginning of the loop.
Next comes the melody:

```isc
(
Pdef(\melody, Pbind(
    \instrument, \pling,
    \degree, Pseq([4, 2, 1, 2, 4, 5, 4, 1], inf) + 7,
    \dur, Pseq([1, 1, 0.5, 1.5, 1, 1, 0.5, 1.5], inf),
    \length, 1.5,
    \amp, 0.14
)).play;
)
```

And finally the beat.
For this, we need two more instruments: a deep *boom*, a sine wave that falls quickly, and a short *tss*, which is just noise.

```isc
(
SynthDef(\boom, {
    arg amp = 0.5;
    var env = EnvGen.kr(Env.perc(0.002, 0.35), doneAction: Done.freeSelf);
    Out.ar(0, SinOsc.ar(XLine.kr(220, 50, 0.08)) * env * amp ! 2);
}).add;

SynthDef(\tss, {
    arg amp = 0.1;
    var env = EnvGen.kr(Env.perc(0.001, 0.06), doneAction: Done.freeSelf);
    Out.ar(0, HPF.ar(WhiteNoise.ar, 7000) * env * amp ! 2);
}).add;
)
```

```isc
(
Pdef(\boom, Pbind(\instrument, \boom, \dur, 1, \amp, 0.35)).play;
Pdef(\tss, Pbind(\instrument, \tss, \dur, 0.5, \amp, Pseq([0.05, 0.15], inf))).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-loop.mp3')
```

In the recording, one layer after the other enters, just as you did it.
If you stop everything with ``CMD`` + ``.`` or ``CTRL`` + ``.``, evaluate the blocks again to go on.

## Change It

This is the moment SuperCollider was made for.
**Do not stop the music.**
Go back to one of the blocks, change something, and evaluate it again.
Your change will be heard at the beginning of the next loop.

For example, let the computer write the melody.
``Prand`` works like ``Pseq``, but it picks a random element each time.
The five notes of the list fit all of our chords, so it can hardly go wrong:

```isc
(
Pdef(\melody, Pbind(
    \instrument, \pling,
    \degree, Prand([0, 1, 2, 4, 5], inf) + 7,
    \dur, Prand([0.25, 0.5, 0.5, 1], inf),
    \length, 1.5,
    \amp, Pwhite(0.05, 0.17)
)).play;
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/first-random.mp3')
```

Some more ideas:

+ Stop a single layer with ``Pdef(\boom).stop;`` and bring it back with ``Pdef(\boom).play;``.
+ Change the tempo: ``TempoClock.default.tempo = 80/60;``.
+ Exchange the order of the chords. Do not forget the bass!
+ Open the block of ``\pling`` and replace ``Saw`` by ``Pulse`` or ``LFTri``. All three layers that use it will sound different, starting with the next note.

What you just did has a name: [live coding](live-coding/live-coding.md).

## Keep It

Your **code** is an ordinary text file. Save it with ``CMD`` + ``S`` or ``CTRL`` + ``S``.
When you open it the next time, remember to boot the server and to evaluate the synth definitions first.

To record the **sound**, evaluate the first line, play, and evaluate the second line when you are done:

```isc
s.record;
s.stopRecording;
```

The post window tells you where to find the file.
If you have changed ``s.volume``, the recording is quieter, too.
Turn down your speakers and set ``s.volume = 0;`` before you record.
More about this can be found in the section [Exporting](sec-exporting).

(sec-no-sound)=
## I Hear Nothing!

This happens to everybody, all the time.
Go through this list:

| Question | What to do |
|:---------|:-----------|
| Is the server running? | The numbers at the bottom right must be green. If not: ``s.boot;`` |
| Is there an error? | Look for ``ERROR`` in the post window, and start with the **first** one. Often it is a missing comma or parenthesis in the line above. |
| ``SynthDef not found``? | Evaluate the block with the ``SynthDef`` again. After a restart, the server has forgotten all of them. |
| Is it too quiet? | Try ``s.volume = 0;`` and check the volume of your computer. Laptop speakers can not play low notes. |
| Does the server not start on a Mac, with a message about *sample rates*? | Microphone and speakers do not fit together. Turn off the input: ``s.options.numInputBusChannels = 0;`` and then ``s.reboot;`` |
| Nothing helps? | ``Server.killAll;`` and then ``s.boot;`` |

And if a sound does not want to stop: ``CMD`` + ``.`` or ``CTRL`` + ``.``.
More help can be found in the section [When Something Goes Wrong](sec-debugging).

## Exercises

1. Play the first notes of a song you know, using ``\degree`` and ``\dur``.
2. Build an alarm clock: a ``Pbind`` that begins slowly and quietly and gets on your nerves after a while. *Hint:* ``Pgeom(1, 0.95, 60)`` starts with 1 and multiplies the number by 0.95 each time.
3. Define a second instrument ``\plong`` by copying ``\pling``, and make it as different as possible. Then let it play the melody.

## What Next?

You now know the whole way: a wave, an instrument, a pattern, a piece.
The rest of the book walks this way again, more slowly and much further.

+ If you want to understand how SuperCollider is built, read [The Ecosystem](sec-ecosystem) next.
+ If you want to know more about the curve that turned a tone into a note, read about [Envelopes](sec-envelopes).
+ If you want to learn the language properly, continue with [SCLang Basics](sec-basics). You will need it sooner or later.
+ If you want to know how your loop becomes a piece, have a look at [From a Loop to a Piece](sec-loop-to-piece).
+ If you just want more sounds, jump to the [Cookbook](../sounddesign/cookbook/intro.md) and steal whatever you like.
