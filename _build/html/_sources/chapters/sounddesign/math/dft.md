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

(sec-dft)=
# Discrete Fourier Transform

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

Up to this point, we considered continuous signals $y(t)$.
In section [Fourier Series](sec-fourier), we started with **continuous periodic functions**.
We generalized this concept to **continuous aperiodic functions** in section [Fourier Transform](sec-fourier-transform).
That's all fine, but on a computer, we are not dealing with continuous functions.
On a computer, audio is digitized.
That is, we are dealing with **discrete signals**.

## Definitions

To deal with a **periodic** and **discrete** signal, we switch from the *[Fourier transform](def-fourier-transform-exp)* to the *[discrete Fourier transform](def-discrete-fourier-transform)*.
If we want to handle a **non-periodic** and **discrete** signal, we apply the *discrete-time Fourier transform (DTFT)* instead.
Because of their similarity, one can easily confuse the DFT with the DTFT, thus I include a section on the [Difference between DFT and DTFT](sec-dft-vs-dtft) at the bottom.
For analyzing recorded audio we use the DFT; the DTFT will become important when we analyze [filters](sec-lti-filters).

````{admonition} Discrete Fourier Series (DFS)
:name: def-fourier-series-exp-discrete
:class: definition

The *discrete Fourier series* $y: \mathbb{Z} \rightarrow \mathbb{C}$ in *exponential form* of a periodic and discrete function $y[n]$ is defined by

$$y[n] = \sum\limits_{k=0}^{N-1} \tilde{c}[k] \cdot e^{i\frac{2\pi}{N}kn}, \quad n \in \mathbb{Z},$$

i.e., as a sum of harmonics of the fundamental frequency $1/N$ (in cycles per sample), where the positive integer $N$ is the period of the signal.
````

This looks very similar to the [Fourier series](def-fourier-series-exp) except that $e^{ikn\frac{2\pi}{N}}$ is a discrete instead of a continuous function.
Instead of a sum of continuous functions, the *[discrete Fourier Series](def-fourier-series-exp-discrete)* is a sum of discrete functions.
Furthermore, there are only $N$ distinct coefficients $\tilde{c}[0], \ldots, \tilde{c}[N-1]$.
Why are $N$ coefficients enough?
Because $e^{i\frac{2\pi}{N}(k+N)n} = e^{i\frac{2\pi}{N}kn}$, the harmonic $k+N$ is the same discrete function as the harmonic $k$.
This is nothing else than [aliasing](sec-aliasing).
So $y[n]$ is periodic and so is $\tilde{c}[k]$.

````{admonition} Discrete Fourier Transform (DFT)
:name: def-discrete-fourier-transform
:class: definition

The *discrete Fourier transform (DFT)* transforms a sequence of $N$ *complex numbers* $y[0], \ldots, y[N-1]$ into another sequence of complex numbers $c[0], \ldots, c[N-1]$, such that

$$\mathcal{F}\{y\} = c[k] = \sum\limits_{n=0}^{N-1} y[n] \cdot e^{-i\frac{2\pi}{N}nk},$$

where $c[k] = N \cdot \tilde{c}[k]$, i.e., up to the factor $N$, these are the coefficients of the *[discrete Fourier series](def-fourier-series-exp-discrete)*.
````

The technique assumes that the samples are **equally spaced**.
The DFT follows the idea of the section [Similarity of Periodic Functions](sec-similarity-of-functions): it multiplies the signal by a probing function and sums up the result.
There are $N$ probing functions, one for each $k = 0, \ldots, N-1$.
The $k$-th one rotates by the angle $-2\pi k/N$ per sample, i.e., it completes $k$ rotations within the $N$ samples.
Therefore, we analyse the discrete signal $y$ for the frequencies 

$$0, \frac{1}{N}, \ldots, \frac{N-1}{N}$$

times the *sample frequency* $f_s$. 
It produces $N$ frequency bins and each bin corresponds to a frequency step of 

$$\Delta f = \frac{f_s}{N}$$

and it covers frequencies in $[0,f_s)$ (or equivalently $[-f_s/2, f_s/2)$ if centered).
The coverage is independent of $N$!
$N$ does not change the maximum frequency you can see---only the resolution between bins.

```{admonition} Example
:name: def-frequencies-of-dft
:class: example

If $f_s = 1000$ Hz then $N=100$ leads to $\Delta f = 10$ Hz (per bin) in the range $[0, f_s)$.
If $N=1000$, the resolution increases (not the range), that is, $\Delta f = 1$ Hz (per bin).
But now we need one second of the signal instead of a tenth of a second.

```

