# Homework 4: Algorithm W

The homework asks for type inference for mini-ML using Algorithm W. Unification
is destructive: when we learn that a type variable equals some type, we write it
into the variable's `def` field instead of building a separate substitution.
Every type that contains that variable sees the change right away.

The full code is in [`src/hw4.ml`](src/hw4.ml). The tests from the sheet are in
[`test/test_hw4.ml`](test/test_hw4.ml), and they all pass.

---

## 1. Normalization

**1.1 `head : typ -> typ`.** Return a type equal to `t` whose top is not a
defined variable.

As long as the top of the type is a variable with a definition, move to that
definition. Any other type is returned as it is. That means the same value is
returned, not a copy, which matters because the test checks `head ta == ta`.

**1.2 `canon : typ -> typ`.** Normalize the whole type, not just the top.

Take `head` of the type, then rebuild arrows and products from their
canonicalized parts. The result has no defined variables left. We use it to
print types and to compare them with `=`.

## 2. Unification

**2.1 `occur : tvar -> typ -> bool`.** Check whether variable `v` appears in
type `t`.

Walk the type and call `head` at every node, so that we look through defined
variables. `int` gives false, and a variable gives true only if it is `v`. For
an arrow or a product, check both sides.

**2.2 `unify : typ -> typ -> unit`.** Make two types equal, or raise
`UnificationFailure`.

Take `head` of both types, then:

| Case | Action |
|---|---|
| `int`, `int` or the same variable twice | nothing to do |
| a variable `v` and a type `t` | fail if `v` occurs in `t`, otherwise set `v.def <- Some t` |
| two arrows or two products | unify the left parts, then the right parts |
| anything else | fail |

The "same variable" case has to come before the variable case. Otherwise
`'a = 'a` would fail the occur check. The occur check rejects infinite types
like `'a = 'a -> 'b`, which come from programs such as `fun x -> x x`.

## 3. Free variables

**3.1 `fvars : typ -> Vset.t`.** The set of variables in a type that are still
undefined.

This is the same walk as `occur`, but it collects the variables into a set.
Because `head` is called first, defined variables are skipped and only the
variables inside their definitions are counted.

## 4. Typing environment

An environment maps each name to a type scheme, that is, a type plus the set of
its variables that are generalized ("for all"). It also stores the free
variables of all its entries so that they do not have to be recomputed.

**`empty`.** No bindings and no free variables.

**4.1 `add`.** Bind `x` to `t` without generalizing anything, and add the free
variables of `t` to the environment's set. This is used for function
parameters, because a parameter has a single type for the whole body.

**4.2 `add_gen`.** Bind `x` to `t` and generalize every free variable of `t`
that is not free in the environment. This is used for `let`.

The sheet warns that the stored set can be out of date, because some of its
variables may have been defined since they were added. So before using it, we
replace each variable `v` in the set with `fvars (Tvar v)`. Without this
update, the test `fun f -> fun x -> let y = f x in y` gets the wrong type.

**4.3 `find`.** Look up `x` and give it a fresh copy of its scheme
(instantiation).

First build a map (`Vmap`) from each generalized variable to one new variable.
Then walk the type and replace through the map. Since every occurrence of a
variable goes through the same map entry, `'a -> 'a` becomes `'p -> 'p`, not
`'p -> 'q`. Variables that are not generalized are kept as they are.

## 5. Algorithm W

**5.1 `w : env -> expression -> typ`.** There is one rule for each construct:

| Expression | Type |
|---|---|
| `x` | `find x env` |
| `n` | `int` |
| `+` | `int * int -> int` |
| `fun x -> e` | new `'a`, type `e` with `x : 'a` (using `add`), result `'a -> t` |
| `e1 e2` | type both, new `'b`, unify `t1` with `t2 -> 'b`, result `'b` |
| `(e1, e2)` | `t1 * t2` |
| `let x = e1 in e2` | type `e1`, then type `e2` with `x` generalized (using `add_gen`) |

All the checking happens in `unify`. `typeof e = canon (w empty e)` types a
closed expression and returns its type in clean form.

The difference between `fun` and `let` is what the negative tests check:

- `let id = fun x -> x in (id 1, id (1, 2))` is accepted. `id` is generalized,
  so each use gets its own copy of `'a -> 'a`.
- `fun x -> (x 1, x (1, 2))` is rejected. `x` is a parameter, so both uses
  share one `'a`, and `int` cannot be unified with `int * int`.
- `fun x -> let z = x in (z 1, z (1, 2))` is rejected for the same reason.
  `z`'s type variable belongs to `x`, which is still in the environment, so it
  is not generalized.

## Test output

```
[ok] 1   normalization (head, canon)
[ok] 2   unification (occur, unify)
[ok] 2   unification failures
[ok] 3   free variables (fvars)
[ok] 4   typing environment (add, add_gen, find)
[ok] 5   algorithm W, well-typed programs
[ok] 5   algorithm W, ill-typed programs

1                                          : int
fun x -> x                                 : '50 -> '50
fun x -> x + 1                             : int -> int
let id = fun x -> x in (id 1, id (1, 2))   : int * (int * int)
fun f -> fun x -> let y = f x in y         : ('59 -> '60) -> '59 -> '60

All tests passed.
```

The numbers such as `'50` are the ids of fresh variables. Earlier tests already
created many variables, so the ids are large.
