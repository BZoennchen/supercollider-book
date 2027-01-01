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

(sec-file-sampling)=
# Sampling

>Electronic music used pure sounds, completely calibrated. You had to think digitally, as it were, in a way that allowed you to extend serial ideas into other parameters through technology. -- Luc Ferrari

The most common definition for concrète music, what you will hear in an electro-acoustic music course, is composition using recordings of real sounds as raw material.
This definition takes its meaning partly as a distinction from analog electronic sounds which are purely electronic.
The attraction is the richness and complexity of the source.
The sounds can have a depth that is difficult to reproduce with pure electronics.

Today we call the use of such raw material, i.e. recordings, *sampling*.
It is concrète because it never changes at least if we do not modulate it.
The process of using raw material as a basis and building on top of it we may call *sound file manipulation*.
In that sense, the title of this chapter is kind of ironic.

```{admonition} Sampling 
:name: remark-sampling-as-recording
:class: remark

In [digital signal processing (DSP)](sec-dsp) we also use the term *sampling* but here we mean the process of converting a continuous (analog) signal into a sequence of discrete (digital) values, usually at a fixed rate.

In music production, sampling = borrowing and repurposing audio recordings.
In signal processing, sampling = digitizing audio (or any continuous signal) so computers can handle it.
```

## Buffers