However, due to the [Nyquist–Shannon sampling theorem](theorem-sampling) only the coefficients up to half of the sample rate, i.e.,

$$0, \frac{f_s}{N}, \frac{2f_s}{N}, \ldots, \frac{f_s}{2},$$

tell us something new.
The coefficients above $f_s/2$ belong to the negative frequencies.

Also, note that the DFT only probes for frequencies that are an integer multiple of

$$\frac{f_s}{N}.$$

It basically assumes that this is the *fundamental frequency* of the signal.
$N$ samples at a sample rate $f_s$, span a time window 

$$T = \frac{N}{f_s}.$$

Therefore, increasing $N$ (with fixed $f_s$) means that we are analyzing a longer time window of the signal.
A longer observation leads to better frequency resolution, but poorer time localization (this is the **time-frequency tradeoff**).

The DFT also implicitly assumes that the $N$ samples form **one period** of a periodic signal and if the signal is not periodic with period $N$, *spectral leakage* occurs.
So $N$ also determines the "artificial" period the DFT wraps the signal around.

Therefore, we expect limitations when dealing with {term}`inharmonic <Inharmonic>` content: any frequency that lies between two bins has to be expressed by the harmonics of $f_s/N$, and its energy is spread over many of them.
We will see an example [below](sec-dft-limitation).

Similar to the *[Fourier transform](def-fourier-transform-exp)* there is an inverse transformation.

````{admonition} Inverse Discrete Fourier Transform (IDFT)
:name: def-inverse-discrete-fourier-transform
:class: definition

The *inverse discrete Fourier transform IDFT* transforms a sequence of $N$ *complex numbers* $c[0], \ldots, c[N-1]$ into another sequence of complex numbers  $y[0], \ldots, y[N-1]$, such that 

$$\mathcal{F}^{-1}\{c\} = y[n] = \frac{1}{N} \sum\limits_{k=0}^{N-1} c[k] \cdot e^{i\frac{2\pi}{N}kn},$$

where $c[k]$ for $k = 0, \ldots, N-1$ are the coefficients of the *[discrete Fourier transform](def-discrete-fourier-transform)*.
````

Note that the *[inverse discrete Fourier transform IDFT](def-inverse-discrete-fourier-transform)* is the *[discrete Fourier series](def-fourier-series-exp-discrete)* with $\tilde{c}[k] = c[k] / N$.
So the DFT is the *analysis* and the IDFT the *synthesis*.
No information is lost: applying the IDFT to the result of the DFT gives us back exactly the samples we started with.

## Example (Perfection)

Suppose the following signal is given

$$y(t) = \underbrace{5}_{\text{DC}} + \underbrace{2 \cos(2\pi t - \pi/2)}_{\text{1 Hz}} + \underbrace{3 \cdot \cos(4\pi t)}_{\text{2 Hz}}.$$

The frequency of the fundamental of the signal is 1 Hz and it consists of one additional harmonic.
Let us choose a sample rate $f_s = 4$ Hz that is double the highest frequency of the signal.
If we use $N=4$, that is, 4 samples, then $\Delta f = 1$ Hz and the DFT assumes that $f_s/N = 1$ Hz is the fundamental.
Our 4 samples cover the time interval $[0;1)$, which is exactly one period.
Everything works out.

```{admonition} A Lucky Choice
:class: attention

Strictly speaking, the sample rate is too small: the *[sampling theorem](theorem-sampling)* demands that all frequencies are **below** $f_s/2 = 2$ Hz, but our signal contains exactly 2 Hz.
It only works here because I use a cosine without any phase shift, so we hit all its peaks.
If we replaced $3 \cos(4\pi t)$ by $3 \sin(4\pi t)$, all its samples would be zero and the DFT would not notice this part at all.
I use this example nonetheless because four samples are easy to compute by hand.
```

The values of the discrete samples are given by:

$$y[n] = 5 + 2 \cos(\pi/2 \cdot n - \pi/2) + 3 \cos(\pi n)$$

We get $y[0] = 8$, $y[1] = 4$, $y[2] = 8$, $y[3] = 0$.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: dft-example-1
---
y1 = lambda t: 2 * np.cos(2*np.pi*t - np.pi/2)
y2 = lambda t: 3 * np.cos(4*np.pi*t)
dc = lambda t: np.ones(len(t))*5
y = lambda t: dc(t) + y1(t) + y2(t)

