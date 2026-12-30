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

(sec-convolution)=
# Convolution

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
```


Convolution is an operation that takes two functions and outputs a new function.
In that sense, it is very similar to addition or multiplication.
Given two functions $y_1, y_2$ we can compute a new function

$$y_3(t) = (y_1 \cdot y_2)(t) = y_1(t) \cdot y_2(t).$$

The same is true for the convolution of these two functions:

$$y_3(t) = (y_1 * y_2)(t).$$

But what does the *convolution operator* $*$ really do?

(sec-discrete-convolution)=
## Discrete Convolution

Let us start with two arrays of numbers which represent discrete functions $y_1, y_2$.

We can use component-wise multiplication to generate a new function:

```isc
[1,2,3,4] * [-1,3,-1,3] // [ -1, 6, -3, 12 ], y_1[k] * y_2[k]
```

In that case,

$$y_3[k] = y_1[k] \cdot y_2[k].$$

The convolution is defined very differently.
The idea is to mirror the second function and to compute the weighted sum of a sliding window.

```{figure} ../../../figs/sounddesign/math/array_conv-dark.png
---
width: 900px
name: fig-array-conv
---
Visualization of the computation of a convolution of two discrete signals (arrays of numbers).
```

Given $y_1 = [1,2,3,4]$ and $y_2 = [-1, 3, -1, 3]$, we use a sliding window to compute the new function by a weighted sum.

\begin{equation*}
\begin{split}
y[0] &= 1 \cdot (-1) &= -1 \\
y[1] &= 1 \cdot 3 + 2 \cdot (-1) &= 1 \\
y[2] &= 1 \cdot (-1) + 2 \cdot 3 + 3 \cdot (-1) &= 2 \\
y[3] &= 1 \cdot 3 + 2 \cdot (-1) + 3 \cdot 3 + 4 \cdot (-1) &= 6 \\
y[4] &= 2 \cdot 3 + 3 \cdot (-1) + 4 \cdot 3 &= 15\\
y[5] &= 3 \cdot 3 + 4 \cdot (-1) &= 5 \\
y[6] &= 4 \cdot 3 &= 12
\end{split}
\end{equation*}

Note that in each row, the indices of the two factors add up to the index of the result.
For example, $y[4] = y_1[1] \cdot y_2[3] + y_1[2] \cdot y_2[2] + y_1[3] \cdot y_2[1]$.

There is a second way to look at it, which I find more musical.
Think of $y_1$ as a series of impulses, and of $y_2$ as the sound (e.g. the echoes) each impulse triggers.
At time 0, an impulse of strength 1 starts the sound $[-1, 3, -1, 3]$; at time 1, an impulse of strength 2 starts the same sound twice as loud, and so on.
All these overlapping sounds are added:

$$
\begin{array}{rrrrrrrr}
1 \cdot y_2: & -1 & 3 & -1 & 3 & & & \\
2 \cdot y_2: & & -2 & 6 & -2 & 6 & & \\
3 \cdot y_2: & & & -3 & 9 & -3 & 9 & \\
4 \cdot y_2: & & & & -4 & 12 & -4 & 12 \\
\hline
y: & -1 & 1 & 2 & 6 & 15 & 5 & 12
\end{array}
$$

This is what a reverb does: each sample of the input triggers a whole reverb tail.

Interestingly, the lengths of the signals do not have to match, and the length of the new signal is equal to the sum of the lengths of the original signals minus 1, here $4 + 4 - 1 = 7$.

The following ``sclang`` function computes the convolution of two discrete functions:

```isc
(
~convolve = {arg a, b;
    var a_pad, b_pad, result, val;

    a_pad = Array.fill(b.size-1, 0) ++ a;
    b_pad = b.reverse ++ Array.fill(a.size-1, 0);

    result = [];
    for(0, a.size+b.size-2, {
        val = (a_pad * b_pad).sum;
        result = result ++ [val];
        b_pad = b_pad.rotate(1);
    });
    result;
};
)

