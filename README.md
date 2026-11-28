# Calc 991 (free, offline scientific calculator for Flutter)

A free, fully offline scientific calculator modeled on fx-991 class features:
natural 2D textbook display, CAS-powered symbolic calculus, graphing & plot
analysis, TABLE mode, solvers, matrices, statistics & distributions, base-N,
40 physical constants, and 130+ unit conversions. **No backend, no network, no ads.**

```
flutter pub get
flutter analyze
flutter test
flutter run
```

## 1. Architecture & Libraries

| Area | Chosen | Why |
|---|---|---|
| Parsing & numeric eval | Custom parser + evaluator (`lib/engine/parser.dart`, `evaluator.dart`) | Exact implicit multiplication, complex polar `∠`, DEG/RAD/GRA, AST-to-LaTeX |
| Symbolic CAS | **`exath_engine` (`^1.0.1`)** behind `SymbolicBackend` (`exath_symbolic_backend.dart`) + `BuiltinSymbolic` fallback (`symbolic.dart`) | Dual MIT/Apache-2.0 Rust engine with prebuilt offline FFI (Android/iOS/Windows/Linux/macOS) & WASM (Web); verified antiderivative gate returns `"Not supported yet"` instead of wrong answers |
| 2D natural editor | Custom `MathDoc` tree (`lib/engine/math_doc.dart`) + `flutter_math_fork` | Cursor movement (`◀ ▲ ▼ ▶`) inside fractions, roots, powers, integrals, derivatives, limits, sums, and logs |
| Matrix & distributions | **`data` (`^0.15.2`, MIT)** + 15-digit Gauss-Legendre/continued-fraction `erfc` | General real/complex eigenvalues, LU, QR, `rref`, and high-precision Normal/Binomial/Poisson |
| Unit conversions | **`units_converter` (`^3.3.2`, MIT)** + 20-category registry (`units.dart`) | 130+ conversions including nonlinear Temperature and Fuel Consumption |
| Graphing & analysis | Custom `GraphPainter` + `graph_analysis.dart` | Roots, local extrema, intersections, tangent lines, definite area shading, and TABLE mode |
| State & storage | `provider` + `shared_preferences` | Persists history, angle, Fix/Sci/Norm, complex format, mode, and variables `A–F, X, Y, M` |

## 2. Implemented Features

* **Symbolic CAS**: Derivatives, u-substitution, integration by parts, partial fractions, trig powers & radicals, definite integrals (exact or adaptive Simpson), symbolic/L'Hôpital limits, `simplify`, `expand`, `factor`, `taylor`, and parametric symbolic `solve`.
* **True 2D Template Editor**: Navigate inside fractions, `√`, `ⁿ√`, `xʸ`, `logₐ`, `∫` (definite & indefinite), `d/dx`, `lim`, `Σ`, `Π` with on-screen arrows or hardware keyboard.
* **Graph Analysis & TABLE Mode**: Roots, local min/max, intersections, tangent lines, definite area shading, pan/pinch zoom/trace, plus `f(x), g(x)` value table with `"Plot in Graph"`.
* **MODE, SETUP, STO/RCL, Number Formats**: `MODE` menu (COMP, CMPLX, STAT, BASE-N, EQN, MATRIX, TABLE, VECTOR, DIST), `SETUP` (DEG/RAD/GRA, Fix 0–9, Sci 1–10, Norm 1/2, Exact/Decimal, `a+bi` / `r∠θ`), `STO`/`RCL`/`M+`/`M−` for `A–F, X, Y, M`, polar `∠` entry.
* **Matrix, Vector, Stats, Distributions & Base-N**: Interactive `1×1`–`4×4` grid editor, eigenvalues/eigenvectors, `rref`, LU, QR, rank; `x/y/FREQ` table editor with scatter plot + regression overlay; dedicated Normal/Binomial/Poisson distribution screen; 32-bit bitwise Base-N logic.
* **40 Physical Constants & 130+ Units**: Full CODATA 2018 constants with search/category filter and direct insertion into the calculator expression; 20-category unit converter with swap and insert.
