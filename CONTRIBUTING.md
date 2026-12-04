# Contributing

This repository is released under the GNU Affero General Public License,
version 3 or later (`AGPL-3.0-or-later`).  See `LICENSE` and `NOTICE`.

## Inbound licence

By submitting a contribution you agree that it is your own work, or that you
have the right to submit it, and that it may be distributed under
`AGPL-3.0-or-later`.

Use the Developer Certificate of Origin (DCO) for every commit:

```sh
git commit -s
```

The sign-off certifies the contribution under the DCO 1.1:
https://developercertificate.org/

## Third-party material

Do **not** add code, fonts, images, samples, presets, SDK headers or other
assets unless their licence is compatible with AGPL-3.0 and the licence text
and attribution are added to `NOTICE` and `LICENSES/`.

In particular:

- JUCE is used under its AGPLv3 option.  If you cannot comply with AGPLv3, do
  not contribute a JUCE-based change to this repository.
- Qt is used under its GPLv3 open-source option.  Static linking has source and
  relinking obligations; see `SOURCE_OFFER.md`.
- Do not add material taken from a proprietary SDK, a font without a written
  licence, or an asset whose copyright holder has not granted redistribution.
- VST2 headers in this tree are clean-room headers used only for source
  compatibility; do not replace them with Steinberg's proprietary SDK files.

## No warranty

Contributions are provided without warranty, as described in the licences.
This file is project process, not legal advice.
