# Brake Fluid Tester – MATLAB/Simulink

A MATLAB/Simulink simulation of a **brake fluid tester based on the boiling-point method**. The sample is heated in a closed measuring tube until the configured cutoff temperature is reached. The model calculates the resulting vapour pressure, converts the maximum measured pressure into a boiling point using a calibration curve, and assigns a fluid condition rating.

The project provides two simulation paths:

- **MATLAB simulation:** runs the complete measurement, including cooling, measurement resolution and configurable pressure noise. No Simulink installation is required.
- **Simulink simulation:** builds and runs a Simulink model for the heating phase, evaluates the pressure and compares the result with the MATLAB simulation.

## Contents

| File / folder | Description |
|---|---|
| [`run_demo.m`](run_demo.m) | Runs a complete measurement using MATLAB only, prints the evaluation and creates plots and PDF reports. |
| [`run_simulink.m`](run_simulink.m) | Builds the Simulink model if necessary, runs the simulation, evaluates the result and compares it with the MATLAB simulation. |
| [`simulink/build_model.m`](simulink/build_model.m) | Creates `BrakeFluidTester.slx` programmatically. The generated model is saved in the `simulink/` folder. |
| [`src/defaultParams.m`](src/defaultParams.m) | Defines the default device, sample, cooling, time-step, resolution and noise parameters. |
| [`src/boilingPoint.m`](src/boilingPoint.m) | Converts maximum pressure into boiling point using the piecewise-linear calibration curve. |
| [`src/pressureForBoilingPoint.m`](src/pressureForBoilingPoint.m) | Inverts the calibration curve to generate a pressure endpoint for a sample with a specified boiling point. |
| [`src/vapourPressure.m`](src/vapourPressure.m) | Calculates vapour pressure using the implemented Clausius–Clapeyron approximation. |
| [`src/heaterRate.m`](src/heaterRate.m) | Calculates the heating rate and heater duty from the remaining temperature difference to the cutoff. |
| [`src/simulateMeasurement.m`](src/simulateMeasurement.m) | Simulates heating and cooling in MATLAB and generates sampled, quantized measurement data. |
| [`src/evaluateMeasurement.m`](src/evaluateMeasurement.m) | Determines measurement extrema, maximum pressure, boiling point, display value and rating. |
| [`src/displayValue.m`](src/displayValue.m) | Converts the calculated boiling point to the integer display value by truncating decimal places. |
| [`src/rateFluid.m`](src/rateFluid.m), [`src/ratingCode.m`](src/ratingCode.m) | Assigns the fluid rating and its numeric code. |
| [`src/plotMeasurement.m`](src/plotMeasurement.m) | Creates the pressure-versus-temperature and temperature/pressure-versus-time plots and exports them as PDF files. |
| [`tests/run_tests.m`](tests/run_tests.m) | Runs automated checks for the calibration curve, rating, pressure model, heater control, evaluation and simulation. |
| [`docs/`](docs/) | Contains the Simulink block diagram and example measurement plots used below. |
| [`LICENSE`](LICENSE) | MIT License. |

## Measurement principle

The simulated measurement follows these steps:

1. The sample starts at the configured initial temperature.
2. The heater controller reduces the heating rate as the sample approaches the cutoff temperature.
3. The vapour pressure in the closed measuring tube is calculated from the sample temperature.
4. At the cutoff temperature, the heating phase ends.
5. The maximum pressure from the heating phase and from cooling while the temperature is at least 150 °C is used for the evaluation.
6. This pressure is converted into a boiling point using the calibration curve.
7. The displayed whole-degree boiling point is assigned a condition rating.

In the MATLAB simulation, the sample is then cooled down and the measurement continues until the configured lower temperature limit is reached. The Simulink model currently stops when the cutoff temperature is reached; its run script evaluates the logged heating data.

## Pressure-to-boiling-point calibration

The calibration curve is defined in `src/boilingPoint.m`. It uses the following pressure and boiling-point pairs:

| Maximum pressure [bar] | 0.75 | 0.90 | 1.20 | 1.50 | 2.00 | 3.00 |
|---|---:|---:|---:|---:|---:|---:|
| Boiling point [°C] | 260 | 200 | 170 | 155 | 130 | 100 |

Values between these points are calculated by linear interpolation. Above 3.00 bar, the last line segment is extended. The result is limited to 0–260 °C. If the pressure is zero or negative, there is no result (`NaN`). Results at the upper limit are displayed as `>= 260`.

### Fluid rating

The rating is based on the displayed whole-degree value. Decimal places are removed before the rating is assigned.

