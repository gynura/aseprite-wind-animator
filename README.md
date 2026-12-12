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

1. Choose an editable, transparent image layer. Use the **Lasso** to limit the sway to part of the cel, or deselect to sway all visible pixels on that layer in the active frame. Put the root of the hair or cloth at the top of the area you want to sway.
2. Choose **Edit → Wind Animator…**.
3. Adjust **Strength** in pixels while the active cel preview plays. When creating a new loop, set **Speed** in frames per second. Resize the dialog for a larger preview. Scroll over the preview to zoom around the pointer and double-click to fit it to the dialog. Click **Generate** to add the loop to the timeline.
4. Play the **Wind** tag to see the 16-frame loop.

The first run inserts a **Wind** loop after the active frame and copies the other layers across it. To animate another layer in sync, select that layer on the same starting frame and run Wind Animator again. The extension reuses the same frames and their timing. Each run updates the chosen layer's cels in the loop and can be undone in one step.

The sway moves whole pixels in each row, keeping the top of the area still and letting the tips follow a little later.

Unselected pixels on the active layer stay in place and can hide parts of the moving selection. Leave some transparent space around the moving artwork for a clear silhouette. The extension supports RGB, grayscale, and indexed cels.

## Set a keyboard shortcut

Open **Edit → Keyboard Shortcuts**, search for **Wind Animator**, and assign your preferred keys.

## Build the extension

From the repository root, run:

```sh
zip -j wind-animator.aseprite-extension package.json wind-animator.lua
```
