(sec-ugens)=
# Unit Generators

The defining characteristics of a blueprint for a "SuperCollider synthesizer" called [SynthDef](https://doc.sccode.org/Classes/SynthDef.html), i.e. the representation of a [signal-flow graph (SFG)](https://en.wikipedia.org/wiki/Signal-flow_graph), is defined by a network of so called *unit generators* ([UGens](https://doc.sccode.org/Classes/UGen.html)).
Unit generators are the smallest building blocks of our server-side sound generation architecture.
They are used for generating and processing signals on the SuperCollider synthesis audio server.

## Definition

A unit generator is a component for the synthesis server, defined in a plug-in, which can receive a number of floating-point inputs (audio- or control-rate signal or constant values) and produce a number of floating-point outputs, as well as *side effects* such as writing to the post window, accessing a {term}`buffer <Buffer>`, or sending a message over the network.

```isc
(
var sfg = {
    var sig, env;
    sig = SinOsc.ar(200);
    sig = sig * Env.perc.ar(doneAction: Done.freeSelf)!2;
    Out.ar(0, sig);
};

SynthDef(\sine, sfg).add;
)
```

The server can incorporate the unit generators into a synthesis graph, passing data from one unit generator to another.
The [UGen](https://doc.sccode.org/Classes/UGen.html) classes, representing unit generators, can be seen as the server-side part of ``sclang``. 

```{figure} ../../../figs/supercollider/ugens/sfg-example-dark.png
---
width: 800px
name: fig-sfg-example
---
SFG of the example above which consist of three [UGen](https://doc.sccode.org/Classes/UGen.html). The envelope converts the mono signal into a stereo signal.
[SinOsc](https://doc.sccode.org/Classes/SinOsc.html) is our source.
```

Each node of the graph represents a unit generator.
There are oscillators, called *sources* (such as [SinOsc](https://doc.sccode.org/Classes/SinOsc.html), [LFSaw](https://doc.sccode.org/Classes/LFSaw.html)) that have no signal input.
They initialize the flow of numbers.

```{admonition} Unit Generator (UGen)
:name: def-ugen
:class: definition
A *unit generator* ``UGen`` represent calculations with a signal.
They are the basic building blocks of a synth definition, and are used to generate or process both *audio* and *control signals*.
```

When using ``sclang``, we need representations of unit generators which provides information about its inputs and outputs (the number, type etc.).
These representations allow us to define synthesis graphs in ``sclang``, i.e. [SynthDefs](https://doc.sccode.org/Classes/SynthDef.html).
Therefore, each unit generator also comes with a SC class; these classes are always derived from a base class, appropriately called [UGen](https://doc.sccode.org/Classes/UGen.html).
Later we will discuss how to write our own brand new unit generator.

```{admonition} Unit Generator Execution
:class: remark
A unit generator, i.e., an instance of ``UGen``, is executed on the server!
```

A *unit generator* is the signal-generating and -processing workhorse for the SuperCollider synthesis environment.
They provide an efficient modular system for creating complicated *audio networks*, which we will refer to *unit generator graphs* or *unit generator graph function*.
*Unit generators* are defined within libraries, which are written in the ``C++`` programming language and compiled before we can use them.
The libraries (*plug-ins*) are loaded into an instance of SuperCollider's audio server *scsynth* when it is booted and persist until the server quits.
Any sound produced by *scsynth* is the result of a *unit generator*, and *unit generators* are used only inside scsynth.
[UGens](https://doc.sccode.org/Classes/UGen.html) are represented in the Supercollider language's class system.
Therefore, a *unit generator* is realized by a combination of ``C++`` and ``sclang`` code.
Because unit generators are executed by efficient compiled ``c++`` code, they are highly efficient.

(sec-rates)=
## Sample Rates

[UGens](https://doc.sccode.org/Classes/UGen.html) are used to analyse, synthesize, and process signals at audio ``ar``, control ``kr`` or initialization only ``ir`` rate.
The audio rate is much higher than the control rate.
This is reflected in the code since it is rather easy to spot a unit generator in SuperCollider code.
We just have to look for the message ``.ar`` or ``.kr``.

A unit generator runs at a specific rate, i.e. the rate it can spit out or process floating point numbers.
If your machine runs at 44100 Hz {term}`sample rate <Sample rate>`, a ``SinOsc.ar`` will generate 44100 samples per second.
Using ``kr`` will generate only 44100 / 64 $\approx$ 689 samples per second.

```{admonition} Usage of Control Rate
:name: remark-control-rate
:class: remark
If precision is not important (e.g. in case of [low frequency oscillators (LFOs)](sec-lfo)) one should use the control rate ``kr`` to save CPU resources.
```

UGens are these incredibly fast generators of numbers.
Some of these numbers become sound signals; others become control signals.
We can use the ``.poll`` message to print 10 numbers per second to the post window:

```isc
{SinOsc.kr(1).poll}.play
```

I will talk more about sampling in section [Sampling](sec-sampling).

## Categories

[SuperCollider](https://supercollider.github.io/) provides us with over 250 different [UGen](https://doc.sccode.org/Classes/UGen.html)-classes which are representations of the unit generators that will be executed on the server.
They can be categorized into:

+ sources (periodic, aperiodic)
+ filters (low pass, high pass, ...)
+ distortion (tanh, {term}`clipping <Clipping>`, ...)
+ panning 
+ reverbs 
+ delays
+ buffers
+ [granular synthesis](sec-granular)
+ control (envelopes, {term}`trigger <Trigger>`, counters, gates, lags, decays)
+ spectral

Instead of discussing these different [UGens](https://doc.sccode.org/Classes/UGen.html) by listing them all at one place, I try to explain them under practical motivation.
For example, I will explain the [fundamental wavesforms](sec-fundamental-waveforms) in the context of [additive synthesis](sec-additive-synthesis).
We will explore many different [UGens](https://doc.sccode.org/Classes/UGen.html) discussing [filters](sec-filters) and many other concepts.

(sec-mce)=
## Multichannel Expansion

When an [array](sec-array) is given as an argument to a *unit generator* it causes an array of multiple copies of that unit generator to be made, each receiving as argument one specific element of the array.
This powerful behaviour is called *multichannel expansion*.

All but a few special unit generators perform multichannel expansion.
**Only** arrays are expanded, no other type of collection, not even subclasses of [Array](https://doc.sccode.org/Classes/Array.html).

```isc
// one channel
{ Blip.ar(500, 8, 0.1) }.play 

// two channels: the array in the freq input causes an Array of 2 Blips to be created
{ Blip.ar([499, 600], 8, 0.1) }.play 

// one unit generator created
Blip.ar(500, 8, 0.1) 

// two unit generators created
Blip.ar([500, 601], 8, 0.1)

// two unit generators created.
Blip.ar({rrand(200.0,300.0)}!2, 8, 0.1) 

// sixteen unit generators created
Blip.ar({rrand(200.0,300.0)}!16, 8, 0.1) 
```

Each unit generator receives the same argument if it is a scalar.
If there are multiple arrays, each of the same size $n$, there will be $n$ ugens generated, each receiving the respective argument.
If there is a mismatch in length, the largest array determines the number of unit generators and all the other arrays are wrapped as needed.

```isc
// three unit generators created
Blip.ar(freq: [300,400,600], numharm: [5,7], mul: 0.1)

/* equivalent to
[
Blip.ar(freq: 300, numharm: 5, mul: 0.1),
Blip.ar(freq: 400, numharm: 7, mul: 0.1),
Blip.ar(freq: 600, numharm: 5, mul: 0.1)
]
*/
```

By multichannel expansion one can create a large number of unit generators which in turn generate a rich sound by a few lines of code.

## Exercises

Boot the server before you begin, and keep the volume low.

1. How many unit generators does this graph have? Draw it on paper, and mark the source. Then compare your drawing with what ``dumpUGens`` posts.

   ```isc
   (
   SynthDef(\graph, {
       var sig = LPF.ar(Saw.ar(110), 500);
       Out.ar(0, sig * 0.2);
   }).dumpUGens;
   )
   ```

2. Which numbers does the inner ``SinOsc`` post? Guess the smallest and the largest one before you listen. Then change the code so that the tone moves between 200 and 1000 Hz.

   ```isc
   { SinOsc.ar(SinOsc.kr(0.5, mul: 100, add: 500).poll) * 0.1 }.play;
   ```

3. Would you use ``ar`` or ``kr`` for these signals: a tone with 440 Hz, a vibrato with 6 Hz, an envelope that lasts 3 seconds, and white noise?
4. How many sine waves does each line create?

   ```isc
   SinOsc.ar([200, 201, 202])
   SinOsc.ar([200, 300], 0, [0.1, 0.2, 0.3])
   SinOsc.ar(200)!4
   ```

5. Play the following code. It creates 16 unit generators, but you hear only two of them. Why? Repair it with ``Splay.ar(...)``, which spreads all channels of an array between your two loudspeakers.

   ```isc
   { Blip.ar({rrand(200.0, 300.0)}!16, 8, 0.1) }.play;
   ```

6. Build a warm drone: many saw waves close to 55 Hz, a low-pass filter, and a slow LFO that moves the cutoff frequency.

````{admonition} Solutions
:class: dropdown
**1.** There are four. ``Saw`` is the source, because no signal flows into it. ``LPF`` filters it, the multiplication is a unit generator as well, and ``Out`` sends the result to the loudspeaker.

```isc
[ 0_Saw, audio, [ 110 ] ]
[ 1_LPF, audio, [ 0_Saw, 500 ] ]
[ 2_*, audio, [ 1_LPF, 0.2 ] ]
[ 3_Out, audio, [ 0, 2_* ] ]
```

**2.** A sine wave moves between -1 and 1. It is first multiplied by 100 and then 500 is added, so the numbers lie between 400 and 600. For 200 to 1000 we need the middle 600 and the distance 400, or we let ``range`` do the work:

```isc
{ SinOsc.ar(SinOsc.kr(0.5, mul: 400, add: 600)) * 0.1 }.play;
{ SinOsc.ar(SinOsc.kr(0.5).range(200, 1000)) * 0.1 }.play;
```

**3.** The tone and the noise are sound, so they need ``ar``. The vibrato and the envelope change slowly, so ``kr`` is enough. Only if an envelope has a very short attack, ``ar`` is the better choice.

**4.** The first line creates three. The second line also creates three, because the longest array decides, and the frequencies start again with 200. The last line returns an array with four channels, but here ``!4`` copies *one* sine wave. It only looks like four. With ``{SinOsc.ar(200)}!4`` you would get four unit generators.

**5.** Each element of the array is sent to its own output. Your loudspeakers play the first two, and the other 14 channels are lost.

```isc
{ Splay.ar(Blip.ar({rrand(200.0, 300.0)}!16, 8, 0.1)) }.play;
```

**6.** This is only one of many possible drones. Change the numbers until you like it.

```isc
(
{
    var freqs, sig, cutoff;
    freqs = {55 * rrand(-0.15, 0.15).midiratio}!12;
    cutoff = SinOsc.kr(0.1).range(150, 900);
    sig = LPF.ar(Saw.ar(freqs), cutoff);
    Splay.ar(sig) * 0.4;
}.play;
)
```
````