| Displayed boiling point | Rating | Code |
|---|---|---:|
| ≥ 250 °C | Very good | 1 |
| 170–249 °C | Good | 2 |
| Below 170 °C | Replace | 3 |
| No valid result | No rating (`-`) | 0 |

The rating limits are implemented once in `src/ratingCode.m` and are also used by the Simulink evaluation block.

## Model description

### MATLAB measurement model

`simulateMeasurement.m` uses a fixed calculation step and records values on the configured measurement time grid. It models:

- **Heating:** `heaterRate.m` selects a duty value according to the difference between the current temperature and the cutoff. The heating rate is `max(0.45, 2.6 * duty)` °C/s. The heater state is represented by a 0.4 s switching cycle.
- **Temperature:** the temperature is increased during heating until the cutoff is reached.
- **Vapour pressure:** `vapourPressure.m` calculates the pressure at each temperature step.
- **Measurement sampling:** temperature and pressure are quantized to the configured resolutions. The cutoff point is recorded even if it falls between regular sample times.
- **Pressure noise:** an optional deterministic noise value is added to the pressure. A dedicated Park–Miller generator is used, so the global MATLAB random-number state is not changed.
- **Cooling:** after the cutoff, the sample cools according to the configured constant and temperature-dependent cooling terms. The simulation ends when the temperature falls below `stopBelow`.

### Simulink model

`simulink/build_model.m` creates the model `BrakeFluidTester.slx` from MATLAB code. Its main blocks are:

| Block | Function |
|---|---|
| **Abschaltpunkt** | Supplies the cutoff temperature from the MATLAB base workspace. |
| **Heizungsregler** | Calls `heaterRate` and calculates the heating rate. |
| **Temperatur** | Integrates the heating rate from the configured start temperature. |
| **pEnd** | Supplies the pressure corresponding to the simulated sample's boiling point. |
| **Dampfdruck** | Calls `vapourPressure` to calculate pressure from temperature. |
| **Ergebniskorrektur** | Supplies the result correction used during evaluation. |
| **Auswertung** | Tracks the maximum pressure and calculates boiling point and rating code. |
| **Messende / Stop** | Stops the simulation when the temperature reaches or exceeds the cutoff. |
| **Verlauf** | Scope for temperature and pressure. |
| **To Workspace blocks** | Log temperature, pressure, maximum pressure, boiling point and rating. |

![BrakeFluidTester Simulink block diagram](docs/scope.png)

The generated model uses a fixed-step **ode1 (explicit Euler)** solver with a 0.05 s step. Its stop time is set to 1200 s, but the Stop Simulation block ends the run when the cutoff is reached.

## Physical and mathematical model

### Vapour pressure

The function `src/vapourPressure.m` calculates pressure with a simplified Clausius–Clapeyron equation:

$$
\ln\left(\frac{p}{p_{\mathrm{end}}}\right)
= B\left(\frac{1}{T_{\mathrm{cutoff,K}}}-\frac{1}{T_K}\right)
$$

or, equivalently,

$$
p = p_{\mathrm{end}} \cdot \exp\left(
B\left(\frac{1}{T_{\mathrm{cutoff,K}}}-\frac{1}{T_K}\right)
\right)
$$

In this equation, `p` is the calculated pressure in bar and `pEnd` is the pressure at the cutoff temperature. The temperatures are converted from °C to Kelvin. The model uses `B = 4900 K`. At the cutoff temperature, the calculated pressure equals `pEnd`.

This is a simplified model: it treats the calculated pressure as gauge pressure relative to the ambient environment. It does not model the expansion of air remaining in the measuring tube.

### Heating and cooling

The function `heaterRate.m` selects a heating duty from the difference between the cutoff temperature and the current temperature. The implemented duty levels are:

| Temperature difference to cutoff | Duty |
|---|---:|
| Greater than 80 °C | 6/7 |
| Greater than 50 °C | 0.5 |
| Greater than 30 °C | 1/3 |
| Greater than 10 °C | 0.2 |
| Greater than 5 °C | 0.11 |
| 5 °C or less | 0.05 |

The heating rate is calculated as `max(0.45, 2.6 * duty)` °C/s. The MATLAB simulation models cooling after the cutoff with:

$$
\frac{dT}{dt}
= -\left(\text{coolOffset} + \text{coolSlope} \cdot (T - T_{\text{ambient}})\right)
$$

Here, `T` is the current temperature, `T_ambient` is the ambient temperature, `coolOffset` is the constant cooling-rate component, and `coolSlope` determines how the cooling rate changes with the temperature difference to ambient. The minus sign indicates that the temperature decreases during cooling.

The cooling phase is part of `simulateMeasurement.m`; it is not included in the generated Simulink model at present.

## Parameters

