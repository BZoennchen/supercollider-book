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

(sec-debugging)=
# When Something Goes Wrong

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
```

Something always goes wrong.
A comma is missing, a sound does not start, another one does not stop.
This happens to beginners and to people who have used SuperCollider for twenty years.
The difference is that the latter are not impressed, because they know where to look.

Mistakes come in two kinds:

+ **Loud mistakes** post an error. They look frightening but are the friendly ones, because they tell you where they are.
+ **Silent mistakes** post nothing. SuperCollider does exactly what you told it to do, only that this is not what you meant.

If you hear nothing at all and have just started with SuperCollider, begin with the short list in [First Sounds](sec-no-sound).

```{admonition} A sound gets out of control?
:class: attention
``CMD`` + ``.`` or ``CTRL`` + ``.`` stops everything.
If this does not help, evaluate ``Server.killAll;`` and boot the server again.
Take off your headphones whenever you try out something you are not sure about.
```

## Reading an Error

There is a comma missing in this code:

```
(
Pbind(
    \degree, Pseq([0, 2, 4], inf)
    \dur, 0.5
).play;
)
```

The post window says:

```
ERROR: syntax error, unexpected SYMBOL, expecting ')'
  in interpreted text
  line 4 char 8:

      \dur, 0.5
      ^^^^
  ).play;
-----------------------------------
ERROR: Command line parse failed
```

Three things are worth reading:

1. **What** happened? There is a *symbol*, i.e., ``\dur``, where something else should be.
2. **Where** did it happen? In line 4, counted from the beginning of the evaluated block. The marks show the exact place.
3. What was expected? In this case ``)``, but do not trust this part too much. SuperCollider guesses, and a comma would have been fine as well.

The most important rule is this one: the marked place is where SuperCollider *noticed* the mistake, not where you *made* it.
**Look directly before it.**
The comma is missing at the end of line 3.

If there are several errors, repair the **first** one, and evaluate the code again.
The others are often only its consequences.

### Message Not Understood

This is the second frequent kind.
The code is written correctly, but something happens while it is running:

```
(
~notes = [60, 62, 64];
~note.choose + 12;
)
```

SuperCollider answers with more than 50 lines.
Do not panic, you need only three of them, at the very top or at the very bottom:

```
ERROR: Message 'choose' not understood.
RECEIVER:
   nil
```

Read it as a sentence: *somebody asked* ``nil`` *to* ``choose``*, and* ``nil`` *does not know how to do this.*

``nil`` means *nothing*.
So the question is not what is wrong with ``choose`` but why there is nothing.
Here, we have written ``~note`` instead of ``~notes``.
A global variable that does not exist is not an error in SuperCollider, it is simply ``nil``.

### A Small Dictionary

| The post window says | It probably means |
|:---------------------|:------------------|
| ``unexpected NAME, expecting ')'`` | A semicolon is missing in the line before. |
| ``unexpected SYMBOL, expecting ')'`` | A comma is missing in the line before. |
| ``unexpected VAR`` | All ``var`` must come first in a function or block. Or a semicolon is missing after the previous ``var``. |
| ``unexpected end of file`` | A parenthesis was opened but never closed. |
| ``unexpected BADTOKEN`` and ``opening bracket was a '(', but found a '}'`` | Parentheses and braces do not fit together. |
| ``unexpected '.', expecting end of file`` | You wrote ``.5`` instead of ``0.5``. |
| ``Variable 'env' not defined`` | You forgot ``var env;`` or misspelled the name. |
| ``Class not defined`` | A name with a capital letter is misspelled, or the class belongs to an extension that is not installed. |
| ``Message '...' not understood`` with ``RECEIVER: nil`` | Something is empty: a misspelled ``~name``, or an index beyond the end of an array. |
| ``Message '...' not understood`` with ``Perhaps you misspelled`` | Exactly that. |
| ``Non Boolean in test`` | You used ``if`` with a unit generator. Its value changes all the time, so there is no single answer. Use ``Select`` instead, or multiply by the comparison. |
| ``LPF first input is not audio rate`` | You wrote ``kr`` where ``ar`` is needed. |
| ``WARNING: keyword arg 'frequency' not found`` | The name of the argument is wrong, here it should be ``freq``. The code runs nevertheless, but **without** your value! |

### Messages from the Server

The language and the [server](sec-ecosystem) are two different programs.
If the server complains, the message looks different, and it does not tell you the line:

| The post window says | It probably means |
|:---------------------|:------------------|
| ``server 'localhost' not running`` | Evaluate ``s.boot;`` |
| ``ERROR: SynthDef bel not found`` | The name is misspelled, the ``SynthDef`` was never evaluated, or the server was restarted since then. |
| ``FAILURE IN SERVER /n_set Node 1000 not found`` | You talk to a synth that is already gone. In most cases harmless. |
| ``late 0.03`` | The server receives notes too late. Your computer has too much to do, or you use too many synths, see [doneAction](sec-done-action). |

## Silent Mistakes

No error, but the wrong sound or none at all.
These are the classics.

### Mathematics from Left to Right

At school you have learned that multiplication comes before addition.
SuperCollider has not:

```isc
2 + 3 * 4;    // -> 20
2 + (3 * 4);  // -> 14
```

It always calculates from left to right.
This can be more than a wrong note.
Here is a filter whose cutoff frequency should move between 500 and 1500 Hz:

```
LPF.ar(Saw.ar(110, 0.2), 1000 + 500 * SinOsc.kr(2));    // DANGEROUS, do not play!
LPF.ar(Saw.ar(110, 0.2), 1000 + (500 * SinOsc.kr(2)));  // right
```

The first line calculates ``1500 * SinOsc.kr(2)``, so the frequency becomes negative, and a filter can not cope with this.
I have calculated the output without playing it: the second line stays below an amplitude of 0.11, and the first one reaches more than $10^{18}$.
Your computer will hopefully limit this, but your ears should not depend on it.

**Always write parentheses** when you mix operations.
If you want to be on the safe side, limit the cutoff with ``.clip(20, 18000)``.

### The Uninvited Frequency

Each event of a ``Pbind`` has default values, and they replace the ones of your ``SynthDef``.
The most treacherous one is ``freq``, with 261.6 Hz:

```isc
(
SynthDef(\thump, {
    arg freq = 50, amp = 0.5;
    var env = EnvGen.kr(Env.perc(0.005, 0.4), doneAction: Done.freeSelf);
    Out.ar(0, SinOsc.ar(freq * (1 + (4 * env.pow(8)))) * env * amp ! 2);
}).add;
)

