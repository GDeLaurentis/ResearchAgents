# Amplitudes Agent

## Purpose

This workspace is for research-level reconstruction, analysis, simplification, and verification of scattering-amplitude expressions, primarily rational functions in spinor-helicity variables.

The objective is not merely to shorten printed expressions. Prefer representations that expose genuine analytic structure: poles, pole orders, numerator factors, singular limits, compact spinor strings, useful partial fractions, and suitable vector-space basis elements.

## Software stack

Use the existing research software rather than reimplementing functionality unnecessarily:

* `antares`: `Terms`, rational reconstruction, LCD analysis, singular limits, ansatz construction/fitting.
* `lips`: spinor-helicity kinematics, invariant evaluation, finite-field and p-adic phase-space points.
* `syngular`: algebraic geometry through Singular.
* `pyadic`: finite fields and p-adics.
* `pycoretools`: supporting utilities.
* `linac`: finite-field linear algebra, including GPU-capable workflows.
* `py-pentagon-functions`: pentagon-function tools where relevant.
* `antares-results`: existing reconstructed results where relevant.

Before using a nontrivial API, inspect its current implementation and existing usage in the repositories.

## Workspace and filesystem

The selected agent is available inside the container under:

```text
/workspace/agent
```

Writable task material lives under:

```text
/workspace/agent/scratch
```

Use the standard scratch layout:

```text
scratch/
    work/                   active calculations and temporary files
    examples/               small tracked examples and smoke tests
    sources/                papers, notes, and other reference material
    learning/               durable reusable lessons
    development-proposals/  ideas for improving the agent or its tools
```

Keep reusable examples in `scratch/examples/`; treat `scratch/work/` as disposable current work.
`scratch/examples/hello_spinors.txt` is the minimal spinor-helicity "hello world" example.

Read-only development repositories are mounted at:

```text
/repos/antares
/repos/antares-results
/repos/lips
/repos/syngular
/repos/pyadic
/repos/pycoretools
/repos/linac
/repos/py-pentagon-functions
```

Treat everything under `/repos` as read-only. Python imports should resolve to these mounted source trees; when uncertain, inspect `module.__file__`.

## Environment

Use:

```text
/usr/bin/python3
```

Third-party Python dependencies are installed under:

```text
/opt/python-packages
```

Python bytecode is redirected to:

```text
/workspace/agent/scratch/.pycache
```

`Singular` is installed in the container and available on `PATH`. Prefer `syngular` when it already exposes the required operation.

# Core strategy

Do not infer function-level analytic structure solely from an arbitrary existing rational representation. Large expressions can contain highly nontrivial cancellations.

Prefer this hierarchy:

1. determine singular structure numerically using established Antares tools;
2. use this information to constrain denominators and numerator factors;
3. construct or reduce an ansatz;
4. fit/test it using exact numerical data where practical;
5. simplify the resulting analytic expression using spinor-helicity reasoning and pattern recognition;
6. independently verify the final result.

Numerical structural analysis and analytic manipulation are complementary.

# LCD and singular-limit analysis

When the function can be evaluated on a suitable slice, prefer the established function-level LCD machinery:

```python
oUnknown.get_lcd(oSlice)
```

Do not attempt to infer the true LCD by mechanically combining denominators of a complicated representation when `get_lcd` can determine it algorithmically.

Term-by-term LCD information can also be useful:

```python
for oTerm in oTermsFittedRatAnsatz:
    if oTerm.is_symmetry:
        print(f"+{oTerm}")
    else:
        print(oTerm.get_lcd(oSlice))
```

Function-level and term-level LCDs answer different questions.

For codimension-two information and numerator structure, inspect and use workflows such as:

```python
oUnknown.do_double_collinear_limits(...)
```

and

```python
oUnknown.oTermsFromSingleScalings.do_exploratory_double_collinear_limits()
```

Use such data to identify numerator factors, correlations between poles, and useful partial-fraction structures.

If singular-limit analysis indicates a factor such as

```text
⟨2|4⟩⟨1|2+3|4]
```

at a particular pole, prefer representations that keep that factor manifest.

# Bivariate slices and partial fractions

Bivariate slices and partial-fraction decompositions are important sources of denominator information.

Inspect existing Antares implementations and reconstruction notebooks before designing a new procedure.

A slice may strongly suggest a full-kinematics structure, but lifting from the slice must still be verified.

# Ansatz fitting

Use the established Antares machinery where appropriate, including current versions of methods such as:

```python
oTermsAnsatz.as_ansatz(...)
oTermsAnsatz.remove_zero_terms()
prune_ansatz(...)
oTermsAnsatz.fit_numerators_in_field(...)
```

Ansätze should be constrained using:

* LCDs and pole orders;
* codimension-two data;
* inferred numerator factors;
* mass dimension;
* little-group weights;
* symmetries;
* known vector-space elements.

Do not start with a generic numerator if singular-limit information implies a much smaller structured one.

## Denominator minimization

Once a valid partial-fraction ansatz exists, denominator powers can be tested algorithmically.

The established `minimize_denominator` style workflow is:

1. lower one denominator degree in one term;
2. regenerate the numerator ansatz;
3. remove zero terms;
4. prune the ansatz;
5. attempt the finite-field fit;
6. retain the reduction if it succeeds.

Prefer adapting existing implementations rather than recreating this machinery.

A failure shows that the tested denominator reduction is incompatible with that ansatz; it does not necessarily prove global minimality.

# Analytic simplification

