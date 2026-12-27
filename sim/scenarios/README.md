# Scenarios

Five foundational scenarios, one per phenomenon: `trust`, `linkability`, `crossing`, `convoy`
and `refill`. Each has variants (`[variants.<name>]`, started as `sim/vnapctl up crossing:min3`).
`controls/` holds pass/fail controls; `templates/` links the foundational scenarios. `crossing-8` is the crossing at twice the density (8 vehicles, two per arm), for the
8-vehicle condition of stage B, and `crossing-12` at three times (12 vehicles,
three per arm), the condition of stages A and C; neither is a template. `sim/vnapctl scenarios` lists them all.

- **The format:** [docs/reference/scenario-format.md](../../docs/reference/scenario-format.md)
  (also `sim/vnapctl schema`).
- **Which scenario does what:** [docs/vnapctl.md](../../docs/vnapctl.md#walkthrough).
