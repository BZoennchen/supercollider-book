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

sns.set_theme('talk')
sns.set_style("whitegrid")
```

(sec-lti-filters)=
# LTI Filters

In the following I will discuss a special kind of filters, that is, *linear time-invariant filters*, because almost all filters you will encounter in [SuperCollider](https://supercollider.github.io/) are based on this type of filters.
It is recommended that you read the sections [$z$-Transform](sec-z-transform) and [Poles and Zeros](sec-poles-zeros) before continuing or that you go back and forth to understand the concept of a $z$-transform.

## What is a Filter?

A digital filter refers to any electronic or digital system that enhances or reduces frequencies within a signal.
Broadly speaking, any medium that a signal traverses, regardless of its form, can be considered a filter.
However, an entity is typically not deemed a filter unless it has the ability to alter the signal in some manner.

For instance, while speaker wire is not classified as a filter, the speaker itself is, regrettably.
The production of different vowel sounds in speech mainly involves altering the shape of the oral cavity, which modifies the resonances and consequently the filtering characteristics of the vocal tract. Devices such as reverberators, echo units, phase shifters, and speaker crossover networks serve as examples of beneficial filters, whereas the uneven amplification of certain frequencies in a space with poor acoustics illustrates unwanted filtering.

A digital filter operates on digital signals specifically. It involves a computational process that converts one numerical sequence, $x[\cdot]$, into another, $y[\cdot]$.
Digital filters are capable of replicating the functions of physical filters with a high degree of accuracy.
Therefore, a digital filter represents a method for transitioning between digital signals.
It can manifest as a 

+ theoretical equation, 
+ a loop within computer software, 
+ or a series of interconnected integrated circuit chips.

## Why Learn About Filters?

Computer musicians frequently incorporate digital filters into each piece of music they produce. For instance, achieving a rich, resonant sound from a computer is challenging without the use of digital reverberation.
However, the potential of digital filters extends far beyond just reverberation.
They can precisely tailor the sound spectrum to specific needs.

Despite this, only a handful of musicians are equipped to create the filters they require, even when they have a clear vision of the desired spectral alteration and this book aims to support sound designers by providing an overview of the most important filters implemented in [SuperCollider](https://supercollider.github.io/).

Numerous software options exist for creating digital filters, suggesting that only basic programming skills might be necessary to utilize digital filters effectively.
While this may hold true for straightforward tasks, a deeper understanding of how digital filters operate is beneficial at all stages of using such software.

Additionally, to adapt or customize a program, one must first thoroughly comprehend its workings.
Even for standard uses, proficiently applying a filter design program demands knowledge of its design parameters, which is grounded in an understanding of filter theory.
Importantly, for composers crafting their own sounds, mastering filter theory opens up a wide array of creative filtering possibilities that can significantly impact sound quality.
From my own hands-on experience, a deep grasp of filter theory has been an invaluable asset in designing musical instruments.
Often, the need arises for a simple yet unique filter, different from the conventional designs readily available through existing software.

(sec-ideal-filter)=
## An Impossible Filter

If we aim to entirely filter out all high frequencies above a cutoff frequency $f_c$, without affecting the low frequencies $(f \leq f_c)$, our ideal *brick wall filter* would exhibit an *amplitude (frequency) response* resembling the plot shown below.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-brick-wall-filter
    caption: Amplitude response (gain versus frequency) specification for the ideal lowpass filter.
---

f_s = 3
f_c = 2
t = np.linspace(0, f_s, 1000)
gain = lambda x: 1 if x <= f_c else 0
y = [gain(val) for val in t]

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, y, label=r'$y(t)$')
ax.set_xticks([0, f_c, f_s])
ax.set_xticklabels([r'$0$', r'$f_c$', r'$f_s/2$'])
ax.set_yticks([0, 0.5, 1, 1.5])
ax.set_xlabel('Frequency $f$');
ax.set_ylabel(r'Gain $G(f)$');
```

Such an *ideal filter* is the simplest theoretical *lowpass filter*.
The gain is 1 in the *passband*, which spans frequencies from 0 Hz to the *cutoff frequency* $f_c$ Hz, and its gain is 0 in the *stopband* (all frequencies above $f_c$).
Such a perfect lowpass filter has the magnitude response

$$H(e^{i\omega}) = \begin{cases} 1, & |\omega| \leq \omega_c \\ 0, & |\omega| > \omega_c \end{cases}$$

such that it passes all frequencies below cutoff $\omega_c$ and completely blocks all frequencies above the cutoff.
The transition is **infinitely sharp**!
In practice this is impossible because the [impulse response](sec-impulse-response) of such a filter is infinitely long in both directions, i.e., the filter would have to react before the input occurs (but we cannot look into the future).

## A Very Simple Filter

Another simple (and by no means ideal) lowpass filter that we can define by a simple formula is given by the difference equation:

```{math}
:label: eq:simple:filter
y[n] = x[n] + x[n-1]
```

where $x[n]$ is the filter input amplitude at time (or sample) $n$, and $y[n]$ is the output amplitude at time $n$.
We can also draw a *signal flow graph* for this little filter:

```{figure} ../../../figs/sounddesign/math/sfg-simple-filter.png
---
width: 400px
name: fig-sfg-simple-filter
---
Signal flow graph of the difference equation filter.
```

The $z^{-1}$ symbol means a *delay* of one sample, since a delay by one sample is a multiplication by $z^{-1}$ in the [$z$-domain](sec-z-transform).

It is important when working with spectra to be able to convert time from sample-numbers to seconds.
Thus, a more physical way of writing equation Eq. {eq}`eq:simple:filter` is given by

$$y[n T] = x[n T] + x[(n-1) T] \quad n = 0, 1, 2, \ldots,$$

where $T = 1/f_s$ is the sampling interval in seconds.
It is convenient in digital signal processing to omit $T$, i.e. set $T = 1$, but anytime you see $n$ you can translate to seconds by thinking $nT$.

We can easily define such a filter in ``sclang``:

```isc
(
var simpleFilter = { |in, xm1=0|
  var out = Array.newClear(in.size);
  out[0] = in[0] + xm1;
  for(1, in.size-1, { |n|
    out[n] = in[n] + in[n-1];
  });
  out
};

x = [1,2,3,4,5,6];

// [ 1, 3, 5, 7, 9, 11 ]
y = simpleFilter.(x);
)
```

The variable ``xm1`` ("x minus 1") holds the last input sample before the current block. It is the filter's *state*, i.e., its memory.
This filter is characterized as a *first-order filter* due to it having a single sample of state. 
It is essential to preserve the state of the filter after processing each segment of a signal. 
Therefore, the last input sample of block $m$ has to be passed as ``xm1`` for processing the subsequent block $m+1$.

