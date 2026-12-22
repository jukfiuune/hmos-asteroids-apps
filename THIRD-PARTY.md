# Licences

This repository's own code (the keyboard, the build and signing scripts) is under the Apache License 2.0
([LICENSE](LICENSE)). These parts belong to other projects:

| Where | What | Licence |
|---|---|---|
| `common/apps/harlgram-api21.patch` | changes to [Harlgram](https://github.com/GaryChangCN/harlgram) | GPL-3.0, as Harlgram |
| `common/apps/petrelgram/`, `common/apps/petrelgram-*.patch` (in older commits only) | changes to [Petrelgram](https://github.com/miramira8295/Petrelgram), now commits in hmos-asteroids-petrelgram | Apache-2.0, as Petrelgram |

Not in this repository, and fetched by the scripts or supplied by you instead: Petrelgram, Harlgram and their native
libraries (TDLib, tgcalls, ijkplayer, FFmpeg, OpenSSL), Huawei's Command Line Tools and the OpenHarmony SDK. Their
licences are their owners'; nothing here grants rights to them. An app you build from Harlgram falls under GPL-3.0 as a
whole.
