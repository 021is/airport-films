# Airport films

The background films of the 021 Airport, streamed from https://021is.github.io/airport-films/ and listed there in `films.json`.

- `sources.json` names each film: where it is from, which part, its credit and terms. The workflow `films`, started by hand, makes those that are not
  kept yet on GitHub's own machines (`make.sh`): repeated pictures out, slowed ones filled with pictures in between, no sound, 40 seconds at the most,
  in HEVC 3840x2160 where the source is 4K, and in H.264 1920x1080. A site holds 1 GB: `first` says which films go in first. Each is kept in the release `made`; `publish` builds the site of it (`list.sh`).
- **NASA** (Johnson Space Center): "4K Earth Views Extended Cut for Earth Day 2021" (jsc2021m000138), "Earth in 4K, Expedition 65"
  (jsc2022m000172), "Earth in 4K, Expeditions 67 and 68" (jsc2023m000111). [NASA media guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/):
  generally not subject to copyright in the United States. NASA does not endorse the Airport.
- **ESO** (European Southern Observatory), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): "Milky Way revealed" (uhd_yb_paranal_01) and
  "Sunset at Paranal Observatory" (pao-sunsetclouds), both ESO/B. Tafreshi; "Front-row view of the Universe" (uhd-cm-alma-pan2), ESO/C. Malin; "ESO Ultra HD
  Time-lapse Compilation" (uhd_timelapse_compil), ESO/Y. Beletsky (LCO), C. Malin, B. Tafreshi. Changed by us: cut, slowed, the sunset's colours calmed. ESO does not
  endorse the Airport.
- **Internet Archive**, each by who made it, under the terms that stand at its own page, which `films.json` links: Vincent Wolf and Frederick Tschernutter
  ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) and 4.0), Jeffrey Beach, Beachfront (CC BY 3.0), Mário J.R. Matos (CC BY 4.0), NatureClip (CC BY 3.0),
  AeroFlix 4D (CC BY 4.0), Luc De Cleir (CC0), Little Cloud Cinema (public domain). None of them endorses the Airport.
- Every film is changed by us: cut, sound and black bars taken off. Each keeps the terms of its source; nothing here gives other rights to it.