You might suspect that since Eq. {eq}`eq:simple:filter` is the simplest possible low-pass filter, it is also somehow the worst possible low-pass filter.
How bad is it? 
In what sense is it bad? 
How do we even know it is a low-pass at all? 
The answers to these and related questions will become apparent when we find the *[frequency response](sec-frequency-response)* of this filter.

In any case, we could use an input sinusoid and compute the resulting output signal.
Let 

$$x[n] = A_1 \sin(2 \pi f n T + \phi_1).$$

If we apply Eq. {eq}`eq:simple:filter`, we get

$$y[n] = A_1 \sin(2 \pi f n T + \phi_1) + A_1 \sin(2 \pi f (n-1) T + \phi_1).$$

Let us use $A_1 = 1$ and $f = f_s/4 = 1/(4T)$ and $\phi_1 = 0$.
Then the output sinusoid is given by

$$y[n] = A_2 \sin(2 \pi f n T + \phi_2)$$

with $A_2 \approx 1.414$, $f = f_s / 4$, and phase $\phi_2 = -\pi / 4$.
This tells us how one specific frequency is influenced by the filter.
The *gain* for this frequency is $A_2 / A_1 \approx 1.414$, i.e., $\sqrt{2}$.

```{admonition} Gain of a Single Frequency of an LTI Filter
:name: def-gain-lti-theorem
:class: theorem

If the input to an [LTI filter](def-linear-time-invariant) is a complex sinusoid $x[n] = A \cdot e^{i 2\pi f n T}$, the output is the same sinusoid multiplied by a complex constant, i.e., $y[n] = B \cdot e^{i 2 \pi f n T}$ with $B \in \mathbb{C}$.
The magnitude 

$$\left|\frac{B}{A}\right|$$

is the *gain* of the filter for the frequency $f$ and the angle $\angle (B/A)$ is its *phase shift*.

```

In other words, an LTI filter can change the amplitude and the phase of a sinusoid, but never its frequency, and it never adds new frequencies.

What we desire is a formula that gives us the amplitude response and the phase response for all frequencies, that is, the [frequency response](sec-frequency-response) $H(e^{i \omega T})$ of the filter.
For filters in general, this is a hard problem but for *[linear time-invariant filters](def-linear-time-invariant)* we know how to compute it.

## A Special Type of Filters

*Linear filters* process time-varying input signals to produce output signals, subject to the constraint of *linearity*.
In most cases these linear filters are also *time invariant* (or *shift invariant*) in which case they can be analyzed exactly using [LTI](def-linear-time-invariant) (linear time-invariant) system theory.

```{admonition} Linear Time-invariant Filters (LTI)
:name: def-linear-time-invariant
:class: definition

Let $x[n]$ be the input signal and $y[n]$ be the output signal of a filter.
Then a filter is *linear time-invariant* if the following two conditions hold:

1. **Linearity**: the input $a \cdot x[n]$ gives the output $a \cdot y[n]$, and the input $x_1[n] + x_2[n]$ gives the output $y_1[n] + y_2[n]$ (superposition principle).
2. **Time invariance**: the delayed input $x[n-k]$ gives the equally delayed output $y[n-k]$. The filter's effect does not change over time.

```

For example, if we modulate the cutoff frequency of a filter, it is no longer *time-invariant*.
A distortion, e.g. ``tanh``, is not *linear*.

To analyse the behaviour of a *linear filter* one looks at two different effects.

1. The **frequency response** in the frequency domain: how do the amplitude and phase of each frequency $f$ change?
2. The **impulse response** $h[n]$ in the time domain: how does the filter react over time to a single impulse?

From here onwards we define $\omega := 2 \pi f$, i.e., $\omega$ is measured in radians per **second**.
In section [$z$-Transform](sec-z-transform), $\omega$ was the angle per **sample**.
This angle is now called $\omega T$, where $T = 1/f_s$ is the sampling interval.
So the Nyquist frequency $f_s/2$ corresponds to $\omega T = \pi$.

(sec-frequency-response)=
## Frequency Response

The frequency response of a filter tells us how it affects the amplitude and phase of a frequency of the input signal.
For LTI filters it is defined as the spectrum of the output signal divided by the spectrum of the input signal, that is,

$$H(z) = \frac{Y(z)}{X(z)} \Rightarrow Y(z) = H(z)X(z)$$

where $X(z) = \mathcal{Z}\{x[n]\}$ and $Y(z) = \mathcal{Z}\{y[n]\}$ are the *[$z$-transform](sec-z-transform)* of the input and output signals and $H(z)$ is the [*filter transfer function*](sec-trensfer-function).
If we set $z = e^{i \omega T}$ in the definition of the $z$-transform, we obtain

$$X(e^{i \omega T}) = \sum_{n=-\infty}^\infty x[n] e^{-i \omega T n}$$

which may be recognized as the definition of the bilateral discrete time Fourier transform (DTFT) when $T$ is normalized to 1.
Applying this relation to $Y(z) = H(z) X(z)$ gives 

$$Y(e^{i \omega T}) = H(e^{i \omega T}) X(e^{i \omega T}).$$

Therefore, the spectrum of the filter output is just the input spectrum times the spectrum of the [impulse response](def-impulse-response).

```{admonition} Frequency Response of an LTI Filter 
:name: theorem-frequency-response-1
:class: theorem

The frequency response of a linear time-invariant filter equals the transfer function $H(z)$ evaluated on the unit circle in the $z$-plane, i.e., $H(e^{i \omega T})$.
This implies that the frequency response of an LTI filter equals the discrete-time Fourier transform of the impulse response.

```

Since $e$, $i$, and $T$ are constants, the frequency response $H(e^{i \omega T})$ is only a function of radian frequency $\omega$.
Since $\omega$ is real, the frequency response may be considered a complex-valued function of a real variable.
The response at frequency $f$ Hz, for example, is $H(e^{i 2 \pi f T})$, where $T$ is the **sampling period** in seconds.

It is convenient to define a new function such as

$$H'(\omega) := H(e^{i \omega T})$$

and write $Y'(\omega) = H'(\omega) X'(\omega)$ instead of having to write $e^{i \omega T}$ all the time.
However, doing so would add a lot of new functions to an already notation-rich scenario.
Furthermore, writing $H(e^{i \omega T})$ makes the connection between the transfer function and the frequency response explicit.
We have to keep in mind that by defining the frequency response as a function of $e^{i \omega T}$, we place the frequency 'axis' on the *unit circle* in the complex $z$-plane, since $|e^{i \omega T}| = 1$.

