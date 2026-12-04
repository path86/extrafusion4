# Themes (`.evp`, legacy `.ehv`) and presets (`.ehps`)

The Qt editor has an unlisted **Theme Manager**.  It edits the 13 base colours
and the display id live, and saves them as an **`.evp`** file (eHarmful Visual
Preset).  `OvTheme.qml` binds every colour token to `OvSkin`.

Two themes are built in and cannot be deleted:

* **Vladimir** — the default.  A cool, low-contrast palette derived from the
  logo: near-black blue-grey frame, muted cyan `#7FD8CF`, ice-white
  `#C4D6DA`, steel blue `#90A9BB`; no amber, red or warm neutrals.
* **Overteonlike** — the original Overteon palette
  (`bg #16181D`, `sc #FF5C8A`, `pq #43D9C4`, …).

If no file is chosen, Vladimir is loaded.  Overteonlike is selected from the
Theme Manager list.

## `.evp` format

`.evp` is a small TOML/INI document.  The current writer emits valid TOML:

```toml
# eHarmful Visual Preset (.evp)
format = "evp"
version = 1
displayId = "星海纪元 / NOVA"

[colors]
bg = "#0A1420"
bg2 = "#0F1C2A"
panel = "#142436"
line = "#1E324A"
ink = "#DCE9F2"
dim = "#8FA6BA"
faint = "#5C748A"
sc = "#6CC8E8"
pq = "#B9D4E0"
amber = "#8FA9C0"
grid = "#122234"
gridM = "#1B3348"
settings = "#79D0D8"
```

The nine derived colours (`gridMinor gridMajor gridZero gridLine gridText off
menuBg scDim pqDim`) are recomputed on load with the original customizer's
`skinMix()` maths (JS `Math.round`, i.e. `.5` up).  Invalid or missing base
colours fall back to the defaults in `Source/ui/qt/OvSkin.cpp`; unknown keys
are ignored.  `displayId` is unlimited (the header elides at 190 px).

`Assets/skins/ocean.evp` is the complete example.

## Legacy `.ehv` — original HTML

`.ehv` is the old format: **the complete HTML customizer page**, exactly the
document the original browser customizer produced.  It is kept readable for
migration only.

The 13 colours and display id are in:

```html
<script id="skinData" type="application/json">
{
  "colors": { "bg": "#0A1420", "...": "..." },
  "displayId": "星海纪元 / NOVA"
}
</script>
```

Reading an `.ehv` always performs an explicit conversion:

```text
.ehv HTML  ->  extract <script id="skinData">  ->  .evp text  ->  apply
```

The page's HTML and JavaScript are never executed.  `<`, `>` and `&` in
`displayId` are written as `\u003C`, `\u003E`, `\u0026`, so a display id can
never terminate the script element.  Bare-JSON legacy `.ehv`/`.json` files use
the same conversion path.

`Assets/skins/ocean.ehv` is the legacy HTML example; it loads through this
conversion.  New saves never write `.ehv`.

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
eHarmful Theme.evp      eHarmful Skin.evp
theme.evp               skin.evp
eHarmful Theme.ehv      eHarmful Skin.ehv
theme.ehv               skin.ehv
```

Theme Manager lists every `*.evp` and legacy `*.ehv` in the folder, but only
the exact names above (or `EHARMFUL_THEME`) are loaded at startup, so saving
"My Theme" does not silently replace the built-in default.  Legacy `.json` /
`.html` files from the browser customizer are also read.

## Theme Manager

* Open it with the secret shortcut (see `main.qml` / `OvQmlEditor.cpp`).
* Pick a theme in the list, or edit the 13 swatches/hex fields and the display
  id.  Every change is previewed on the live editor through
  `OvSkin.preview()`.
* `SAVE` writes `<SAVE AS>.evp` into the theme folder and makes it current.
  Loading a legacy `.ehv` and saving it writes a new `.evp`.
* `EXPORT .EHV` performs the reverse conversion: it writes the current palette
  into the original HTML customizer as `<SAVE AS>.ehv`.  The `.evp` source is
  left unchanged.
* `REVERT` restores the file that was current when the manager opened;
  `RESET` loads the built-in palette; closing without SAVE also reverts.
* `OPEN FOLDER` creates/opens the theme folder so `.evp` files can be dropped
  in; `LOAD`/double-click loads one from the list.

## Presets

Factory and user presets use the **`.ehps`** extension (eHarmful PreSet)
instead of `.hinj`.  The XML root inside the file is still the original one, so
the data format and parameter IDs are unchanged; only the extension moved.
`Assets/presets/Factory/default.ehps` is the factory default.