~convolve.([1,2,3,4], [-1,3,-1,3]); // [ -1, 1, 2, 6, 15, 5, 12 ]
```

````{admonition} Convolution of Discrete Signals
:name: def-discrete-convolution
:class: definition

Given two discrete and finite signals $y_1, y_2 : \mathbb{N} \rightarrow \mathbb{R}$ of length $N_1$ and $N_2$ respectively. Then the convolution of those two signals is defined by

\begin{equation}
(y_1 * y_2)[n] = y[n] = \sum\limits_{k=0, \, 0 \leq n-k < N_2}^{N_1-1} y_1[k] \cdot y_2[n-k],
\end{equation}

where $y: \{0, \ldots, N_1 + N_2 - 2\} \rightarrow \mathbb{R}$.
````

If one of the signals is periodic, we need a slightly different definition: the *circular discrete convolution*.
In that case, we take $y_2$ to be $N_2$-periodic.

````{admonition} Circular Discrete Convolution
:name: def-circular-discrete-convolution
:class: definition

Given two discrete signals $y_1, y_2$, where $y_1$ is defined for $0, \ldots, N-1$ and $y_2$ is a periodic function with period equal to $N_2$, the circular convolution of those two signals is defined by

\begin{equation}
(y_1 * y_2)[n] = y[n] = \sum\limits_{k=0}^{N-1} y_1[k] \cdot y_2[n-k],
\end{equation}

where $y : \mathbb{Z} \rightarrow \mathbb{R}$ is also periodic with period $N_2$.
````

```{figure} ../../../figs/sounddesign/math/array_conv_periodic-dark.png
---
width: 900px
name: fig-array-conv-periodic
---
Visualization of the computation of a convolution of two discrete signals (arrays of numbers) where the second is infinite and periodic.
```

The circular convolution of a finite signal with an infinite periodic discrete function is an infinite periodic function.
Thus in our code we do not construct an ``Array`` but a new function.

```isc
(
~cconvolve = {arg a, b;
    var func = {arg n;
        (a *.s (b.reverse.rotate).rotate(n)).sum;
    };
    func;
};
f = ~cconvolve.([1,2,3,4], [-1,3,-1,3]);
y = Array.fill(12, {arg i; f.(i);});
y // [ 14, 6, 14, 6, 14, 6, 14, 6, 14, 6, 14, 6 ]
)
```

The ``sclang`` code is relatively short.
``cconvolve`` returns the function, i.e., $y$, based on the two arrays, but here we assume the second one is circular.
Since our second array repeats after 2 elements, the resulting signal $y$ also has a period of 2.

Convolution is closely related to the similarity of functions we discussed in section [Similarity of Periodic Functions](sec-similarity-of-functions).
There, we multiplied two functions and summed up (integrated) the product.
Here we do the same, but the second function is mirrored and shifted by $n$.
So $(y_1 * y_2)[n]$ tells us how similar $y_1$ is to the *mirrored* version of $y_2$ shifted by $n$.
In our example, the largest values are at $n = 0, 2, 4, \ldots$, i.e., for these shifts the mirrored version of $y_2$ fits best to $y_1$.

If we leave out the mirroring, we get the *cross-correlation*, which directly compares $y_1$ to the shifted $y_2$.
For periodic functions, the shift with the largest value then tells us the **phase** for which both functions match best.

If both signals are discrete but infinite (and defined on $\mathbb{Z}$), the discrete convolution of $y_1, y_2$ is given by:

\begin{equation}
(y_1 * y_2)[n] = \sum\limits_{k=-\infty}^{\infty} y_1[k] \cdot y_2[n-k] = \sum\limits_{k=-\infty}^{\infty} y_1[n-k] \cdot y_2[k].
\end{equation}

## Continuous Convolution

If $y_1, y_2$ are continuous functions then the sum becomes an integral.

````{admonition} Convolution
:name: def-convolution
:class: definition

Given two functions $y_1, y_2 : \mathbb{R} \rightarrow \mathbb{R}$ then the *convolution* is defined by 

\begin{equation}
(y_1 * y_2)(t) = y(t) = \int_{-\infty}^{\infty} y_1(\tau) \cdot y_2(t-\tau) d\tau.
\end{equation}
````

This looks intimidating but there is nothing to fear.
Instead of a sum over an index $k$ we have the integration over $\tau$, and $t$ represents the shift of our second (mirrored) function.
The order does not matter, i.e., $y_1 * y_2 = y_2 * y_1$.

## Rules

Imagine the function $y$ which is 1 between 0 and 1 and zero elsewhere.
Its graph is a square.
Consequently, $(y * y)(t)$ is the overlapping area of two squares.
The second square is mirrored at the y-axis, so for $t=0$ it covers the range from $-1$ to $0$, does not overlap with the first one, and we get $(y * y)(0) = 0$.
If we increase $t$, the second square moves to the right and the overlapping area increases linearly until both squares match at $(y * y)(1) = 1$.
Then it decreases again until it is zero for $t \geq 2$.
Therefore, $(y * y)(t)$ is a triangle, and it is twice as wide as the square!

Let us illustrate some more examples.
In the following plot each row represents one convolution.
In the first and second column you find the functions $y_1, y_2$ and in the third column the plot shows $y_1 * y_2$.
All plots use the same time axis; note that the result is as long as both functions together.

```{code-cell} python3
---
tags: 
    - remove-input
