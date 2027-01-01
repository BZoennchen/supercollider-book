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

(sec-mixing)=
# Mixing and Exporting

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
import numpy as np
import matplotlib.pyplot as plt
import librosa
```

In the section [From a Loop to a Piece](sec-loop-to-piece), we wrote a piece of less than two minutes.
All notes are in the right place, but the layers get in each other's way.
Mixing means giving each of them a place of its own, so that we can hear everything we have written.

There are only three directions in which we can move a sound:

+ **Loudness:** in front of the others or behind them
+ **Frequency:** low, in the middle, or high
+ **Space:** left or right, near or far

At the end of this page, we export the result to a file that you can give to a friend.

## A Mixing Desk

In a studio, each instrument arrives at its own *channel strip* of a mixing desk, with knobs for loudness, {term}`equalizer <Equalizer (EQ)>`, {term}`compressor <Compressor>`, and so on.
All strips flow together in the *master*.
We build the same with [busses](../supercollider/synths/3-busses.md): the instruments no longer play to the loudspeakers but to a bus, where a strip picks up their sound.

```
instruments --> strip --+-------------> master --> loudspeakers
                        |                 ^
                        +--> reverb ------+
```

We need the synth definitions, the layers, and the ``~score`` of the last page, but **not** its ``\room``, because the desk has its own reverb.
If ``\room`` is still running, stop it with ``CMD`` + ``.`` or ``CTRL`` + ``.``.
Three synths are enough for the whole desk:

```isc
(
SynthDef(\strip, {
    arg in = 0, out = 0, send = 0, key = 0,
        gain = 0, pan = 0, room = -100,
        lowcut = 20, freq = 1000, peak = 0,
        thresh = 0, ratio = 1, attack = 0.01, release = 0.12,
        duck = 1;
    var sig = In.ar(in, 2);
    // equalizer
    sig = HPF.ar(sig, lowcut);
    sig = BPeakEQ.ar(sig, freq, 1, peak);
    // compressor
    sig = Compander.ar(sig, sig.abs.sum / 2, thresh.dbamp, 1, 1 / ratio, attack, release);
    // sidechain, see below
    sig = Compander.ar(sig, In.ar(key, 2).sum / 2, 0.05, 1, 1 / duck, 0.005, 0.15);
    // loudness and position
    sig = Balance2.ar(sig[0], sig[1], pan, gain.dbamp);
    Out.ar(send, sig * room.dbamp);
    Out.ar(out, sig);
}).add;

SynthDef(\space, {
    arg in = 0, out = 0;
    var sig = HPF.ar(In.ar(in, 2), 250);
    sig = FreeVerb2.ar(sig[0], sig[1], 1, 0.85, 0.4);
    Out.ar(out, sig);
}).add;

SynthDef(\master, {
    arg in = 0, gain = 0, ceiling = -2;
    var sig = HPF.ar(In.ar(in, 2), 25);
    sig = Compander.ar(sig, sig.abs.sum / 2, -14.dbamp, 1, 1/2, 0.03, 0.2);
    sig = Limiter.ar(sig * gain.dbamp, ceiling.dbamp, 0.01);
    Out.ar(0, sig);
}).add;
)
```

Our 14 layers share seven strips, because similar sounds should be treated together.
``~route`` tells which layer goes where.
The snare roll goes to the same strip as the riser, because both belong to the transitions:

```isc
(
~route = (
    pad: \pad, end: \pad, arp: \arp, arpRise: \arp,
    melody: \melody, melodyWide: \melody, melodySlow: \melody,
    bass: \bass, kick: \kick, clap: \drums, hat: \drums,
    roll: \noise, riser: \noise, crash: \noise
);

~bus = ();
[\pad, \arp, \melody, \bass, \kick, \drums, \noise, \reverb, \master].do({ |name|
    ~bus[name] = Bus.audio(s, 2);
});

// like before, but each layer plays to the bus of its strip
~arrange = { |rows, from = 0, beats = 16|
    Ppar(rows.clump(2).collect({ |row|
        Pseq(row[1].drop(from).as(Array).collect({ |char|
            if(char == $.) {
                Event.silent(beats)
            } {
                Psync(Pbindf(Pdef(row[0]),
                    \amp, Pkey(\amp) * (char.digit / 9),
                    \out, ~bus[~route[row[0]]]
                ), beats, beats)
            }
        }))
    }))
};

// starts the desk with the given settings
~startMixer = { |settings|
    ~mixer.free;
    ~mixer = Group.tail(s);
    ~master = Synth.tail(~mixer, \master, [\in, ~bus[\master]] ++ settings[\master]);
    ~space = Synth.head(~mixer, \space, [\in, ~bus[\reverb], \out, ~bus[\master]]);
    ~strips = ();
    [\pad, \arp, \melody, \bass, \kick, \drums, \noise].do({ |name|
        ~strips[name] = Synth.head(~mixer, \strip, [
            \in, ~bus[name], \out, ~bus[\master], \send, ~bus[\reverb], \key, ~bus[\kick]
        ] ++ settings[name]);
    });
};
)
```

The order of the synths on the server matters: first the instruments, then the strips, then the reverb, and finally the master.
This is why the desk is a group at the *tail*.
``CMD`` + ``.`` or ``CTRL`` + ``.`` also removes the desk, so start it again before you go on playing.

Let us listen to the strips one after another.
We start the desk without any settings, i.e., ``()``, and it lets the sound pass nearly unchanged:

```isc
~startMixer.(());