t = np.linspace(0, 2, 1000)
n = np.linspace(0, 1, 5)[:-1]
y_n = y(n)

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, y(t), label=r'$y(t)$')
ax.plot(t, y1(t), label=r'1 Hz', linestyle='--')
ax.plot(t, y2(t), label=r'2 Hz', linestyle='--')
ax.plot(t, dc(t), label=r'dc', linestyle='--')
ax.scatter(n, y_n, label=r'$y[n]$', marker='o')
ax.legend();
```

Let us implement the *DFT* and *IDFT* using ``sclang``.
The following code is inefficient but suffices for our purposes.

### DFT

```isc
(
~dft = {arg y, k;
    var m = y.size, result = 0;
    for(0, m-1, {
        arg n;
        result = result + (y[n] * exp(Complex(0,-1) * 2 * pi / m * n * k));
    });
    result;
};
)
```

```isc
y = [8, 4, 8, 0];
c = Array.fill(y.size, {arg k; ~dft.(y, k)});

/* [ 
Complex( 20.0, 0.0 ), 
Complex( 0.0, -4.0 ), 
Complex( 12.0, 1.4695761589768e-15 ), 
Complex( -8.8817841970013e-16, 4.0 ) ]
*/

```

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: dft-freq-phase
---
def dft(y, k):
    N = len(y)
    result = 0
    for n in range(N):
        result += y[n] * np.exp(-1j * 2*np.pi/N * n * k)
    return result
```

```{code-cell} python3
:tags: [remove-input]
c_k = [dft(y_n, k) for k in range(len(y_n))]
```

``c`` contains the values of our coefficients $c[k]$ for $k = 0, 1, 2, 3$.
Since $\Delta f = 1$ Hz, $k$ is also the frequency in Hz.
If we ignore the tiny numerical errors, we get

$$c[0] = 20, \ c[1] = -4i, \ c[2] = 12, \ c[3] = +4i.$$

```{code-cell} python3
:tags: [remove-input]
fig, ax = plt.subplots(figsize=(8,3), nrows=1, ncols=2)
f = np.array([0, 1, 2, 3])
ax[0].scatter(f, np.abs(np.array(c_k)), label=r'$|c[k]|$')
ax[0].set_ylim((0,20.5))
ax[0].set_xticks(f)
ax[0].set_yticks([0, 5, 10, 15, 20])
ax[0].set_xlabel(r'f (Hz)')
ax[0].set_ylabel(r'$|c[k]|$');

ax[1].scatter(f, np.arctan2([val.imag for val in c_k], [val.real for val in c_k]), label=r'$|c[n]|$')
ax[1].set_ylim((-np.pi,np.pi))
ax[1].set_xticks(f)
ax[1].set_yticks([-np.pi, -3/4 * np.pi, -1/2*np.pi, -1/4*np.pi, 0, 1/4*np.pi, 1/2*np.pi, 3/4 * np.pi, np.pi])
ax[1].set_yticklabels([r'$-\pi$',r'$-3/4\pi$', r'$-1/2 \pi$', r'$-1/4 \pi$', r'0', r'$1/4 \pi$', r'$1/2 \pi$', r'$3/4 \pi$', r'$\pi$'])
ax[1].set_xlabel(r'f (Hz)')
ax[1].set_ylabel(r'$\theta$ (radian)');
plt.tight_layout()
```

How do we get from these numbers to amplitudes and phases?
Since $y(t)$ is a real-valued function, the coefficients come in pairs

$$c[k] = \overline{c[N-k]}, \quad k = 1, \ldots, N-1,$$

and both coefficients of a pair together represent **one** real sinusoid.
Therefore, the **amplitude** is given by 

$$\frac{2}{N} \cdot |c[k]|, \quad 0 < k < \frac{N}{2}.$$

The two exceptions are the DC component $k=0$ and, for an even $N$, the Nyquist frequency $k = N/2$.
They have no partner, so their amplitude is

$$\frac{1}{N} \cdot |c[k]|.$$

