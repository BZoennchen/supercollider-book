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
import numpy as np
import scipy.integrate as integrate
import scipy.special as special
from scipy.integrate import quad
import matplotlib.pyplot as plt
import scipy.special
import seaborn as sns
from scipy.integrate import cumtrapz

dpi = 300
transparent = True
PI = np.pi
TWO_PI = 2*PI
NUM = 44000
show = False
cmap='coolwarm'

sns.set_theme('paper')
sns.set_style("whitegrid")
```

(sec-fft)=
# FFT Processing

Before we start I highly recommend that you read section [Discrete Fourier Transform](sec-dft) since this section depends on it.

## Client Side Computation

Let me first repeat the example from [Discrete Fourier Transform](sec-dft) using the same sample rate of 4 Hz.
First, we define the function 

$$y[n] = 5 + 2 \cos(\pi/2 \cdot n - \pi/2) + 3 \cos(\pi n)$$

```isc
y = { |t| 5 + (2 * cos(2*pi*t-(pi/2))) + (3 * cos(4 * pi * t))}
```

Then we use the ``fft`` call of a [Signal](https://doc.sccode.org/Classes/Signal.html) which works for real and imaginary signals.

```
(
var size, real, imag, cosTable, tmp, result;
var sampleRate = 4;
var duration = 2.0;

size = sampleRate * duration;
("size: " ++ size).postln;

tmp = Array.series(size, 0, sampleRate.reciprocal).collect({|t| y.(t)});
real = Signal.fill(size, {|i| tmp[i]});
imag = Signal.newClear(size);
cosTable = Signal.fftCosTable(size);
result = fft(real, imag, cosTable);

("signal: "++real).postln;
("magnitudes: "++(result.magnitude/size)).postln;
("phases: "++result.phase).postln;
nil
)
```

``cosTable`` precomputes a table that speeds up the ``fft`` execution.
Furthermore, since we have a real-valued signal, our ``imag`` signal contains just zeros.
The output should show the following:

```
size: 8.0
signal: Signal[ 8.0, 4.0, 8.0, 0.0, 8.0, 4.0, 8.0, 0.0 ]
magnitudes: [ 5.0, 0.0, 1.0, 0.0, 3.0, 0.0, 1.0, 0.0 ]
phases: [ 0.0, 0.0, -1.5707963267949, 0.0, 0.0, 0.0, 1.5707963267949, 0.0 ]
```

Note that we divide the magnitude by the size of the signal to get the actual amplitudes of the (exponential) Fourier series of ``y``.
The amplitude 2 of the 1 Hz sinusoid is split evenly over its positive and its negative frequency, i.e., over the 3rd and the 7th entry.
Also note that 

$$1.5707963267949 \approx \frac{\pi}{2}.$$

How do we get from an index to a frequency?
The entries are spaced evenly, so entry $k$ of a signal with $N$ values and a sample rate of $f_s$ belongs to

$$f_k = k \cdot \frac{f_s}{N}.$$

In our example, this is $k \cdot 4/8 = k/2$ Hz: the entry with index 2 belongs to 1 Hz and the entry with index 4 to 2 Hz.
The second half of the array contains the negative frequencies.
Note that ``fft`` only works if $N$ is a power of 2.

### Changing the Spectrum

The way back is called ``ifft``.
If we do nothing in between, we get our signal back.
But we can also change the spectrum before we return.
Let us remove the sinusoid with 2 Hz, i.e., the entry with index 4:

```isc
(
var size = 8, real, imag, cosTable, spectrum, back;

real = Signal[8, 4, 8, 0, 8, 4, 8, 0];
imag = Signal.newClear(size);
cosTable = Signal.fftCosTable(size);
spectrum = fft(real, imag, cosTable);

spectrum.real[4] = 0;
spectrum.imag[4] = 0;

back = ifft(spectrum.real, spectrum.imag, cosTable);
back.real.round(0.001).postln;
)
```

The output is

```
[ 5.0, 7.0, 5.0, 3.0, 5.0, 7.0, 5.0, 3.0 ]
```

This is exactly $5 + 2 \cos(\pi/2 \cdot n - \pi/2)$, the function without its last term.
We have built a filter, and a perfect one: it removes a single frequency and leaves everything else untouched.

This is the whole idea of this chapter: **transform, change, and transform back**.
On the client, we do it once for a few numbers.
On the server, we do it many times per second for a sound that is still playing.

## Server Side Computation

To compute the DFT and IDFT using the FFT algorithm in [SuperCollider (SC)](https://supercollider.github.io/), we use the unit generators [FFT](https://doc.sccode.org/Classes/FFT.html) and [IFFT](https://doc.sccode.org/Classes/IFFT.html), respectively.
And because the fast Fourier transform algorithm is so efficient, we can do it in real time!
Therefore, we "work" in frequency space by

1. Transforming the signal into the frequency space using the [FFT](https://doc.sccode.org/Classes/FFT.html) unit generator
2. Manipulating the coefficients as we desire
3. Transforming the signal back to the time domain using the [IFFT](https://doc.sccode.org/Classes/IFFT.html) unit generator

````{admonition} FFT and IFFT Buffers
:name: attention-fft-ifft-sc
:class: attention

[FFT](https://doc.sccode.org/Classes/FFT.html) and [IFFT](https://doc.sccode.org/Classes/IFFT.html) unit generators require a buffer to store the frequency-domain data. 
This buffer must have exactly **one** channel. 
Multichannel buffers are not supported.

To do [FFT](https://doc.sccode.org/Classes/FFT.html) processing on a multichannel signal, provide an array of mono buffers, one for each channel. 
Then, [FFT](https://doc.sccode.org/Classes/FFT.html)/[IFFT](https://doc.sccode.org/Classes/IFFT.html) will perform [multichannel expansion](sec-mce), to process each channel separately.
````

The following example has no effect on the input 'in' since we merely transform the signal and then promptly revert it.

```isc
(
{
    var in, out, chain, freq = 200;
    in = SinOsc.ar(freq);

    chain = FFT(
        buffer: LocalBuf(2048), 
        in: in, 
        hop: 0.5, // offset of the next FFT, ranges from > 0 to <= 1.
        wintype: 0, // -1 rectangular, 0 sine, 1 Hann
        active: 1, // 1 active, <= 0 inactive
        winsize: 0 // 0 => equal to the buffer
    ); 	

    // here we could manipulate the coefficients
    chain.inspect; 
    out = IFFT(chain); // inverse FFT
    out;
}.play;
)
```

To process sound SuperCollider has a selection of phase vocoder (PV) unit generators which are commonly used as in place operators on the [FFT](https://doc.sccode.org/Classes/FFT.html) data.
SuperCollider [phase vocoder](https://doc.sccode.org/Guides/FFT-Overview.html#PV%20and%20FFT%20UGens%20in%20the%20Standard%20Library) is a technique used in computer music to manipulate blocks of spectral data before reconversion.
The process of buffering, windowing, conversion, overlap-add, etc. is handled by the [FFT](https://doc.sccode.org/Classes/FFT.html) and [IFFT](https://doc.sccode.org/Classes/IFFT.html) unit generators.

In the following example, we basically filter [WhiteNoise](https://doc.sccode.org/Classes/WhiteNoise.html) by randomly setting most coefficients thus frequencies to zero.
Whenever the impulse triggers [PV_RandComb](https://doc.sccode.org/Classes/PV_RandComb.html), the selection of non-zero frequencies changes.
Since the ``windowsize`` determines the lowest frequency we can capture, increasing the buffer size will reduce the pitch of the result.

```isc
(
{
    var in, chain;
    in = WhiteNoise.ar(0.8);
    chain = FFT(LocalBuf(2048), in);
    chain = PV_RandComb(chain, 0.95, Impulse.kr(0.4));
    IFFT(chain)
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd

audio_path = '../../sounds/fft-wnoise.mp3'
ipd.Audio(audio_path)
```

Plotting the [spectrogram](sec-spectrogram) reveals the effect visually.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: spec-1
    caption: Spectrogram of the generated signal. 
---
import librosa
import matplotlib.pyplot as plt

x, sr = librosa.load('../../sounds/fft-wnoise.mp3')

hop_length = 512
n_fft = 2048
C = librosa.stft(x, n_fft=n_fft, hop_length=hop_length)
S = librosa.amplitude_to_db(abs(C))

plt.figure(figsize=(15, 5))
librosa.display.specshow(S, sr=sr, hop_length=hop_length, x_axis='time', y_axis='linear', cmap=cmap);
plt.colorbar(format='%+2.0f dB');
```

If we want to modify spectral data individually, we can utilize ``pvcollect``.
In the following instance, I simulate [PV_RandComb](https://doc.sccode.org/Classes/PV_RandComb.html) by using a random [Array](https://doc.sccode.org/Classes/Array.html) named ``active`` that contains zeros and ones.
Moreover, the operation 

```isc
index.linexp(b.numFrames, 0, 0.3, 1.0);
``` 

reduces the amplitude of high frequencies.
To infuse movement, I deploy 2048 low-frequency [Pulse](https://doc.sccode.org/Classes/Pulse.html) unit generators.
Since ``active`` is smaller than the number of frames, i.e. ``b.numFrames`` I utilize ``wrapAt`` to wrap around.
Consequently, a pattern of active frequencies is repeated.

```isc
(
{
    var in, chain, b, active, g_amp = 14.0;
    b = LocalBuf(2048);
    active = Array.fill(200, {if(1.0.rand > 0.97, 1, 0)});
    in = PinkNoise.ar();
    chain = FFT(b, in);

    chain = chain.pvcollect(b.numFrames, {|mag, phase, bin, index|
        var factor = index.linexp(b.numFrames, 0, 0.3, 1.0);
        var amp = Pulse.kr(
            rrand(3, 20), 
            rrand(0.1, 0.8)).range(0, 0.9) * factor;
            
        [mag*amp*active.wrapAt(index)*g_amp, phase]
    });

    Pan2.ar(IFFT(chain))
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]

audio_path = '../../sounds/fft-pvcollect.mp3'
ipd.Audio(audio_path)
```

Again, let us look at the [spectrogram](sec-spectrogram):

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: spec-2
    caption: Spectrogram of the generated signal. 
---

x, sr = librosa.load('../../sounds/fft-pvcollect.mp3')

hop_length = 512
n_fft = 2048
C = librosa.stft(x, n_fft=n_fft, hop_length=hop_length)
S = librosa.amplitude_to_db(abs(C))

plt.figure(figsize=(15, 5))
librosa.display.specshow(S, sr=sr, hop_length=hop_length, x_axis='time', y_axis='linear', cmap=cmap);
plt.colorbar(format='%+2.0f dB');
```

You might notice the repeating frequency pattern.

### Some Useful Tools

We rarely have to manipulate the coefficients by hand because SuperCollider has more than thirty of these phase vocoder unit generators.
Here are some of them:

| Name | What it does |
|:-----|:-------------|
| [PV_MagAbove](https://doc.sccode.org/Classes/PV_MagAbove.html) | keeps only the frequencies that are louder than a threshold |
| [PV_BrickWall](https://doc.sccode.org/Classes/PV_BrickWall.html) | a filter with a vertical edge |
| [PV_MagSmear](https://doc.sccode.org/Classes/PV_MagSmear.html) | averages each magnitude with its neighbours |
| [PV_MagFreeze](https://doc.sccode.org/Classes/PV_MagFreeze.html) | holds the magnitudes, see also the [spectral freeze](sec-pads-strings) |
| [PV_BinShift](https://doc.sccode.org/Classes/PV_BinShift.html) | shifts or stretches the whole spectrum |
| [PV_CopyPhase](https://doc.sccode.org/Classes/PV_CopyPhase.html) | combines the magnitudes of one sound with the phases of another |

Let us try three of them on the noisy recording of speech that comes with SuperCollider.
The function ``~spectral`` does the two transformations, and we only pass what happens in between:

```isc
~voice = Buffer.read(s, Platform.resourceDir ++ "/sounds/a11wlk01.wav");

(
~spectral = { |change, size = 2048|
    {
        var chain = FFT(LocalBuf(size), PlayBuf.ar(1, ~voice));
        chain = change.(chain);
        IFFT(chain) * EnvGen.kr(
            Env.linen(0.02, 4.2, 0.1), 
            doneAction: Done.freeSelf) * 0.6 ! 2;
    }.play;
};
)
// unchanged
~spectral.({ |chain| chain });

// without noise                                    
~spectral.({ |chain| PV_MagAbove(chain, 25) });

// whispering                
~spectral.({ |chain| PV_MagSmear(chain, 20) }, 4096);

 // frozen after 0.86 seconds
~spectral.({ |chain| PV_MagFreeze(chain, Line.kr(0, 1, 1.72) > 0.5) }, 4096); 
```

```{code-cell} python3
:tags: [remove-input]

ipd.Audio('../../sounds/fft-tools.mp3')
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: spec-3
    caption: The recording unchanged, with only the loud frequencies, smeared, and frozen.
---

x, sr = librosa.load('../../sounds/fft-tools.mp3', sr=22050)
S = librosa.amplitude_to_db(abs(librosa.stft(x, n_fft=1024, hop_length=256)), ref=np.max)

plt.figure(figsize=(15, 5))
librosa.display.specshow(S, sr=sr, hop_length=256, x_axis='time', y_axis='linear', cmap=cmap, vmin=-80);
plt.ylim(0, 6000)
plt.colorbar(format='%+2.0f dB');
```

+ **PV_MagAbove** removes the hiss. Between the words, there is now complete silence. If the threshold is too high, it also eats the quiet parts of the voice, and what remains begins to chirp. This is how simple noise reduction programs work, and why they sometimes sound as if someone was speaking under water.
+ **PV_MagSmear** blurs the harmonics until none of them stands out. The pitch disappears, but the vowels are still there.
+ **PV_MagFreeze** holds the magnitudes of a moment, while the phases go on. Compare it with the freezing in [granular synthesis](sec-granular), which reaches nearly the same goal in a completely different way.

### Which Size?

The size of the buffer is the most important decision, and there is no right answer.
At a sample rate of 44100 Hz, we get:

| Size | Length of a window | Distance between two frequencies | Good for |
|:-----|:-------------------|:---------------------------------|:---------|
| 512 | 12 ms | 86 Hz | drums, precise timing |
| 2048 | 46 ms | 21.5 Hz | speech, most things |
| 8192 | 186 ms | 5.4 Hz | long, tonal sounds, blurred transitions |

If we want to know the frequencies more precisely, we have to look longer, and then we no longer know exactly when something has happened.
You already know this trade-off from the [short-time Fourier transform](sec-stft).
A large size also means that we hear the result later, because the window has to be filled first.

```{admonition} The buffer is overwritten
:class: attention
The phase vocoder unit generators change the data within the buffer, they do not make a copy.
If you want to use the same spectrum for two different things, copy it first with ``PV_Copy(chain, LocalBuf(2048))``.
```

## Mel Frequency Cepstral Coefficients

I introduced the [mel-spectrogram](sec-mel-spectrogram) in the section [discrete Fourier transform](sec-dft) and I recommend reading it before you continue.

In the following example, we use two synths.
One creates the audio signal and the other applies a mel-analysis and sends 13 mel-coefficients to a control bus.
Every 0.1 second we read from the control bus and store the data in an $n \times 13$ array.

```isc
(
SynthDef(\signal, {
    var sig, n = 25;
    sig = 0;
    n.do {
        arg i;
        var harmonic = SinOsc.ar((i+1)!2 * \freq.kr(440));
        harmonic = harmonic * ((i+1)**2).reciprocal * exprand(1.0, 0.1);
        sig = sig + harmonic;
    };
    sig = sig * 0.5;
    Out.ar(\out.kr(0), sig);
}).add;

SynthDef(\mel, {
    var sig, fft, array;
    sig = In.ar(\in.kr(0));
    fft = FFT(LocalBuf(1024), sig);
    array = MFCC.kr(fft, numcoeff: 13);
    Out.kr(\cout.kr(0), array); // control bus out
    Out.ar(\out.kr(0), Pan2.ar(sig)); // audio bus out
}).add;
)

(
var audio = Bus.audio(s, numChannels: 2);
var control = Bus.control(s, numChannels: 13);
var data = [];

a = Synth(\mel, [in: audio, out: 0, cout: control]);
b = Synth(\signal, [freq: 150, out: audio]);
fork {
    100.do {
        control.getn(13, { |val| data = data.add(val); });
        0.1.wait;
    };
    data.postln;
    a.free;
    b.free;
};
)
```

```{code-cell} python3
:tags: [remove-input]

audio_path = '../../sounds/fft-mfcc-signal.mp3'
ipd.Audio(audio_path)
```

Then I plot the ``data`` array in ``Python``.
On the left, you see the first five seconds of the generated signal.
On the right, I sent the voice from the last section through the same synth ``\mel``:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: mel-example-1
    caption: MFCCs of the generated signal and of a voice. Each column shows the 13 coefficients at one moment.
---
# rows: time steps of 0.1 seconds, columns: 13 coefficients (multiplied by 100)
mfccs_signal = np.array("""
230 43 10 55 37 4 20 31 15 17 27 13 -2
230 43 10 55 37 4 20 31 15 16 28 13 -2
229 42 9 54 36 3 18 30 14 15 27 12 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 11 55 37 5 20 31 15 17 27 13 -2
230 43 10 55 38 4 19 31 15 16 28 13 -3
230 43 9 54 37 4 19 31 15 15 27 13 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
228 42 8 53 36 2 18 30 14 15 26 12 -4
230 43 9 54 37 4 19 31 15 15 27 13 -3
230 43 9 54 37 4 19 31 15 15 27 13 -3
228 42 8 53 36 2 18 30 14 15 26 12 -4
229 42 8 53 36 3 18 30 14 15 27 12 -4
230 43 9 54 37 4 19 31 15 16 27 13 -3
230 43 10 55 38 4 19 31 15 16 28 13 -3
229 42 10 54 36 4 19 30 15 16 27 13 -2
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 10 55 37 4 20 31 15 17 27 13 -2
230 43 10 55 38 4 19 31 15 16 28 13 -2
230 43 10 55 37 4 20 31 15 16 27 13 -2
228 42 8 53 36 2 17 30 14 14 26 12 -4
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 10 55 38 4 19 31 15 16 28 13 -3
230 43 9 54 37 3 19 31 15 15 27 13 -3
229 42 8 53 36 3 18 30 14 15 27 12 -4
228 42 8 53 36 2 18 30 14 15 26 12 -4
229 42 9 54 37 3 18 30 14 15 27 13 -4
230 43 9 54 37 4 19 31 15 15 27 13 -3
230 43 10 55 37 4 19 31 15 16 27 13 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 9 54 37 4 19 31 15 16 27 13 -3
230 43 11 55 37 5 20 31 15 17 27 13 -2
230 42 11 55 36 5 20 30 16 17 27 13 -1
229 42 8 53 36 3 18 30 14 15 27 12 -4
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 10 55 38 4 19 31 15 16 28 13 -2
230 43 9 55 37 4 19 31 15 16 27 13 -3
229 42 9 54 37 3 18 31 14 15 27 13 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
229 42 8 53 36 3 18 30 14 14 26 12 -4
230 43 9 54 37 3 19 31 15 15 27 13 -3
230 43 9 55 37 4 19 31 15 16 28 13 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
229 42 9 54 37 3 18 30 14 15 27 13 -4
230 43 10 55 38 4 19 31 15 16 28 13 -3
230 43 10 55 37 4 20 31 15 16 28 13 -2
229 42 9 54 37 3 19 30 15 15 27 13 -3
228 42 8 53 36 2 17 30 14 14 26 12 -4
230 43 11 55 37 5 20 31 15 17 27 13 -2
""".split(), dtype=float).reshape(-1, 13)/100

mfccs_voice = np.array("""
118 21 39 18 32 39 27 26 26 24 26 24 30
110 16 43 46 35 23 23 27 40 27 10 28 44
97 14 49 39 37 26 20 31 39 25 13 22 41
110 14 38 30 37 23 16 12 26 23 23 20 27
118 36 26 25 12 22 19 25 19 22 28 13 16
118 49 41 36 18 18 17 23 14 10 19 16 27
94 45 25 25 11 30 16 22 15 11 22 15 31
113 53 27 22 10 18 11 7 14 19 26 25 36
126 48 35 28 16 24 26 -1 15 12 24 29 38
124 43 38 26 17 26 22 -1 13 13 18 18 26
122 41 42 35 32 23 24 22 18 21 22 24 30
98 43 47 26 19 19 20 16 22 11 28 21 22
92 44 48 19 22 22 27 11 17 10 24 7 16
83 50 61 27 9 12 30 19 25 17 29 15 29
87 33 37 20 -7 21 32 23 33 6 16 15 29
102 33 43 23 1 17 7 22 35 6 20 29 33
78 34 68 22 25 26 30 11 31 21 14 35 33
107 24 45 21 28 34 29 30 30 26 23 22 32
87 23 59 21 32 37 37 15 36 28 21 21 25
8 26 73 26 29 26 47 20 30 19 22 18 22
109 34 50 22 4 -4 20 0 22 15 31 38 40
107 27 60 26 11 8 22 2 15 23 28 29 39
19 44 66 25 27 24 29 7 27 29 20 27 37
23 36 65 17 26 35 42 14 31 27 26 22 28
39 40 56 20 29 42 36 16 33 28 23 17 29
111 20 33 44 42 26 26 35 35 29 14 22 30
124 31 30 35 36 32 37 29 25 28 24 26 27
120 35 27 37 37 31 33 24 24 27 18 18 26
105 31 40 26 13 22 28 10 32 15 18 13 38
122 40 22 16 7 24 30 26 19 30 16 23 26
114 35 32 35 36 31 33 27 22 25 23 20 30
106 34 26 38 20 38 33 16 34 25 19 21 36
123 27 4 6 -2 50 39 5 26 19 27 19 27
128 35 14 -2 1 47 40 8 32 18 34 14 14
129 46 33 17 14 24 33 19 22 27 24 23 22
78 58 37 23 36 21 29 7 19 28 20 20 18
127 30 24 6 14 42 36 15 12 27 22 14 15
116 8 21 33 37 33 36 22 19 25 12 6 30
112 17 31 49 40 24 26 30 37 28 9 19 35
116 37 34 43 36 27 35 26 23 25 21 22 28
121 28 27 35 33 32 34 22 22 29 22 22 27
""".split(), dtype=float).reshape(-1, 13)/100

fig, axs = plt.subplots(1, 2, figsize=(15, 4.5), sharey=True)
for ax, mfccs, title in zip(axs, (mfccs_signal, mfccs_voice), ('generated signal', 'voice')):
    im = ax.imshow(mfccs.T, aspect='auto', origin='lower', cmap=cmap, vmin=-0.5, vmax=2, extent=(0, 0.1*len(mfccs), -0.5, 12.5))
    ax.set_xlabel('Time (seconds)')
    ax.set_title(title)
    ax.grid(False)
axs[0].set_ylabel('Coefficient')
fig.colorbar(im, ax=axs, label='Value');
```

The generated signal is a steady tone, so we see horizontal stripes.
The voice changes all the time, and each sound of the language has its own pattern.

### What Are They Good For?

We have reduced a window of 1024 samples to only 13 numbers.
What is left?
Let us measure some sounds with the synth above and compare each of them to a sawtooth wave with 150 Hz.
The *distance* is the length of the difference between the two lists of 13 numbers:

| Sound | Distance to the sawtooth wave |
|:------|:---------|
| the same, but ten times quieter | 0.00 |
| the same, but with 170 Hz | 0.10 |
| a square wave with 150 Hz | 0.40 |
| white noise | 0.78 |
| a sine wave with 150 Hz | 1.23 |
| the sawtooth wave behind a low-pass filter at 500 Hz | 1.40 |

The loudness does not matter at all, and the pitch only a little.
But as soon as the *timbre* changes, the distance grows.
So MFCCs answer the question of how something sounds, nearly independent of which note is played and how loud.

This makes them so useful for computers that listen: they are used in speech recognition, to tell instruments apart, or to find similar sounds in a large collection.
We take up this idea in the section about [machine learning](sec-machine-learning-music).

## Exercises

1. Remove the constant part 5 instead of the 2 Hz sinusoid in the first example. What do you expect to get back?
2. Play ``PV_MagAbove`` with different thresholds, and then use its counterpart ``PV_MagBelow``. What do you hear if only the *quiet* frequencies are left?
3. Control the threshold or the number of smeared neighbours with the mouse.
4. Chain two of the tools. Does the order matter?
5. Record two vowels, and look at their MFCCs. Can you tell from the numbers which is which?