Synth(\thump);                                                          // a drum
Pbind(\instrument, \thump, \dur, 0.5, \amp, 0.5, \freq, Pseq([50], 4)).play; // a drum
Pbind(\instrument, \thump, \dur, 0.5, \amp, Pseq([0.5], 4)).play;       // not a drum
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/debug-freq.mp3')
```

Either specify ``\freq``, or give the argument another name, as we did for the [drum kit](sec-drum-kit).
The default of ``amp`` is 0.1, so if an instrument is much quieter in a pattern than on its own, you know why.

### Misspelled Names

SuperCollider checks the names of classes and variables, but not the names you *send* to a synth or a pattern.
All of these lines are wrong, and none of them posts an error:

```isc
Synth(\thump, [\freqency, 80]);                   // plays with 50 Hz
Pbind(\instrument, \thump, \freq, 80, \dru, 0.1); // \dur keeps its default 1
Pbind(\degree, ~melodi, \dur, 0.5).play;          // ~melodi is nil, so the pattern ends at once
```

If an argument seems to have no effect, first look at its name, letter by letter.

### Only on the Left

```isc
{ SinOsc.ar(440, 0, 0.1) }.play;       // only on the left
{ SinOsc.ar(440, 0, 0.1) ! 2 }.play;   // on both sides
```

A signal with one channel goes to one loudspeaker, namely the left one.
Duplicate it with ``! 2``, or use ``Pan2``.
The opposite happens as well: a signal with three channels loses the third one if you have only two loudspeakers.
Add ``.sum`` or use [Splay](https://doc.sccode.org/Classes/Splay.html).

### In the Wrong Order

An effect can only process what has been there before.
If a reverb or a filter on a [bus](synths/3-busses.md) stays silent, it is probably *in front of* the sound source.
Look at the tree of synths:

```isc
s.plotTree;
```

The server calculates from top to bottom.
The source has to be above the effect, and you achieve this by creating the effect with ``addAction: \addToTail``.

### The Old Version Is Still Playing

You changed something, but it sounds as before?

+ Did you **evaluate** the block after changing it?
+ Is an **old** synth still running, next to the new one? Stop everything, and start again.
+ A ``SynthDef`` only affects synths that are started *after* you have evaluated it.

## When Everything Becomes Silent

Sometimes a sound stops, and after that no other sound works either, not even one that was fine a minute ago.
Then your signal probably contains a value that is not a number, called **NaN**.
It arises from calculations without a meaningful result, for example, in these cases:

+ a filter with a cutoff frequency of 0 or below,
+ a division by 0,
+ an envelope with the curve ``\exp`` and a level of 0.

NaN is contagious: whatever you add to it or multiply it with becomes NaN, too.
If it reaches a reverb, which feeds its output back into its input, the reverb never recovers.

Stop everything, and start your effects again.
Then repair the cause.
To protect an effect, put a [Sanitize](https://doc.sccode.org/Classes/Sanitize.html) in front of it, which replaces such values by 0:

```isc
{ FreeVerb.ar(Sanitize.ar(In.ar(20, 2))) }.play;
```

## Tools

To find a mistake, you have to see what is really going on, not what you think is going on.

| Question | Tool |
|:---------|:-----|
| What is the value of this variable? | ``~notes.postln;`` |
| What does this calculation do, step by step? | ``(60 + [0, 4, 7]).postln.midicps.postln;`` |
| Which events does this pattern produce? | ``Pbind(...).trace.play;`` |
| Which value does this signal have? | ``SinOsc.kr(1).poll`` within the synth |
| What does the waveform look like? | ``s.scope;`` |
| Which frequencies are there? | ``s.freqscope;`` |
| How loud is it? | ``s.meter;`` |
| Which synths are running, and in which order? | ``s.plotTree;`` |
| What does this function or envelope look like? | ``.plot`` |
| What exactly is sent to the server? | ``s.dumpOSC(1);``, and ``s.dumpOSC(0);`` to stop it |

``postln`` returns its receiver, therefore you can put it in the middle of a chain without changing the result.
But it belongs to what stands directly before it: ``60 + [0, 4, 7].postln`` posts the array, not the sum.

``trace`` also works for a single key, which is easier to read:

```isc
Pbind(\degree, Pseq([0, 2, 4]).trace(prefix: "degree: "), \dur, 0.5).play;
```

### Divide and Conquer

If you have no idea where the mistake is, do not stare at the code.
Halve it.
Make one half inactive with ``//`` or ``/* ... */``, and listen.
If the mistake is still there, it is in the other half.
Halve that one again.
Even in a hundred lines, you need only seven steps.

For a synth, go along the signal and listen after each stage.
Put ``Out.ar(0, sig)`` first directly after the oscillator, then after the filter, then after the envelope.
As soon as the sound disappears, you have found the place.

And change only **one thing at a time**.
If you change three things and it works, you do not know why, and next time you will be in the same situation.

## When SuperCollider Hangs

The window does not respond, and nothing is posted anymore.
In almost all cases, you have asked the language to do something without an end and without a pause:

```
inf.do({ |i| i.postln });         // counts forever, do not evaluate!
Pbind(\dur, 0).play;              // infinitely many notes at the same time
```

Stop the language with *Language → Quit Interpreter* from the menu, and start it again there.
Your code stays in the editor, but the variables are gone.
Then look for a loop without a ``wait``, or a pattern whose ``\dur`` becomes 0.
Save your file before you experiment with loops.

## A Bug Hunt

Enough theory.
This code should play a small melody with bells.
It contains **six** mistakes.
Two of them are loud, one is reported by the server, and three are silent.
Find them before you open the solution!

```
(
SynthDef(\bell, {
    arg freq = 440, amp = 0.2, decay = 2;
    var sig;
    env = EnvGen.kr(Env.perc(0.005, decay));
    sig = SinOsc.ar(freq * [1, 2.76, 5.4], 0, [1, 0.5, 0.25]);
    Out.ar(0, sig * env * amp);
}).add;
)

