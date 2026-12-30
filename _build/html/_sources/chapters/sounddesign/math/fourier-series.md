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

(sec-fourier)=
# Fourier Series

>L’étude profonde de la nature est la source la plus féconde de découvertes mathématiques. -- Jean-Baptiste Joseph Fourier (1768–1830)

```{code-cell} python3
:tags: [remove-input]
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import librosa
import librosa.display
import numpy as np
import scipy as sp
import IPython.display as ipd
from scipy.integrate import cumtrapz

dpi = 300
transparent = True
PI = np.pi
TWO_PI = 2*PI
NUM = 44000
show = False

sns.set_theme('talk')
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

Given a signal $y(t)$ of a played piano key, how can we compute the pitch, and how can we recreate that sound?
Spectral analysis and synthesis give us some answers.
By *transforming* the representation of a signal, we can catapult ourselves from the space of amplitude over time into the space of intensity over frequencies.

````{admonition} Example
:name: def-fourier-simplest-example
:class: example
Take the example of the simplest analog signal of all, a sine wave of period $1$ second and amplitude 1:

$$y(t) = \sin(2\pi \cdot t)$$

If we ignore the phase, an alternative representation would be

$$
Y(\Omega) = \begin{cases}
1, \text{ if $\Omega = 1$} \\
0, \text{ otherwise.}
\end{cases}
$$

where $\Omega$ is the frequency in Hz, meaning that if $\Omega = 1$ we are asking for the intensity of the frequency equal to one in $y(t)$.

Also in section [Additive Synthesis](sec-additive-synthesis) we use *Fourier synthesis* to construct complicated waveforms from a sum of simple sinusoids, i.e., a *Fourier series*.
For example, the (periodic) [sawtooth wave](sec-sawtooth-wave)

```{math}
    y_\text{saw}(t) = A \cdot 2 \left( f \cdot t -  \left \lfloor{ \frac{1}{2} + f \cdot t} \right \rfloor  \right),
```

can be constructed by an infinite sum

```{math}
    y_\text{saw}(t) = -\frac{2A}{\pi} \sum_{k=1}^{\infty} (-1)^k \frac{\sin(2\pi k f t)}{k}.
```
````

In mathematics, the words *transform* and *transformation* are used in a relatively loose way.
In general, a *transform* turns one mathematical object, e.g. a function, into another one by an algebraic, geometric, or functional operation.
The transforms in this chapter all follow the same recipe: multiply the signal by a suitable function, called *kernel* (from the German *Kern*, i.e., *nucleus* or *core*), and sum up (integrate) the result.
If the kernel is chosen well, a difficult problem becomes a simple one.

In 1822 *Jean-Baptiste Joseph Fourier* discovered a truly remarkable *transformation* which gives us insights into our knowledge of waveforms in general and music in particular.
He claimed that any *periodic* function, whether continuous or discontinuous, can be transformed into a series of sines.
That important work was corrected to

>almost any **periodic** function can be represented by a Fourier series that converges.

and expanded upon by others to provide the foundation for various forms of the Fourier transform used since.

I find this result still fascinating.
At this point, I have to mention that the great German mathematician *Carl Friedrich Gauß* already discovered this connection in 1805 and, what is even more remarkable, he formulated something quite similar to the **fast Fourier transform (FFT)**!
His breakthrough was not widely adopted because it only appeared after his death in *volume three of his collected works* which was written with non-standard notation in a 19th-century version of Latin. 

Especially since the re-discovery of the *fast Fourier transform (FFT)* in 1965 by *Cooley* and *Tukey* to detect underground tests of atomic bombs, the Fourier synthesis is a widespread technique performed in all areas of signal processing.
There are so many applications of the FFT, from solving differential equations to radar and sonar, studying crystal structures, WiFi, and 5G.
It is no surprise that the mathematician *Gilbert Strang* called the FFT

>the most important numerical algorithm of our lifetime. -- Gilbert Strang

But why is that?
Well, it is all about computation speed!
The *FFT* reduces the time complexity of the *[discrete Fourier transformation (DFT)](def-discrete-fourier-transform)* from $\mathcal{O}(n^2)$ to $\mathcal{O}(n\log(n))$ which makes the computation of the *DFT* fast thus applicable for many areas and purposes.

(sec-freq-spectrum)=
## Frequency Spectrum

Before we discuss the mathematical basis, let's have a look at the *frequency spectrum* of an audio recording so that we can picture what we want to compute.
First let us use an audio recording of a physical piano.
The note played is A0 = 27.5 Hz.

```{code-cell} python3
:tags: [remove-input]
# Sound of a piano
audio_path = '../../../sounds/Piano.ff.A0.wav'
ipd.Audio(audio_path)
```

We can display the waveform of the signal

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 700px
  figure:
    caption: Waveform, i.e., the audio signal in the time domain.
    name: waveform-time
---
signal, sr = librosa.load(audio_path)
plt.figure(figsize=(10,5))
librosa.display.waveshow(signal, sr=sr, alpha = 0.5)
plt.show()
```