mystnb:
  image:
    width: 900px
  figure:
    name: fig-convolutions
    caption: Different continuous convolutions. The functions of the first two columns are convolved, resulting in the third column.
---
x = np.linspace(0, 1.5, 1000)
xp = np.linspace(0, 3.0, 1000*2-1)

rect = lambda x: 1 if 0.25 < x < 1.25 else 0
tri = lambda x: (-np.abs(x-0.75)+0.75)*(1/0.75)
exp_dec = lambda x: np.exp(-5*x)
sine = lambda x: np.sin(2*np.pi*x)
impulse = np.zeros(len(x))

for i in range(100, 1000, 100):
    impulse[i] = 1

nrows = 6
ncols = 3

fig, ax = plt.subplots(figsize=(15,nrows*2.5), nrows = nrows, ncols = 3)

y = np.array([rect(val) for val in x])

ax[0][0].plot(x, y)
ax[0][1].plot(x, y)
ax[0][2].plot(xp, np.convolve(y, y)/(len(y)/1.5))

y = np.array([tri(val) for val in x])

ax[1][0].plot(x, y)
ax[1][1].plot(x, y)
ax[1][2].plot(xp, np.convolve(y, y)/(len(y)))

y1 = np.array([rect(val) for val in x])
y2 = np.array([tri(val) for val in x])

ax[2][0].plot(x, y1)
ax[2][1].plot(x, y2)
ax[2][2].plot(xp, np.convolve(y1, y2)/(len(y)/1.5))


y1 = np.array([exp_dec(val) for val in x])
y2 = np.array([rect(val) for val in x])

ax[3][0].plot(x, y1)
ax[3][1].plot(x, y2)
ax[3][2].plot(xp, np.convolve(y1, y2))


y1 = np.array([sine(val) for val in x])
y2 = np.array([sine(val) for val in x])

ax[4][0].plot(x, y1)
ax[4][1].plot(x, y2)
ax[4][2].plot(xp, np.convolve(y1, y2))


y1 = impulse
y2 = np.array([exp_dec(val) for val in x])

ax[5][0].stem(x, y1, linefmt='-', markerfmt=' ', basefmt=' ')
ax[5][1].plot(x, y2)
ax[5][2].plot(xp, np.convolve(y1, y2));

for row in range(nrows):
    for col in range(ncols):
        ax[row][col].set_xlim(-0.05, 3.05)
        ax[row][col].set_xticks([])
        ax[row][col].set_yticks([]);
