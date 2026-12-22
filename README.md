# Apps for HarmonyOS NEXT on the Nothing Phone (3a)

Apps built for the [hmos-asteroids](https://github.com/jukfiuune/hmos-asteroids) port, signed with your own developer
certificate. Source and build scripts only, no ready-made apps. Unofficial: not affiliated with Huawei, Nothing, Telegram,
or the authors of Petrelgram and Harlgram.

- `common/keyboard/`: the on-screen keyboard (ArkTS). Build: `common/keyboard/build.sh`.
- `common/apps/build-petrelgram.sh`, `sign-petrelgram.sh`: Petrelgram (github.com/miramira8295/Petrelgram), a
  Telegram client, with our changes, which live as commits in the separate repo
  [hmos-asteroids-petrelgram](https://github.com/jukfiuune/hmos-asteroids-petrelgram): clone it
  beside this one (branch `asteroids/1.7.0`), or set `PETRELGRAM_REPO`.
- `common/apps/build-harlgram.sh`, `harlgram-api21.patch`: Harlgram, built for API 21.

You need, on the build machine (`$HARMONY_BUILD`, default `~/harmony-build`):

- The signing keys: `common/signing/gen-pki.sh` in `$HARMONY_BUILD/tools/asteroids-signing`, and the phone's UDID in
  its `udid` file. The port's image must be built with your root certificate, or the phone refuses the apps (the
  port's README, step 3).
- hap-sign-tool (`$HARMONY_BUILD/tools/hapsigner`, fetched by the port's `build/fetch-sources.sh tools`).
- Huawei's Command Line Tools for HarmonyOS (from Huawei's developer download center; the versions are in each
  script's header) and the OpenHarmony SDK (`fetch-sources.sh ohos`).
- For the Telegram clients, your own api_id and api_hash from my.telegram.org in
  `$HARMONY_BUILD/apps/harlgram/config/telegram.local.json`. Never commit them.

[docs/apps.md](docs/apps.md) is the maintainer's working record ("the user" is the maintainer, on their own phone); the
port repository has the newer copy of its parts about the port itself.

Licence: Apache-2.0 ([LICENSE](LICENSE)); the patches follow each app's own licence ([THIRD-PARTY.md](THIRD-PARTY.md)).
