# Themes (`.ehv`) and presets (`.ehps`)

The Qt editor has an unlisted **Theme Manager** (the Qt/QML remake of the old
HTML skin customizer).  It edits the 13 base colours and the display id live,
and saves them as an `.ehv` file.  `OvSkin` reads that file; `OvTheme.qml`
binds every colour token to it.

Two themes are built in and cannot be deleted:

* **Vladimir** — the default.  A cool, low-contrast palette derived from the
  logo: near-black blue-grey frame, muted cyan `#7FD8CF`, ice-white
  `#C4D6DA`, steel blue `#90A9BB`; no amber, red or warm neutrals.
* **Overteonlike** — the original Overteon palette
  (`bg #16181D`, `sc #FF5C8A`, `pq #43D9C4`, …).

If no `.ehv` is chosen, Vladimir is loaded.  Overteonlike is selected from the
Theme Manager list.

The old browser customizer is kept only as reference in
`Assets/skins/legacy/`.  It is not the workflow any more, and the Qt loader
only needs the `.ehv` text.

## `.ehv` format

An `.ehv` is **the complete HTML customizer page**, exactly the same document
the original browser customizer produced when its SAVE button was used.  It is
not a JSON file and it has no wrapper object.

The only part that changes per theme is the JSON text inside:

```html
<script id="skinData" type="application/json">
{
  "colors": {
    "bg": "#0A1420",
    "bg2": "#0F1C2A",
    "panel": "#142436",
    "line": "#1E324A",
    "ink": "#DCE9F2",
    "dim": "#8FA6BA",
    "faint": "#5C748A",
    "sc": "#6CC8E8",
    "pq": "#B9D4E0",
    "amber": "#8FA9C0",
    "grid": "#122234",
    "gridM": "#1B3348",
    "settings": "#79D0D8"
  },
  "displayId": "星海纪元 / NOVA"
}
</script>
```

Everything else — the page, styles, original Overteon UI, credits and the
customizer itself — is preserved byte-for-byte from
`Assets/skins/legacy/Overteon-Skin-Customizer.html`.  That means an `.ehv`
still opens in a browser and can be edited/saved again with the original
customizer; the Qt Theme Manager only replaces the `skinData` block.

`OvSkin` extracts the `skinData` JSON and never executes the page's HTML or
JavaScript.  `<`, `>` and `&` in `displayId` are written as `\u003C`,
`\u003E`, `\u0026`, so a display id can never terminate the script element.
The nine derived colours (`gridMinor gridMajor gridZero gridLine gridText off
menuBg scDim pqDim`) are recomputed on load with the customizer's `skinMix()`
maths (JS `Math.round`, i.e. `.5` up).  Invalid or missing base colours fall
back to the defaults in `Source/ui/qt/OvSkin.cpp`; unknown keys are ignored.
`displayId` is unlimited in the file and in the header (the header elides at
190 px).

Legacy bare-JSON `.ehv`/`.json` files are still read for migration; new saves
are always HTML.  `Assets/skins/ocean.ehv` is a complete HTML example.

## Where it looks

1. `EHARMFUL_THEME` (legacy `EHARMFUL_SKIN` / `OVERTEON_SKIN`) — a file or a
   directory.  If set, this is the only search; a missing explicit path is
   reported.
2. The platform theme folder:
   * Linux: `~/.config/eHarmful`
   * Windows: `%APPDATA%\eHarmful`
   * macOS: `~/Library/Application Support/eHarmful`
3. `<folder containing the executable>/skins`

Names tried in order:

```
eHarmful Theme.ehv      eHarmful Skin.ehv
theme.ehv               skin.ehv
```

Theme Manager lists every `*.ehv` in the folder, but only the exact names
above (or `EHARMFUL_THEME`) are loaded at startup, so saving "My Theme" does
not silently replace the built-in default.  Legacy `.json` and `.html` files
from the browser customizer are still read if they are the only file present;
Theme Manager never writes them.

## Theme Manager

* Open it with the secret shortcut (see `main.qml` / `OvQmlEditor.cpp`).
* Pick a theme in the list, or edit the 13 swatches/hex fields and the display
  id.  Every change is previewed on the live editor through
  `OvSkin.preview()`.
* `SAVE` writes `<SAVE AS>.ehv` into the theme folder and makes it current.
* `REVERT` restores the file that was current when the manager opened;
  `RESET` loads the built-in palette; closing without SAVE also reverts.
* `OPEN FOLDER` creates/opens the theme folder so `.ehv` files can be dropped
  in; `LOAD`/double-click loads one from the list.

## Presets

Factory and user presets now use the **`.ehps`** extension (eHarmful PreSet)
instead of `.hinj`.  The XML root inside the file is still the original one, so
the data format and parameter IDs are unchanged; only the extension moved.
`Assets/presets/Factory/default.ehps` is the factory default.