As a result, adding multiples of the sampling frequency (times $2\pi$) to $\omega$ corresponds to traversing whole cycles around the unit circle, since

$$e^{i (\omega + k 2\pi f_s)T} = e^{i (\omega T + k 2 \pi)} = e^{i \omega T},$$

whenever $k$ is an integer.
Since every discrete-time spectrum repeats in frequency with a 'period' equal to the sampling rate, we may restrict $\omega T$ to one traversal of the unit circle.
A typical choice is 

$$-\pi \leq \omega T < \pi.$$

For convenience, $\omega T \in [-\pi, \pi]$ is often allowed.

Because every [complex number](sec-complex-numbers) $z$ can be represented as a **magnitude** $r = |z|$ and angle $\theta = \angle z$, i.e., $z = r \cdot e^{i \theta}$, the frequency response $H(e^{i \omega T})$ can be decomposed into two real-valued functions, the *amplitude response* $|H(e^{i \omega T})|$ and the *phase response* $\angle H(e^{i \omega T})$.

```{admonition} Frequency, Amplitude, and Phase Response
:name: def-frequency-response
:class: definition

The *frequency response* of a *linear time-invariant filter* can be represented in one formula:

\begin{equation}
H(e^{i \omega T}) = \underbrace{G(\omega T)}_{\text{Amplitude}} \cdot \underbrace{e^{i \mathcal{\Theta}(\omega T)}}_{\text{Phase}},
\end{equation}

where $G(\omega T) := |H(e^{i \omega T})|$ is the *amplitude (frequency) response* and $\mathcal{\Theta}(\omega T) := \angle H(e^{i \omega T})$ the *phase response* of the filter.

```


(sec-analysis-simple-filter)=
## Analysis of a Simple Filter

Let $x[n]$ be an input signal, $y[n]$ the output signal of the filter and $f_s = \frac{1}{T}$ the sample rate.
Let us start with a very *simple filter*:

\begin{equation}
y[n] = x[n] + x[n-1], \quad n = 0, 1, 2, \ldots
\end{equation}

Note that $x[n]$ is the value of the signal at the time $t = n T$.
Our *simple filter* is a [linear and time-invariant](def-linear-time-invariant) filter.
The [OneZero](https://doc.sccode.org/Classes/OneZero.html) unit generator is a flexible version of this filter.

Now we can answer the questions from above: how do we know that it is a lowpass filter, and how good or bad is it?

Our goal is to use a test signal that consists of only one frequency and then reformulate $y[n]$ such that we arrive at

\begin{equation*}
y[n] = H(e^{i \omega T}) \cdot x[n],
\end{equation*}

where $H(e^{i \omega T})$ has to be independent of $n$.

We start by using test signals, i.e., we define $x[n]$ to be a sinusoid containing **one** specific frequency $f$.
Therefore, we assume:

\begin{equation*}
x[n] = A \cdot e^{i(2\pi f n T + \phi)}.
\end{equation*}

```isc
// here we test for f = f_s / 5
(	
{
  var sig = SinOsc.ar(s.sampleRate/5);
  [sig, OneZero.ar(sig, coef: 0.5, mul: 2)]
}.plot(20/s.sampleRate); // boot the server first
)
```

Let us simplify by assuming $A = 1$, $\phi = 0$ and $\omega = 2\pi f$ thus

\begin{equation*}
x[n] = e^{i \omega n T}.
\end{equation*}

Therefore, $y[n]$ is defined by

\begin{equation*}
\begin{split}
y[n] &= e^{i \omega n T} + e^{i \omega (n-1) T}\\
&= e^{i \omega n T} + e^{i \omega n T} \cdot e^{-i \omega T}\\
&= (1 + e^{-i \omega T}) \cdot e^{i \omega n T}\\
&= (1 + e^{-i \omega T}) \cdot x[n] = H(e^{i \omega T}) \cdot x[n].
\end{split}
\end{equation*}

We get the same solution as we got using the [$z$-transform](sec-simple-filter-example).
The *gain* for this filter is

$$G(\omega T) = |(1 + e^{-i \omega T})|$$

and the phase response is

$$\mathcal{\Theta}(\omega T) = \angle \left( 1 + e^{-i \omega T} \right).$$

We can further manipulate the formula for the *gain* by the following:

\begin{equation*}
\begin{split}
1 + e^{-i \omega T} &= e^0 + e^{-i \omega T}\\
&= (e^{i\omega T / 2} + e^{-i \omega T / 2}) \cdot e^{-i \omega T / 2}
\end{split}
\end{equation*}

using 

$$\cos(\phi) = \frac{e^{i\phi} + e^{-i \phi} }{2}$$

we get

\begin{equation*}
\begin{split}
1 + e^{-i \omega T} &= 2 \cdot \cos(\omega T / 2) \cdot e^{-i \omega T / 2}
\end{split}
\end{equation*}

Thus

$$G(\omega T) = |2 \cdot \cos(\omega T / 2) \cdot e^{-i \omega T / 2}| = 2|\cos(\omega T / 2)|.$$

Because of the [Nyquist–Shannon sampling theorem](theorem-sampling), we can assume that we only look at frequencies $f$ such that $-f_s/2 \leq f \leq +f_s / 2$ holds.
Therefore, the equation simplifies to

$$2\cos(\omega T / 2)$$

for $-\pi \leq \omega T < \pi$.
The following plot shows the amplitude [frequency response](def-frequency-response) in $\omega$.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-simple-lpf
---
t = np.linspace(-np.pi, np.pi, 1000)
gain = lambda x: 2 * np.cos(x/2)

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, gain(t), label=r'$y(t)$')
ax.set_xticks([-np.pi, 0, np.pi])
ax.set_xticklabels([r'$-\pi$ $(-f_s/2)$', r'0', r'$+\pi$ $(f_s/2)$'])
ax.set_ylabel(r'Gain $G(\omega T)$')
ax.set_xlabel(r'$\omega T\,(=2\pi f T)$');
```

So we know now that it is a lowpass filter: the gain is 2 at 0 Hz and falls to 0 at the Nyquist frequency.
And we know that it is a bad one if we compare it to the [ideal filter](sec-ideal-filter): the gain falls very slowly, and there is no parameter to choose the cutoff frequency.

Secondly, we look at the *phase response*

$$\mathcal{\Theta}(\omega T) = -\frac{\omega T}{2}, \quad -\pi \leq \omega T < \pi.$$

The plot looks like the following figure.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-simple-lpf-phase-shift
---
t = np.linspace(0, np.pi, 1000)
phase = lambda x: -x/2

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, phase(t), label=r'$y(t)$')
ax.set_xticks([0, np.pi/2, np.pi])
ax.set_yticks([-np.pi/2, -np.pi/4, 0])
ax.set_xticklabels([r'$0$', r'$\pi/2$', r'$\pi$ $(f_s/2)$']);
ax.set_yticklabels([r'$-\frac{\pi}{2}$', r'$-\frac{\pi}{4}$', r'$0$']);
ax.set_ylabel(r'Phase Shift $\mathcal{\Theta}(\omega T)$')
ax.set_xlabel(r'$\omega T$');
```

