#!/usr/bin/env bash
set -euo pipefail
arch=$1
host=$2
image="qualified:$arch"
checks="$PWD/.github/docker"
work="$RUNNER_TEMP/build"
out="$RUNNER_TEMP/qualified"
mkdir "$work" "$work/source" "$out"

test "$(uname -m)" = "$host"
docker version
docker buildx version
root=$(docker info --format '{{.DockerRootDir}}')
test "$(sudo df -PB1 "$root" | awk 'NR==2 {print $4}')" -ge 6000000000

# Build only the tracked files. Recreate the Git tree from the extracted context.
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
test "$(git cat-file commit HEAD | git hash-object -t commit --stdin)" = "$GITHUB_SHA"
test "$(git rev-parse 'HEAD^{tree}')" = "$SOURCE_TREE"
git archive --format=tar HEAD > "$work/source.tar"
tar -xf "$work/source.tar" -C "$work/source"
(
  export GIT_INDEX_FILE="$work/source.index" GIT_WORK_TREE="$work/source"
  git add --force --all
  test "$(git write-tree)" = "$SOURCE_TREE"
  test "$(git ls-files | wc -l)" = "$(git ls-tree -r HEAD | wc -l)"
  jq -n --arg head "$GITHUB_SHA" --arg tree "$SOURCE_TREE" --argjson files "$(git ls-files | wc -l)" \
    --arg archive "$(sha256sum "$work/source.tar" | cut -d' ' -f1)" \
    '{head: $head, tree: $tree, files: $files, archive_sha256: $archive}' | tee "$out/source.json"
)

# Record each external base and confirm its digest in the actual BuildKit log.
ruby=$(sed -n 's/^ARG RUBY_VERSION=//p' Dockerfile)
test "$ruby" = "$(sed 's/^ruby-//' .ruby-version)"
bases=$(awk '$1=="FROM" && $2!="base" {print $2}' Dockerfile)
for ref in $bases; do
  ref=${ref/\$RUBY_VERSION/$ruby}
  docker buildx imagetools inspect --raw "$ref" > "$work/base.json"
  digest="sha256:$(sha256sum "$work/base.json" | cut -d' ' -f1)"
  jq -ce --arg ref "$ref" --arg index "$digest" --arg arch "$arch" '
    [.manifests[] | select(.platform.os == "linux" and .platform.architecture == $arch)] |
    if length == 1 then {ref: $ref, index: $index, platform: .[0].digest} else error("base platform") end
  ' "$work/base.json" >> "$out/bases.jsonl"
done
test "$(wc -l < "$out/bases.jsonl")" -eq 2

source_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY"
created=$(date -u +%Y-%m-%dT%H:%M:%SZ)
labels=(
  "title=$IMAGE_TITLE"
  "description=$IMAGE_DESCRIPTION"
  "source=$source_url"
  "url=$source_url"
  "documentation=$source_url/blob/$GITHUB_SHA/README.md"
  "version=$VERSION"
  "revision=$GITHUB_SHA"
  "licenses=$IMAGE_LICENSE"
  "created=$created"
)
label_args=()
for label in "${labels[@]}"; do
  label_args+=(--label "org.opencontainers.image.$label")
done

docker buildx build --platform "linux/$arch" --pull --no-cache --load --progress=plain \
  "${label_args[@]}" \
  --metadata-file "$work/build.json" -t "$image" "$work/source" 2>&1 | tee "$work/build.log"
while read -r index platform; do
  grep -Fq -e "$index" -e "$platform" "$work/build.log"
done < <(jq -r '[.index,.platform] | @tsv' "$out/bases.jsonl")
test "$(docker image inspect "$image" --format '{{.Architecture}}/{{.Os}}/{{.Config.User}}')" = "$arch/linux/rails:rails"
for label in "${labels[@]}"; do
  key=${label%%=*}
  value=${label#*=}
  test "$(docker image inspect "$image" --format '{{json .Config.Labels}}' | jq -er --arg key "org.opencontainers.image.$key" '.[$key]')" = "$value"
done
docker image inspect "$image" --format '{{.Id}}' > "$out/config.txt"
test "$(cat "$out/config.txt")" = "$(jq -er '."containerimage.config.digest"' "$work/build.json")"

# Each check starts without a network, a host database or runtime credentials.
run=(docker run --rm --network none)
"${run[@]}" --entrypoint /bin/bash -v "$checks/smoke.sh:/tmp/smoke.sh:ro" \
  -v "$checks/catalog-check.rb:/tmp/catalog-check.rb:ro" \
  "$image" /tmp/smoke.sh "$host" | tee "$work/smoke.log"
grep -qx RUNTIME_SMOKE_PASS "$work/smoke.log"
"${run[@]}" -i --entrypoint /bin/bash -v "$checks/seed-runtime-check.rb:/tmp/seed.rb:ro" \
  "$image" -es <<'SEED' | tee "$work/seed.log"
unset RAILS_MASTER_KEY SECRET_KEY_BASE_DUMMY
export CHINOOK_DEMO_SEED=0
SECRET_KEY_BASE=$(ruby -rsecurerandom -e "print SecureRandom.hex(64)")
export SECRET_KEY_BASE
bin/rails db:prepare
bin/rails runner /tmp/seed.rb
SEED
grep -qx SEED_RUNTIME_ACCEPTANCE_PASS "$work/seed.log"
test "$(grep -c '^PASS ' "$work/seed.log")" -eq 25
grep -hE '^(PASS |[A-Z_]+_PASS( |$))' "$work/smoke.log" "$work/seed.log" > "$out/checks.txt"

"${run[@]}" --entrypoint /bin/cat "$image" /etc/os-release > "$work/os-release.txt"
"${run[@]}" --entrypoint /usr/bin/dpkg-query "$image" -W \
  -f "\${binary:Package}\t\${source:Package}\t\${source:Version}\t\${Version}\n" > "$work/packages.tsv"
"${run[@]}" --entrypoint /bin/bash "$image" -ec 'ruby --version; bundle --version; sqlite3 --version
  bundle list; find /usr/local/bundle -name "*.so" -type f -print -exec ldd {} \;' > "$work/native-inventory.txt"
curl --fail --silent --show-error --compressed --max-time 120 \
  https://security-tracker.debian.org/tracker/data/json -o "$work/debian.json"
python3 "$checks/audit.py" "$work" "$work/debian.json" > "$work/audit.json"
jq -e '.counts.below_fixed == 0' "$work/audit.json" > /dev/null
jq '{release, binary_packages, source_version_pairs, tracker_sha256, below_fixed: .counts.below_fixed}' \
  "$work/audit.json" > "$out/packages.json"

docker save "$image" | gzip -1 > "$out/image.tar.gz"
test "$(stat -c %s "$out/image.tar.gz")" -le 190000000
(cd "$out" && sha256sum -- * > "$work/SHA256SUMS")
mv "$work/SHA256SUMS" "$out/"
test "$(du -sb "$out" | cut -f1)" -le 200000000
