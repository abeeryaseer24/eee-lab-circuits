# City traffic signal control

**[Read the report (PDF)](docs/City_Traffic_Signal_Control.pdf)**

A junction signal controller built from logic gates in LTspice, and a 4×4 street grid in MATLAB that compares three switching rules.

![LTspice waveforms](docs/wave_final.png)
![Delay against demand](matlab/results/delay_vs_demand.png)

## Results

- Actuated control had 27% to 39% less mean queueing delay than fixed timing tuned for each traffic level.
- Max pressure (simplified) did worse than fixed timing at 600 vehicles per hour per entry road.
- Signal priority cut an ambulance's mean crossing time from 100.3 s to 63 s over ten runs.

## Controller

A 4-bit counter gives 30 s green and 10 s yellow to each road. An emergency request holds the green on that road, or sends the other road to yellow first. The first simulation showed false yellow pulses caused by gate delays; output registers on the opposite clock edge removed them.

## Run it

- Circuit: open `ltspice/junction_controller.asc` in LTspice and run. `python ltspice/make_circuit.py` rebuilds the schematic and checks all 64 state and input combinations.
- Grid: run `matlab/run_experiments.m` in MATLAB (R2024b, no toolboxes needed). Tables and figures go to `matlab/results/`.

## Limits

Arrival rates are assumed, roads have unlimited capacity, there are no pedestrians, and the circuit has no minimum green. The effect of ambulance priority on other drivers was not measured.

Full report: [docs/City_Traffic_Signal_Control.pdf](docs/City_Traffic_Signal_Control.pdf)

**Skills used:** digital logic design, LTspice simulation, MATLAB modelling, traffic signal control