as well as its frequency spectrum.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 700px
  figure:
    caption: Fourier coefficients, i.e., the audio signal in the frequency domain.
    name: waveform-frequency
---
ft = sp.fft.fft(signal)
magnitude = np.absolute(ft)
frequency = np.linspace(0, sr, len(magnitude), endpoint=False)

plt.figure(figsize=(10,5))
plt.plot(frequency[:10000], magnitude[:10000]/len(magnitude)*2)
plt.xticks(np.array([1,2,3,4,5,6,7,8,9,10,11,12]) * 220)
plt.xlim(0, 1600)
plt.xlabel('Frequency (Hz)')
plt.ylabel('Magnitude')
plt.show()
```

The spectrum is computed by the [discrete Fourier transform](sec-dft).
As you can see, the fundamental itself is hardly visible, most of the energy is spread over the partials above it, and the signal consists of a lot of slightly *inharmonic* content.
The piano might also be out of tune.

Let us look at a second synthetic example:

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/sine-waves.wav'
ipd.Audio(audio_path)
```

The sound was generated by the following code.

```isc
({
    var sig = SinOsc.ar(440 * [1,2,3,4,5]) * [0.5, 0.2, 0.2, 0.1, 0.1];
    sig = Mix(sig);
    [sig, sig];
}.play;)
```

We can display the wave form of the signal (here I only plot a very short time period)

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 700px
  figure:
    caption: Synthetic waveform, i.e., the audio signal in the time domain.
    name: synthetic-waveform-time
---
signal, sr = librosa.load(audio_path)
plt.figure(figsize=(10,5))
librosa.display.waveshow(signal, sr=sr, alpha = 0.5)
plt.xlim(0, 0.04)
plt.show()
```

as well as the frequency spectrum

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 700px
  figure:
    caption: Synthetic Fourier coefficients, i.e., the audio signal in the frequency domain.
    name: synthetic-waveform-frequency
---
ft = sp.fft.fft(signal)
magnitude = np.absolute(ft)
frequency = np.linspace(0, sr, len(magnitude), endpoint=False)

plt.figure(figsize=(10,5))
plt.plot(frequency[:2000], magnitude[:2000]/len(magnitude)*2)
plt.xticks(np.array([1,2,3,4,5,6,7,8,9,10,11,12]) * 220)
plt.xlabel('Frequency (Hz)')
plt.ylabel('Magnitude')
plt.show()
```

In the synthetic case, we get exactly what we expected, i.e., 5 peaks, four *harmonic overtones*, and one fundamental at 440 Hz.

(sec-similarity-of-functions)=
## Similarity of Periodic Functions

First we have to clarify that 

1. Any periodic function $y(t)$ has to have a fundamental frequency with period $T$. It is the period after which it repeats, i.e. $y(t) = y(t + Tn)$, with $n \in \mathbb{N}$.
2. From this it follows that $\int_0^{Tn} y(t) dt = n\int_0^{T} y(t) dt$ with $n \in \mathbb{N}$.

