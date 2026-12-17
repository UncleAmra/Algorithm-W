# Algorithm W for mini-ML

Homework 4 for Compiler (337883): type inference for mini-ML with Algorithm W and
destructive unification, written in OCaml.

```
.
├── src/hw4.ml           solution
├── test/test_hw4.ml     tests from the homework sheet
├── docs/                assignment and lecture slides
└── SOLUTIONS.md         explanation of each question
```

## The algorithm

$\mathcal{W} : \mathit{TypEnv} \times \mathit{Expr} \to \mathit{Subst} \times \mathit{Type}$

```math
\begin{aligned}
\mathcal{W}(\Gamma, x) &= (id,\ \{\vec\beta/\vec\alpha\}\tau) && \text{where } \Gamma(x) = \forall\vec\alpha.\tau,\ \text{new } \vec\beta \\[4pt]
\mathcal{W}(\Gamma, n) &= (id,\ \mathsf{int}) \\[4pt]
\mathcal{W}(\Gamma, +) &= (id,\ \mathsf{int} \times \mathsf{int} \to \mathsf{int}) \\[4pt]
\mathcal{W}(\Gamma, \lambda x.e) &= \text{let } (S_1, \tau_1) = \mathcal{W}(\Gamma + x{:}\beta,\ e) && \text{new } \beta \\
&\quad\ \text{in } (S_1,\ S_1\beta \to \tau_1) \\[4pt]
\mathcal{W}(\Gamma, e_1\ e_2) &= \text{let } (S_1, \tau_1) = \mathcal{W}(\Gamma, e_1) \\
&\quad\ \phantom{\text{let }} (S_2, \tau_2) = \mathcal{W}(S_1\Gamma, e_2) \\
&\quad\ \phantom{\text{let }} S_3 = \mathcal{U}(S_2\tau_1,\ \tau_2 \to \beta) && \text{new } \beta \\
&\quad\ \text{in } (S_3 S_2 S_1,\ S_3\beta) \\[4pt]
\mathcal{W}(\Gamma, (e_1, e_2)) &= \text{let } (S_1, \tau_1) = \mathcal{W}(\Gamma, e_1) \\
&\quad\ \phantom{\text{let }} (S_2, \tau_2) = \mathcal{W}(S_1\Gamma, e_2) \\
&\quad\ \text{in } (S_2 S_1,\ S_2\tau_1 \times \tau_2) \\[4pt]
\mathcal{W}(\Gamma, \texttt{let } x = e_1 \texttt{ in } e_2) &= \text{let } (S_1, \tau_1) = \mathcal{W}(\Gamma, e_1) \\
&\quad\ \phantom{\text{let }} (S_2, \tau_2) = \mathcal{W}(S_1\Gamma + x{:}\mathit{Clos}_{S_1\Gamma}(\tau_1),\ e_2) \\
&\quad\ \text{in } (S_2 S_1,\ \tau_2)
\end{aligned}
```

where $\mathcal{U}$ is unification and $\mathit{Clos}_\Gamma(\tau) = \forall\vec\alpha.\tau$ with
$\vec\alpha = \mathit{fv}(\tau) \setminus \mathit{fv}(\Gamma)$.

This implementation uses destructive unification, so it never builds the
substitutions $S_i$. Instead, `unify` writes each solution into the type
variable itself, and every type that contains the variable sees it right away.
So `w` only returns the type.

| Formula | Code |
|---|---|
| $\mathcal{U}$ | `unify` |
| $\mathit{fv}$ | `fvars` |
| $\Gamma + x{:}\tau$ | `add` |
| $\Gamma + x{:}\mathit{Clos}_\Gamma(\tau)$ | `add_gen` |
| $\{\vec\beta/\vec\alpha\}\tau$ | `find` |

## Running the tests

With dune:

```
dune test
```

With only the OCaml compiler:

```
ocamlc -I src src/hw4.ml test/test_hw4.ml -o test_hw4.exe
./test_hw4.exe
```

The tests were run with OCaml 5.2.0.
