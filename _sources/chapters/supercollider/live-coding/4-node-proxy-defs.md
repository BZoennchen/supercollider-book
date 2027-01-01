(node-proxy-definitions)=
(sec-node-proxy-defs)=
# Node Proxy Definition

[Ndef](https://doc.sccode.org/Classes/Ndef.html) is a node proxy definition.
It gives us a handy way to define a new node proxy.
[Ndef](https://doc.sccode.org/Classes/Ndef.html) registers synths by key, i.e., all accesses to the registered synths go through the [Ndef](https://doc.sccode.org/Classes/Ndef.html) class via that key.

```isc
Ndef(\a).play;         // play to the hardware output
Ndef(\a).fadeTime = 2; // specify a 2 second fade time

// add the actual UGen graph to it and exchange it with another graph
Ndef(\a, { SinOsc.ar([350, 351.3], 0, 0.2) });
Ndef(\a, { Pulse.ar([350, 351.3] / 4, 0.4) * 0.2 });
```

Behind every [Ndef](https://doc.sccode.org/Classes/Ndef.html) there is one single instance of [ProxySpace](https://doc.sccode.org/Classes/ProxySpace.html) per server used (usually just the one for the default server).
This proxy space keeps default values for the proxies that can be set.

Combining [Ndef](https://doc.sccode.org/Classes/Ndef.html) with a [NdefGui](https://doc.sccode.org/Classes/NdefGui.html), a gui for a [NodeProxy](https://doc.sccode.org/Classes/NodeProxy.html) or [Ndef](https://doc.sccode.org/Classes/Ndef.html), provides us with a nice graphical interface to experiment with different arguments of, for example, a [SynthDef](https://doc.sccode.org/Classes/SynthDef.html).
The gui generator automatically introduces a slider for each controllable argument.
We can even specify the range of the argument using a [Spec](https://doc.sccode.org/Classes/Spec.html).

```isc
(
Spec.add(\freq, [40, 4000]); // specify the range of the frequency argument
Spec.add(\amp, [0.0, 1.0]);  // specify the range of the amplitude argument
Ndef(\sine, {SinOsc.ar(\freq.kr(300)) * \amp.kr(0.7) }).gui;
)
```

That is quite nice to experiment with!
Sometimes I will use node proxy definitions because of this ability to play around without writing tons of code.

## Examples

In this subsection I will give you the code that has the same effect as the code in section [Proxy Space](sec-proxy-space) without additional explanations.
For a detailed discussion please look at section [Proxy Space](sec-proxy-space).

```isc
Ndef(\sound).fadeTime = 4.0;
Ndef(\sound, {Resonz.ar(Pulse.ar(5), Array.exprand(4, 120, 2500), 0.005).sum!2});
Ndef(\sound).play;
```

```isc
Ndef(\sine, {SinOsc.ar(\freq.kr(333))*0.3!2});
Ndef(\sine).play;
Ndef(\sine).fadeTime = 2.0;
Ndef(\sine).xset(\freq, 190);
Ndef(\sine).set(\freq, 190);
Ndef(\sine).gui
```

```isc
Ndef(\sine).nodeMap.postln;
```

```isc
Ndef(\sine, {Ndef(\amp) * SinOsc.ar(350)*[1.0,1.003]});
Ndef(\sine).play;

Ndef(\amp, {SinOsc.kr(3)*0.25});

Ndef(\tri, {Ndef(\amp) * LFTri.ar(350)*[1.0,1.003]});
Ndef(\tri).play;
```

```isc
Ndef(\sine, {\amp.kr(0.25) * SinOsc.ar(350)*[1.0,1.003]});
Ndef(\tri, {\amp.kr(0.25) * LFTri.ar(350)*[1.0,1.003]});
Ndef(\sine).play;
Ndef(\tri).play;

Ndef(\amp, {SinOsc.kr(3)*0.25});

Ndef(\amp) <>>.amp Ndef(\sine);
Ndef(\tri) <<>.amp Ndef(\amp);
```

```isc
n = 16; // 1/16 beat
b = 60.0; // bpm

Ndef(\clock, {Impulse.kr(n * b / 60.0)});
Ndef(\trigger1, {PulseDivider.kr(Ndef(\clock).kr, 4.0)});
Ndef(\trigger2, {PulseDivider.kr(Ndef(\clock).kr, 8.0)});

(
Ndef(\env1, {
    Linen.kr(
        gate: Ndef(\trigger1).kr, 
        doneAction: Done.none, 
        releaseTime: 0.05);
});

Ndef(\env2, {
    Linen.kr(
        gate: Ndef(\trigger2).kr, 
        doneAction: Done.none, 
        releaseTime: 0.05);
});
)

Ndef(\beep, {SinOsc.ar(TChoose.kr(Ndef(\trigger1).kr, [300, 600, 666, 900]))!2 * 0.5 * Ndef(\env1).kr});
Ndef(\beep).play;

Ndef(\bass, {SinOsc.ar(TChoose.kr(Ndef(\trigger2).kr, [70, 65, 67]))!2 * 0.5 * Ndef(\env2).kr});
Ndef(\bass).play;
```

```isc
Ndef(\out)[0] = {SinOsc.ar(\freq.kr(300)) * 0.25};
Ndef(\out)[10] = {LFTri.ar(\freq.kr(500)) * 0.25};
Ndef(\out).sources.do(_.postln);
Ndef(\out).play;
```

```isc
Ndef(\out)[0] = {SinOsc.ar(\freq.kr(300))};
Ndef(\out)[10] = \filter -> {arg in; in * SinOsc.ar(\freq.kr(1)) * 0.25};
Ndef(\out).play;

Ndef(\out).set(\wet10, 0.5);
```

```isc
Ndef(\out).fadeTime = 2.0;
Ndef(\out)[0] = {Dust.ar([3, 2.5])};
Ndef(\out)[10] = \filter -> {arg in; Ringz.ar(in, freq: \freq.kr(300), decaytime: 0.1) * 0.55};
Ndef(\out)[20] = \filterIn -> {arg in; FreeVerb.ar(in, 0.6, 0.9, 0.8)};
Ndef(\out)[30] = \filterIn -> {arg in; LPF.ar(in: in, freq: \cutofffreq.kr(21000))};
Ndef(\out).play;

Ndef(\randFreq, {LFNoise1.kr(1).range(200, 300)});
Ndef(\randcutoff, {LFNoise1.kr(0.3).range(10000, 4000)});

Ndef(\out) <<>.freq Ndef(\randFreq);
Ndef(\out) <<>.cutofffreq Ndef(\randcutoff);
```

```isc

(
SynthDef(\beep, {
    arg freq = 440, out = 0, gate=1, amp=0.3;
    var env, sig;
    env = EnvGen.ar(Env(times: [0.01, 0.1], curve: [5, -5]), gate: gate, doneAction: Done.freeSelf);
    sig = SinOsc.ar(freq!2) * env * amp;
    Out.ar(out, sig);
}).add;
)

Ndef(\test_beep, \beep);
Ndef(\test_beep).play;

(
Ndef(\test_beep, 
    Pbind(
        \instrument, \beep, 
        \freq, Pseq([Pgeom(100, 2, 5), Pgeom(150, 2, 5)], inf),
        \dur, 0.2,
        \legato, 0.02));
)
```

## Exercises

1. Translate these lines from a proxy space to ``Ndef``:

   ```isc
   ~noise.fadeTime = 3;
   ~noise[0] = {PinkNoise.ar(0.3 ! 2)};
   ~noise[10] = \filter -> {arg in; RLPF.ar(in, \cutoff.kr(800), 0.2)};
   ~noise.play;
   ```
2. Build a pad with the three arguments ``\freq``, ``\cutoff`` and ``\amp``.
   Give each of them a useful range and play it with the sliders of the GUI.
   Hint: with ``[100, 8000, \exp]`` a slider moves in equal steps of pitch instead of hertz.
3. Let a slow sine wave control the cutoff of your pad.
   Then replace the sine wave by random values without touching the pad.
4. An ``Ndef`` can listen to itself.
   Build an echo in which the output comes back a little later and a little quieter, again and again.
   Why must the factor be smaller than 1?
5. Fade out everything that you have defined with ``Ndef``, with a single line.

````{admonition} Solutions
:class: dropdown

**1.** The slot number stands directly behind ``Ndef(\noise)``.

```isc
Ndef(\noise).fadeTime = 3;
Ndef(\noise)[0] = {PinkNoise.ar(0.3 ! 2)};
Ndef(\noise)[10] = \filter -> {arg in; RLPF.ar(in, \cutoff.kr(800), 0.2)};
Ndef(\noise).play;

Ndef(\noise).clear(3);
```

**2.** Set the ranges first, because the GUI looks them up when it opens.

```isc
(
Spec.add(\freq, [40, 1000, \exp]);
Spec.add(\cutoff, [100, 8000, \exp]);
Spec.add(\amp, [0, 0.5]);
)

(
Ndef(\pad, {
    var sig = Saw.ar(\freq.kr(110) * [1, 1.005, 0.5]).sum / 3;
    RLPF.ar(sig, \cutoff.kr(900), 0.3) * \amp.kr(0.3) ! 2
}).play;
)

Ndef(\pad).gui;
```

**3.** The pad only knows that its cutoff comes from ``Ndef(\move)``.
It doesn't matter what is inside.

```isc
Ndef(\move, {SinOsc.kr(0.2).range(300, 3000)});
Ndef(\pad) <<>.cutoff Ndef(\move);

Ndef(\move, {LFNoise0.kr(6).range(300, 3000)});
```

**4.** ``Ndef(\echo).ar`` inside the definition is the sound that the proxy made a moment ago.
With 0.7, each echo is a bit quieter than the one before.
With a factor above 1, each echo would be louder than the one before, and the sound would grow without end.

```isc
(
Ndef(\echo, {
    var ping = SinOsc.ar(660) * Decay.kr(Impulse.kr(0.25), 0.1) * 0.3;
    ping + DelayN.ar(Ndef(\echo).ar * 0.7, 0.4, 0.4)
}).play;
)
```

**5.** ``Ndef`` keeps all its proxies in one proxy space, so it can clear them together.

```isc
Ndef.clear(4);
```
````