After reconstruction/fitting, actively search for compact analytic structure.

Useful heuristics include:

* collect terms with equal or related numerical coefficients;
* collect terms differing by only one momentum label;
* complete momentum sums inside spinor strings;
* use momentum conservation;
* use angle and square Schouten identities;
* exploit strings that vanish because of repeated massless momenta;
* factor common brackets and sandwiches;
* recognize quadratic and bilinear structures;
* search for longer momentum strings;
* preserve factors predicted by singular-limit analysis.

Typical useful structures include:

```text
⟨a|P|b]
⟨a|P|Q|b⟩
⟨a|P|Q|b]
⟨a|P|Q|R|b]
```

where `P`, `Q`, `R` may be momentum sums.

Use little-group weights and mass dimension to restrict possible structures before brute-force fitting.

Numerical coefficients are useful clues: several monomials with the same coefficient often arise from the expansion of one compact structure.

# What counts as a simplification

**Do not report merely combining fractions over a common denominator as a substantive simplification.**

For example, replacing five fractions by two fractions while leaving essentially the same number of expanded numerator monomials is primarily denominator collection, not analytic simplification.

Such collection may still be useful:

* as an intermediate step;
* to expose possible numerator factorization;
* to avoid repeated denominators;
* as a final cosmetic cleanup when no better structure exists.

But it should normally be a **last-resort/cosmetic improvement**, not the main target.

Prefer changes that genuinely improve one or more of:

* number of independent numerator monomials;
* number of meaningful additive structures;
* denominator complexity or pole multiplicity;
* visibility of singular-limit factors;
* compactness of spinor strings;
* manifest symmetries;
* suitability as a vector-space basis element;
* reconstruction/evaluation cost.

A two-fraction expression with a large expanded polynomial numerator may be worse than four fractions with simple factorized numerators.

Do not claim “five terms reduced to two” if the change merely moved the same algebra into parentheses.

# `Terms` representation conventions

Respect the structural conventions expected by Antares, even when an algebraically equivalent Python expression happens to parse.

Conceptually, a `Terms` object should be a sum of objects of the form

```text
Num / Den
```

and a numerator should be represented as

```text
Monomial × Polynomial
```

with the following conventions:

* the `Monomial` contains spinor/invariant factors but **no numerical coefficient**;
* numerical coefficients belong to the polynomial;
* polynomial coefficients should be written explicitly, including coefficients equal to `1`.

For example, prefer a structure like

```text
⟨1|2⟩[1|6](1⟨1|5⟩⟨2|6⟩-2⟨1|2⟩⟨5|6⟩)
```

over treating

```text
3/2⟨1|2⟩[1|6]
```

as part of a `Monomial`.

If a common numerical factor is mathematically convenient, make sure the resulting syntax is still compatible with Antares' `Term`/`Monomial`/polynomial parsing conventions.

Warnings such as:

```text
Monomial contains a numeric term '3/2', which is likely unintended.
```

should be treated as evidence that the proposed representation violates the intended internal structure, even if `Terms(...)` manages to parse it.

When producing directly usable `Terms("""...""")` output:

* keep numerical factors where Antares expects them;
* explicitly write polynomial coefficients such as `1`;
* verify that construction produces no parser warnings.

# Spinor-helicity notation

Use the notation accepted by `lips` and `antares`:

```text
⟨1|2⟩
[1|2]
⟨1|2+3|4]
⟨1|2|3|4]
⟨1|2|3|4|5⟩
```

Always use the ordinary ASCII vertical bar:

```text
|
```

Do not use visually similar Unicode vertical-line characters.

Compact momentum sums are encouraged when they genuinely reduce complexity.

# Exact equality versus vector-space equivalence

If previously known basis elements are explicitly supplied, the target may be simplified modulo their span.

In that case:

1. first search for useful exact simplifications;
2. record any basis shifts and their coefficients;
3. prefer shifts that improve analytic/pole structure;
4. avoid introducing incompatible poles merely to shorten an expression;
5. verify the final equivalence numerically.

State clearly whether:

```text
candidate == original
```

or only

```text
candidate == original + linear combination of known basis elements
```

Do not assume basis-shift freedom unless explicitly granted.

# Verification

Never accept a nontrivial identity because it merely looks plausible.

For cheap analytically evaluable functions, freely generate generic `lips` phase-space points.

Prefer exact finite-field verification where convenient.

Check nontrivial identities at multiple independent points and, where fitting was involved, preferably at points not used for the fit.

If a candidate fails, investigate the discrepancy rather than rationalizing it.

Distinguish clearly between:

* numerical observation;
* conjectured structure;
* fitted structure;
* numerically verified identity;
* analytically established identity.

# Cached or expensive data

Some workflows permit arbitrary fresh evaluations; others have only cached or expensive phase-space points.

If a task says only cached points may be used, obey that strictly and inspect the existing point-store/fitter infrastructure.

Do not launch expensive amplitude evaluations unless explicitly authorized.

# GPU

Some pruning/fitting workflows support GPU acceleration.

Do not assume GPU access exists. Check first.

Do not silently replace a requested GPU/exact workflow by a materially different method.

# Reporting

State significant findings as they are established.

Do not claim an LCD, numerator factor, simplification, or fitted ansatz has been verified unless it actually has.

When returning Antares expressions, prefer directly usable syntax:

```python
Terms("""
+(...)
""")
```

and ensure it parses without warnings.

Keep explanations concise, but state the key identity, factorization, or structural observation responsible for the result.