(
~arrange.([
    \kick,   "9......",
    \bass,   ".9.....",
    \pad,    "..9....",
    \arp,    "...9...",
    \melody, "....9..",
    \clap,   ".....9.",
    \hat,    ".....99"
], beats: 8).play(TempoClock(~tempo));
)
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-parts.mp3')
```

(sec-mix-loudness)=
## Loudness

Most of a good mix is the right balance.
Do this first, before you touch any other knob, and take your time.

We measure the level in [decibels](sec-intensity).
In a computer, 0 dB is the largest possible value, i.e., an amplitude of 1, and everything else is negative:

| Level | Amplitude | |
|:------|:----------|:--|
| 0 dB | 1 | the ceiling |
| -6 dB | 0.5 | half the amplitude |
| -10 dB | 0.32 | sounds about half as loud |
| -20 dB | 0.1 | |
| -60 dB | 0.001 | nearly silence |

Everything above 0 dB is cut off when it leaves the computer.
This is called **clipping**, and it sounds like a broken loudspeaker.
Therefore, we leave some space, the *headroom*.
The meters show you how much is left:

```isc
s.meter;
```

A recipe that works in many cases:

1. Turn everything down.
2. Start with the most important sound. In our piece this is the kick. Its peaks may reach about -12 dB, so there is enough headroom for the rest.
3. Add the others one by one, from the most to the least important. Stop as soon as you hear each of them clearly.
4. Listen very quietly. What do you still hear? This should be the most important thing.
5. If something is too quiet, first try to turn the *others* down.

Each strip is a running synth, so you can turn its knobs while the music is playing:

```isc
~strips[\bass].set(\gain, -3);
~strips[\melody].set(\gain, 2);
```

```{admonition} Louder is not better
:class: attention
Of two versions of the same music, we nearly always prefer the louder one, even if everything else is the same.
If you change something, bring the result to the same loudness before you decide whether it is better.
```

## Frequency

Two sounds with the same frequencies *mask* each other: the louder one swallows the quieter one.
Let us see where our layers live:

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-mix-spectra
    caption: Where the energy of each strip lies, measured from the recording above. Darker means louder, each row is scaled to its own maximum.
---
y, sr = librosa.load('../../sounds/mix-parts.mp3', sr=44100)
names = ['kick', 'bass', 'pad', 'arp', 'melody', 'clap + hat']
length = 8*60/112
edges = 2.0**np.arange(np.log2(32), np.log2(16500), 1/3)
rows = []
for i in range(len(names)):
    part = y[int((i*length + 0.08)*sr):int(((i + 1)*length - 0.05)*sr)]
    power = np.abs(np.fft.rfft(part))**2
    freqs = np.fft.rfftfreq(len(part), 1/sr)
    row = np.array([power[(freqs >= a) & (freqs < b)].sum() for a, b in zip(edges[:-1], edges[1:])])
    rows.append(10*np.log10(row/row.max() + 1e-6))
fig, ax = plt.subplots(figsize=(10, 3.2))
mesh = ax.pcolormesh(edges, np.arange(len(names) + 1), rows, cmap='Blues', vmin=-36, vmax=0, edgecolors='white', linewidth=0.5)
ax.set_xscale('log')
ax.set_xticks([50, 100, 200, 500, 1000, 2000, 5000, 10000])
ax.set_xticklabels(['50', '100', '200', '500', '1k', '2k', '5k', '10k'])
ax.minorticks_off()
ax.set_yticks(np.arange(len(names)) + 0.5)
ax.set_yticklabels(names)
ax.invert_yaxis()
ax.set_xlabel('Frequency (Hz)')
fig.colorbar(mesh, label='Level (dB)')
fig.tight_layout();
```