Let us start from the assumption that the *[Fourier theorem](theorem-fourier-synthesis)* is correct (which it is).
So we assume that we can build any periodic vibration/signal using a combination of sinusoids whose frequencies are integer multiples of a fundamental frequency.
Our job is to find the correct **amplitudes** and **phases** of these sinusoids.
Let's ignore the phase for a moment.
For now we assume that all phases are zero.

The question that we have to answer is: how much of a specific sinusoid is in $y(t)$.
If the answer is *a lot*, then the amplitude of the respective sinusoid should be large.
Therefore, measuring how **similar** a sinusoid is to $y(t)$ seems to be a good starting point.

How can we measure the similarity of two functions?
We multiply them and integrate the product over one period.
Wherever both functions have the same sign, the product is positive; wherever they have different signs, it is negative.
If they mostly agree, the integral is a large positive number.
If agreement and disagreement balance each other out, the integral is zero.

If we compute this number for every possible displacement of one function relative to the other, we get the so-called *cross-correlation*, also known as *sliding dot product* or *sliding inner product*.
We will need this idea later to find the phases.

In the following plot we can see this intuition at play.
The integral of $\sin(2\pi t)^2$ over one second gives us $0.5$, i.e., there is a lot of $\sin(2\pi t)$ in $\sin(2\pi t)$.
We also get a positive value for the integral of $\sin(2\pi t)$ multiplied with the [sawtooth wave](sec-sawtooth-wave).
The integrals of the other products over the plotted range are zero.

```isc
( // generate the y(t) * sin(2*pi*u)
{[
    SinOsc.ar(1) * SinOsc.ar(1), 
    LFSaw.ar(1) * SinOsc.ar(1),
    SinOsc.ar(1) * SinOsc.ar(1,0.5*pi),
    LFTri.ar(0.5)*(-1)*SinOsc.ar(1)
]}.plot(1)
)
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: sine-product
---
N = 10000
x = np.linspace(-1, 1, N)
y = lambda x: np.sin(x)*np.sin(x)

fig, ax = plt.subplots(2,2,figsize=(20,10))

# sin, sin^2
ax[0,0].set_xticks(np.arange(-1, 1+0.01, 0.5))
ax[0,0].set_xticklabels([])
ax[0,0].plot(x, np.sin(2*np.pi*x), label=r'$\sin(2\pi t)$')
ax[0,0].fill_between(x, np.sin(2*np.pi*x)*np.sin(2*np.pi*x), label=r'$\sin(2\pi t)^2$', alpha=0.5)
ax[0,0].legend()

ax[0,1].set_xticks(np.arange(-1, 1+0.01, 0.5))
ax[0,1].set_xticklabels([])
saw = lambda x: 2 * (x - np.floor(1/2 + x))
ax[0,1].plot(x, saw(x), label=r'$y_{saw}(t)$')
ax[0,1].fill_between(x, np.sin(2*np.pi*x)*saw(x), label=r'$y_{saw}(t) \cdot \sin(2\pi t)$', alpha=0.5)
ax[0,1].legend()

ax[1,0].set_xticks(np.arange(-1, 1+0.01, 0.5))
ax[1,0].set_xticklabels([r'$-1$', r'$-0.5$', r'$0$', r'$0.5$', r'$1$'])
ax[1,0].plot(x, np.cos(2*np.pi*x), label=r'$\cos(2\pi t)$')
ax[1,0].fill_between(x, np.sin(2*np.pi*x)*np.cos(2*np.pi*x), label=r'$\cos(2\pi t) \cdot \sin(2\pi t)$', alpha=0.5)
ax[1,0].legend()

ax[1,1].set_xticks(np.arange(-1, 1+0.01, 0.5))
ax[1,1].set_xticklabels([r'$-1$', r'$-0.5$', r'$0$', r'$0.5$', r'$1$'])
saw = lambda x: np.abs(x)
ax[1,1].plot(x, saw(x), label=r'$|x|$')
ax[1,1].fill_between(x, np.sin(2*np.pi*x)*saw(x), label=r'$|x| \cdot \sin(2\pi t)$', alpha=0.5)
ax[1,1].legend()
txt = fig.suptitle(r'Product $y(t) \cdot \sin(2\pi t)$ for different $y(t)$.')
```