Before processing audio it needs to be loaded into a memory [Buffer](https://doc.sccode.org/Classes/Buffer.html) on the server.
After audio is loaded into a buffer, either from a sound file on disk or from an input source, it is then available for processing, quotation, or precise playback manipulation.

I recorded the sound of a waterboiler since I thought that might be interesting to work with.
To load the file into a buffer on the server, the following line suffices.
I suggest you pick an audio file that you can play with.
Here, I use the [global variable](sec-variables) ``b`` as the reference to the server buffer.

```isc
b = Buffer.read(s, "../samples/experimental/waterboiler.WAV".resolveRelative);
```

I use a relative path, relative from the ``scd``-file, to the file ``waterboiler.WAV``.
We can directly play the buffer ``b``:

```isc
b.play;
```

To get some information about the buffer you can call.

```isc
b.query;
```

In my case it prints:

```
bufnum: 2718
numFrames: 8645952
numChannels: 2
sampleRate: 48000.0
```

Since there are ``8645952`` frames and the sample rate is 48.0 kHz the sample is ``8645952 / 48000.0 = 180.124`` seconds long.
In section [Wavetable Synthesis](sec-wavetable), I discuss more functions of the [Buffers](https://doc.sccode.org/Classes/Buffer.html).

## Playing Buffers

As mentioned we can use ``b.play`` to play the buffer ``b`` but this gives us no control over how we play it.
The power of using rich raw audio material is to manipulate the playback, e.g. speed it up to increase the pitch or to play only a little part as small as some milliseconds, etc.

A [unit generator](sec-ugens) that makes this possible is [PlayBuf](https://doc.sccode.org/Classes/PlayBuf.html).
We have to define the number of channels and the number of the buffer.
Let's define a minimal [SynthDef](https://doc.sccode.org/Classes/SynthDef.html) to play the buffer.

```isc
(
SynthDef(\playbuff, {
    var sig, env;

    sig = PlayBuf.ar(
        numChannels: 2, // my recording is in stereo
        bufnum: \buf.kr(0),
        rate: BufRateScale.kr(\buf.kr(0)) * \rate.kr(1.0),
        startPos: \pos.kr(0.0)
    );

    env = EnvGen.kr(
        Env([0, 1, 0], [\atk.ir(0.02), \rel.ir(3)], [-2, -4]), 
        doneAction: Done.freeSelf
    );

    sig = sig * env;
    sig = sig * \amp.kr(1);

    Out.ar(\out.kr(0), sig);
}).add;
)
```

The unit generator [BufRateScale](https://doc.sccode.org/Classes/BufRateScale.html) computes and returns a ratio by which the playback of a soundfile is to be scaled.
This can be important if the sampling rate of the file differs from the sampling rate of the audio server scsynth.
If the sampling rate of the server is greater, the file would be played back faster resulting in an increased pitch.
Via ``rate`` we can control the actual playback rate, i.e. the pitch.
Note that a negative rate plays the sample backwards as expected.
I use a very simple envelope that realizes only an attack and release.

Let's use our synth definition.
I choose to start the sample 160 seconds in, that is, at position ``b.sampleRate * 160``:

```isc
Synth(\playbuff, [
    buf: b.bufnum, 
    rate: 1, 
    pos: b.sampleRate * 160, 
    atk: 1.0, 
    rel: 1.0]
);
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/sampling1.mp3'
ipd.Audio(audio_path)
```

Let's increase the playback rate to ``rate: 4``.

```isc
Synth(\playbuff, [
    buf: b.bufnum, 
    rate: 4, 
    pos: b.sampleRate * 160, 
    atk: 1.0, 
    rel: 1.0]
);
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/sampling2.mp3'
ipd.Audio(audio_path)
```

If we use a very short attack and release we get closer to what one calls **granular synthesis**, i.e., a sound synthesis method that operates on the *microsound* time scale.
The samples are split into small pieces of around 1 to 100 milliseconds in duration.
These small pieces are called *grains*.
Multiple *grains* may be layered on top of each other, and may play at different speeds, phases, volume, and frequency, among other parameters.
Greek composer Iannis Xenakis is known as the inventor of the granular synthesis technique.

>All sound, even continuous musical variation, is conceived as an assemblage of a large number of elementary sounds adequately disposed in time.
>In the attack, body, and decline of a complex sound, thousands of pure sounds appear in a more or less short interval of time. -- Iannis Xenakis

In the following example each grain is 0.01 + 0.05 = 0.06 that is 60 milliseconds long.

```isc
(
fork {
    300.do {
        var rates = [1, 3, 4, 6, 10], durs = [1/4, 1/8, 1/8, 1/2, 1] / 16;
        Synth(\playbuff, [
            buf: b.bufnum,
            rate: rates.choose,
            pos: b.sampleRate * rrand(140, 160),
            atk: 0.01,
            rel: 0.05]
        );
        durs.choose.wait;
    }
};
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/sampling3.mp3'
ipd.Audio(audio_path)
```

We play in roughly seven seconds 300 *grains*.
The section [Granular Synthesis](sec-granular) shows how to play thousands of them with a single synth, and how to stretch or freeze a recording.

Another unit generator useful to play buffers is [BufRd](https://doc.sccode.org/Classes/BufRd.html).
Instead of playing the buffer with a specific rate (that can be modulated), we give the ``phase`` (index of the frame) directly via another unit generator.
For instance, we can use the x-coordinate of the mouse using [MouseX](https://doc.sccode.org/Classes/MouseX.html) to sweep through the buffer.

```isc
{BufRd.ar(2, b.bufnum, K2A.ar(MouseX.kr(0, 40*48000.0)))}.play
```

[K2A](https://doc.sccode.org/Classes/K2A.html) transforms a signal from *control* to *audio rate*.
Other helpful unit generators are [BufFrames](https://doc.sccode.org/Classes/BufFrames.html) which returns the numbers of frames (in my case 8645952) and [BufDur](https://doc.sccode.org/Classes/BufDur.html) which gives you the duration of the sound file in seconds.

The following code plays the buffer as if we would call ``b.play``.

```isc
(
{
BufRd.ar(
    numChannels: 2,
    bufnum: b,
    phase: LFSaw.ar(BufDur.ir(b).reciprocal, iphase: 1).range(0, BufFrames.ir(b))
)
}.play
)
```

Whenever the buffer number is required you can also just use ``b`` instead of ``b.bufnum``.
In the following example, I play my sample starting at 5 seconds for 10/4 seconds but with a rate of 4.
For each cycle of the saw wave this is repeated. 

```isc
(
{
var len = 10, start = 5, rate = 4;
BufRd.ar(
    numChannels: 2,
    bufnum: b,
    phase: LFSaw.ar(len.reciprocal*rate, iphase: 1).range(
        b.sampleRate * start, 
        b.sampleRate * (start+len)
    );
)
}.play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/sampling4.mp3'
ipd.Audio(audio_path)
```

To avoid clicks you can use an envelope with a trigger.

```isc
(
{
var len = 10, start = 5, rate = 4, srate = b.sampleRate, dur = len/rate;
BufRd.ar(
    numChannels: 2,
    bufnum: b,
    phase: LFSaw.ar(1/dur, iphase: 1).range(start, start+len) * srate
) * EnvGen.kr(
    Env.linen(0.01, 0.98, 0.01),
    timeScale: dur, gate: 
    Impulse.kr(1/dur));
}.play
)
```

Since we can use **any** unit generator to swipe through the sample, we can achieve interesting results.

```isc
(
{
var len = 4, start = 30, rate = 0.5, srate = b.sampleRate, dur = len/rate, env;
env = EnvGen.kr(
    Env.linen(0.01, 0.98, 0.01), 
    timeScale: dur, 
    gate: Impulse.kr(1/dur)
);
BufRd.ar(
    numChannels: 2,
    bufnum: b,
    phase: SinOsc.ar(1/dur).range(start, start+len) * srate
) * env;
}.play
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/sampling5.mp3'
ipd.Audio(audio_path)
```

## Recording

Recording can be done via the graphical user interface of the SuperCollider IDE.
However, by utilizing the [RecordBuf](https://doc.sccode.org/Classes/RecordBuf.html) [unit generator](sec-ugens) you can record into a [Buffer](https://doc.sccode.org/Classes/Buffer.html).

```isc
// a four second 1 channel Buffer
d = Buffer.alloc(s, s.sampleRate * 4.0, 1); 

// record the first input, e.g. the microphone
{RecordBuf.ar(SoundIn.ar(0), d.bufnum, loop: 0, doneAction: Done.freeSelf)}.play;

{PlayBuf.ar(1, d.bufnum)}.play(s);
```

It might look strange to call ``play`` to start recording but this is exactly what is happening.
Note also that we can record into a full buffer and control the mixing by ``recLevel`` (amplitude of what is recorded) and ``preLevel`` (amplitude of the already existing buffer content).

This can be interesting to create even more complex audio files.
We can combine purely synthesized signal with multiple audio files played back very differently.
The *space of possibilities* is almost limitless.

[PlayBuf](https://doc.sccode.org/Classes/PlayBuf.html) and [RecordBuf](https://doc.sccode.org/Classes/RecordBuf.html) have a ``loop`` argument, set to 0 (no loop) by default. 
To loop playback, set this value to 1. 
In that case, a loop is applied to playback and record.
If ``loop`` is equal 1 and ``preLevel`` is set to 0.5 and we continue to keep recording, then the existing loop (pre-recorded material) will slowly fade away.

## Exercises

All exercises use a short radio message that comes with SuperCollider, so you don't need a recording of your own.
Load it first:

```isc
c = Buffer.read(s, Platform.resourceDir ++ "/sounds/a11wlk01.wav");
```

1. Call ``c.query`` and calculate how many seconds the recording lasts.
   Then compare your result with ``c.duration``.
2. Play the buffer ``c`` with the synth ``\playbuff`` from above.
   Why do you hear it only on the left side?
   Write a synth ``\playmono`` that plays a mono buffer and has an argument ``pan`` for the position between left and right.
   Leave out the envelope: with ``doneAction: Done.freeSelf``, ``PlayBuf`` ends the synth when the recording is over.
3. How long does the message last with a rate of 2, and how long with a rate of 0.5?
   How does the pitch change?
   Then play it a fifth (7 semitones) higher.
   Hint: ``7.midiratio`` gives you the right rate.
4. Play the message backwards.
   Why do you hear nothing if you only set ``rate`` to -1?
5. Cut the message into 8 slices of equal length.
   Write a synth ``\slice`` that plays only one of them, with a very short fade at both ends so that it doesn't click.
   Play the slices in the right order first, then in a random order.
6. Imitate a record player that is switched off: the message gets slower and lower until it stands still.
   Hint: the rate does not have to be a fixed number.
7. Use ``BufRd`` and ``LFTri`` to play the message forwards, then backwards, then forwards again, and so on, at the original speed.
   What is the right frequency for ``LFTri``?
8. Record a sound that you make with SuperCollider: write a short, high bell and record it into a buffer of one second.
   Then play the buffer with a rate of 0.25.

````{admonition} Solutions
:class: dropdown

**1.** The query shows 188893 frames and a sample rate of 44100.
So the recording lasts about 4.28 seconds.

```isc
c.query;
188893 / 44100; // 4.2832879818594
c.duration;     // the same
```

**2.** The synth ``\playbuff`` expects two channels, but this recording has only one.
SuperCollider puts this channel on the left and leaves the right side silent.
It also prints a warning: ``Buffer UGen channel mismatch: expected 2, yet buffer has 1 channels``.

```isc
(
SynthDef(\playmono, {
    var sig = PlayBuf.ar(
        numChannels: 1,
        bufnum: \buf.kr(0),
        rate: BufRateScale.kr(\buf.kr(0)) * \rate.kr(1.0),
        startPos: \pos.kr(0.0),
        doneAction: Done.freeSelf
    );
    Out.ar(\out.kr(0), Pan2.ar(sig, \pan.kr(0), \amp.kr(0.7)));
}).add;
)

Synth(\playmono, [buf: c]);            // in the middle
Synth(\playmono, [buf: c, pan: -0.7]); // on the left
Synth(\playmono, [buf: c, pan: 0.7]);  // on the right
```

**3.** With a rate of 2 the message lasts half as long, about 2.14 seconds, and sounds an octave higher.
With a rate of 0.5 it lasts twice as long, about 8.57 seconds, and sounds an octave lower.
Speed and pitch always change together.

```isc
Synth(\playmono, [buf: c, rate: 2]);
Synth(\playmono, [buf: c, rate: 0.5]);
Synth(\playmono, [buf: c, rate: 7.midiratio]); // about 1.5
```

**4.** The synth starts at the first frame.
If it goes backwards from there, the recording is over at once.
So we have to start at the end.
``PlayBuf`` counts the very last frame as "already over", so we start one frame before it.

```isc
Synth(\playmono, [buf: c, rate: -1, pos: c.numFrames - 2]);
```

**5.** The envelope ends the synth after ``dur`` seconds.
Each slice starts at a multiple of ``c.numFrames / 8``.

```isc
(
SynthDef(\slice, {
    var sig, env, dur = \dur.ir(0.5);
    sig = PlayBuf.ar(
        numChannels: 1,
        bufnum: \buf.ir(0),
        rate: BufRateScale.kr(\buf.ir(0)) * \rate.kr(1.0),
        startPos: \pos.ir(0)
    );
    env = EnvGen.kr(
        Env.linen(0.005, dur - 0.01, 0.005),
        doneAction: Done.freeSelf
    );
    Out.ar(\out.kr(0), Pan2.ar(sig * env, \pan.kr(0), \amp.kr(0.7)));
}).add;
)

// in the right order
(
fork {
    var n = 8, dur = c.duration / n;
    n.do { |i|
        Synth(\slice, [buf: c, pos: i * c.numFrames / n, dur: dur]);
        dur.wait;
    }
};
)

// in a random order
(
fork {
    var n = 8, dur = c.duration / n;
    (0..n-1).scramble.do { |i|
        Synth(\slice, [buf: c, pos: i * c.numFrames / n, dur: dur]);
        dur.wait;
    }
};
)
```

Try more slices, e.g. ``n = 32``, and the message turns into a rhythm.

**6.** ``Line`` moves the rate from 1 to 0 in three seconds and then ends the synth.
We also multiply the sound by ``rate``, so it fades out and doesn't click at the end.

```isc
(
{
    var rate = Line.kr(1, 0, 3, doneAction: Done.freeSelf);
    PlayBuf.ar(1, c, BufRateScale.kr(c) * rate) * rate * 0.7 ! 2
}.play;
)
```

**7.** One cycle of ``LFTri`` goes up and down again, so it plays the message twice.
It has to last ``2 * c.duration`` seconds, and the frequency is one divided by this number.
With ``iphase: 3`` the wave begins at its lowest point, which is the beginning of the recording.

```isc
(
{
    var freq = 1 / (2 * c.duration);
    var phase = LFTri.ar(freq, iphase: 3).range(0, c.numFrames - 1);
    BufRd.ar(1, c, phase) * 0.7 ! 2
}.play;
)
```

**8.** With a rate of 0.25 the bell sounds two octaves lower and lasts four times as long.
It turns into a large gong.

```isc
// one second, one channel
e = Buffer.alloc(s, s.sampleRate, 1);

// record (you also hear the bell)
(
{
    var freqs = 880 * [1, 2.76, 5.4, 8.93];
    var sig = SinOsc.ar(freqs, 0, [0.4, 0.25, 0.15, 0.1]).sum;
    sig = sig * EnvGen.kr(Env.perc(0.002, 0.95));
    RecordBuf.ar(sig, e, loop: 0, doneAction: Done.freeSelf);
    sig * 0.5 ! 2
}.play;
)

// play it slowly
Synth(\playmono, [buf: e, rate: 0.25]);
```
````
