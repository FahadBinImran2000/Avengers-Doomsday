# Avengers Doomsday

## Overview

Avengers Doomsday is a Flutter app inspired by the official *Avengers: Doomsday* teaser and countdown. It opens with a dark swirling green smoky atmosphere, reveals the Avengers: Doomsday logo with a smooth animated path trace and metallic shine, fades the logo out cleanly, and transitions into a live countdown timer.

## Features

* **Animated Green Smoky Background**: Continuously flowing green smoky atmosphere paired with subtle drifting silver and emerald dust particles.
* **Animated SVG Logo Reveal**: Traces the vector outlines of `avengers_doomsday_logo.svg` smoothly ahead of the metallic SVG fill, followed by a traveling metallic shine sweep.
* **Smooth Scene Sequencing**: Opens on atmospheric smoke and radial glow, reveals and holds the logo (`85%` to `100%` scale), fades the logo out completely, and then smoothly reveals the countdown.
* **Live Calendar Countdown**: Displays **DOOMSDAY IS COMING** with real-time `MONTHS : DAYS : HOURS : MINUTES : SECONDS` updates calculated dynamically from the current time to the release date (`December 18, 2026`).
* **Release Reveal**: Automatically hides the countdown timer and transitions smoothly to **DOOMSDAY IS HERE** when the target date is reached.

## Screenshots

Here’s how the logo reveal and countdown screens look in action:

<br>

<div align="center">
  <table>
    <tr>
      <td align="center" style="padding: 20px;">
        <h3>Logo Reveal</h3>
        <img src="assets/screenshots/avengers_doomsday.png" alt="Avengers Doomsday Logo Reveal" width="250">
      </td>
      <td align="center" style="padding: 20px;">
        <h3>Countdown Timer</h3>
        <img src="assets/screenshots/timer.png" alt="Doomsday Countdown Timer" width="250">
      </td>
    </tr>
  </table>
</div>