This *lowpass filter* has no phase shift at 0 Hz and its phase shift approaches $-\pi/2$ at the Nyquist frequency 

$$\omega T = \pi \iff \omega f_s^{-1} = \pi \iff \omega = \pi f_s \iff 2\pi f = \pi f_s \iff f = f_s / 2.$$

**Note that both responses depend on the sampling interval** $T = 1 / f_s$.
If we increase the sample rate, the same frequency $f$ (in Hz) moves closer to 0 on the axis of $\omega T$, so it is attenuated less!
To achieve a similar result, we would have to adapt the coefficients of the filter equation accordingly.

```{admonition} Low- and High-Level Filters
:name: remark-low-level-filter
:class: remark

The [frequency response](def-frequency-response) of low-level SuperCollider filters, such as [OneZero](https://doc.sccode.org/Classes/OneZero.html), [OnePole](https://doc.sccode.org/Classes/OnePole.html), [FOS](https://doc.sccode.org/Classes/FOS.html), [SOS](https://doc.sccode.org/Classes/SOS.html) depend on the sample rate $f_s$.
High-level filters such as [LPF](https://doc.sccode.org/Classes/LPF.html) and [HPF](https://doc.sccode.org/Classes/HPF.html) take the cutoff frequency in Hz and compute the matching coefficients for the current sample rate.
Therefore, they are much easier to use.

```

Furthermore, the phase shift depends on $\omega$: high frequencies are shifted by a larger angle than low ones.
Does this distort the waveform?
No! For a high frequency, a full rotation takes less time, so the same delay in *time* is a larger *angle*.
A sinusoid with angular frequency $\omega$ and phase shift $-\omega T/2$ is delayed by

$$\frac{\omega T/2}{\omega} = \frac{T}{2} \text{ seconds}.$$

This is half a sample, no matter what the frequency is.
All frequencies are delayed by the same time and stay aligned.
This only works because the phase response is a straight line.

```{admonition} Linear Phase Filters
:name: def-linear-phase-filter
:class: definition

If the phase response of the filter is a linear (straight-line) function of frequency (excluding phase wraps at $\pm 180$ degrees), the filter is said to be *linear phase*.

```

Filters that are not linear phase delay some frequencies more than others, which changes the shape of the waveform. This is called *phase distortion*.

```{admonition} Response of an LTI Filter to a Sinusoid
:name: def-form-lti-filter
:class: theorem

If the input of an LTI filter is the complex sinusoid $x[n] = A \cdot e^{i (\omega n T + \phi)}$, its output is

\begin{equation}
\begin{split}
y[n] &= \text{Frequency response} \cdot \text{Circular motion}\\
&= G(\omega T) \cdot e^{i \mathcal{\Theta}(\omega T)} \cdot A \cdot e^{i (\omega n T + \phi)}\\
&= G(\omega T) A \cdot e^{i(\omega n T + \mathcal{\Theta}(\omega T) + \phi)}.
\end{split}
\end{equation}

```

Thus, the output is again a circular motion of the same speed, but with the radius $G(\omega T) A$ and the phase $\mathcal{\Theta}(\omega T)+\phi$.
The particular kind of filter depends only on $G(\omega T)$ and $\mathcal{\Theta}(\omega T)$.
Since any signal is a sum of sinusoids and the filter is linear, this tells us what happens to *any* signal.

(sec-one-zero-analysis)=
## One Zero Filter

In SuperCollider the *one zero filter* [OneZero](https://doc.sccode.org/Classes/OneZero.html) realizes the following formula:

$$y[n] = (1 - |\alpha|) \cdot x[n] + \alpha \cdot x[n-1], \quad -1 \leq \alpha \leq 1$$

In the general [difference equation](sec-trensfer-function) we have $N = 0$, $M = 1$, $a_0 = 1$, $b_0 = 1 - |\alpha|$ and $b_1 = \alpha$.
We can use the [transfer function](sec-trensfer-function) to analyse the effects of the filter.
Using the $z$-transform, we get

$$H(z) = \frac{\mathcal{Z}\{ y[n] \}}{\mathcal{Z}\{ x[n] \}} = \frac{(1 - |\alpha|) + \alpha \cdot z^{-1}}{1} = 1 - |\alpha| + \alpha \cdot z^{-1}.$$

There is a *pole* at $z = 0$ and, for $|\alpha| < 1$, a *zero* at $z = \frac{\alpha}{|\alpha|-1}$.
Therefore,

$$H(z) = (1 - |\alpha|) \cdot \left(1 - \frac{\alpha}{|\alpha|-1} z^{-1}\right)$$

If we evaluate the [transfer function](theorem-transfer-function) $H(z)$ for $\alpha = 0.5$ at the frequencies of interest we get the [frequency response](def-frequency-response):

$$H(e^{i \omega T}) = 0.5 \cdot (1 + e^{-i\omega T})$$

which is, up to the factor $0.5$, the result we got in the last section!

Let us plot the *gain* in frequency for $T = 1$ and different $\alpha$:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-one-zero
    caption: Gain of one zero filters with respect to the parameter $\alpha$. There is no parameter for the cutoff frequency.
---
t = np.linspace(-np.pi, np.pi, 1000)
gain = lambda x, alpha: (1-np.abs(alpha)) * (1-(alpha/(np.abs(alpha) -1))*np.exp(-1j*x))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, np.abs(gain(t, 0.3)), label=r'$\alpha = 0.3$')
ax.plot(t, np.abs(gain(t, 0.5)), label=r'$\alpha = 0.5$')
ax.plot(t, np.abs(gain(t, 0.8)), label=r'$\alpha = 0.8$')
ax.plot(t, np.abs(gain(t, -0.3)), label=r'$\alpha = -0.3$')
ax.plot(t, np.abs(gain(t, -0.5)), label=r'$\alpha = -0.5$')
ax.plot(t, np.abs(gain(t, -0.8)), label=r'$\alpha = -0.8$')
ax.set_xticks([-np.pi, 0, np.pi])
ax.set_xticklabels([r'$-\pi$', r'0', r'$+\pi$']);
ax.set_ylabel(r"Gain $G(\omega T)$")
ax.set_xlabel(r'$\omega T$ $(2\pi f T)$')
ax.legend();
```

The unit generator [OneZero](http://doc.sccode.org/Classes/OneZero.html) got its name by the fact that it has **one zero**.

For $\alpha = 0.5$, the zero lies on the unit circle at $z=-1$, so the filter completely removes $f_s/2$.
For $\alpha = 0.8$ the effect is *weaker* than for $\alpha = 0.5$ because the zero moves away from the unit circle again.
In fact, $\alpha$ and $1-\alpha$ lead to the same gain for $0 < \alpha < 1$, and for $\alpha = 1$ the filter is just a delay of one sample.

Even for $\alpha = 0.5$ the overall effect of the filter is subtle.
We hear frequencies on a logarithmic scale, and most of what we hear lies far below $f_s/2 = 22050$ Hz.
This can be illustrated by using $f_s = 44100$ Hz for the plot combined with a log-scale:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-one-zero-log-scale
    caption: Gain of one zero (lowpass) filters in dB with respect to the parameter $\alpha$ on a log-scale using $T = 1 / 44100$. There is no parameter for the cutoff frequency.
---
freq = np.logspace(start=np.log10(20), stop=np.log10(20000), num=1000)
t = 2 * np.pi * freq
f_s = 44_100
T = 1.0 / f_s
gain = lambda x, alpha: np.abs((1-np.abs(alpha)) * (1-(alpha/(np.abs(alpha) -1))*np.exp(-1j*x*T)))
db = lambda x, alpha: 20 * np.log10(gain(x, alpha))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(freq, db(t, 0.5), label=r'$\alpha = 0.5$')
ax.plot(freq, db(t, 0.1), label=r'$\alpha = 0.1$')
ax.plot(freq, db(t, 0.99), label=r'$\alpha = 0.99$')
ax.set_xscale('log')
ax.set_xticks([20, 100, 1000, 5000, 20000])
ax.set_xticklabels([r'$20$', r'$100$', r'$1000$', r'$5000$', r'$20000$'])
ax.set_ylabel(r"Gain $G(\omega T)$ in dB")
ax.set_xlabel(r'Frequency $f$ in Hz')
ax.legend();
```

