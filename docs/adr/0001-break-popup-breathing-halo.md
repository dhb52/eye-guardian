# Break popup uses the breathing-halo design over the dusk palette

The break popup (full-screen and mini) uses the "呼吸光环" layout: a full-bleed backdrop with the original warm dusk-orange palette as the default "system" background, a slowly breathing halo behind a thin countdown ring, a "休息中" chip, a low-key brand mark, and the **Skip Challenge** as a panel over a dimmed, retreated popup instead of an inline form.

## Considered Options

- **留白 (light, editorial)**: rejected because a bright full-screen surface conflicts with an eye-rest app and feels less like a lock screen.
- **雾面玻璃 (purple glass)**: rejected because the user preferred keeping the original dusk-orange tone and breathing ritual.
- **Inline challenge form**: replaced because it was cramped (it overflowed the 360×230 mini popup) and visually unfinished.

## Consequences

- The halo breathes on a 4s inhale / 6s exhale loop, becomes static under Reduce Motion, and pauses at reduced brightness while the Skip Challenge is open.
- The mini popup keeps its 360×230 size; Skip opens a separate 420-wide compact challenge panel instead of growing the mini popup.
- Light, dark, purple and custom-image backgrounds map onto the same layout with per-background foreground, ring and halo colors.