The **phase** is given by [arctan2](https://en.wikipedia.org/wiki/Atan2)

$$\text{arctan2}(\text{Im}(c[k]), \text{Re}(c[k])).$$

What about $c[3] = 4i$?
It does not tell us anything about a sinusoid of 3 Hz.
Because of *[aliasing](def-aliasing)*, we cannot distinguish the frequency $3$ from the (negative) frequency $3 - f_s = -1$.
In fact, $c[3] = \overline{c[1]}$ and both coefficients together represent the sinusoid of 1 Hz:

$$|c[1]| + |c[3]| = 2 \cdot |c[1]| = 8.$$

The same is true in general: all $c[k]$ with $k > N/2$ belong to the negative frequencies $(k-N) \cdot f_s/N$ and contain no new information if the signal is real-valued.

In summary, we get

$$A_0 = \frac{1}{N} |c[0]| = \frac{20}{4} = 5, \quad A_1 = \frac{2}{N} |c[1]| = \frac{8}{4} = 2, \quad A_2 = \frac{1}{N} |c[2]| = \frac{12}{4} = 3.$$

These are the amplitudes of our signal $y(t)$!

And the phases?
The coefficient $c[1] = -4i$ points in the direction of $-i$, i.e., its angle is $-\pi/2$.
Remember, a [phasor](def-phasor) with angle $\phi$ represents $\cos(\ldots + \phi)$.
Therefore, the DFT tells us that the 1 Hz component is $2\cos(2\pi t - \pi/2)$, which is exactly what we started with.
The coefficients $c[0]$ and $c[2]$ are positive real numbers, so their phase is zero.

Hence, **we can reconstruct the original continuous signal** $y(t)$ from only four samples.

### IDFT

Let's now apply the IDFT:

```isc
(
~idft = {arg c, n;
    var m = c.size, result = 0;
    for(0, m-1, {
        arg k;
        result = result + (c[k] * exp(Complex(0,1) * 2 * pi / m * n * k));
    });
    result / m;
};
)
```

```isc
~iy = Array.fill(c.size, {arg n; ~idft.(c, n)});

/* [ 
Complex( 8.0, -6.6613381477509e-16 ), 
Complex( 4.0, -2.2884754904439e-17 ), 
Complex( 8.0, 6.6613381477509e-16 ), 
Complex( 7.7715611723761e-16, 1.2475315540518e-15 ) ]
 */
```

```{code-cell} python3
:tags: [remove-input]
def idft(c, n):
    N = len(c)
    result = 0
    for k in range(N):
        result += c[k] * np.exp(1j * 2*np.pi/N * k * n)
    return 1/N * result
```

```{code-cell} python3
:tags: [remove-input]
iy_n = [idft(c_k, n) for n in range(len(c_k))]
```

If we neglect the small numerical errors, we get the correct function values $y[n]$ for $n = 0, 1, 2, 3$ back again.
The imaginary part of the complex numbers is approximately zero because $y(t)$ is a real-valued function.

(sec-dft-limitation)=
## Example (Limitation)

Let us suppose we have the following signal consisting of only one frequency:

$$y(t) = \sin\left(2 \pi \cdot 4/3 \cdot \frac{1}{16} t \right) = \sin\left(2 \pi\frac{1}{12} t \right),$$

Let us assume the analysis period of the DFT is 16 seconds and the sample frequency $f_s$ is $1$ Hertz.
Thus $N = 16$ and $f_s = 1$ and $T = N/f_s = 16$ seconds (which is larger than the period of the signal which is 12 seconds).

The DFT assumes the fundamental frequency is $f_s/N = 1/16$ but the frequency of the signal is $1/12$ which is not a multiple of $1/16$!
We sample more than one complete period of $y(t)$ and our sample rate is much higher than double the frequency of the signal.
Still, the spectrum will not be what we expect: the DFT assumes that everything repeats after 16 seconds, when in fact it repeats after 12 seconds.
This introduces a *discontinuity*.

The following plot shows the actual signal $y(t)$ and the discontinuous signal $y_{\text{dft}}(t)$ 'seen / assumed' by the DFT operation.
Computing the IDFT gives us the correct sample points, i.e., $y[n] \equiv y_\text{idft}[n]$ holds, but between the sample points the reconstructed signal $y_\text{idft}(t)$ differs from $y(t)$.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: dft-cut
---
N = 16
f = 1/12
f_s = 1/N
y_f = lambda k, t: np.sin(k/N * 2 * np.pi * t)
y_one = lambda t: 14/N * np.cos(1/N * 2 * np.pi * t + 2.16259125)
    
y = lambda t: np.sin(2 * np.pi * f * t)
y2 = lambda t: np.sin(2 * np.pi * (t%N) * f)
t = np.linspace(0, 2*N*4/3, 1000)
t2 = np.linspace(0, N, 1000)
n = np.linspace(0, N, N+1)[:-1]

y_n = y(n)
c_k = [dft(y_n, k) for k in range(len(y_n))]

iy_n = [idft(c_k, n) for n in range(len(c_k))]
iy_n = [val.real for val in iy_n]

phases = np.arctan2([val.imag for val in c_k], [val.real for val in c_k])
magnitudes = np.abs(np.array(c_k))

def idft_fuction(t):
    s = 0
    for i in range(len(magnitudes)//2):
        if i == 0:
            s += (1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
        else:
            s += (1/N * magnitudes[i] + 1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
    
    i = len(magnitudes)//2
    s +=  (1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
    return s

y_idft = [idft_fuction(ti) for ti in t]

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, y(t), label=r'$y(t)$')
ax.scatter(n, y(n), label=r'$y[n]$', marker='o', alpha=0.5)
ax.legend();

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, y2(t), label=r'$y_{dft}(t)$', linestyle='--', color='red')
ax.scatter(n, iy_n, label=r'$y_{idft}[n]$', marker='x', c='black')
ax.plot(t, y_idft, label=r'$y_{idft}(t)$', c='black')
ax.legend();
```

If we look at the magnitude and phase spectrum, we can observe many different frequencies even though our signal consists of only one.
The horizontal axis shows the bin $k$, which corresponds to the frequency $k/16$ Hz:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: dft-cut-coeff
---
fig, ax = plt.subplots(figsize=(10,6), nrows=2, ncols=1, sharex=True)
f = np.array([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15])
ax[0].scatter(f, np.abs(np.array(c_k)), label=r'$|c[n]|$')
ax[0].set_ylim((0,7.5))
ax[0].set_xticks(f)
ax[0].set_yticks([0, 3.5/2, 3.5, 3.5+3.5/2, 7])
ax[0].set_ylabel(r'$|c[k]|$')
ax[1].scatter(f, np.arctan2([val.imag for val in c_k], [val.real for val in c_k]), label=r'$|c[n]|$')
ax[1].set_ylim((-np.pi,np.pi))
ax[1].set_xticks(f)
ax[1].set_yticks([-np.pi, -3/4 * np.pi, -1/2*np.pi, -1/4*np.pi, 0, 1/4*np.pi, 1/2*np.pi, 3/4 * np.pi, np.pi])
ax[1].set_yticklabels([r'$-\pi$',r'$-3/4\pi$', r'$-1/2 \pi$', r'$-1/4 \pi$', r'0', r'$1/4 \pi$', r'$1/2 \pi$', r'$3/4 \pi$', r'$\pi$'])
ax[1].set_xlabel(r'$k$')
ax[1].set_ylabel(r'$\theta$ (radian)');
```

There are actually two problems here:

+ *Picket fence effect*: The frequency of our signal is $4/3 \cdot 1/16$, which is not an integer multiple of the fundamental analysis frequency $f_N = 1/16$. It lies between the bins $k=1$ and $k=2$. We cannot see the underlying continuous spectrum because the DFT only shows us its values at integer multiples of $f_N$. This is analogous to observing a row of evenly spaced trees through a picket fence.
+ *Leakage*: Discontinuities at the edge of the analysis window spray noise throughout the rest of the spectrum. This phenomenon is called *leakage* because the energy that should be in one spectral harmonic spreads away (leaks) into other harmonics.

To reduce the picket fence effect, we can append zeros to our samples (*zero padding*).
This increases $N$ and gives us more bins, i.e., more gaps in the fence.
Note, however, that we only look at the same spectrum more closely.
Zeros contain no new information, so two frequencies that were blurred together before stay blurred.
To really separate them, we need a longer piece of the signal.

The leakage problem is more serious.
The best we can do is devise a workaround.
We create a function exactly as long as the analysis window that gradually fades in and fades out at the edges.
If we multiply the signal to be analyzed by this function (which is called *windowing*), we decrease the effect of any discontinuities at the edges of the analysis window because the discontinuities are heavily attenuated at the analysis window edges.
This helps to reduce the impact, but there is no free lunch because any alteration of the input signal will have some effect on the resulting spectrum.

In our example, there is a simple solution because we know the period of the signal.
Both problems disappear if we choose $N=12$ (or any multiple of it) since then the analysis window contains exactly one period.
The following plot shows that $y_{idft}(t)$ is a perfect reconstruction of $y(t)$.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: dft-cut-fixed
---
N = 12
f = 1/12
f_s = 1/N
y_f = lambda k, t: np.sin(k/N * 2 * np.pi * t)
y_one = lambda t: 14/N * np.cos(1/N * 2 * np.pi * t + 2.16259125)
    
y = lambda t: np.sin(2 * np.pi * f * t)
y2 = lambda t: np.sin(2 * np.pi * f * (t%N))
t = np.linspace(0, 2*N*4/3, 1000)
t2 = np.linspace(0, N, 1000)
n = np.linspace(0, N, N+1)[:-1]

y_n = y(n)
c_k = [dft(y_n, k) for k in range(len(y_n))]

iy_n = [idft(c_k, n) for n in range(len(c_k))]
iy_n = [val.real for val in iy_n]

phases = np.arctan2([val.imag for val in c_k], [val.real for val in c_k])
magnitudes = np.abs(np.array(c_k))

def idft_fuction(t):
    s = 0
    for i in range(len(magnitudes)//2):
        if i == 0:
            s += (1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
        else:
            s += (1/N * magnitudes[i] + 1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
    
    i = len(magnitudes)//2
    s +=  (1/N * magnitudes[-i]) * np.cos(i/N * 2 * np.pi * t + phases[i])
    return s

y_idft = [idft_fuction(ti) for ti in t]

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(t, y(t), label=r'$y(t)$')
ax.plot(t, y2(t), label=r'$y_{dft}(t)$', linestyle='--')
ax.scatter(n, y(n), label=r'$y[n]$', marker='o', alpha=0.5)
ax.scatter(n, iy_n, label=r'$y_{idft}[n]$', marker='x', c='black')
ax.plot(t, y_idft, label=r'$y_{idft}(t)$', c='black')
ax.legend();
```


## Fast Fourier Transform

The *fast Fourier transform (FFT)* is an algorithm that computes the *discrete Fourier transform (DFT)* of a sequence, or its inverse.
Fourier analysis converts a signal from its original domain (often time or space) to a representation in the frequency domain and vice versa.

The FFT is an efficient way to compute the DFT. 
It is a *divide-and-conquer algorithm* that recursively breaks down a large DFT into smaller DFTs.
This works best if the number of samples $N$ is a power of 2, which is why you will find FFT sizes such as 512, 1024 or 2048 everywhere.
The FFT reduces the computational complexity from quadratic $\mathcal{O}(N^2)$ to almost linear $\mathcal{O}(N \log(N))$.
For $N = 2048$ this means roughly $2048 \cdot 11 \approx 22\,500$ instead of $2048^2 \approx 4.2$ million steps.

Let me give you a simplified version of how the *Cooley-Tukey radix-2 decimation in time (DIT) FFT* {cite}`cooley:1965` works.
It is one of the most commonly used FFT algorithms.

The algorithm divides the samples into two halves: those with an even index and those with an odd index.
Let $E[k]$ be the DFT of the $N/2$ even-indexed samples and $O[k]$ the DFT of the $N/2$ odd-indexed samples.
Then the DFT of the whole signal is given by

$$
c[k] &= E[k] + e^{-i\frac{2\pi}{N}k} \cdot O[k],\\
c[k + N/2] &= E[k] - e^{-i\frac{2\pi}{N}k} \cdot O[k], \quad k = 0, \ldots, N/2-1.
$$

This combination is called the *butterfly operation*.
The trick is that we compute the product $e^{-i\frac{2\pi}{N}k} \cdot O[k]$ only once but use it for two coefficients.
The two smaller DFTs are computed in the same way, i.e., they are divided again and again until only single samples remain.

For more details I refer to the original publication.

(sec-stft)=
## Short-Time Fourier Transform

The Fourier transform yields frequency information that is averaged over the entire time domain.
Therefore, the information *when* these frequencies occur is hidden in the transform.
For instance, if we have the following signal, and we take the transform, there is no way to tell that the signal's frequency changed at a certain point in time (here it would be after 1 second).

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-changing-freq
---

t1=np.linspace(0,1,1000)
t2=np.linspace(1,2,1000)
y1=np.sin(2*np.pi*t1)
y2=np.sin(10*2*np.pi*t2)

fig, ax = plt.subplots(figsize=(10,5))
ax.plot(np.concatenate((t1,t2)),np.concatenate((y1,y2)));
```

To recover the hidden time information, we can use the *short-time Fourier transform (STFT)*, which goes back to an idea Dennis Gabor introduced in 1946.
Instead of considering the entire signal, the main idea of the STFT is to consider only a small section of the signal.
To this end, one fixes a so-called *window function*, which is a function that is nonzero for only a short period of time (defining the considered section).
The original signal is then multiplied with that *window function* to get a *windowed signal*.
Then we take the Fourier transform of that windowed signal!

To obtain frequency information at different time instances, one shifts the *window function* across time and computes a Fourier transform for each of the resulting *windowed signals*.
Each chunk is *Fourier transformed*, and the complex result is added to a matrix, which records magnitude and phase for each point in time and frequency.
This can be expressed as:

$$\mathbf{C}[m, k] = \sum\limits_{n = 0}^{N-1} y[n + m H] \cdot w[n] \cdot e^{-i \frac{2\pi}{N} k n},$$

where $m$ is the index of the section, $N$ its length (the ``windowsize``), $w$ the window, and $H$ the *hop length*, i.e., the number of samples by which we move forward from one section to the next.
For a fixed $m$, this is just the [discrete Fourier transform](def-discrete-fourier-transform) of the section that starts at sample $mH$ and that is multiplied by the window $w$.
$\mathbf{C}$ is no longer a vector but a matrix.

There is an important trade-off, which resembles the uncertainty principle of quantum physics: we cannot measure time and frequency with arbitrary precision at once.
If we aim for precise timing, we must choose a small ``windowsize``.
But then there are only a few frequency bins which are far apart, and neighboring frequencies can no longer be distinguished.
This hurts most for low notes, whose frequencies are close together.
Conversely, if the ``windowsize`` is large, we can distinguish the frequencies but we no longer know precisely when they occur.

Usually, consecutive windows overlap, that is, $H < N$.
In SuperCollider, the argument ``hop`` is given as a fraction of the window size, e.g., ``hop: 0.5`` means $H = N/2$.

Furthermore, one can use different *window functions* (``wintype``).
SuperCollider supports **rectangular** ``-1`` windowing (simple but typically not recommended), **sine** ``0`` (default) windowing (typically recommended for phase-vocoder work), or **Hann** windowing ``1`` (typically recommended for analysis work).
The **sine** window is one half of a sine wave.
The **Hann** window is the square of it.
Therefore, it looks slimmer, similar to a bell, and it touches zero more smoothly at the edges.

Since we slice over the signal, we get a series of discrete Fourier transforms, one for each timestep.
Let us compute the *STFT* of the following audio signal.

```{code-cell} python3
:tags: [remove-input]

import IPython.display as ipd
import librosa

filename = librosa.example('nutcracker');
y, sr = librosa.load(filename);
ipd.Audio(filename)
```

I use a ``windowsize`` of 2048 samples and a ``hop`` length of 512.
Furthermore, I use the **Hann** window.
To convert the ``hop`` length and ``windowsize`` to units of seconds we have to divide it by the sample rate.

```{code-cell} python3
:tags: [remove-input]

filename = librosa.example('nutcracker')
x, sr = librosa.load(filename)

hop_length = 512
n_fft = 2048
C = librosa.stft(x, n_fft=n_fft, hop_length=hop_length);
print(f'shape of matrix C is {C.shape}')
```

The first number is the number of frequency bins, i.e., $2048/2 + 1 = 1025$ (the negative frequencies are left out), and the second one is the number of frames/windows in time.

(sec-spectrogram)=
### Spectrogram

In music processing, we often only care about the spectral magnitude and not the phase content.
The *spectrogram* shows the intensity of frequencies over time.
A *spectrogram* is simply the squared magnitude of the STFT:

$$\mathbf{S}[m,k] = |\mathbf{C}[m,k]|^2$$

The human perception of sound intensity is logarithmic in nature. 
Therefore, we often display it in [decibels](sec-intensity), i.e., on a logarithmic scale:

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-spectrogram
    caption: Spectrogram of the Nutcracker suite. 
---
S = librosa.amplitude_to_db(abs(C))

plt.figure(figsize=(15, 5))
librosa.display.specshow(S, sr=sr, hop_length=hop_length, x_axis='time', y_axis='linear', cmap=cmap)
plt.colorbar(format='%+2.0f dB');
```

(sec-mel-spectrogram)=
### Mel-spectrogram and MFCCs

The *Mel frequency cepstral coefficients* (MFCCs) are a compact representation of the frequency spectrum.
They reduce the full spectrum to its most important aspects.
On the way to them, we get another useful representation: the *Mel-spectrogram*.

MFCCs are used for speech, speaker or sound effect recognition or to analyse music to assign metadata to a song or a certain piece of music.
In the field of *machine learning*, they offer a nice representation of a sound, especially since spectrograms as well as MFCCs can be treated as images, which convolutional neural networks can deal with.

As we know, when we speak or when any sound is produced, different frequencies of sound are created.
These frequencies, when combined, form a complex sound wave. The human ear responds more to certain frequencies and less to others.
Specifically, a difference of 100 Hz is obvious for low notes but hardly noticeable at 10000 Hz.
This is the concept behind the *Mel scale*, which is a *perceptual scale of pitches* that approximates the human ear's response to different frequencies.


The calculation of the MFCCs consists of the following steps:

1. We compute the STFT and throw away the phase information.
2. We merge neighborhoods of frequencies into one bin by a set of band-pass filters called *Mel filter bank*. The bins get wider for higher frequencies to mimic the human ear. The result is the *Mel-spectrogram*.
3. We take the logarithm since our perception of loudness is logarithmic in nature.
4. We apply the *discrete cosine transform (DCT)*. The result is called the *Mel frequency cepstral coefficients*.

The figure shows the same steps; some implementations, like the one in the figure, take the logarithm before the Mel scaling.

```{figure} ../../../figs/sounddesign/math/mfcc-alg-dark.png
---
width: 250px
name: fig-mfcc-alg
---
Process to create MFCC features.
```

The *Mel filter bank* is a collection of overlapping triangular filters that are applied to this spectrum. These filters are not linearly spaced, because they're designed to mimic the nonlinear frequency resolution of the human auditory system, which is more fine-grained at lower frequencies and coarser at higher frequencies.

The *discrete cosine transform (DCT)* is used in the *MFCC* process as a kind of *compression* step to reduce the dimensionality of the output. 
It is used to transform the *log Mel spectrum* (the output of the Mel filter bank) into the so-called *cepstral domain*.
The outputs of the filters are not independent of each other; there's often a lot of correlation because the filters overlap.
The DCT removes most of this correlation, so that a few coefficients are enough.
Alternatively, one can use the *principal component analysis (PCA)* to achieve a similar effect.
The *DCT* is similar to the DFT, but whereas the DFT expresses a signal in terms of complex exponentials (i.e., sines and cosines), the DCT uses only cosines, and its result is real-valued.
Again, it is all about similarity: the shape of the log Mel spectrum is compared to cosines that get faster and faster.
The first coefficients describe the rough shape of the spectrum (which has a lot to do with the timbre, e.g., the vowel that is sung), while the later ones describe the fine details (which have more to do with the pitch).
Therefore, one often keeps only the first 13 or so.

The following plot shows a Mel-spectrogram, i.e., the result of the second step in decibels.
I use only 13 *Mel bands* to show the effect.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-mfcc
    caption: Mel-spectrogram of the Nutcracker suite using only 13 Mel bands.
---
M = librosa.feature.melspectrogram(y=x, n_fft=n_fft, hop_length=hop_length, sr=sr, n_mels=13, fmax=8000)

M_dB = librosa.power_to_db(np.abs(M));
plt.figure(figsize=(15, 5))
librosa.display.specshow(M_dB, x_axis='time', y_axis='mel', sr=sr, fmax=8000, cmap=cmap);
plt.colorbar(format='%+2.0f dB');
```

(sec-dft-vs-dtft)=
## Difference between DFT and DTFT

**Input:** The **DTFT** is applied to discrete-time signals of (potentially) infinite length. The **DFT** is applied to $N$ samples, which are treated as one period of a periodic signal.

**Output:** The result of the **DTFT** is a *continuous* and periodic function of frequency. The result of the **DFT** are $N$ numbers, i.e., it is *discrete* (and periodic, too).

**Mathematical representation:** The **DTFT** of a signal $x[n]$ is given by 

$$X(\omega) = \sum_{n=-\infty}^\infty x[n]e^{-i \omega n},$$

where $i$ is the imaginary unit, $n$ the time index, and $\omega$ the angular frequency in radians per sample.
The **DFT** of a signal $x[n]$ is given by

$$X[k] = \sum_{n=0}^{N-1} x[n]e^{-i \frac{2 \pi}{N} k n},$$

where $N$ is the number of points in the DFT, $k$ is the index in the frequency domain, and $n$ the time index.

**Purpose:** The **DTFT** is mostly a theoretical tool. We will use it to find out how a [filter](sec-lti-filters) affects *every* possible frequency. The **DFT** is the practical one: it can be computed by a computer, usually by the FFT.

The two are closely related.
If $x[n]$ is zero outside of $n = 0, \ldots, N-1$, both sums are the same for $\omega = 2\pi k/N$, that is,

$$X[k] = X\left(\frac{2\pi}{N} k\right).$$

In other words, the DFT consists of $N$ equally spaced samples of the DTFT.
This is the picket fence from above: the DTFT is the landscape, and the DFT shows us what we can see through the gaps.
