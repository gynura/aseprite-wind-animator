<p align="center">
  <img src="assets/logo.png" width="144" height="144" alt="Wind Animator placeholder icon">
</p>

<h1 align="center">Aseprite Wind Animator</h1>

<p align="center">Give hair, cloth, and foliage a looping wind sway.</p>

<p align="center">
  <a href="https://raw.githubusercontent.com/gynura/aseprite-wind-animator/refs/heads/main/wind-animator.aseprite-extension"><strong>Download Wind Animator</strong></a>
  ·
  <a href="#install">Installation</a>
  ·
  <a href="#set-a-keyboard-shortcut">Keyboard shortcut</a>
</p>

## Install

Requires Aseprite 1.3.15 or later.

1. Download [Wind Animator for Aseprite](https://raw.githubusercontent.com/gynura/aseprite-wind-animator/refs/heads/main/wind-animator.aseprite-extension).
2. In Aseprite, open **Preferences → Extensions → Add Extension** and choose the downloaded file. Enable **Wind Animator** if prompted.

## Use

1. On an editable, transparent image layer, use the **Lasso** to select what should sway. Place the root of the hair or cloth at the top of the selection.
2. Choose **Edit → Wind Animator…**.
3. Adjust **Speed** in frames per second and **Strength** in pixels while the active cel preview plays. Scroll over the preview to zoom around the pointer and double-click to reset the view. Click **Generate** to add the loop to the timeline.
4. Play the **Wind** tag to see the 16-frame loop.

Wind Animator inserts the loop after the active frame and copies the other layers across it. The original frame stays intact, and one Undo removes the generated loop. The sway moves whole pixels in each row, keeping the top of the selection still and letting the tips follow a little later.

Unselected pixels on the active layer stay in place and can hide parts of the moving selection. Leave some transparent space around the moving artwork for a clear silhouette. The extension supports RGB, grayscale, and indexed cels.

## Set a keyboard shortcut

Open **Edit → Keyboard Shortcuts**, search for **Wind Animator**, and assign your preferred keys.

## Build the extension

From the repository root, run:

```sh
zip -j wind-animator.aseprite-extension package.json wind-animator.lua
```