Let's have a look at the sum of the first terms of a [sawtooth wave](sec-sawtooth-wave).
To keep the formula simple, I use a sawtooth that falls instead of rises, so there are no alternating signs:

$$y(t) = \sum_{k=1}^8 \frac{1}{k}\sin(2\pi \cdot k \cdot t).$$

For shorthand let us also define the product with a sine wave of a certain frequency of $n \in \mathbb{N}$ Hz:

$$g_n(t) = y(t) \cdot \sin(2\pi \cdot n \cdot t).$$

```isc
({
    var sines = Array.fill(8, {arg i; 1/(i+1) * SinOsc.ar(i+1);});
    var y = Mix(sines);
    [y]++Array.fill(8, {arg i; y*SinOsc.ar(i+1)});
}.plot(1)
)
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: sine-product-integral
---
N = 100000
n = 8
def sawtooth_ap(t, n):
    result = 0
    for k in range(1, n+1, 1):
        result += np.sin(TWO_PI * k * t) / k
    return result
        
t = np.linspace(0, 1, N)
amp = sawtooth_ap(t, n)
k = int((n+1)**0.5)
fig, ax = plt.subplots(k,k,figsize=(30,15))
ax[0,0].plot(t, amp)

index = 0
for i in range(k):
    for j in range(k):
        if i < k-1:
            ax[i,j].set_xticklabels([])
        if i != 0 or j != 0:
            index += 1
            ax[i,j].plot(t, np.sin(TWO_PI * index * t))
            y=amp*np.sin(TWO_PI * index * t)
            ax[i,j].fill_between(t, y, alpha=0.5)
            ax[i,j].fill_between(t, cumtrapz(y=y, x=t, initial=0), alpha = 0.5)
txt = fig.suptitle(r'Multiplying functions: $y(t)$ in the upper left corner. In blue $\sin(2\pi \cdot f \cdot t)$, in blue (filled) the product $g_f(t)$ and in orange (filled) the integral $\int_{0}^t g_f(t) dt$.')
```

We get

$$\int_0^1 g_1(t)dt = \frac{1}{2}, \int_0^1 g_2(t)dt = \frac{1}{4}, \int_0^1 g_3(t)dt = \frac{1}{6}, \int_0^1 g_4(t)dt = \frac{1}{8}, \ldots$$

In general, for $n = 1, \ldots, 8$, we get

```{math}
    \int_0^1 g_n(t)dt = \frac{1}{2n}.
```

Why is that? Well because $\forall n \in \mathbb{N}:$

$$\int_0^1 \sin(2\pi \cdot n \cdot t)^2 dt = \frac{1}{2}$$

thus

$$\int_0^1 \frac{1}{n}\sin(2\pi \cdot n \cdot t)^2 dt = \frac{1}{n} \int_0^1 \sin(2\pi \cdot n \cdot t)^2 dt = \frac{1}{2n}$$

holds **and** 

```{math}
:label: eq:perp:sines
\begin{split}
\forall n, m \in \mathbb{N}, n \neq m: 
\int_0^1 \sin(2\pi \cdot n \cdot t) \cdot \sin(2\pi \cdot m \cdot t) dt = 0
\end{split}
```

holds.
Finally, using Eq. {eq}`eq:perp:sines` and the rule of integration for addition, we can conclude that

$$\int_0^1 g_n(t) dt = \frac{1}{n}\int_0^1 \sin(2\pi \cdot n \cdot t)^2 dt = \frac{1}{2n}$$

holds because all terms integrate to zero except for the one with the same frequency $n$.
So multiplying by a sine wave and integrating works like a filter: it picks exactly **one** sine wave out of the sum and tells us its amplitude (divided by 2)!

