<div align="center">

# Brake Fluid Tester — MATLAB / Simulink

**Simulation of a boiling-point brake fluid tester:**
heat a sample in a closed measuring tube, record the vapour pressure, and derive the boiling point and a fluid condition rating from it.

![MATLAB](https://img.shields.io/badge/MATLAB-script%20model-0076A8?logo=mathworks&logoColor=white)
![Simulink](https://img.shields.io/badge/Simulink-optional-F28C28)
![Toolboxes](https://img.shields.io/badge/toolboxes-none%20required-2EA44F)
![License](https://img.shields.io/badge/license-MIT-blue)

</div>

---

## Table of contents

1. [Overview](#overview)
2. [Quick start](#quick-start)
3. [Example result](#example-result)
4. [Measurement principle](#measurement-principle)
5. [Calibration curve and rating](#calibration-curve-and-rating)
6. [Physical and mathematical model](#physical-and-mathematical-model)
7. [MATLAB measurement model](#matlab-measurement-model)
8. [Simulink model](#simulink-model)
9. [Parameters](#parameters)
10. [Project structure](#project-structure)
11. [Tests](#tests)
12. [Requirements](#requirements)
13. [Assumptions and limitations](#assumptions-and-limitations)
14. [License](#license)

---

## Overview

Brake fluid absorbs water over time, which lowers its boiling point and can lead to vapour bubbles in the brake system under heavy load. Boiling-point testers therefore heat a small sample in a closed measuring tube and evaluate the pressure that builds up.

This project simulates that procedure:

1. The sample is heated until the configured **cut-off temperature** (default 200 °C).
2. The **maximum vapour pressure** is determined.
3. A **calibration curve** converts it into a **boiling point**.
4. The boiling point is assigned a **rating**: *very good*, *good* or *replace*.

Two simulation paths are provided and cross-checked against each other:

| | MATLAB simulation (`run_demo`) | Simulink simulation (`run_simulink`) |
|---|---|---|
| Scope | Heating **and** cooling | Heating phase until the cut-off |
| Sampling, resolution | 0.32 s raster, 1 °C, 0.01 bar | Result resampled to the same raster and resolution |
| Pressure noise | Configurable, deterministic | None |
| Simulink required | No | Yes |
| Output | Printout, two figures, PDF export | Printout, figures, PDF export, consistency check against the MATLAB model |

## Quick start

Run all commands from the project folder `Simulink_MATLAB`. The scripts add `src/` to the MATLAB path themselves.

```matlab
cd Simulink_MATLAB

run_demo          % MATLAB-only simulation + plots (no Simulink needed)
run_simulink      % builds the Simulink model, simulates, evaluates, cross-checks

cd tests, run_tests, cd ..    % automated checks
```

Figures are displayed and exported as vector PDFs (A4 landscape) to `ausgabe/`:
`Messung_<yyyy-mm-dd_HHMM>_Druck-Temperatur.pdf` and `Messung_<yyyy-mm-dd_HHMM>_Zeitverlauf.pdf`.

## Example result

Both figures come from `run_demo` with a simulated fluid of **166 °C** and the default cut-off of 200 °C. The maximum pressure is **1.27 bar**, the displayed boiling point **166 °C**, and the rating **"Wechsel"** (replace).

<p align="center">
  <img src="docs/Messung_Druck-Temperatur.jpg" alt="Pressure over temperature during the heating phase" width="85%">
</p>
<p align="center"><sub><b>Pressure over temperature</b> (heating phase). The exponential rise follows the Clausius–Clapeyron relation. The staircase comes from the 1 °C / 0.01 bar resolution, the small ripple at low pressure from the simulated sensor noise.</sub></p>

<p align="center">
  <img src="docs/Messung_Zeitverlauf.jpg" alt="Temperature and pressure over time" width="85%">
</p>
<p align="center"><sub><b>Temperature and pressure over time.</b> The temperature curve flattens as the heater throttles towards the cut-off (≈ 150 s in this run). After the cut-off the fan cools the tube and the pressure falls; recording ends below 140 °C.</sub></p>

The report header in both figures lists minimum/maximum pressure and temperature, boiling point, rating and the deltas (pressure, temperature, ΔT/Δp). Labels in the generated figures are German (*Druck*, *Siedetemperatur*, *Bewertung*, …). The values shown are example data and depend on the chosen parameters.

## Measurement principle

```mermaid
flowchart LR
    A[Heat sample<br/>to cut-off] --> B[Vapour pressure<br/>builds up in closed tube]
    B --> C[Maximum pressure<br/>p_max]
    C --> D[Calibration curve<br/>p_max → boiling point]
    D --> E[Result correction<br/>limit 0 … 260 °C]
    E --> F[Display value<br/>whole °C, truncated]
    F --> G[Rating<br/>very good / good / replace]
```

1. The sample starts at the initial temperature.
2. The heater controller reduces the heating rate as the sample approaches the cut-off.
3. The vapour pressure in the closed tube is calculated from the sample temperature.
4. At the cut-off temperature the heating phase ends.
5. The maximum pressure over the heating phase **and** the cooling phase while the temperature is still ≥ 150 °C is used for the evaluation.
6. The pressure is converted into a boiling point via the calibration curve.
7. The displayed whole-degree value is rated.

The more water the fluid contains, the higher the vapour pressure at a given temperature. The pressure at the cut-off therefore carries the information about the boiling point of the sample.

## Calibration curve and rating

The curve in `src/boilingPoint.m` is piecewise linear through six support points:

| Max. pressure [bar] | 0.75 | 0.90 | 1.20 | 1.50 | 2.00 | 3.00 |
|---|---:|---:|---:|---:|---:|---:|
| Boiling point [°C]  | 260 | 200 | 170 | 155 | 130 | 100 |

<p align="center">
  <img src="docs/kennlinie_bewertung.png" alt="Calibration curve: pressure to boiling point with rating zones" width="80%">
</p>

- Values between the support points are interpolated **linearly**; above 3.00 bar the last segment (2 → 3 bar) is **extended**.
- **Result correction** `resultCorr` (default 200 = neutral) shifts the result: `bp = bp_curve + resultCorr − 200` (210 → +10 °C).
- The result is **limited to 0 … 260 °C**. At the upper limit the display reads `>= 260`.
- Without pressure build-up (`p_max ≤ 0`) there is **no result** (`NaN`, displayed as `-`).
- The display value is the boiling point **truncated to whole degrees** (`1.75 bar → 142.5 °C → 142`). Floating-point noise is rounded away first, so 1.0 bar gives exactly 190 °C.

### Rating

The rating is based on the **displayed** whole-degree value.

| Displayed boiling point | Rating | Code |
|---|---|---:|
| ≥ 250 °C | very good (*sehr gut*) | 1 |
| 170 – 249 °C | good (*gut*) | 2 |
| < 170 °C | replace (*Wechsel*) | 3 |
| no valid result | no rating (`-`) | 0 |

170 °C corresponds exactly to 1.2 bar on the curve. The thresholds are implemented once in `src/ratingCode.m` and used by both the MATLAB code and the Simulink evaluation block.

## Physical and mathematical model

### Vapour pressure — `vapourPressure.m`

The pressure follows a simplified Clausius–Clapeyron relation anchored at the cut-off temperature:

$$
\ln\!\left(\frac{p}{p_\mathrm{end}}\right) = B\left(\frac{1}{T_\mathrm{cutoff,K}} - \frac{1}{T_\mathrm{K}}\right)
\qquad\Longleftrightarrow\qquad
p = p_\mathrm{end}\cdot\exp\!\left[B\left(\frac{1}{T_\mathrm{cutoff,K}} - \frac{1}{T_\mathrm{K}}\right)\right]
$$

- `p` in bar, temperatures converted from °C to Kelvin.
- `p_end` is the pressure at the cut-off; at the cut-off the model returns exactly `p = p_end`.
- `B = ΔH_vap / R = 4900 K` ≈ 41 kJ/mol, the enthalpy of vaporisation of water, which dominates the pressure of water-containing brake fluid.
- The pressure is treated as gauge pressure; the expansion of residual air in the tube is not modelled.

### Simulated sample — `pressureForBoilingPoint.m`

To simulate a fluid with a given "true" boiling point, the calibration curve is inverted: `p_end = pressureForBoilingPoint(bp)` (e.g. 170 °C → 1.2 bar). Values ≥ 260 °C map to 0.75 bar; below 100 °C the last segment is extended consistently with `boilingPoint.m`.

### Heater controller — `heaterRate.m`

The heating duty depends on the distance to the cut-off; the rate is `max(0.45, 2.6 · duty)` °C/s (the lower bound represents residual heat).

| Distance to cut-off | Duty | Heating rate |
|---|---:|---:|
| > 80 °C | 6/7 | 2.23 °C/s |
| > 50 °C | 0.5 | 1.30 °C/s |
| > 30 °C | 1/3 | 0.87 °C/s |
| > 10 °C | 0.2 | 0.52 °C/s |
| > 5 °C | 0.11 | 0.45 °C/s |
| ≤ 5 °C | 0.05 | 0.45 °C/s |

The same function is used by the MATLAB simulation and the Simulink model.

### Cooling (MATLAB model only)

After the cut-off the heater is off and a fan cools the tube:

$$
\frac{dT}{dt} = -\bigl(\mathrm{coolOffset} + \mathrm{coolSlope}\cdot(T - T_\mathrm{ambient})\bigr)
$$

`coolOffset` is the constant cooling-rate component, `coolSlope` scales the cooling with the temperature difference to ambient.

## MATLAB measurement model

`simulateMeasurement.m` advances the measurement with a fixed step and records values on the device raster:

- **Heating:** rate from `heaterRate.m`; the heater state is represented by a 0.4 s switching cycle.
- **Integration:** explicit Euler, `dt = 0.05 s`.
- **Pressure:** `vapourPressure.m` at every step.
- **Sampling and resolution:** values are recorded every `sampleTime = 0.32 s`, temperature truncated to 1 °C, pressure to 0.01 bar. The initial value (t = 0) and the value at the moment the cut-off is reached are always recorded, even between raster points.
- **Noise:** optional uniformly distributed pressure noise from a built-in Park–Miller generator. Results are reproducible for a given `seed`, independent of the platform, and the global MATLAB random number state is not touched.
- **Cooling:** after the cut-off until the temperature falls below `stopBelow`.

`evaluateMeasurement.m` then returns minimum/maximum values, spans (`dp`, `dT`, `dTdp` = ΔT/Δp), the maximum pressure (see [principle](#measurement-principle), step 5), boiling point, display value and text, rating, end of the heating phase (`iMax`) and total duration.

## Simulink model

`simulink/build_model.m` generates `simulink/BrakeFluidTester.slx` from script. `run_simulink.m` rebuilds it automatically when the model is missing or older than `build_model.m`; no pre-built `.slx` is required.

<p align="center">
  <img src="docs/scope.png" alt="BrakeFluidTester Simulink block diagram" width="100%">
</p>

| Block (name in model) | Type | Function |
|---|---|---|
| `Abschaltpunkt` (cut-off) | Constant | Cut-off temperature from the base workspace (`cutoff`) |
| `pEnd` | Constant | Pressure at the cut-off for the simulated sample |
| `Ergebniskorrektur` (result correction) | Constant | `resultCorr` for the evaluation |
| `Heizungsregler` (heater controller) | MATLAB Function | Calls `heaterRate` |
| `Temperatur` (temperature) | Integrator | Integrates the heating rate from `startTemp` |
| `Dampfdruck` (vapour pressure) | MATLAB Function | Calls `vapourPressure` |
| `Auswertung` (evaluation) | MATLAB Function | Tracks maximum pressure → boiling point → rating code |
| `Messende` + `Stop` | Relational Operator + Stop Simulation | Stops when the temperature reaches or exceeds the cut-off |
| `Verlauf` (history) | Scope | Temperature and pressure |
| `T_log`, `p_log`, `pMax_log`, `bp_log`, `rating_log` | To Workspace | Log signals for evaluation |

**Solver:** fixed-step `ode1` (explicit Euler), 0.05 s, the same discretisation as the MATLAB model. The heating rate is piecewise constant, so a higher-order solver gains nothing. The stop time of 1200 s is a safety limit; the `Stop` block normally ends the run at the cut-off.

**Consistency check.** `run_simulink` resamples the logged data to 0.32 s / 1 °C / 0.01 bar, evaluates it with `evaluateMeasurement`, and compares heating time (tolerance 0.5 s) and displayed boiling point with the MATLAB simulation **without noise**. It reports agreement or raises a warning.

## Parameters

All defaults are defined in `src/defaultParams.m` and can be overridden in a script:

```matlab
p = defaultParams();
p.fluidBoilingPoint = 160;
m = simulateMeasurement(p);
r = evaluateMeasurement(m, p.resultCorr);
```

| Group | Parameter | Default | Meaning |
|---|---|---:|---|
| Device | `cutoff` | 200 °C | Heating cut-off temperature |
| | `resultCorr` | 200 | Neutral result correction; 210 adds 10 °C before limiting and display conversion |
| Sample | `fluidBoilingPoint` | 185 °C | Boiling point of the simulated sample |
| | `startTemp` | 22 °C | Initial sample temperature |
| | `ambient` | 22 °C | Ambient temperature for the cooling model |
| Cooling | `coolOffset` | 0.6 °C/s | Constant cooling-rate component |
| | `coolSlope` | 0.012 1/s | Temperature-dependent component |
| Time | `dt` | 0.05 s | Internal calculation step |
| | `sampleTime` | 0.32 s | Measurement sampling interval |
| | `stopBelow` | 140 °C | Cooling termination threshold |
| Resolution | `tempResolution` | 1 °C | Temperature resolution |
| | `pressureResolution` | 0.01 bar | Pressure resolution |
| Noise | `noise` | 0.006 bar | Peak-to-peak pressure noise |
| | `seed` | 7 | Seed of the Park–Miller generator |

The run scripts only change the sample: `run_demo.m` uses a 166 °C fluid, `run_simulink.m` a 185 °C fluid; cut-off and result correction stay at 200.

> **Calibration note.** The calibration curve is valid for a device cut-off of **200 °C**. If `cutoff` is changed, the simulation stays internally consistent, but the curve is physically valid only for a device with that cut-off.

## Project structure

```
Simulink_MATLAB/
├── run_demo.m                      MATLAB-only measurement, evaluation, plots, PDF export
├── run_simulink.m                  Simulink measurement with cross-check against MATLAB
├── src/
│   ├── defaultParams.m             Device, sample, cooling, time, resolution and noise parameters
│   ├── boilingPoint.m              Calibration curve: pressure → boiling point
│   ├── pressureForBoilingPoint.m   Inverse curve: boiling point → end pressure of the sample
│   ├── vapourPressure.m            Clausius–Clapeyron vapour pressure
│   ├── heaterRate.m                Heater duty and heating rate
│   ├── simulateMeasurement.m       Heating + cooling, sampled and quantised data
│   ├── evaluateMeasurement.m       Extrema, maximum pressure, boiling point, rating
│   ├── displayValue.m              Whole-degree display value (truncated)
│   ├── ratingCode.m                Rating thresholds (single source)
│   ├── rateFluid.m                 Rating code and text
│   └── plotMeasurement.m           Pressure/temperature and time plots, PDF export
├── simulink/
│   └── build_model.m               Generates BrakeFluidTester.slx
├── tests/
│   └── run_tests.m                 Automated checks
├── docs/                           Block diagram, calibration curve, example plots
└── LICENSE                         MIT
```

## Tests

`tests/run_tests.m` needs no toolbox and raises an error if any check fails. Run it from `tests/` (`cd tests, run_tests`) or, with `tests` on the path, from the project root. It checks:

- **Calibration curve:** reference values, exact support points, monotonic decrease, 0 … 260 °C limits, result correction, no-pressure case
- **Inverse curve:** round trip over a range of boiling points
- **Rating:** all thresholds; `ratingCode` (Simulink) agrees with `rateFluid` (MATLAB)
- **Vapour pressure:** `p = p_end` at the cut-off, strictly increasing, negligible at room temperature, `ln p` linear in `1/T`
- **Heater controller:** non-increasing rate with a minimum of 0.45 °C/s
- **Evaluation:** fixed data series including cooling-phase handling and result correction
- **Simulation:** cut-off reached exactly for 150 … 260 °C, time raster, plausible heating time, cooling only after the cut-off, repeatability for equal seeds, monotonic noise-free rise
- **End-to-end:** fluids from 140 to 255 °C must be displayed within −1 … +6 °C of the true value (limited by the 0.01 bar resolution in the steep part of the curve) with the matching rating

## Requirements

- **MATLAB** (developed with R2026b). `plotMeasurement.m` uses `exportgraphics` when available and falls back to `print` for PDF export.
- **Simulink** — only for `run_simulink`; the script stops with an explanatory error if it is not installed.
- No additional toolboxes.

## Assumptions and limitations

- **Simplified pressure model:** a single constant `B = 4900 K` (water-dominated); gauge pressure, air in the tube is not considered.
- **Calibration:** the curve belongs to a 200 °C cut-off and is not adapted automatically.
- **Simplified thermal behaviour:** discrete heating levels and a phenomenological cooling law, no detailed heat-transfer model.
- **Model differences:** the MATLAB model includes cooling and noise; the Simulink model stops at the cut-off and has no noise.
- **No certification:** results do not demonstrate measurement accuracy or compliance with any standard.

## License

This project is licensed under the [MIT License](LICENSE).