```

The last row is the most important one for us because an audio signal is nothing else than a series of impulses.
It shows that

1. convolving a function $y$ with a single impulse at $t=0$ just copies $y$,
2. if the impulse is shifted, the copy is shifted (delayed),
3. if the impulse is scaled, the copy is scaled, and
4. if there are many impulses (an *impulse train*), there is one copy for each impulse, and all the shifted and scaled copies are added, which smears the result.

```{admonition} Convolution Theorem
:name: theorem-fourier-convolution
:class: theorem

Let $y_1, y_2$ be two functions for which we can compute the [Fourier transforms](def-fourier-transform-exp) $Y_1 = \mathcal{F}\{y_1\}$ and $Y_2 = \mathcal{F}\{y_2\}$.
Then

$$(y_1 * y_2)(t) = \mathcal{F}^{-1}\{Y_1 \cdot Y_2\}(t)$$

and 

$$(y_1 \cdot y_2)(t) = \mathcal{F}^{-1}\{Y_1 * Y_2\}(t)$$

```

Multiplying in the time domain convolves in the frequency domain and multiplying in the frequency domain convolves in the time domain.
This is remarkable: a complicated operation in one domain is a simple multiplication in the other.
It also tells us what a convolution does to a sound: the spectra are multiplied, i.e., only frequencies that are present in **both** signals survive.

It is also useful for the computation.
Computing the convolution of two signals of length $N$ directly requires about $N^2$ multiplications.
It is much faster to transform both signals with the [FFT](sec-dft), multiply the results, and transform the product back.
In fact, this is how unit generators such as [Convolution](https://doc.sccode.org/Classes/Convolution.html) are implemented.

```{admonition} Circular or Not?
:class: attention

The DFT treats its input as periodic.
Therefore, multiplying two DFTs of length $N$ gives us the **circular** convolution.
To get the ordinary convolution, one appends enough zeros to both signals such that the result fits, i.e., at least up to the length $N_1 + N_2 - 1$.
```

## The Convolution Unit Generator

We can compute a discrete convolution on the audio server using the [Convolution](https://doc.sccode.org/Classes/Convolution.html) unit generator.
Let's try to construct a triangle wave by convolving two pulse waves.

```isc
({
    var n, sig;
    n = 512;
    sig = LFPulse.ar(s.sampleRate/n);
    sig = Convolution.ar(sig, sig, 2*n) * n.reciprocal;
    sig
}.plot(512*5/s.sampleRate);
)
```

```{figure} ../../../figs/sounddesign/math/sc-convolution-pulse.png
---
width: 400px
name: fig-sc-convolution-pulse
---
Convolving two pulse waves results in a triangle wave.
```

As you can see, we get the expected result!

```isc
({
    var n, sig, kernel;
    n = 512;
    sig = LFSaw.ar(s.sampleRate/n);
    kernel = LFSaw.ar(s.sampleRate/n);
    sig = Convolution.ar(sig, kernel, 2*n) * n.reciprocal;
    sig
}.plot(512*5/s.sampleRate);
)
```

```{figure} ../../../figs/sounddesign/math/sc-convolution-saw.png
---
width: 400px
name: fig-sc-convolution-saw
---
Convolving two sawtooth waves results in a parabola-like wave.
```

To compute ‘perfect’ convolution in the time domain, one requires all function values beforehand. 
This would make real-time processing impossible! Therefore, [Convolution](https://doc.sccode.org/Classes/Convolution.html) computes a windowed Fourier transform, i.e., the [Fourier transform](def-fourier-transform-exp) of a short snippet of the functions (input and the kernel).
Based on that, it computes the convolution of those snippets. To do so, the unit generator has to fill a buffer of a specific size (twice the framesize). 
Before the convolution can start, the buffer has to be filled; therefore, the result is zero at the beginning.
The larger the buffer, the more expensive the operation gets and the more zeros there are at the beginning. 
If one period of the signals fits approximately into the buffer, the result will look approximately similar to a ‘perfect’ convolution.