```{admonition} Perpendicular Functions
:name: theorem-perp-sine
:class: theorem

For all frequencies $n, m \in \mathbb{N}$ with $n \neq m$ 

$$\int_0^1 \sin(2\pi n \cdot t) \cdot \sin(2\pi m \cdot t ) dt = 0$$

holds. We say that $\sin(2\pi n \cdot t)$ is *perpendicular* to $\sin(2\pi m \cdot t)$.
```

```isc
({ // generate sin(2*pi*i*x) * sin(2*pi*j*x)
    var sines = Array.fill(3, {arg i; 1/(i+1) * SinOsc.ar(i+1);});
    var y = Mix(sines);
    var indices = Array.fill2D(3, 3, {arg row, col; [row,col];}).flatten;
    indices.collect({arg index; var i = index[0], j = index[1];
        SinOsc.ar(i+1)*SinOsc.ar(j+1)
    });
}.plot(1)
)
```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: function-similarities
---
N = 100000
n = 8
        
t = np.linspace(0, 1, N)
k = int((n+1)**0.5)
fig, ax = plt.subplots(k,k,figsize=(20,10))

index = 0
for i in range(1,k+1):
    for j in range(1,k+1):
        index += 1
        alpha = 0
        beta = 0
        ax[i-1,j-1].plot(t, np.sin(TWO_PI * (i * t - alpha)), label=f'$n={{{i}}}$', linestyle='--')
        ax[i-1,j-1].plot(t, np.sin(TWO_PI * (j * t - beta)), label=f'$m={{{j}}}$', linestyle='--')
        ax[i-1,j-1].fill_between(t, np.sin(TWO_PI * (j * t - beta)) * np.sin(TWO_PI * (i * t - alpha)), alpha=0.5)
        if i < k:
            ax[i-1,j-1].set_xticklabels([])
        ax[i-1,j-1].set_title(f'$n={{{i}}}, m={{{j}}}$')
txt = fig.suptitle(r'$\sin(2\pi n \cdot t )$ in blue, $\sin(2\pi m \cdot t)$ in orange and their product in blue (filled). The integral of the filled area is zero except for $n=m$ where it is $1/2$.')
```

We say that these functions are **perpendicular** to each other because their scalar product (the integral of their product) is zero!

Following up on this, the similarity measure of two functions is similar to the similarity of two vectors.
One way to compare two vectors $\mathbf{a} = (a_1, \ldots, a_n)$ and $\mathbf{b} = (b_1, \ldots, b_n)$ is to compute their *inner product*.
If two vectors $\mathbf{a}, \mathbf{b}$ are perpendicular, i.e., if they have nothing in common, their *inner product* 

$$\langle \mathbf{a}, \mathbf{b} \rangle := \sum\limits_{i=1}^n a_i \cdot b_i$$

is zero.
For vectors of a given length, the inner product is largest if they point in the same direction.
We can define the inner product of two periodic functions $h$ and $g$ in a similar fashion.
The sum changes to an integral over one period.

````{admonition} Inner Product of two Functions
:name: def-scalar-product
:class: definition

Let $h: \mathbb{R} \rightarrow \mathbb{R}$ and $g: \mathbb{R} \rightarrow \mathbb{R}$ be two $T$-periodic functions, then 

```{math}
:label: eq:inner:product
    \langle h,g \rangle := \int_0^T h(t)g(t) dt