Below 5000 Hz, almost nothing happens.
Listen to the difference between white noise and white noise filtered by [OneZero](https://doc.sccode.org/Classes/OneZero.html):

```isc
(
{ WhiteNoise.ar(0.3!2) }.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/white-noise.mp3'
ipd.Audio(audio_path)
```


```isc
(
{
  var alpha = 0.5;
  OneZero.ar(WhiteNoise.ar(0.3!2), alpha);
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/onezero-whitenoise.mp3'
ipd.Audio(audio_path)
```

(sec-one-pole-analysis)=
## One Pole Filter

In SuperCollider the *one pole filter* [OnePole](https://doc.sccode.org/Classes/OnePole.html) realizes the following formula:

$$y[n] - \alpha \cdot y[n-1] = (1 - |\alpha|) \cdot x[n], \quad -1 \leq \alpha \leq 1$$

This time we have $N = 1$, $M = 0$, $a_0 = 1$, $a_1 = -\alpha$ and $b_0 = 1 - |\alpha|$.
Therefore,

$$H(z) = \frac{\mathcal{Z}\{ y[n] \}}{\mathcal{Z}\{ x[n] \}} = \frac{(1 - |\alpha|)}{1 - \alpha z^{-1}}.$$

There is a *pole* at $z = \alpha$ and a *zero* at $z = 0$.
The filter is stable for $|\alpha| < 1$ because then the pole lies inside the unit circle.
In section [Poles and Zeros](sec-pz-frequency-response), I explain how to read off the gain from the position of the pole.

If we evaluate $H(z)$ for $\alpha = 0.5$ at the frequencies of interest we can see the *frequency response*:

$$H(e^{i \omega T}) = \frac{0.5}{1 - 0.5 e^{-i \omega T}} = \frac{1}{2 - e^{-i \omega T}}.$$

Let us plot the *gain* in frequency for $T = 1$ and different $\alpha$:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-one-pole
    caption: Gain of one pole filters with respect to the parameter $\alpha$. There is no parameter for the cutoff frequency.
---
t = np.linspace(-np.pi, np.pi, 1000)
gain = lambda x, alpha: (1-np.abs(alpha)) / (1-alpha*np.exp(-1j*x))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, np.abs(gain(t, 0.3)), label=r'$\alpha = 0.3$')
ax.plot(t, np.abs(gain(t, 0.5)), label=r'$\alpha = 0.5$')
ax.plot(t, np.abs(gain(t, 0.8)), label=r'$\alpha = 0.8$')
ax.plot(t, np.abs(gain(t, -0.3)), label=r'$\alpha = -0.3$')
ax.plot(t, np.abs(gain(t, -0.5)), label=r'$\alpha = -0.5$')
ax.plot(t, np.abs(gain(t, -0.8)), label=r'$\alpha = -0.8$')
ax.set_xticks([-np.pi, 0, np.pi])
ax.set_xticklabels([r'$-\pi$', r'0', r'$+\pi$']);
ax.set_ylabel(r'Gain $G(\omega T)$')
ax.set_xlabel(r'$\omega T$ $(2\pi f T)$')
ax.legend();
```

This explains the name of the unit generator [OnePole](http://doc.sccode.org/Classes/OnePole.html).
It got its name by the fact that it has **one pole**.
Compared to the *one zero filter* it is able to have a much steeper drop / increase in *gain*.
Similar to the *one zero filter* it is a low pass filter for positive $\alpha$ and high pass filter for negative $\alpha$.

There is no parameter for the cutoff frequency, but we can compute it.
As usual, we call the frequency $f_c$ at which the gain is $1/\sqrt{2} \approx 0.707$, i.e., $-3$ dB, the *cutoff frequency*.
Solving $|H(e^{i \omega_c T})|^2 = 1/2$ for $0 < \alpha < 1$ gives us

$$\cos(2\pi f_c / f_s) = \frac{4\alpha - 1 - \alpha^2}{2\alpha}.$$

For $f_s = 44100$ Hz we get $f_c \approx 1573$ Hz for $\alpha = 0.8$, $f_c \approx 360$ Hz for $\alpha = 0.95$ and $f_c \approx 214$ Hz for $\alpha = 0.97$.
(For $\alpha \lesssim 0.17$ there is no solution because the gain never falls that low.)
As you can see, we have to choose $\alpha$ close to $1.0$, i.e., move the pole close to the unit circle, to affect most of the audible frequencies.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-one-pole-log-scale
    caption: Gain of one pole (lowpass) filters in dB with respect to the parameter $\alpha$ on a log-scale using $T = 1 / 44100$. There is no parameter for the cutoff frequency.
---
freq = np.logspace(start=np.log10(20), stop=np.log10(20000), num=1000)
t = 2 * np.pi * freq
f_s = 44_100
T = 1.0 / f_s
gain = lambda x, alpha: np.abs((1-np.abs(alpha)) / (1-alpha*np.exp(-1j*x*T)))
db = lambda x, alpha: 20 * np.log10(gain(x, alpha))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(freq, db(t, 0.8), label=r'$\alpha = 0.8$')
ax.plot(freq, db(t, 0.95), label=r'$\alpha = 0.95$')
ax.plot(freq, db(t, 0.97), label=r'$\alpha = 0.97$')
ax.set_xscale('log')
ax.set_xticks([20, 100, 1000, 5000, 20000])
ax.set_xticklabels([r'$20$', r'$100$', r'$1000$', r'$5000$', r'$20000$'])
ax.set_ylabel(r"Gain $G(\omega T)$ in dB")
ax.set_xlabel(r'Frequency $f$ in Hz')
ax.legend();
```

```isc
(
{ WhiteNoise.ar(0.3!2) }.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/white-noise.mp3'
ipd.Audio(audio_path)
```


```isc
(
{
  var alpha = 0.95;
  OnePole.ar(WhiteNoise.ar(0.3!2), alpha);
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
audio_path = '../../../sounds/onepole-whitenoise.mp3'
ipd.Audio(audio_path)
```

## Butterworth Filter

The default *low-* and *highpass filter* unit generators of SuperCollider (``LPF`` and ``HPF`` respectively) attenuate the frequencies above or below some *cutoff frequency*.
They are *2nd order Butterworth low-/highpass filters*.

### Analog Butterworth Filter

A Butterworth filter is defined in the analog domain (Laplace transform, $H(s)$), not natively in the $z$-domain.
The gain $G(\Omega)$ of an $n$-order **analog** Butterworth lowpass filter is defined by:

$$G(\Omega) = |H(i \Omega)| = \frac{1}{\sqrt{1+ (\frac{\Omega}{\Omega_c})^{2n}}},$$

where $\Omega_c$ is the cutoff frequency (in radians per second).
For the highpass filter, the fraction is inverted, i.e., it becomes $\Omega_c / \Omega$.
Note that we are currently looking at an analog signal thus we do not use $H(e^{i \omega T})$ but $H(i \Omega)$.

The poles of $H(s)$ are placed evenly on a semicircle in the left-half $s$-plane.
So in the Laplace domain:

$$H(s) = \frac{\Omega_c^n}{\prod_{k=1}^n (s-s_k)},$$

where $s_k$ are the Butterworth poles.

The *gain* of **analog** Butterworth lowpass filters is illustrated below.
$n$ is the order as well as the number of *poles* of the filter.
The higher the order, the closer we get to the [ideal filter](sec-ideal-filter).
The filter reduces the gain (amplitude) for frequencies above the cutoff frequency and shifts their phases.
Well, that is not entirely true because the gain at the cutoff frequency is already reduced by approximately 3 [decibel (dB)](sec-intensity), so the reduction starts a little bit below the cutoff frequency.
A reduction by 3 dB means that the amplitude is multiplied by $1/\sqrt{2} \approx 0.707$, i.e., the intensity is halved.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-gain-butterworth
    caption: Gain of the analog Butterworth filters of order $n$ where the cutoff frequency is equal to 1.0.
---
omega = np.linspace(-np.pi, np.pi, 1000)
gain = lambda x, n: 1 / (np.sqrt(1+np.power(x, 2*n)))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(omega, np.abs(gain(omega, 1)), label=r'$n = 1$')
ax.plot(omega, np.abs(gain(omega, 2)), label=r'$n = 2$')
ax.plot(omega, np.abs(gain(omega, 5)), label=r'$n = 5$')
ax.set_xticks([-np.pi, 0, 1.0, np.pi])
ax.set_xticklabels([r'$-\pi$', r'0', r'1', r'$+\pi$']);
ax.set_ylabel(r'Gain $G(\Omega)$')
ax.set_xlabel(r'$\Omega$ $(2\pi f)$')
ax.legend();
```

We can change the scaling of our axes to display the gain in decibels and the frequency on a logarithmic scale, which is closer to how we hear.
Now we can see that far above the cutoff frequency the gain falls by about $6n$ dB per octave.
So ``LPF`` and ``HPF`` have a slope of 12 dB per octave.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-gain-butterworth-log-scale
    caption: Gain in dB of the analog Butterworth lowpass filters of order $n$ on a log-scale where the cutoff frequency is equal to 1.0.
---
omega = np.logspace(start=-2, stop=2, base=10, num=1000)
gain = lambda x, n: 1 / (np.sqrt(1+np.power(x, 2*n)))
db = lambda x, n: 20 * np.log10(gain(x, n))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(omega, db(omega, 1), label=r'$n = 1$')
ax.plot(omega, db(omega, 2), label=r'$n = 2$')
ax.plot(omega, db(omega, 5), label=r'$n = 5$')
ax.set_xscale('log')
ax.set_xticks([0.01, 0.1, 1, 10, 100])
ax.set_xticklabels([r'$0.01$', r'$0.1$', r'$1.0$', r'$10$', r'$100$'])
ax.set_ylabel(r'Gain $G(\Omega)$ in dB')
ax.set_xlabel(r'$\Omega$ $(2\pi f)$')
ax.set_ylim(-100, 5)
ax.legend();
```

The second effect of the filter is a phase shift.
If we connect filters **in series**, the gains are multiplied and the phase shifts are added.
For example, a highpass filter followed by a lowpass filter with a higher cutoff frequency gives us a simple band-pass filter.

The phase shift becomes crucial if we connect filters **in parallel**, i.e., if we add their outputs.
Let us split a signal by a 2nd order Butterworth lowpass and highpass filter with the same cutoff frequency.
You might expect that the sum of the two parts is the original signal.
However, at the cutoff frequency the lowpass filter shifts the phase by $-90$ degrees and the highpass filter by $+90$ degrees.
The two parts are $180$ degrees apart and have the same gain, so they cancel each other out and we hear a notch!

### Digital Butterworth Filter

To digitalize the analog filter we can apply the so-called *[bilinear transform](https://en.wikipedia.org/wiki/Bilinear_transform)*.
The idea is simple: the analog filter is defined by a function of $s$ (the variable of the *Laplace transform*), the digital filter by a function of $z$.
So we need to replace $s$ by an expression in $z$.

If we apply the *Laplace transform* to a sampled signal, we get the [$z$-transform](sec-z-transform) with the substitution

$$z = e^{sT}.$$

Solving for $s$ gives us $s = \frac{1}{T} \ln(z)$.
If we inserted this into $H(s)$, the logarithm would remain, and we would not get a difference equation.
Therefore, we approximate the exponential function by a fraction

$$z = e^{sT} = \frac{e^{s T / 2}}{e^{- s T / 2}} \approx \frac{1 + s T / 2}{1 - s T / 2}.$$

Here we used the first two terms of the [Taylor series](def-taylor-series) of the numerator and of the denominator.
Solving for $s$ gives us the *bilinear transform*

$$s = \frac{1}{T} \ln(z) \approx \frac{2}{T} \frac{z-1}{z+1} = \frac{2}{T} \frac{1-z^{-1}}{1+z^{-1}},$$

where $T = 1/f_s$ is the sampling period.
After substitution, the analog transfer function, let us call it $H_a(s)$, becomes the digital one:

$$H(z) = H_a\left(\frac{2}{T} \frac{1-z^{-1}}{1+z^{-1}} \right).$$

This gives us a rational function in $z^{-1}$:

$$H(z) = \frac{B(z^{-1})}{A(z^{-1})},$$

where $B$ and $A$ are polynomials determined by filter order and cutoff.

On the unit circle, i.e., for $z = e^{i \omega T}$, we get

$$s = \frac{2}{T} \frac{e^{i \omega T}-1}{e^{i \omega T}+1} = i \frac{2}{T} \tan\left( \frac{\omega T}{2} \right).$$

In other words, the digital frequency $\omega$ corresponds to the analog frequency $\Omega = \frac{2}{T} \tan(\omega T / 2)$.
Therefore, the gain $G(\omega T)$ of an $n$-order **digital** Butterworth lowpass filter is defined by:

$$G(\omega T) = \frac{1}{\sqrt{1+ \left(\frac{2}{T \Omega_c} \tan\left( \frac{\omega T}{2} \right) \right)^{2n}}}$$

Plotting this function does not give the same result compared to the analog version.
The analog frequencies from $0$ to infinity are squeezed into the range from $0$ to the Nyquist frequency.
This is called *frequency warping*.
For low frequencies, there is almost no difference because $\tan(x) \approx x$ for small $x$, but close to the Nyquist frequency the gain drops to zero.
As a consequence, the cutoff frequency is also moved: in the plot below, the gain of $1/\sqrt{2}$ is not reached at $1$ but at $2\arctan(1/2) \approx 0.93$.
We will correct this in the next section.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 600px
  figure:
    name: fig-gain-butterworth-digital
    caption: Gain of the digital Butterworth filters of order $n$ for $T = 1$ where the analog cutoff frequency is equal to 1.0.
---
omega = np.linspace(-np.pi, np.pi, 1000)
gain = lambda x, n: 1 / (np.sqrt(1+np.power(2 * np.tan(x / 2), 2*n)))

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(omega, np.abs(gain(omega, 1)), label=r'$n = 1$')
ax.plot(omega, np.abs(gain(omega, 2)), label=r'$n = 2$')
ax.plot(omega, np.abs(gain(omega, 5)), label=r'$n = 5$')
ax.set_xticks([-np.pi, 0, 1, np.pi])
ax.set_xticklabels([r'$-\pi$', r'0', r'1', r'$+\pi$']);
ax.set_ylabel(r'Gain $G(\omega T)$')
ax.set_xlabel(r'$\omega T$ $(2\pi f T)$')
ax.legend();
```

```isc
(
{ WhiteNoise.ar(0.3!2) }.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/white-noise.mp3'
ipd.Audio(audio_path)
```


```isc
(
{
  var cutoff = 600;
  LPF.ar(in: WhiteNoise.ar(0.3!2), freq: cutoff);
}.play;
)
```

```{code-cell} python3
:tags: [remove-input]
import IPython.display as ipd
audio_path = '../../../sounds/lpf-whitenoise.mp3'
ipd.Audio(audio_path)
```

### 2nd Order Butterworth Lowpass Filter

Let us look at the formulas for an **analog** second-order Butterworth filter.
We have 

$$|H(i\Omega)|^2 = \frac{1}{1 + \left( \frac{\Omega}{\Omega_c} \right)^4}.$$

The poles lie on a semicircle of radius $\Omega_c$ in the left half $s$-plane, at angles

$$\phi_k = \frac{\pi}{2} + \frac{(2k+1)\pi}{2n}, \quad k=0,1.$$

For $n=2$, the poles are at 135 and 225 degrees:

$$s_{1,2} = \Omega_c e^{\pm i 3\pi /4}.$$

The denominator polynomial (monic) formed from these poles is

$$(s-s_1)(s-s_2) = s^2 - (s_1+s_2)s + s_1s_2 = s^2 + \sqrt{2}\Omega_c s + \Omega_c^2.$$

Choosing the DC gain to be 1 gives the **analog transfer**:

```{math}
:label: eq:butterworth:example:1

H(s) = \frac{\Omega_c^2}{s^2 + \sqrt{2}\Omega_c s + \Omega_c^2}.
```

To implement digitally, map $s$ to $z$ with the *bilinear transform*:

$$s = \frac{2}{T}\frac{1-z^{-1}}{1+z^{-1}}, \quad T = \frac{1}{f_s}.$$

Because the bilinear transform warps the frequencies, we do not use the desired cutoff frequency $\omega_c = 2\pi f_c$ for the analog filter.
Instead, we choose the analog cutoff $\Omega_c$ such that it ends up at $\omega_c$ after the warping (this is called *prewarping*):

$$\Omega_c = \frac{2}{T} \tan\left( \frac{\omega_c T}{2} \right).$$

It's convenient to set

$$K = \tan\left( \frac{\omega_c T}{2} \right) = \tan\left( \pi \frac{f_c}{f_s} \right).$$

Now we substitute $s = \frac{2}{T}\frac{1-z^{-1}}{1+z^{-1}}$ and $\Omega_c = \frac{2}{T} K$ into {eq}`eq:butterworth:example:1`, clear the $(1+z^{-1})$ factors, and collect powers of $z^{-1}$. After simplifying and normalizing so that $a_0 = 1$, we get a so-called **biquad**:

```{math}
:label: eq:butterworth:example:2

H(z) = \frac{b_0 + b_1 z^{-1} + b_2 z^{-2}}{1 + a_1z^{-1} + a_2z^{-2}}

```

with the Butterworth lowpass coefficients (unity DC gain):

$$
\text{norm} &= \frac{1}{1+\sqrt{2} K + K^2},\\
b_0 &= K^2 \cdot \text{norm}, \quad b_1 = 2 b_0, \quad b_2 = b_0,\\
a_1 &= 2(K^2-1) \cdot \text{norm},\\
a_2 &= (1-\sqrt{2}K+K^2) \cdot \text{norm}.
$$

That’s the standard 2nd-order digital Butterworth lowpass filter with the cutoff frequency $f_c$ at the sample rate $f_s$.
We can test it in ``sclang`` for $f_c = 600$ Hz.
The unit generator [SOS](https://doc.sccode.org/Classes/SOS.html) (*second order section*) is a biquad for which we can choose the coefficients ourselves.
Beware that it *adds* the feedback terms, so we have to flip the signs of $a_1$ and $a_2$:

```isc
(
{
  var k, norm, b0, a1, a2, in, sos, lpf;
  k = tan(pi * 600 / SampleRate.ir);
  norm = 1 / (1 + (sqrt(2) * k) + (k * k));
  b0 = k * k * norm;
  a1 = 2 * ((k * k) - 1) * norm;
  a2 = (1 - (sqrt(2) * k) + (k * k)) * norm;

  in = WhiteNoise.ar(0.3);
  sos = SOS.ar(in, b0, 2 * b0, b0, a1.neg, a2.neg);
  lpf = LPF.ar(in, 600);
  [sos, lpf]
}.plot(0.02); // two identical curves
)
```

(sec-impulse-response)=
## Impulse Response

Another fundamental result in [LTI](def-linear-time-invariant) system theory is that any LTI system can be characterized entirely by a single function called the system's *impulse response* (in the time domain).
The output of the filter $y[n]$ is given by the [convolution](sec-convolution) of the input of the filter $x[n]$ with the system's *impulse response* $h[n]$, that is,

$$y[n] = (x * h)[n].$$

In the frequency domain, this convolution becomes the multiplication $Y(z) = H(z)X(z)$ we already know.
So the frequency response and the impulse response are two views on the same thing.
This is also how *convolution reverbs* work: one records the impulse response of a real room, e.g., the sound of a popped balloon in a church, and convolves a dry signal with it.

```{admonition} Impulse Response
:name: def-impulse-response
:class: definition

The *impulse response*, or *impulse response function (IRF)*, of a filter is its output when presented with a brief input signal, called an *impulse* $\delta(t)$.
In the discrete case, the impulse is defined by the [Kronecker $\delta$-function](def-kronecker-delta) $\delta[n]$.

```

The *Dirac delta distribution* ($\delta$ distribution), also known as *unit impulse*, is a generalized function or distribution over the real numbers, whose value is zero everywhere except at zero, and whose integral over the entire real line is equal to one:

$$t \neq 0 \Rightarrow \delta(t) = 0 \quad \land \quad \int_{-\infty}^\infty \delta(t) dt = 1.$$

Strictly speaking $\delta(t)$ is not a function because $\delta(0)$ is not defined.
One can define

$$\delta(t) = \lim\limits_{b \rightarrow 0} \frac{1}{|b| \sqrt{\pi}} e^{-(t/b)^2}.$$

Interestingly, the Dirac delta function is the neutral element of the [convolution](sec-convolution), that is,

$$(y * \delta) = (\delta * y) = y.$$

In the discrete case, things are more intuitive via the *Kronecker delta function* $\delta[n]$.

```{admonition} Kronecker $\delta$-Function
:name: def-kronecker-delta
:class: definition

The *Kronecker delta function* $\delta : \mathbb{Z} \rightarrow \{0, 1\}$ is defined by 

\begin{equation}
\delta[n] = \begin{cases}
1, & \text{if } n = 0,\\
0, & \text{otherwise}.
\end{cases}
\end{equation}

```

It is the discrete analog of the *Dirac delta function*.
For example, the impulse response of our *simple filter* is

$$h[n] = \delta[n] + \delta[n-1], \quad  n = 0, 1, 2, \ldots$$

which gives us $h[0] = h[1] = 1$ and $h[n] = 0$ for all $n \geq 2$.
Note that any signal $x[\cdot]$ can be expressed as a combination of weighted delta functions, i.e.,

$$x[n] = \sum\limits_{k=-\infty}^{\infty} x[k] \cdot \delta[n-k].$$

Now we can see why the impulse response is all we need.
Because of the time invariance, the impulse $\delta[n-k]$ triggers the output $h[n-k]$.
And because of the linearity, we can scale and add these outputs:

$$y[n] = \sum\limits_{k=-\infty}^{\infty} x[k] \cdot h[n-k] = (x * h)[n].$$

```{admonition} FIR Filter
:name: def-fir-filter
:class: definition

A filter with a finite impulse response, e.g. a fixed number of echoes, is called a *finite impulse response (FIR)* filter.
All filters of the form

\begin{equation}
y[n] = \sum\limits_{k=0}^M b_k x[n-k]
\end{equation}

are *FIR filters*.

```

A [one zero filter](sec-one-zero-analysis) is a FIR filter.
A [one pole filter](sec-one-pole-analysis) is an *infinite impulse response (IIR)* filter since the feedback process will create an endless number of decaying impulses.

```{admonition} IIR Filter
:name: def-iir-filter
:class: definition

A filter with an infinite impulse response, e.g. echo with feedback, is called an *infinite impulse response (IIR)* filter.
```

Let's look at the *one pole filter* with $\alpha = 0.5$ for simplification.
We get

$$h[n] = 0.5 \delta[n] + 0.5 h[n-1]$$

with $h[0] = 0.5 \delta[0] = 0.5$.
It follows that $h[1] = 0.25$, $h[2] = 0.125$ and in general

$$h[n] = 0.5^{n+1}, \quad n = 0, 1, 2, \ldots$$

So the impulse response converges to zero, i.e. $\lim_{n \rightarrow \infty} h[n] = 0$, but never reaches it.
If we compute the *discrete-time Fourier transform* of $h[\cdot]$ we should get the frequency response $H(e^{i \omega T})$:

$$\sum\limits_{n=-\infty}^\infty h[n] e^{-i \omega n T} = \sum\limits_{n = 0}^\infty 0.5^{n+1} e^{-i \omega n T} = 0.5 \sum\limits_{n = 0}^\infty \left(0.5 e^{-i \omega T}\right)^n = \frac{0.5}{1 - 0.5 e^{-i \omega T}} = \frac{1}{2-e^{-i \omega T}}.$$

In the third step we used the geometric series $\sum_{n=0}^\infty r^n = \frac{1}{1-r}$, which converges because $|0.5 e^{-i \omega T}| = 0.5 < 1$.
The result is exactly the frequency response we computed in section [One Pole Filter](sec-one-pole-analysis) by using the $z$-transform.
