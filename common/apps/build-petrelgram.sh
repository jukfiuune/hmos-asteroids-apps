#!/bin/bash
# Builds Petrelgram (github.com/miramira8295/Petrelgram, ArkUI + TDLib) from source on the build PC, with our patches
# (petrelgram/<version>/*.patch here, in order), and signs it with our developer cert. Same bundle and signer as
# every earlier build, so it installs over it and keeps the app's data.
#
#   build-petrelgram.sh [version]     (default 1.7.0, also 1.5.9; output $HARMONY_BUILD/apps/petrelgram-signed.hap)
#   PETRELGRAM_PATCHES="08" build-petrelgram.sh
#                                     applies only the listed patches (by number; "none" for none) and writes
#                                     apps/petrelgram-<version>-clean<numbers>-signed.hap, leaving petrelgram-signed.hap
#
# Expects in $HARMONY_BUILD:
#   apps/harlgram/config/telegram.local.json   the user's own api_id/api_hash (never in our repo; $PETRELGRAM_CREDS
#                                    names another path)
#   tools/hmos-cli-26/command-line-tools       Huawei's Command Line Tools for HarmonyOS 26.0.1.290 (Linux x64, from the
#                                    Download Center; upstream builds with the HarmonyOS 26 SDK, and the API 21 one in
#                                    6.0.1 lacks ~30 of the APIs it uses)
# Fetches (public, checked against the pinned SHA-256 below) the upstream release into apps/petrelgram/; its native
# libraries are used as they are (TDLib, tgcalls, libentry.so; from 1.7.0 also ijkplayer and FFmpeg), so only the
# ArkTS side is built here.
set -e
HB=${HARMONY_BUILD:-$HOME/harmony-build}
HERE=$(cd "$(dirname "$0")" && pwd)
SIGN=$HERE/../signing/sign-hap.sh
V=${1:-1.7.0}
case $V in
    # release sha256                                                      ijkplayer HAR the release was built with
    1.5.9) REL_SHA=6f34724181feb462892bab4bfab63603a1a988553b9d8a0a2561f36214e2e40e IJK_VER=2.0.13-pg.10 ;;
    1.7.0) REL_SHA=74a49dfe91c6730c759bd8212a2fd84b52452a7d022bfc2e365b05f116c97da0 IJK_VER=2.0.14-pg.14 ;;
    *) echo "unknown version $V (patches exist for: $(ls $HERE/petrelgram))"; exit 1 ;;
esac
PATCHES=$HERE/petrelgram/$V
B=$HB
C=$B/tools/hmos-cli-26/command-line-tools
A=$B/apps/petrelgram-src
REL=$B/apps/petrelgram/Petrelgram-$V-unsigned.app.hap
REAL_HOME=$HOME
export HOME=$B/tools/hmos-home DEVECO_SDK_HOME=$C/sdk NODE_HOME=$C/tool/node
export PATH=$C/bin:$C/tool/node/bin:$PATH
mkdir -p $HOME $B/apps/petrelgram
[ -d $PATCHES ] || { echo "$PATCHES missing"; exit 1; }
# Patch set: all of them by default, or the numbers in $PETRELGRAM_PATCHES (each must match exactly one file).
SEL=()
OUT=$B/apps/petrelgram-signed.hap
if [ -z "${PETRELGRAM_PATCHES:-}" ]; then
    SEL=($PATCHES/*.patch)
else
    TAG=clean
    for n in $PETRELGRAM_PATCHES; do
        [ $n = none ] && continue
        m=($PATCHES/$n-*.patch)
        [ ${#m[@]} = 1 ] && [ -f "${m[0]}" ] || { echo "patch $n: no single match in $PATCHES"; exit 1; }
        SEL+=("${m[0]}"); TAG=$TAG$n
    done
    OUT=$B/apps/petrelgram-$V-$TAG-signed.hap
fi
echo "patches: ${SEL[*]##*/}"
if [ ! -f $REL ]; then
    curl -sSfLo $REL.part https://github.com/miramira8295/Petrelgram/releases/download/v$V/Petrelgram-$V-unsigned.app.hap
    mv $REL.part $REL
fi
echo "$REL_SHA  $REL" | sha256sum -c --quiet
[ -d $A ] || git clone -q https://github.com/miramira8295/Petrelgram $A
cd $A
git fetch -q origin tag v$V
git checkout -q -f v$V
# Files our patches added last time (git-ignored build inputs such as entry/libs stay).
git clean -q -fd
TMP=$(mktemp -d)
trap 'rm -rf $TMP' EXIT
unzip -q -o -j $REL entry-default.hap -d $TMP
# Native libraries from the release (entry/libs is git-ignored upstream); libentry.so too, so CMake isn't run.
rm -rf entry/libs && mkdir -p entry/libs/arm64-v8a
unzip -q -o -j $TMP/entry-default.hap 'libs/arm64-v8a/libtdjson.so' 'libs/arm64-v8a/libtgcalls_ohos.so' \
    'libs/arm64-v8a/libentry.so' -d entry/libs/arm64-v8a