Pad, arpeggio, and melody crowd together between 200 and 2000 Hz, and so do most instruments in most pieces.
What can we do?

+ **Arrange:** the best equalizer is the octave. Move one of the layers up or down, or let it pause.
+ **Low cut:** a [high-pass filter](sec-highpass-filter) removes what a layer does not need. Usually, only the kick and the bass are allowed below 100 Hz.
+ **Cut a little:** lower the pad by a few dB where the melody is most important.
+ **Boost a little:** raise a region that gives a sound its character. Cut first, boost second.

In our strip, ``lowcut`` is the frequency of the high-pass filter, and ``peak`` tells how many dB the region around ``freq`` is raised or lowered.
Play the loop, and evaluate the last two lines after a while:

```isc
~startMixer.(());
~arrange.([\pad, "99", \melody, "99", \bass, "99"]).play(TempoClock(~tempo));

~strips[\pad].set(\lowcut, 250, \freq, 900, \peak, -5);
~strips[\melody].set(\lowcut, 200, \freq, 2500, \peak, 3);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-eq.mp3')
```

The change comes in the middle.
The pad alone would now sound thin, but nobody hears it alone.
**Do not judge a layer by itself.** What counts is the sum.

(sec-compression)=
## Compression

A **compressor** is a hand on the volume knob that is faster than any human.
Whenever the signal gets louder than a *threshold*, it turns it down.
The *ratio* tells by how much: with a ratio of 4, a signal that is 8 dB above the threshold ends up only 2 dB above it.

```{code-cell} python3
---
tags: [remove-input]
mystnb:
  image:
    width: 800px
  figure:
    name: fig-compressor
    caption: Left, the output level of a compressor with a threshold of -20 dB. Right, a tone that suddenly gets louder and quieter again (gray), and what a compressor with a ratio of 4 makes out of it (blue).
---
fig, axs = plt.subplots(1, 2, figsize=(10, 3.6))
x = np.linspace(-50, 0, 200)
for ratio in (1, 2, 4, 100):
    axs[0].plot(x, np.where(x > -20, -20 + (x + 20)/ratio, x), linewidth=2, label=f'{ratio} : 1' if ratio < 100 else 'limiter')
axs[0].axvline(-20, color='0.7', linestyle='--')
axs[0].set_xlabel('Input (dB)')
axs[0].set_ylabel('Output (dB)')
axs[0].legend(title='ratio')
sr = 4000
t = np.arange(int(0.6*sr))/sr
level = np.where((t > 0.15) & (t < 0.4), 0.8, 0.15)
target = np.where(level > 0.2, 0.2*(level/0.2)**(1/4)/level, 1)
gain = np.ones_like(t)
for i in range(1, len(t)):
    tau = 0.02 if target[i] < gain[i-1] else 0.05
    gain[i] = target[i] + (gain[i-1] - target[i])*np.exp(-1/(tau*sr))
wave = np.sin(2*np.pi*120*t)
axs[1].plot(t, level*wave, color='0.8')
axs[1].plot(t, level*gain*wave, color='tab:blue', linewidth=1)
axs[1].annotate('attack', (0.17, 0.72), (0.2, 0.93), arrowprops=dict(arrowstyle='-'))
axs[1].annotate('release', (0.42, 0.12), (0.44, 0.5), arrowprops=dict(arrowstyle='-'))
axs[1].set_ylim(-1.1, 1.1)
axs[1].set_xlabel('Time (seconds)')
fig.tight_layout();
```

