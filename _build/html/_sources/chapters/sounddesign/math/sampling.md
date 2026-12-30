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

(sec-sampling)=
# Sampling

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

sns.set_theme('paper')
sns.set_style("whitegrid")

def lineplot(x, y, filename=None, title=None, xlim=None, ylim=None, ax=None, fig=None, **kargs):
    if not ax or not fig:
        fig, ax = plt.subplots()
    ax.plot(x, y, **kargs)
    ax.set_xlabel('Time')
    ax.set_ylabel('Amplitude')
    ax.set_title(title)
    if xlim:
        ax.set_xlim(xlim)
    if ylim:
        ax.set_ylim(ylim)
    if show:
        plt.show()
    if filename != None:
        fig.savefig(filename, bbox_inches='tight',
                    transparent=transparent, pad_inches=0, dpi=dpi)
    return fig, ax
```

This section introduces sampling.
It is the necessary foundation for all digital signal processing and communication.
Different from music production where [sampling](sec-file-sampling) means to reuse and tinker with recorded audio material (and usually involves the sampling I introduce in this section), sampling here is defined as the process of measuring an analog signal at distinct and usually a finite number of points.
Digital representations of analog signals offer advantages in terms of

+ robustness towards noise: small disturbances do not change the stored numbers
+ use of flexible processing equipment, in particular the (digital) computer
+ more reliable processing equipment
+ complex algorithms that are easy to adapt

```{admonition} Sampling
:name: def-math-sampling
:class: definition

*Sampling* is the process of measuring an analog signal at distinct and usually a finite number of points.

```

## Notation

I use the following well-known notation:

+ *original analog signal* $y(t)$
+ *sampling frequency* also called *sampling rate* $f_s$
+ *sampling interval* $T_s$, where $T_s = 1/f_s$
+ *sampled signal* $y_N[n]$, where $y_N[n] \approx y(n \cdot T_s)$
+ *frequency* of an analog signal $f$

## The Process of Sampling

On a (digital) computer we are dealing with digital signals, that is, discrete signals.
There is no way around this fact.
Sampling is the technique to transform a continuous function 

$$y: \mathbb{R} \rightarrow \mathbb{C}$$

into a discrete representation 

$$y_{N}: \mathbb{Z} \rightarrow \mathbb{C}.$$

Remember, we are interested in continuous and discrete *1D signals* $y(t)$ and $y_N[n]$, where the independent variable is the time $t$ and the timestep $n$ respectively.
So we start off with an analog signal which is then sampled **uniformly**!
Uniform sampling implies that we sample every $T_s$ seconds or $f_s$ times a second.

### Loss of Information

Turning an analog signal into numbers involves two separate steps, and each of them can lose information:

1. **Sampling** discretizes the **time**: we only keep the values at equidistant points in time and forget everything in between.
2. **Quantization** discretizes the **amplitude**: each value has to be stored with a finite number of bits, so it is rounded to the nearest number the computer can represent.

The second step is the reason why I write $y_N[n] \approx y(n \cdot T_s)$ and not $y_N[n] = y(n \cdot T_s)$.
The rounding error is tiny if we use floating point numbers.
The effect of the first step is much more interesting, and the rest of this section deals with it.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: sampling
---
x1 = np.linspace(0, 1, 10)
y1 = np.sin(2*np.pi*x1)

x2 = np.linspace(0, 1, 5)
y2 = np.sin(2*np.pi*x2)

x3 = np.linspace(0, 1, 100)
y3 = np.sin(2*np.pi*x3)

fig, ax = lineplot(x3, y3, marker = 'o', ms=3.0, linestyle = 'None')
lineplot(x1, y1, fig=fig, ax=ax, marker = 'o', ms=5.0, linestyle = 'None')
lineplot(x2, y2, ax= ax, fig=fig, marker = 'o', ms=7.0, linestyle = 'None')
fig.suptitle(r'Discretized sine wave using a sample rate of 4 (green), 9 (orange), and 99 (blue).');
```

For example, let us assume our *sample rate* (also called sample frequency) $f_s$ is 9 hertz (Hz), meaning we sample nine times a second at equidistant points in time.
And let us assume we want to sample a sine wave $y(t) = \sin(2\pi \cdot f \cdot t)$ with a frequency of 1 Hz, i.e., $f = 1$.
Then 

$$y_N[0] \approx y(0/9) = 0, \ y_N[1] \approx y(1/9) = 0.643, \ y_N[2] \approx y(2/9) = 0.985$$

and in general

$$y_N[n] \approx y\left(n \cdot \frac{1}{f_s} \right) = y(n \cdot T_s) = \sin(2\pi n \cdot 1/9)$$

The $\approx$ sign accounts for the quantization, i.e., the limited bit depth of our numbers.
In the image above the orange points indicate our sample points of the continuous function.
If we only used a sample rate of 2 Hz, we would sample at $t = 0, 0.5, 1, \ldots$ and all our sample values would be zero.
The samples would look like silence, so this sample rate is surely too small in comparison to the frequency of the sine wave.

The following code generates the samples for our example.
You can play around with the ``sampleRate`` $f_s$ and the frequency $f$.
Note however that the $x$-axis gives you the sample number (starting from 0) instead of the time $t$.

```isc
(
var sampleRate = 4;
var frequency = 1.0;
y = {|t|
  (2*pi*frequency*t).sin;
};
Array.interpolation(sampleRate+1, 0.0, 1.0).collect({|t| y.(t)}).plot(discrete: true)
)
```

We need ``sampleRate+1`` points because both ends, $t = 0$ and $t = 1$, are included.

(sec-aliasing)=
## Aliasing

Calling 

```isc
s.sampleRate // 44100 Hz
```

gives us the *sample rate* of our audio signals.