# The ijkplayer HAR (the developer's fork, https://gitcode.com/shaoewn/ohos_ijkplayer) isn't published for either
# version, so it is built from the fork; its DevEco paths point at the command-line tools.
IJK=$B/apps/ohos_ijkplayer
[ -d $IJK ] || git clone -q https://gitcode.com/shaoewn/ohos_ijkplayer.git $IJK
DEV=$B/tools/deveco-shim
mkdir -p $DEV/tools
ln -sfn $C/sdk $DEV/sdk
ln -sfn $C/tool/node $DEV/tools/node
ln -sfn $C/ohpm $DEV/tools/ohpm
ln -sfn $C/hvigor $DEV/tools/hvigor
if [ $IJK_VER = 2.0.13-pg.10 ]; then
    # pg.9 (ca83788, petrelgram branch) plus upstream's pg.10 patch, applied by fetch-ijkplayer.sh; native code built
    # from the fork against its prebuilt FFmpeg (fetch-deps.sh).
    git -C $IJK fetch -q origin petrelgram
    git -C $IJK checkout -q -f ca83788
else
    # pg.13 (fef466e0, the commit fetch-ijkplayer.sh pins) plus upstream's pg.14 patch, as fetch-ijkplayer.sh does.
    # Its native side (ijkplayer, FFmpeg with the "full codecs" set, OpenSSL) would need FFmpeg and its codecs built
    # from source; the release's copies of those libraries are used instead, and only the HAR's ArkTS side is built.
    git -C $IJK fetch -q origin petrelgram
    git -C $IJK checkout -q -f --detach fef466e0a8224e700151bbbfc59261cbdb861142
    git -C $IJK clean -q -fd   # files the pg.14 patch added on an earlier run
    rm -rf $IJK/ijkplayer/libs $IJK/ijkplayer/build
    git -C $IJK apply $A/scripts/ijkplayer-pg14-window-lifetime.patch
    grep -q "\"version\": \"$IJK_VER\"" $IJK/ijkplayer/oh-package.json5
    python3 - $IJK/ijkplayer/build-profile.json5 <<'EOF'
import re, sys
p = sys.argv[1]
s = open(p).read()
s, n = re.subn(r'"externalNativeOptions": \{.*?\n    \},', "", s, flags=re.S)
assert n == 1, "externalNativeOptions not found once"
open(p, "w").write(s)
EOF
    mkdir -p $IJK/ijkplayer/libs/arm64-v8a
    for l in libijkplayer.so libijkplayer_napi.so libijkplayer_audio_napi.so libijksdl.so libc++_shared.so \
            libavcodec.so libavformat.so libavfilter.so libavdevice.so libavutil.so libswresample.so libswscale.so \
            libssl.so.3 libcrypto.so.3; do
        unzip -q -o -j $TMP/entry-default.hap libs/arm64-v8a/$l -d $IJK/ijkplayer/libs/arm64-v8a
    done
    (cd $IJK && ohpm install >/dev/null &&
        hvigorw assembleHar --mode module -p module=ijkplayer@default -p product=default -p buildMode=release \
            --no-daemon >/dev/null)
    mkdir -p libs
    cp $IJK/ijkplayer/build/default/outputs/default/ijkplayer.har libs/ijkplayer-$IJK_VER.har
fi
# Checks the HAR (version, arm64 libraries, pg.14's native window code) or builds pg.10 from the fork.
DEVECO_HOME=$DEV IJKPLAYER_FORK_DIR=$IJK OHOS_NATIVE=$C/sdk/default/openharmony/native bash scripts/fetch-ijkplayer.sh
# The user's credentials, packed as upstream's gen-creds.mjs does.
T=entry/src/main/ets/tdkit
CREDS=$(node -e 'const c=require(process.argv[1]); console.log(c.apiId + " " + c.apiHash)' \
    ${PETRELGRAM_CREDS:-$B/apps/harlgram/config/telegram.local.json})
node scripts/gen-creds.mjs $CREDS > $TMP/creds
python3 - $T/ApiCredentials.template.ets $T/ApiCredentials.ets $TMP/creds <<'EOF'
import re, sys
src, out, creds = sys.argv[1:4]
s = open(src).read()
for name, value in re.findall(r"const (_[nrs])[^=]*= ([^;]+);", open(creds).read()):
    s = re.sub(r"const %s(: \w+)? = [^;]+;" % name, lambda m: "const %s%s = %s;" % (name, m.group(1) or "", value), s)
open(out, "w").write(s)
EOF
rm -f $TMP/creds
# Upstream's signing config is the developer's own (unsigned here; sign-hap.sh signs below). No CMake: libentry.so
# comes from the release, so BiSheng (DevEco's native compiler) isn't needed either. (build-profile.json5 has CRLF
# line ends from 1.7.0.)
python3 - <<'EOF'
import re
p = "build-profile.json5"
s = open(p, newline="").read()
s, n = re.subn(r"signingConfigs: \[.*?\n    \],", "signingConfigs: [],", s, flags=re.S)
assert n == 1
s = s.replace("signingConfig: 'default',", "")
s = s.replace("nativeCompiler: 'BiSheng',", "")
open(p, "w", newline="").write(s)
p = "entry/build-profile.json5"
s = open(p, newline="").read()
s, n = re.subn(r'"externalNativeOptions": \{.*?\n    \},?', "", s, flags=re.S)
assert n == 1
open(p, "w", newline="").write(s)
EOF
for p in "${SEL[@]}"; do
    git apply $p
done
ohpm install --all >/dev/null
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=release assembleHap --no-daemon
HAP=$(ls entry/build/default/outputs/default/*-unsigned.hap 2>/dev/null | head -1)
[ -n "$HAP" ] || HAP=$(ls entry/build/default/outputs/default/*.hap | head -1)
HOME=$REAL_HOME bash $SIGN "$HAP" $OUT
echo "PETRELGRAM-OK $OUT"