The hand needs some time.
The **attack** tells how long it takes to turn the signal down, and the **release** how long it takes to let it go again.
A slow attack lets the beginning of a drum stroke pass and only presses the rest, which makes the stroke snappier.
A very fast attack catches the stroke itself, which makes it flatter.

Compression alone makes things quieter.
But since the loud moments are tamed, we can raise everything afterwards, and the quiet details come forward.

In SuperCollider, this is the job of [Compander](https://doc.sccode.org/Classes/Compander.html).
It expects the slope, which is one over the ratio.
Here are clap and hi-hat, and after a while the same with a strong compression.
The clap stays about as loud as before, but the hi-hat comes much closer:

```isc
~startMixer.(());
~arrange.([\clap, "99", \hat, "99"]).play(TempoClock(~tempo));

~strips[\drums].set(\thresh, -40, \ratio, 4, \attack, 0.003, \release, 0.1, \gain, 10);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-compression.mp3')
```

Use it when you have a reason: a layer that is sometimes too loud and sometimes too quiet, or a sound that needs more density.
Our synths already play evenly, so most of our strips do not need a compressor at all.

### Making Room for the Kick

A compressor can also listen to *another* signal than the one it changes.
This is called **sidechain compression**.
In our strips, ``duck`` is the ratio of a second compressor that listens to the kick.
Each time the kick plays, the pad and the bass step aside for a moment:

```isc
~startMixer.(());
~arrange.([\pad, "99", \bass, "99", \kick, "99"]).play(TempoClock(~tempo));

~strips[\pad].set(\duck, 5);
~strips[\bass].set(\duck, 2.5);
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-sidechain.mp3')
```

If you use a little, nobody notices it, but the kick becomes clearer without being louder.
If you use a lot, the whole piece begins to pump, the trademark of French house.

(sec-mix-space)=
## Space

**Left and right.** Things that carry the piece belong in the middle: kick, bass, and the most important melody.
Low frequencies in particular should stay there, because they take a lot of energy, and two loudspeakers can carry it better than one.
Everything else can move to the sides.
Our arpeggio jumps from left to right already, and the pad is spread by ``Splay``.

**Near and far.** A sound is far away if it is quieter, duller, and above all if we hear a lot of the room.
In our desk, all strips share the same reverb, and ``room`` tells how much of the sound is sent there.
This is better than one reverb for each instrument, not only because it is cheaper: it puts all of them into the same room.
The bass and the kick stay dry.

**Mono.** Telephones, many small loudspeakers, and the systems of some clubs play only one channel.
If the left and the right signal are very different, some parts cancel each other out and disappear.
You can check it with this line, which you stop with ``x.free;``:

```isc
x = { ReplaceOut.ar(0, In.ar(0, 2).sum * 0.5 ! 2) }.play(s, fadeTime: 0, addAction: \addToTail);
```

## The Mix

If you listen to the strips one after another again, you notice the largest problem: the pad is by far the loudest, although it should be in the background, and we can hardly hear the clap and the hi-hat.
So we turn down the pad and raise the others.
Here are the settings of the whole desk:

```isc
~settings = (
    kick:   [\gain, 0],
    bass:   [\gain, -1, \lowcut, 35, \duck, 2.5],
    drums:  [\gain, 8, \lowcut, 150, \room, -18],
    pad:    [\gain, -4, \lowcut, 250, \freq, 900, \peak, -4, \duck, 3, \room, -12],
    arp:    [\gain, 5, \lowcut, 300, \room, -10],
    melody: [\gain, 4, \lowcut, 200, \freq, 2500, \peak, 3, \room, -12],
    noise:  [\gain, -2, \lowcut, 200, \room, -14],
    master: [\gain, 7]
);
```

Compare the first climax without and with them:

```isc
~startMixer.(());          // the raw version ...
~startMixer.(~settings);   // ... or the mix

~arrange.(~score, from: 5).play(TempoClock(~tempo));
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-compare.mp3')
```

First you hear the raw version, then the mix.
I brought both to the same loudness, otherwise the comparison would not be fair.
And this is the complete piece:

```isc
~startMixer.(~settings);
~arrange.(~score).play(TempoClock(~tempo));
```

```{code-cell} python3
:tags: [remove-input]
ipd.Audio('../../sounds/mix-piece.mp3')
```

## The Master

At the end of the chain sits the master.
It contains three small tools:

+ a high-pass filter at 25 Hz, which removes what no loudspeaker can play,
+ a gentle compressor with a ratio of 2, the so-called *glue*,
+ and a **limiter**, a compressor with an infinite ratio. It guarantees that no sample gets louder than ``ceiling``. We leave 2 dB, because between two samples, and after the conversion to MP3, the wave can get a little higher.

How loud should a piece be?
The highest peak tells us little, because a short click can be as high as a whole orchestra.
The loudness we perceive is measured in **LUFS**, which takes the whole piece and the sensitivity of our ears into account.
Most streaming services play everything at about -14 LUFS and simply turn down what is louder.
So there is no point in pressing your music against the ceiling.
You only lose the difference between loud and quiet, which we worked for so hard on the last page.

The recording above has -15.7 LUFS and its highest peak is at -1.1 dB.

(sec-exporting)=
## Exporting

### Recording

The easiest way is to record what you hear:

```isc
(
fork({
    s.volume = 0;                                         // see below
    ~startMixer.(~settings);
    s.prepareForRecord("~/Desktop/my-piece.wav".standardizePath);
    s.sync;                                               // wait until the file is open
    s.record;
    0.5.wait;
    ~arrange.(~score).play(TempoClock(~tempo));
    (12 * 16 / ~tempo + 4).wait;                          // 12 sections and the last echo
    s.stopRecording;
});
)
```

If you do not specify a path, SuperCollider chooses a name and posts it to the post window.
For an improvisation, ``s.record;`` and ``s.stopRecording;`` are all you need.

```{admonition} Three traps
:class: attention
+ **The volume counts.** The recorder comes after the volume of the server. If you have set ``s.volume = -10``, your file will be 10 dB quieter, too. Set it to ``0``, and turn down your loudspeakers instead.
+ **Do not cut off the tail.** The reverb is longer than the last note.
+ **Do nothing else while recording.** If the server can not keep up, you hear dropouts, and so will everyone else.
```

### File Formats

| Format | Good for |
|:-------|:---------|
| WAV or AIFF, 32 bit float | your archive and further work. This is what SuperCollider writes. It does not even clip above 0 dB. |
| WAV, 24 or 16 bit | handing it over to others |
| FLAC | the same quality in about half the size |
| MP3, AAC, Ogg | sending and streaming. Something is lost that can never be brought back. |

You can change the format before recording:

```isc
s.recHeaderFormat = "wav";
s.recSampleFormat = "int24";
```

Always keep the uncompressed file, and create the others from it.
You can convert it with a free program like [Audacity](https://www.audacityteam.org/), or with [ffmpeg](https://ffmpeg.org/) on the command line:

```
ffmpeg -i my-piece.wav -b:a 256k my-piece.mp3
```

### Stems

If you want to finish your piece in another program, or give it to somebody for a remix, export each strip as a file of its own, a so-called *stem*.
Play the piece once for each of them and mute the others:

```isc
~strips.keysValuesDo({ |name, strip| if(name != \bass) { strip.set(\gain, -100, \room, -100) } });
```

All files must start at the same moment, so record each from the very beginning, even if the first minute is silent.

## Before You Let It Go

+ Listen to it **tomorrow**. Ears get tired, and after an hour they believe everything.
+ Listen to it on headphones, on loudspeakers, on your phone, and in the kitchen. It does not have to sound the same everywhere, but nothing important should disappear.
+ Compare it with a piece you love, at the same loudness.
+ Listen to the file from beginning to end, without looking at the screen. If you want to change more than three things, change them. If not, it is finished.

## Exercises

1. Start the desk with ``()`` and find your own mix by turning only ``gain``. How close do you get to the version above?
2. Exaggerate one knob until the mix is clearly ruined, and then go back slowly. Where does it begin to help?
3. Listen to the mix in mono. Which layer loses the most, and why?
4. Add a ``delay`` next to ``\space`` and send the melody to it. *Hint:* you need another bus and another argument of ``\strip``.
5. Record your own piece, export it as an MP3, and send it to someone.
