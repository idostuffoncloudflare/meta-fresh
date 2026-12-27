#!/bin/bash
# ci/fetch-layers.sh <dir>: an AsteroidOS build tree in <dir> with every layer as
# it was when meta-fresh was last changed upstream, for MACHINE=fresh.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); top=${1:?directory}; BEFORE=2026-12-02T00:00:00Z
mkdir -p "$top"; cd "$top"
get() { # directory, url, branch or commit
    local c part=(--filter=blob:none)
    # recipes clone these again from here, which needs all their files
    [[ $2 != */NoszonyLab/* ]] || part=()
    [ -d "$1/.git" ] || for i in 1 2 3; do git clone -q "${part[@]}" --no-checkout "$2" "$1" && break; rm -rf "$1"; sleep 10; done
    if [[ $3 =~ ^[0-9a-f]{40}$ ]]; then c=$3; else c=$(git -C "$1" rev-list -1 --before="$BEFORE" "origin/$3"); fi
    git -C "$1" checkout -q --detach "$c"
    # and build what their main is at
    [[ $2 != */NoszonyLab/* ]] || git -C "$1" branch -q -f main "$c"
    echo "$1 $c"
}
get asteroid https://github.com/AsteroidOS/asteroid master
mkdir -p src; cd src
get oe-core https://github.com/openembedded/openembedded-core.git wrynose
get oe-core/bitbake https://github.com/openembedded/bitbake.git 2.18
get meta-openembedded https://github.com/openembedded/meta-openembedded.git wrynose
get meta-qt6 https://code.qt.io/yocto/meta-qt6.git 6.11
get meta-smartphone https://github.com/shr-distribution/meta-smartphone 7c1b0b1ebc73f3205098f1d004fe12303698e3fb
get meta-clang https://github.com/kraj/meta-clang.git wrynose
get meta-asteroid https://github.com/AsteroidOS/meta-asteroid master
get meta-asteroid-community https://github.com/AsteroidOS/meta-asteroid-community master
get meta-smartwatch https://github.com/AsteroidOS/meta-smartwatch.git master
get meta-virtualization https://git.yoctoproject.org/meta-virtualization wrynose
get asteroid-ride https://github.com/NoszonyLab/asteroid-ride 6c72e81411887ce0faef43d2dcedb628574b2de3
get asteroid-phone-link https://github.com/NoszonyLab/asteroid-phone-link a2b25a6e745da49d6cc4ce290ab4b54f92f8f570
get asteroid-gw4-aod-offload https://github.com/NoszonyLab/asteroid-gw4-aod-offload a9359cfea3f781385bb19eb0df31a88adfee8220
get asteroid-glide https://github.com/NoszonyLab/asteroid-glide 7e16e9b1bc672385d3cd4e28727be1709a73752b
ln -sfn "$here" meta-fresh
cd ..
mkdir -p build/conf
{
    echo 'BBPATH = "${TOPDIR}"'
    echo 'SRCDIR = "${@os.path.abspath(os.path.join("${TOPDIR}", "../src/"))}"'
    echo 'BBLAYERS = " \'
    # the list of asteroid's prepare-build.sh
    for l in meta-qt6 oe-core/meta meta-asteroid meta-asteroid-community meta-openembedded/meta-{oe,multimedia,gnome,networking,python,filesystems} \
             meta-smartphone/meta-android meta-clang meta-virtualization \
             $(cd src && find meta-smartwatch -mindepth 1 -name 'meta-*' -type d | sort) \
             asteroid-ride/layer asteroid-phone-link/layer asteroid-gw4-aod-offload/layer asteroid-glide/layer meta-fresh; do
        [ -f "src/$l/conf/layer.conf" ] || { echo "no layer $l" >&2; exit 1; }
        echo "  \${SRCDIR}/$l \\"
    done
    echo '"'
} > build/conf/bblayers.conf
cat > build/conf/local.conf <<'C'
DISTRO = "asteroid"
MACHINE = "fresh"
PACKAGE_CLASSES = "package_ipk"
INHERIT += "rm_work"
BB_NUMBER_THREADS = "4"
PARALLEL_MAKE = "-j 4"
SSTATE_DIR = "${TOPDIR}/sstate-cache"
# what the Yocto Project has built already, mostly host tools
BB_HASHSERVE = "auto"
BB_HASHSERVE_UPSTREAM = "wss://hashserv.yoctoproject.org/ws"
BB_SIGNATURE_HANDLER = "OEEquivHash"
SSTATE_MIRRORS = "file://.* http://sstate.yoctoproject.org/all/PATH;downloadfilename=PATH"
C
# without the pairs of words of the keyboard's dictionaries if their server is down
for f in eng pol; do
    curl -sfIL --retry 2 --max-time 30 -o /dev/null "https://downloads.wortschatz-leipzig.de/corpora/${f}_news_2024_300K.tar.gz" && continue
    echo "the server of the word pairs is down: dictionaries without them"
    echo 'GLIDE_PAIRS = "0"' >> build/conf/local.conf
    break
done