On my machine, I use a sample rate of 44100 Hz, i.e. 44100 samples per second.
Therefore, an audio signal $y: \mathbb{N} \rightarrow \mathbb{Q}$ represents 1 second by 44100 samples (rational numbers), e.g.,

$$y[n], y[n+1], \ldots, y[n+44099].$$

If we use single-precision floating point, then each sample requires 32-bit or 4 bytes.
Therefore, the signal uses up approximately 0.17 MiB per second and channel (1 MiB = 1024 · 1024 bytes).
Sound in its raw form is quite memory intensive!

But how large does the sample rate have to be?
Surprisingly, a finite sample rate can be enough to lose **nothing** at all in the time direction.

````{admonition} Nyquist–Shannon Sampling Theorem
:name: theorem-sampling
:class: theorem

If a signal $y(t)$ contains only frequencies **below** $f_{\text{max}}$, it is completely determined by samples taken at the rate

$$f_s \geq 2 f_{\text{max}},$$

that is, $y(t)$ can be perfectly reconstructed from its samples.
Half of the sample rate, $f_s/2$, is called the *Nyquist frequency*.
````

In other words, all frequencies in the signal have to be **strictly** below the Nyquist frequency.
The word *strictly* matters: if we sample a sine wave of 1 Hz with $f_s = 2$ Hz, the frequency is exactly at the Nyquist frequency and, as we have seen, we might only get zeros.

I will not prove this theorem here because it involves techniques like the [Fourier transform](sec-fourier-transform) that we have not yet covered, but let us see what goes wrong if the condition is violated.

````{admonition} Aliasing
:name: def-aliasing
:class: definition

*Aliasing* is the effect that different signals become indistinguishable from each other because the *sample rate* is too small.
````

Which signals are mixed up?
Let us sample a sine wave of frequency $f + f_s$:

$$\sin\left(2\pi (f + f_s) \cdot \frac{n}{f_s}\right) = \sin\left(2\pi f \cdot \frac{n}{f_s} + 2\pi n\right) = \sin\left(2\pi f \cdot \frac{n}{f_s}\right).$$

Since $n$ is an integer, we just add full rotations.
We get exactly the same samples as for the frequency $f$!
The same is true if we add $2f_s, 3f_s, \ldots$ or subtract them.

````{admonition} Alias Frequency
:name: theorem-aliasing
:class: theorem

Sampled at the rate $f_s$, the frequencies $f$ and $f + k \cdot f_s$ are indistinguishable for every integer $k \in \mathbb{Z}$.
A frequency $f$ above half the sample rate therefore appears as the lower frequency

$$f_{\text{alias}} = |f - k \cdot f_s|,$$

where $k$ is the integer for which $f_{\text{alias}} \leq f_s/2$.
````

If $f - k \cdot f_s$ is negative, we get a sine wave that runs backwards, i.e., it is flipped, since $\sin(-x) = -\sin(x)$.
For example, let us use $f_s = 8$ Hz. The Nyquist frequency is 4 Hz.
Then

+ $\sin(2\pi \cdot 9 \cdot t)$ appears as $\sin(2\pi t)$ because $9 - 8 = 1$, and
+ $\sin(2\pi \cdot 7 \cdot t)$ appears as $-\sin(2\pi t)$ because $7 - 8 = -1$.

All three curves in the following plot go through exactly the same sample points.
If these points are all we have, there is **no** chance to tell which curve was the original one.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: aliasing
---
f_s = 8
x = np.linspace(0, 1, 1000)
x_s = np.linspace(0, 1, f_s+1)

fig, ax = plt.subplots(figsize=(8, 4))
lineplot(x, np.sin(2*np.pi*9*x), ax=ax, fig=fig, linestyle='--', linewidth=1, label=r'$\sin(2\pi \cdot 9 \cdot t)$')
lineplot(x, -np.sin(2*np.pi*7*x), ax=ax, fig=fig, linestyle=':', linewidth=1.3, label=r'$-\sin(2\pi \cdot 7 \cdot t)$')
lineplot(x, np.sin(2*np.pi*x), ax=ax, fig=fig, linewidth=2, label=r'$\sin(2\pi t)$')
lineplot(x_s, np.sin(2*np.pi*x_s), ax=ax, fig=fig, marker='o', ms=7.0, linestyle='None', c='black', label='sample points')
ax.legend(loc='upper right');
fig.suptitle(r'Aliasing: three different sine waves, one set of samples ($f_s = 8$ Hz).');
```

Because the original signal cannot be recovered, aliasing has to be avoided---except if you want to use it intentionally.
There are two ways to do so.
Either we sample fast enough, or we apply an *anti-aliasing filter* **before** sampling, that is, a [low-pass filter](sec-lowpass-filter) that removes the frequencies above half the sample rate.
With the filter we lose the high frequencies, but at least they do not come back as wrong low frequencies.

The human ear is able to recognize frequencies up to roughly 20000 Hz.
The sample rate has to be more than twice as high, i.e., more than 40000 Hz, so 44100 Hz gives us a little bit of room.

You can play around with the following code to see the effect of a sample rate that is too low.
Change ``sampleRate`` and re-evaluate the code.
The first plot shows a good approximation of the real signal.
The second plot shows the result of the sampling process.
With ``sampleRate = 8`` and ``frequency = 6`` you will see a (flipped) sine wave of 2 Hz because $6 - 8 = -2$.

```isc
(
var sampleRate = 8.0;
var frequency = 6.0;
y = {|t|
	(2*pi*frequency*t).sin;
};
[
	Array.interpolation(10000,0.0,1.0).collect({|t| y.(t)}),
	Array.interpolation(sampleRate+1,0.0,1.0).collect({|t| y.(t)})
].plot(discrete:false)
)
```