# ScarlettMac | Source notices

The preview patches, build script, and launcher are distributed under GPL-3.0-or-later. Each recipe reconstructs its complete corresponding source and keeps the upstream notices. See [LICENSE](LICENSE).

| Recipe | Pinned VIctory-macOS source and patches | Reconstruct source |
| --- | --- | --- |
| Default | [23ff1f7](https://github.com/pragyaangaur/VIctory-macOS/commit/23ff1f7540952533b283d996a4f3f6710a6f6e85), [patch series](patches/series) | `./build.sh --prepare NEW_SOURCE_DIR` |
| November 26 checkpoint | [bf99e72](https://github.com/pragyaangaur/VIctory-macOS/commit/bf99e728b2fa89c3550d51e07626c0da9bd6ec47), [patch series](checkpoint/patches/series) | `./build.sh --checkpoint --prepare NEW_SOURCE_DIR` |
| November 27 performance | [8616bd6](https://github.com/halfwave50/VIctory-macOS-halfwave/commit/8616bd67939a0a659dc50b02b52a291c73a73859) of halfwave50's VIctory-macOS fork, [patch series](perf/patches/series) | `./build.sh --perf --prepare NEW_SOURCE_DIR` |

The default and checkpoint recipes carry the ScarlettMac display-name changes. The checkpoint also carries local picker and GameInput changes. Its mesh output limits and submission wait diagnostics are adapted from derz92’s upstream changes. The queue wait ordering fix comes from Kolkka. [Mesh limits PR #282](https://github.com/pragyaangaur/VIctory-macOS/pull/282) · [Submission diagnostics PR #283](https://github.com/pragyaangaur/VIctory-macOS/pull/283) · [Queue wait order PR #434](https://github.com/pragyaangaur/VIctory-macOS/pull/434)

Two shader patches port Belobug's wave32 work: [tiled cascade shadows on wave32](https://github.com/Belobug/VIctory-Belobug-AMD/commit/0cb13721b238fb9c94fcab287c45bcd666d0530d) and [LDS flag regions](https://github.com/Belobug/VIctory-Belobug-AMD/commit/a5e42338703c062c368b271b5f81fe21081dc563). The performance recipe carries the LDS flag regions port as well, with the BVH prefix scan cases kept as tests.

The performance recipe builds on [halfwave50's fork](https://github.com/halfwave50/VIctory-macOS-halfwave) of VIctory-macOS, GPL-3.0-or-later. Its patch adds the memory, DirectStorage, write-fault and shader changes described in [BUILD.md](BUILD.md#november-27-performance-recipe).

Later performance patches adapt ideas from [DexNom](https://github.com/DexNom/VIctory/commit/921d8d3b43b44f3a6ca4b44095edd3c4baf10a87), [Foxhound](https://github.com/readmet3xt-lab/foxhound/tree/454ffead768aaf2fedab7e51f641523ce6f8a440), [Foxvic-Scarlett](https://github.com/randomkidmakesthis/foxvic-scarlett/tree/91c0fc483ba756cb97b7a3a2184b653238b76310), [Kelvaroq](https://github.com/stellarr-studio/kelvaroq/blob/92606ea7f5da5bab74e4eee7f3045b060c7020a8/native/patches/0046-async-present-frame-waits.patch), [Belobug](https://github.com/Belobug/VIctory-Belobug-AMD/commit/ae75a66acce9bec62ce5214f18d1c19650311e3f), and [hyphennn](https://github.com/fxceless/victory-fork/commit/e3307c7727a604d8847ace8751cc6623bad26b5c). The GameInput history regressions also draw on [XCL’s tests](https://github.com/xcl-dev/xcl/pull/565).

VIctory-macOS builds on [Marvisak's VIctory](https://github.com/Marvisak/VIctory). Its repository ships a BCPack format table under its [asset policy](https://github.com/pragyaangaur/VIctory-macOS/blob/23ff1f7540952533b283d996a4f3f6710a6f6e85/docs/asset-policy.md). The table is supplied by the pinned upstream checkout. Its Microsoft silicon-rans attribution is recorded separately in [LICENSE-silicon-rans](LICENSE-silicon-rans).

Wine, Apple's D3DMetal, the compiler toolchain, and any game files are supplied separately by their users.


## Direct Metal Preview

The [Mac app](../launcher/ScarlettMac.swift), [icon](../launcher/Icon.swift), [performance panel](hud/ScarlettHUD.h), [Discord integration](../scarlett_presence.py) and [bridge changes](hud/bridge.patch) use GPL-3.0-or-later. The [bridge build script](../scripts/build-hud.sh) applies the changes to the pinned v0.1.13 source below. The [app build script](../script/build_and_run.sh) includes the [runtime installer](../scripts/install-runtime.sh), player, bridge sources and notices. It ships no game files, Wine, renderer binary or Apple software.

The [ScarlettMac launcher](../scarlettmac.py) is distributed under [GPL-3.0-or-later](LICENSE). Its default preset uses [sahib453/WinMac v0.1.13 at 9f4adbb](https://github.com/sahib453/WinMac/commit/9f4adbb9ad80cb4bf98e7a32c2f9fc3ea7dedf98) for the renderer and Metal bridge. [Upstream license](https://github.com/sahib453/WinMac/blob/9f4adbb9ad80cb4bf98e7a32c2f9fc3ea7dedf98/LICENSE) · [Third-party notices](https://github.com/sahib453/WinMac/blob/9f4adbb9ad80cb4bf98e7a32c2f9fc3ea7dedf98/NOTICE)

The December 10 launcher uses the WinMac runtime and its Metal bridge from [sahib453/WinMac at 3dda229](https://github.com/sahib453/WinMac/commit/3dda22994ee76490dfd13c82a38aae094c140c37), under GPL-3.0-or-later. The upstream checkout supplies the runtime and bridge source, including its authorship and third-party notices. ScarlettMac supplies the launcher, local run safeguards and measurement report. [Pinned upstream LICENSE](https://github.com/sahib453/WinMac/blob/3dda22994ee76490dfd13c82a38aae094c140c37/LICENSE) · [Pinned upstream NOTICE](https://github.com/sahib453/WinMac/blob/3dda22994ee76490dfd13c82a38aae094c140c37/NOTICE) · [Build instructions](DIRECT-METAL.md)

The [December 12 ScarlettMac tests](../docs/measurements/2026-12-12-scarlettmac-prologue.md) also used a separately compiled [WinMac 178b7a0](https://github.com/sahib453/WinMac/commit/178b7a067eecc0e4f1afe1c65a777ca56cfb83c8) with the existing bridge. Its [license](https://github.com/sahib453/WinMac/blob/178b7a067eecc0e4f1afe1c65a777ca56cfb83c8/LICENSE) and [third-party notices](https://github.com/sahib453/WinMac/blob/178b7a067eecc0e4f1afe1c65a777ca56cfb83c8/NOTICE) remain upstream.
