(sec-environments)=
# Environments

An [Environment](https://doc.sccode.org/Classes/Environment.html) is a collection of things that can be accessed by name.
When we start the SuperCollider IDE, it automatically creates an environment that can be evaluated by the following line:

```isc
currentEnvironment;
```

If this is your first evaluated command, the environment should be empty.
This environment contains variables, more specifically all *environment variables*.
A variable starting with a tilde is an environment variable, e.g.:

```isc
~number = 100;
```

If we re-evaluate the first statement, we can observe that ``currentEnvironment`` contains the value ``100`` and this value can be accessed via the name ``number``.
In fact ``~number`` is a shortcut for 

```isc
currentEnvironment.at(\number);
```

and an assignment like ``~number = 100;`` stands for

```isc
currentEnvironment.put(\number, 100);
```

We can create a fresh environment and push it onto the stack of environments.

Let us create an environment by using a *global variable* ``d``.
Then we push it onto the stack.
Additionally, let us create a new *environment variable* for the environment ``d``.

```isc
d = ();
d.push;
~number = 233;
```

If we re-evaluate

```isc
currentEnvironment
```

we can see the new variable.
Note that even though the names of these two variables are the same, they live in different environments.
If we call

```isc
d.pop;
```

we remove ``d`` from the stack and ``currentEnvironment`` is equal to the environment before we pushed ``d`` onto the stack.
``~number`` is now equal to ``100``.

## Exercises

Evaluate the code line by line, and make a guess before each line.

1. What do the lines marked with a question mark return?

   ```isc
   ~tempo = 120;
   d = (tempo: 90);
   d.push;
   ~tempo;     // ?
   d.pop;
   ~tempo;     // ?
   ```

2. Evaluate ``~tempo = 120;`` and then ``~tmepo;``. Why is this kind of typo so hard to find? What happens if you evaluate ``~tmepo + 1;``?
3. It is easy to forget ``pop``. Look up the method ``use`` in the documentation of [Environment](https://doc.sccode.org/Classes/Environment.html), and use it to read ``~tempo`` from ``d`` without ``push`` and ``pop``.
4. Create two environments, ``~calm`` and ``~wild``, for two versions of a piece. Both should contain a ``tempo`` and some ``notes``. Then write one function that prints the tempo and the notes, and evaluate it in both environments.

````{admonition} Solutions
:class: dropdown
**1.** First ``90``, because ``d`` is now the current environment. After ``d.pop``, it is ``120`` again. The two variables do not know each other.

**2.** ``~tmepo`` returns ``nil``, without any error. SuperCollider can not know that you meant something else. The error comes later, when somebody tries to calculate with ``nil``: ``Message '+' not understood``. If you read this message together with ``nil``, look for a typo in a name first.

**3.** ``use`` pushes the environment, evaluates the function, and pops the environment again, even if something goes wrong.

```isc
d = (tempo: 90);
d.use { ~tempo };   // 90
```

**4.** The function is written only once, but it finds other values in each environment.

```isc
(
~calm = (tempo: 60, notes: [60, 64, 67]);
~wild = (tempo: 180, notes: [60, 61, 66, 71]);

p = {
    ("tempo:" + ~tempo).postln;
    ("notes:" + ~notes).postln;
};

~calm.use(p);
~wild.use(p);
)
```
````
