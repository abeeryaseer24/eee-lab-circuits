# Power and traffic studies for Bangladesh

**[Read the report (PDF)](docs/Power_and_Traffic_Studies_Bangladesh.pdf)**

Three MATLAB simulations: how much load shedding it takes to save the grid, how big a home backup has to be, and how to time a mixed-traffic signal.

## Load shedding against blackout ([grid](grid))

![Frequency after losing 2000 MW](docs/frequency_2000MW.png)

In a single-bus model at 13 000 MW load, the largest generation loss survived goes from 850 MW with no shedding to 1800 MW with the three stages recorded in 2014, 2700 MW with five stages and 3350 MW when a rate-of-change block is added.

## Battery and solar backup ([solar](solar))

![Energy supplied against battery size](docs/served_vs_battery.png)

For a 350 W load and 4 hours of outage a day in December, a 600 W panel cannot supply 95% of the outage energy with any battery up to 9 kWh. An 800 W panel does it with 2.4 kWh of LiFePO4.

## Signal timing at Gulshan-2 ([traffic](traffic))

![Delay against cycle length](docs/delay_vs_cycle.png)

With published through-movement counts, splitting green by passenger car units gives 97.7 s delay per PCU at a 120 s cycle, against 204.7 s for equal greens. The best cycle in the simulation is 150 s, shorter than Webster's 194 s.

## Run it

Open `run_all.m` in MATLAB (R2024b was used) and press Run. It takes under a minute and writes tables and plots into each `results` folder. No extra toolboxes are called.

## Limits

These are study models with assumed values, listed in the report. The grid model has no network, the backup study uses one December sun figure, and the signal study covers through traffic only.