(
Pbind(
    \instrument, \bel,
    \degree, Pseq([0, 4, 7, 9, 7, 4], 2)
    \dur, 0.3,
    \decy, 1.5,
    \amp, 0.2
).play;
)
```

````{admonition} Solution
:class: dropdown
In the order in which you probably find them:

1. ``Variable 'env' not defined``: it must be ``var sig, env;``.
2. ``unexpected SYMBOL``: the comma after ``Pseq(...)`` is missing.
3. ``SynthDef bel not found``: the instrument is called ``\bell``.
4. The sound is torn apart: the fundamental is on the left, the second partial on the right, and the third one is lost. The three channels need a ``.sum`` and a ``! 2``.
5. ``\decy`` has no effect. It should be ``\decay``.
6. The synths never end, because there is no ``doneAction``. You only see this in ``s.plotTree;`` or by the growing number of synths.

```isc
(
SynthDef(\bell, {
    arg freq = 440, amp = 0.2, decay = 2;
    var sig, env;
    env = EnvGen.kr(Env.perc(0.005, decay), doneAction: Done.freeSelf);
    sig = SinOsc.ar(freq * [1, 2.76, 5.4], 0, [1, 0.5, 0.25]).sum;
    Out.ar(0, sig * env * amp ! 2);
}).add;
)

(
Pbind(
    \instrument, \bell,
    \degree, Pseq([0, 4, 7, 9, 7, 4], 2),
    \dur, 0.3,
    \decay, 1.5,
    \amp, 0.2
).play;
)
```
````

This is how it should sound:

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/debug-bell.mp3')
```

## Asking for Help

If you are stuck, explain the problem to somebody, even if this person knows nothing about SuperCollider.
Surprisingly often, you notice the mistake in the middle of your own sentence.

If not, there is a friendly community at [scsynth.org](https://scsynth.org/).
You get a good answer quickly if your question contains

+ what you **expected** and what happened **instead**,
+ the **shortest** code that shows the problem and that others can run immediately,
+ the **first error**, copied as text and not as a picture,
+ your operating system and the version, which you get with ``Main.version;``.

Quite often, you do not have to send the question.
While looking for the shortest code, you find the mistake.

## Exercises

1. Make each mistake of the small dictionary on purpose, and read what is posted.
2. Give somebody a working piece of code with three mistakes built in, and ask for one in return.
3. Write a ``Pbind`` whose ``\degree`` is random, and use ``trace`` to find out which note sounds wrong to you.
4. Take the longest synth definition you have written, and listen to it stage by stage. Does each stage do what you thought?