```

is the inner product of $h$ and $g$.
It is a measure of the similarity of $h$ and $g$.
For complex-valued functions, $g(t)$ is replaced by its [conjugate](def-complex-conjugate) $\overline{g(t)}$.
````

None of these steps depends on the sawtooth wave.
They work for any sum of sine waves with integer frequencies, no matter what their amplitudes are; if a frequency is missing, the integral is zero.
However, two questions are still open: what if the sine waves are shifted, i.e., have different phases, and what if the period of the signal is not one second?

## Fourier Synthesis

But let us start from the beginning, i.e., from the *Fourier series*.
The process of constructing a periodic function by a *Fourier series* is called *Fourier synthesis*.

````{admonition} Fourier Series (FS)
:name: def-fourier-series
:class: definition
A *Fourier series* is a sum that represents a *periodic function* as a sum of *sine* and *cosine* waves.
The frequency of each wave in the sum is an integer multiple of the periodic function's fundamental frequency.
The *Fourier series* in amplitude-phase form $y_N(t)$ of a periodic function $y(t)$ is defined by

```{math}
:label: eq:fourier:series
y_N(t) = \frac{A_0}{2} + \sum\limits_{n=1}^N A_n \cdot \cos\left(\frac{2\pi \cdot n}{T}t - \phi_n\right)
```

where $N$ is potentially equal to infinity. 
$T = \frac{1}{f_0}$ is the period of $y(t)$, $A_n$ is the $n$-th harmonic's *amplitude* and $\phi_n$ is its *phase (shift)*.
$A_0/2$ is the direct current (DC) component/bias, with 

$$A_0 = \frac{2}{T} \int_0^T y(t) dt,$$

that is, $A_0/2$ is the mean of $y(t)$.
$f_0$ is the *fundamental frequency* of the signal.
````

Except for pathological functions, any periodic function can be represented by a *Fourier series (FS)* that converges.
Convergence of *Fourier series* means that as more and more harmonics from the series are summed, each successive partial *Fourier series sum* will better approximate the function, and will equal the function with a potentially infinite number of harmonics.
There is one exception: where the function jumps, like the sawtooth wave, the series converges to the midpoint of the jump, and each partial sum overshoots a little bit right before and after it (this is called the *Gibbs phenomenon*).

Still, we did not prove completeness, that is, that we really can represent **all** periodic functions in this way.
For that one has to prove that our orthogonal functions are in fact a *complete basis* for $L^2([0,T])$, meaning that if a function $h$ is orthogonal to all our basis, it follows that $h = 0$ (in $L^2$)!
We will not prove this because it is not important for our application but it is true.
If you want to have a look you can find a proof [here](https://ocw.mit.edu/courses/es-1803-differential-equations-spring-2024/mites_1803_s24_fourier_complete.pdf).
I hope I could provide you with a good intuition.

```{admonition} Fourier Theorem
:name: theorem-fourier-synthesis
:class: theorem
Except for pathological functions, any periodic vibration/signal, no matter how complicated it seems, can be built up from sinusoids whose frequencies are integer multiples of a fundamental frequency, by choosing the proper amplitudes and phases.
```

Note that non-periodic functions can be handled using an extension of the *Fourier series* called the *Fourier transform* which treats non-periodic functions as periodic with infinite period.
This transform thus can generate frequency domain representations of non-periodic functions as well as periodic functions, allowing a waveform to be converted between its time domain representation and its frequency domain representation.

Next we want to put things together and compute all frequency intensities and phases assuming the *[Fourier theorem](theorem-fourier-synthesis)* is correct, i.e. we assume we can synthesize any periodic function using the [definition above](def-fourier-series).

## Fourier Analysis

Until now, we assumed that all *phase shifts* are zero and that the period of the fundamental $T$ is $1$.
Then we concluded that if we compute the integral of the signal $y(t)$---a sawtooth wave---multiplied by a sine wave of frequency $n \in \mathbb{N}$ and the same phase, we get:

1. some positive number $A_n/2$ (similarity), where $A_n$ is the amplitude of the frequency $n$ in the signal,
2. or zero, in which case $y(t)$ is perpendicular to the sine wave (non-similarity).

For an arbitrary period $T$, we integrate over $T$ instead of $1$, and the first result becomes $A_n \cdot T/2$.
Therefore, we multiply the integral by $2/T$ to get $A_n$.

To find the correct *phase* $\phi_n$, we use a simple idea: we shift the sinusoid until it is as similar as possible to the signal.
In other words, we turn the problem of similarity into an optimization problem.
Let's say $y(t)$ is our analog signal (it's no longer a sawtooth wave but some arbitrary periodic signal).
And let us reconsider the *[Fourier series](def-fourier-series)*:

```{math}
y_N(t) = \frac{A_0}{2} + \sum\limits_{n=1}^N A_n \cdot \cos\left(\frac{2\pi \cdot n}{T}t - \phi_n\right).
```

We take a single sinusoid of the sum (with amplitude 1 and an unknown phase $\phi$), multiply it by our signal $y(t)$, integrate over one period, and multiply by $2/T$:

$$Y_n(\phi) = \frac{2}{T}\int_T y(t) \cdot \cos\left(\frac{2\pi \cdot n}{T}t - \phi\right) dt, \quad \phi \in [0;2\pi].$$

$Y_n(\phi)$ tells us how similar the signal is to the sinusoid shifted by $\phi$.
The **amplitude** $A_n$ is the maximum of this function

$$A_n = \max\limits_{\phi \in [0;2\pi]} Y_n(\phi)$$

and the **phase shift** $\phi_n$ is the $\phi$ for which the maximum is reached:

$$\phi_n = \arg\max\limits_{\phi \in [0;2\pi]} Y_n(\phi).$$

If the frequency $n/T$ is not part of the signal, $Y_n(\phi)$ is zero for all $\phi$ and thus $A_n = 0$.

Luckily, we do not have to try out all possible shifts.
Any shifted cosine can be written as a mix of an unshifted cosine and an unshifted sine, that is,

$$\cos\left(\frac{2\pi \cdot n}{T}t - \phi_n\right) \equiv \cos(\phi_n) \cdot \cos\left(\frac{2\pi \cdot n}{T}t \right) + \sin(\phi_n) \cdot \sin\left(\frac{2\pi \cdot n}{T}t \right)$$

Therefore, we can simplify $Y_n(\phi)$:

\begin{equation*}
\begin{split}
Y_n(\phi) &= \frac{2}{T}\int_T y(t) \cdot \cos\left(\frac{2\pi \cdot n}{T}t - \phi\right) dt\\
&= \cos(\phi) \cdot \underbrace{\frac{2}{T}\int_T y(t) \cdot \cos\left(\frac{2\pi \cdot n}{T}t \right)dt}_{a_n} + \sin(\phi) \cdot \underbrace{\frac{2}{T}\int_T y(t) \cdot \sin\left(\frac{2\pi \cdot n}{T}t \right)dt}_{b_n}\\
&= \cos(\phi) \cdot a_n + \sin(\phi) \cdot b_n.
\end{split}
\end{equation*}

So two integrals, $a_n$ and $b_n$, are enough to know $Y_n(\phi)$ for every $\phi$.

The derivative of $Y_n(\phi)$ is zero at the **phase** of maximum correlation.
Therefore,

$$Y'_n(\phi_n) = -\sin(\phi_n) \cdot a_n + \cos(\phi_n) \cdot b_n = 0 \Rightarrow \tan(\phi_n) = \frac{b_n}{a_n}$$

holds.
The tangent has the same value at the maximum and at the minimum, so to get the maximum we have to consider the signs of $a_n$ and $b_n$, i.e.,

$$\phi_n = \text{arctan2}(b_n, a_n).$$

The value at the maximum is:

$$A_n = Y_n(\phi_n) = \cos(\phi_n) a_n + \sin(\phi_n) b_n = \sqrt{a_n^2 + b_n^2}.$$

In other words, $a_n$ and $b_n$ are the *Cartesian coordinates* of a vector with *polar coordinates* $A_n$ and $\phi_n$.
That is quite remarkable.
Furthermore, we can write the Fourier series replacing Eq. {eq}`eq:fourier:series` using $a_n$ and $b_n$ instead of $A_n$:

```{math}
:label: eq:fourier:series:alternative
y_N(t) = \frac{a_0}{2} + \sum\limits_{n=1}^N \left[ a_n \cos\left( \frac{2\pi \cdot n}{T}t \right) + b_n \sin\left( \frac{2\pi \cdot n}{T}t \right) \right]
```

where $a_0 = A_0$. In this formula, the phase $\phi$ is encoded in the interplay between sine and cosine.

Recalling [complex numbers](sec-complex-numbers), remember that

$$\cos(\alpha) = \frac{e^{i\alpha} + e^{-i\alpha}}{2}$$

and 

$$\sin(\alpha) = \frac{e^{i\alpha} - e^{-i\alpha}}{2i}$$

holds.
Therefore, we can write the Fourier series of a function in *complex form* by adapting Eq. {eq}`eq:fourier:series:alternative`:

$$
y_N(t) &= \frac{a_0}{2} + \sum\limits_{n=1}^N \left[ a_n \cos\left( \frac{2\pi \cdot n}{T}t \right) + b_n \sin\left( \frac{2\pi \cdot n}{T}t \right) \right]\\
&= \frac{a_0}{2} + \sum\limits_{n=1}^N \left[ a_n \frac{e^{i 2\pi n t / T} + e^{-i 2\pi n t / T}}{2} + b_n \frac{e^{i 2\pi n t / T} - e^{-i 2\pi n t / T}}{2i} \right]\\
&= \frac{a_0}{2} + \sum\limits_{n=1}^N \frac{a_n - ib_n}{2} e^{i 2\pi n t / T} + \sum\limits_{n=1}^N \frac{a_n + ib_n}{2} e^{-i 2\pi n t / T}\\
&= \sum\limits_{n=-N}^N c_n e^{i2\pi n t / T}
$$

Here we have used the following notations:

$$c_0 = \frac{a_0}{2}, \ c_n = \frac{a_n - ib_n}{2}, \ c_{-n} = \frac{a_n + ib_n}{2}.$$

We finally arrive at the *Fourier series in its exponential form*.
Each real sinusoid is now represented by **two** complex ones that rotate in opposite directions, one with the positive frequency $n/T$ and one with the negative frequency $-n/T$.
Their imaginary parts cancel each other out, and each of them carries half of the amplitude.

````{admonition} Fourier Series (FS) in its Exponential Form
:name: def-fourier-series-exp
:class: definition

The *Fourier series* in *exponential form* $y_N: \mathbb{R} \rightarrow \mathbb{C}$ of a periodic function $y: \mathbb{R} \rightarrow \mathbb{C}$ is defined by

$$y_N(t) = \sum\limits_{n = -N}^N c_n \cdot e^{i2\pi n t / T}$$

where $N$ is potentially infinite, $T$ is the period of $y(t)$ and

$$c_n = \frac{1}{T} \int_T y(t) \cdot e^{-i2\pi n t / T}dt.$$

If $y(t)$ is **real-valued**, the coefficients are related to the amplitudes $A_n$ and phases $\phi_n$ of the *[Fourier series](def-fourier-series)* by

$$
c_n = \begin{cases} 
\frac{A_0}{2} = \frac{a_0}{2}, & \text{ if } n = 0\\
\frac{A_n}{2}e^{-i \phi_n} = \frac{1}{2} (a_n - i b_n), & \text{ if } n > 0\\
\overline{c_{|n|}}, & \text{ if } n < 0.
\end{cases}
$$

This form generalizes to **complex-valued functions**.
````

In this form, **amplitude** and **phase** are represented by one complex number, the [phasor](def-phasor) $c_n = \frac{A_n}{2} e^{-i \phi_n}$.
To read off the values of a real signal, we compute for $n > 0$

$$A_n = 2 |c_n| \quad \text{ and } \quad \phi_n = -\angle c_n.$$

The minus sign is only a matter of convention: in the Fourier series I wrote $\cos(\ldots - \phi_n)$, i.e., a positive $\phi_n$ *delays* the sinusoid, while a phasor $r e^{i\phi}$ stands for $r \cos(\ldots + \phi)$.

We can regard the coefficients as a function $Y : \mathbb{Z} \rightarrow \mathbb{C}$ with

\begin{equation}
Y(n) = c_n
\end{equation}

that returns the phasor for the **frequency** $n \cdot f_0$, where $f_0 = 1/T$ is the fundamental frequency.
This function is the *spectrum* of the **periodic** signal $y(t)$.
It contains the same information as $y(t)$, just seen from the perspective of frequency instead of time.
