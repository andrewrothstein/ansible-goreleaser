#!/usr/bin/env sh
set -e
MIRROR=https://github.com/goreleaser/goreleaser/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT INT TERM

fail() {
    echo "dl-checksum.sh: $*" >&2
    exit 1
}

dl()
{
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local suffix="${5:-tar.gz}"
    local platform="${os}_${arch}"
    local file="goreleaser_${platform}.${suffix}"
    local url="$MIRROR/$ver/$file"
    local sum
    # match the exact file name (not e.g. <file>.sbom.json)
    sum=$(awk -v f="$file" '{ n = $2; sub(/^\*/, "", n); sub(/^.*\//, "", n); if (n == f) print $1 }' "$lchecksums")
    if ! printf '%s\n' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        fail "no valid sha256 for $file in $MIRROR/$ver/checksums.txt (got '$sum')"
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"
    # https://github.com/goreleaser/goreleaser/releases/download/v0.178.0/checksums.txt
    local rchecksums="$MIRROR/$ver/checksums.txt"
    local lchecksums="$DIR/goreleaser_${ver}_checksums.txt"

    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$rchecksums" \
        || fail "unable to download $rchecksums"

    printf "  # %s\n" "$rchecksums"
    printf "  %s:\n" "$ver"
    dl "$ver" "$lchecksums" Darwin arm64
    dl "$ver" "$lchecksums" Darwin x86_64
    dl "$ver" "$lchecksums" Linux arm64
    dl "$ver" "$lchecksums" Linux armv7
    dl "$ver" "$lchecksums" Linux i386
    dl "$ver" "$lchecksums" Linux x86_64
    dl "$ver" "$lchecksums" Windows arm64 zip
    dl "$ver" "$lchecksums" Windows i386 zip
    dl "$ver" "$lchecksums" Windows x86_64 zip
}

for v in "${@:-v2.20.5}"; do
    dl_ver "$v"
done
