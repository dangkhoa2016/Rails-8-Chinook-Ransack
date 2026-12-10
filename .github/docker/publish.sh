#!/usr/bin/env bash
set -euo pipefail
image="ghcr.io/${GITHUB_REPOSITORY,,}"
stage="sha-$GITHUB_SHA"
export DOCKER_CONFIG="$RUNNER_TEMP/registry"
mkdir -m 700 "$DOCKER_CONFIG"

check_target() {
  local repo="repos/$GITHUB_REPOSITORY"
  test "$(gh api "$repo/commits/main" --jq .sha)" = "$GITHUB_SHA"
  test "$(gh api "$repo/releases/latest" --jq .tag_name)" = "$VERSION"
}

read_manifest() {
  curl -fsS -H "Authorization: Bearer $registry_token" \
    -H "Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json" \
    "https://ghcr.io/v2/$repository/manifests/${1:1}" > "$RUNNER_TEMP/manifest.json" || return 1
  printf 'sha256:%s\n' "$(sha256sum "$RUNNER_TEMP/manifest.json" | cut -d' ' -f1)"
}

check_target
printf '%s' "$GH_TOKEN" | docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
trap 'docker logout ghcr.io >/dev/null' EXIT

repository="${image#ghcr.io/}"
registry_token=$(curl -fsS --user "$GITHUB_ACTOR:$GH_TOKEN" \
  "https://ghcr.io/token?service=ghcr.io&scope=repository:$repository:pull,push" | jq -er .token)
echo "::add-mask::$registry_token"

# Publish only single-platform manifests here. No version or latest tag yet.
declare -A digests
for arch in amd64 arm64; do
  tag="$stage-$arch"
  docker tag "qualified:$arch" "$image:$tag"
  docker push --platform "linux/$arch" "$image:$tag" | tee "$RUNNER_TEMP/push.log"
  digest=$(read_manifest ":$tag")
  grep -Fq "digest: $digest" "$RUNNER_TEMP/push.log"
  test "$(read_manifest "@$digest")" = "$digest"
  test "$(jq -er .config.digest "$RUNNER_TEMP/manifest.json")" = \
    "$(cat "$RUNNER_TEMP/images/docker-$arch/config.txt")"
  jq -e '.schemaVersion == 2 and
    (.mediaType == "application/vnd.docker.distribution.manifest.v2+json" or
     .mediaType == "application/vnd.oci.image.manifest.v1+json")' "$RUNNER_TEMP/manifest.json"
  cp "$RUNNER_TEMP/manifest.json" "$RUNNER_TEMP/$arch-manifest.json"
  digests[$arch]=$digest
  echo "$arch $digest" >> "$GITHUB_STEP_SUMMARY"
done

source_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY"
annotations=(
  "title=$IMAGE_TITLE"
  "description=$IMAGE_DESCRIPTION"
  "source=$source_url"
  "url=$source_url"
  "documentation=$source_url/blob/$GITHUB_SHA/README.md"
  "version=$VERSION"
  "revision=$GITHUB_SHA"
  "licenses=$IMAGE_LICENSE"
  "created=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
)
# Preserve the exact child descriptors and publish an OCI index directly.
index_file="$RUNNER_TEMP/index.json"
jq -n --slurpfile amd "$RUNNER_TEMP/amd64-manifest.json" \
  --slurpfile arm "$RUNNER_TEMP/arm64-manifest.json" \
  --arg amd_digest "${digests[amd64]}" --arg arm_digest "${digests[arm64]}" \
  --argjson amd_size "$(wc -c < "$RUNNER_TEMP/amd64-manifest.json")" \
  --argjson arm_size "$(wc -c < "$RUNNER_TEMP/arm64-manifest.json")" \
  '{schemaVersion: 2, mediaType: "application/vnd.oci.image.index.v1+json",
    manifests: [
      {mediaType: $amd[0].mediaType, digest: $amd_digest, size: $amd_size,
       platform: {os: "linux", architecture: "amd64"}},
      {mediaType: $arm[0].mediaType, digest: $arm_digest, size: $arm_size,
       platform: {os: "linux", architecture: "arm64"}}], annotations: {}}' > "$index_file"
for annotation in "${annotations[@]}"; do
  jq --arg key "org.opencontainers.image.${annotation%%=*}" \
    --arg value "${annotation#*=}" '.annotations[$key] = $value' \
    "$index_file" > "$index_file.tmp"
  mv "$index_file.tmp" "$index_file"
done
put_index() {
  curl -fsS -X PUT -H "Authorization: Bearer $registry_token" \
    -H "Content-Type: application/vnd.oci.image.index.v1+json" \
    --data-binary @"$index_file" "https://ghcr.io/v2/$repository/manifests/$1" >/dev/null
}
put_index "$stage"
index=$(read_manifest ":$stage")
test "$index" = "sha256:$(sha256sum "$index_file" | cut -d' ' -f1)"
cmp "$index_file" "$RUNNER_TEMP/manifest.json"
test "$(read_manifest "@$index")" = "$index"
for annotation in "${annotations[@]}"; do
  key=${annotation%%=*}
  value=${annotation#*=}
  test "$(jq -er --arg key "org.opencontainers.image.$key" '.annotations[$key]' "$RUNNER_TEMP/manifest.json")" = "$value"
done
jq -e --arg amd "${digests[amd64]}" --arg arm "${digests[arm64]}" '
  .schemaVersion == 2 and
  .mediaType == "application/vnd.oci.image.index.v1+json" and
  ([.manifests[] | [.platform.os, .platform.architecture, .digest]] | sort) ==
  [["linux","amd64",$amd], ["linux","arm64",$arm]]
' "$RUNNER_TEMP/manifest.json"

# Copy by digest so a moved staging tag cannot change what gets released.
check_target
for arch in amd64 arm64; do
  docker buildx imagetools create --prefer-index=false \
    -t "$image:$VERSION-$arch" "$image@${digests[$arch]}"
  test "$(read_manifest ":$VERSION-$arch")" = "${digests[$arch]}"
done
check_target
put_index "$VERSION"
put_index latest
for tag in "$VERSION" latest; do
  test "$(read_manifest ":$tag")" = "$index"
done
echo "$image:$VERSION and latest verified at $index" | tee -a "$GITHUB_STEP_SUMMARY"