The default values are defined in `src/defaultParams.m`. The two run scripts change the sample boiling point for their example runs; the cutoff and result correction remain at 200 °C and 200, respectively.

| Parameter | Default value | Meaning |
|---|---:|---|
| `cutoff` | 200 °C | Heating cutoff temperature. |
| `resultCorr` | 200 | Neutral result correction; 210 adds 10 °C to the calculated result before limiting and display conversion. |
| `fluidBoilingPoint` | 185 °C | Boiling point assigned to the simulated sample. |
| `startTemp` | 22 °C | Initial sample temperature. |
| `ambient` | 22 °C | Ambient temperature used by the cooling model. |
| `coolOffset` | 0.6 °C/s | Constant cooling-rate component. |
| `coolSlope` | 0.012 1/s | Temperature-dependent cooling-rate component. |
| `dt` | 0.05 s | Internal MATLAB simulation step. |
| `sampleTime` | 0.32 s | Measurement sampling interval. |
| `stopBelow` | 140 °C | Cooling termination threshold. |
| `tempResolution` | 1 °C | Temperature measurement resolution. |
| `pressureResolution` | 0.01 bar | Pressure measurement resolution. |
| `noise` | 0.006 bar | Pressure noise peak-to-peak setting. |
| `seed` | 7 | Seed for the deterministic Park–Miller noise generator. |

The calibration curve is defined for a device cutoff of 200 °C. The code comments in `defaultParams.m` warn that changing `cutoff` keeps the simulation internally consistent, but the existing calibration curve is physically valid only for the device with the 200 °C cutoff.

## Simulation examples

The following figures are example outputs stored in `docs/`. They illustrate the generated measurement plots; their displayed values are example data, not fixed outputs guaranteed for every parameter configuration.

### Pressure versus temperature

![Example measurement: pressure over temperature during heating](docs/Messung_Druck-Temperatur.jpg)

### Temperature and pressure over time

![Example measurement: temperature and pressure over time](docs/Messung_Zeitverlauf.jpg)

The plot function also includes minimum and maximum pressure, minimum and maximum temperature, the calculated boiling point, the rating, and the corresponding deltas in its report header.

## Requirements

- MATLAB.
- Simulink is required only for `run_simulink.m` and for generating/running the Simulink model.
- No additional MATLAB toolboxes are explicitly required by the functions in this project.
- `plotMeasurement.m` uses `exportgraphics` when available and falls back to `print` for PDF export.

## Usage

Run the commands from the project root folder (`Simulink_MATLAB`). The scripts add the `src/` folder to the MATLAB path themselves.

### Option 1: MATLAB simulation (no Simulink required)

```matlab
run_demo
```

`run_demo.m` starts with the default parameters and uses these example values:

```matlab
p.fluidBoilingPoint = 166;
p.cutoff            = 200;
p.resultCorr        = 200;
```

It simulates heating and cooling, evaluates the measurement, prints a summary and creates two figures. The figures are also exported as PDF files into the `ausgabe/` folder.

### Option 2: Simulink simulation

```matlab
run_simulink
```

The script:

1. Checks whether Simulink is installed.
2. Loads the default parameters and applies its example values (`fluidBoilingPoint = 185 °C`, `cutoff = 200 °C`, `resultCorr = 200`).
3. Builds `simulink/BrakeFluidTester.slx` if the model is missing or older than `build_model.m`.
4. Runs the model and reads the logged signals.
5. Evaluates the sampled data and compares the heating duration and displayed result with a MATLAB simulation without pressure noise.
6. Creates the measurement plots and PDF reports in `ausgabe/`.

The Simulink model is generated by the script; a pre-built `.slx` file is not required in the project archive.

### Option 3: Run the automated tests

From the project root:

```matlab
addpath('src');
addpath('tests');
run_tests
```

Alternatively, change to the `tests/` folder and run `run_tests` there. The test suite checks the calibration points and interpolation, the inverse calibration, rating limits, pressure calculation, heating-rate calculation, measurement evaluation, simulation timing, repeatability and example sample results.

## Known model assumptions and limitations

- **Simplified pressure model:** Uses a fixed constant (`B = 4900 K`) and the Clausius–Clapeyron equation. Air in the measuring tube is not considered.
- **Calibration:** The pressure-to-boiling-point curve is based on a 200 °C cutoff and is not automatically updated.
- **Simplified heating model:** Heating is simulated using discrete power levels, not detailed physical thermal behavior.
- **Simulation differences:** MATLAB includes cooling, while Simulink stops at the heating cutoff. Measurement noise and quantization are handled differently in both models.
- **No certification:** Simulation results do not prove measurement accuracy or compliance with standards.

## License

This project is licensed under the [MIT License](LICENSE).
