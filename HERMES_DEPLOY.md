# Hermes execution contract — deploy and run the cloud build

## Objective

Replace the entire contents of GitHub repository
`fucknineteen/rax3000m-cloud-build` with this project, trigger one manual
GitHub Actions build, and report the result. Do not modify any other
repository.

## Inputs

- Project archive supplied by the user:
  `rax3000m-nand-237-6.6-openclash-nikki-audited-v2.zip`
- Target repository:
  `git@github.com:fucknineteen/rax3000m-cloud-build.git`

## Hard constraints

1. Preserve only the target repository's `.git` directory.
2. Delete every old tracked and untracked project file before copying this
   project.
3. Do not merge with the former `seed.config` or former workflow.
4. Do not change the pinned source, feed revisions, Nikki commit, or OpenClash commit.
5. Do not trigger the workflow until the pushed repository tree has been
   verified.
6. Stop immediately on any failed command.
7. Never delete or modify another repository.

## Procedure

```sh
set -euo pipefail

WORK_ROOT="/tmp/rax3000m-cloud-deploy"
REPO_DIR="${WORK_ROOT}/repo"
PROJECT_DIR="${WORK_ROOT}/project"
ARCHIVE="/path/to/rax3000m-nand-237-6.6-openclash-nikki-audited-v2.zip"

rm -rf "${WORK_ROOT}"
mkdir -p "${PROJECT_DIR}"

git clone git@github.com:fucknineteen/rax3000m-cloud-build.git "${REPO_DIR}"
unzip -q "${ARCHIVE}" -d "${PROJECT_DIR}"

cd "${REPO_DIR}"

# Verify repository identity before destructive cleanup.
ORIGIN_URL="$(git remote get-url origin)"
case "${ORIGIN_URL}" in
  git@github.com:fucknineteen/rax3000m-cloud-build.git|\
  https://github.com/fucknineteen/rax3000m-cloud-build.git)
    ;;
  *)
    echo "ERROR: unexpected repository origin: ${ORIGIN_URL}"
    exit 1
    ;;
esac

# Preserve .git only.
find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf -- {} +

# Copy the complete project, including hidden files.
cp -a "${PROJECT_DIR}/." "${REPO_DIR}/"

# Local static verification.
test -f .github/workflows/build.yml
test -f scripts/prepare-config.sh
test -f files/usr/bin/proxy-switch
test ! -e seed.config

find scripts -type f -name '*.sh' -print0 | xargs -0 -n1 bash -n
sh -n files/usr/bin/proxy-switch
sh -n files/etc/uci-defaults/99-proxy-coexist-defaults

grep -q 'SOURCE_BRANCH: openwrt-24.10-6.6' \
  .github/workflows/build.yml
grep -q 'SOURCE_COMMIT: 31d05c7d835d50f10597fbab0eab14258b2c17e7' \
  .github/workflows/build.yml
grep -q 'BASE_DEFCONFIG: defconfig/mt7981-ax3000.config' \
  .github/workflows/build.yml

git add -A
git status --short

git commit -m \
  "Rebuild RAX3000M NAND cloud build with 237 MT7981 mt_wifi, OpenClash and Nikki"
git push origin HEAD:main
```

## Optional cleanup of old Actions artifacts

Only execute this section if GitHub CLI is authenticated for the same account:

```sh
gh auth status

gh api \
  --paginate \
  repos/fucknineteen/rax3000m-cloud-build/actions/artifacts \
  --jq '.artifacts[].id' \
  | while read -r artifact_id; do
      gh api \
        --method DELETE \
        "repos/fucknineteen/rax3000m-cloud-build/actions/artifacts/${artifact_id}"
    done
```

Do not treat failure to delete old artifacts as a build failure. Report it
separately.

## Trigger the workflow

```sh
gh workflow run \
  "Build RAX3000M NAND - 237 6.6 MTWiFi + OpenClash + Nikki" \
  --repo fucknineteen/rax3000m-cloud-build \
  --ref main

RUN_ID=""
for attempt in $(seq 1 12); do
  RUN_ID="$(
    gh run list \
      --repo fucknineteen/rax3000m-cloud-build \
      --workflow "Build RAX3000M NAND - 237 6.6 MTWiFi + OpenClash + Nikki" \
      --limit 1 \
      --json databaseId \
      --jq '.[0].databaseId'
  )"
  [ -n "${RUN_ID}" ] && break
  sleep 5
done

test -n "${RUN_ID}"

gh run watch "${RUN_ID}" \
  --repo fucknineteen/rax3000m-cloud-build \
  --exit-status
```

## Verify successful output

```sh
rm -rf "${WORK_ROOT}/artifact"
mkdir -p "${WORK_ROOT}/artifact"

gh run download "${RUN_ID}" \
  --repo fucknineteen/rax3000m-cloud-build \
  --name RAX3000M-NAND-237-6.6-OpenClash-Nikki \
  --dir "${WORK_ROOT}/artifact"

find "${WORK_ROOT}/artifact" -maxdepth 4 -type f -print | sort

test -n "$(
  find "${WORK_ROOT}/artifact/firmware" \
    -maxdepth 1 \
    -type f \
    -iname '*rax3000m*sysupgrade*' \
    ! -iname '*emmc*' \
    -print -quit
)"

grep -q 'CMCC RAX3000M NAND' \
  "${WORK_ROOT}/artifact/metadata/build-info.txt"
grep -q 'MediaTek mt_wifi vendor/closed driver' \
  "${WORK_ROOT}/artifact/metadata/build-info.txt"
grep -q 'CONFIG_PACKAGE_luci-app-openclash=y' \
  "${WORK_ROOT}/artifact/metadata/final.config"
grep -q 'CONFIG_PACKAGE_luci-app-nikki=y' \
  "${WORK_ROOT}/artifact/metadata/final.config"
grep -q 'CONFIG_PACKAGE_mihomo-meta=y' \
  "${WORK_ROOT}/artifact/metadata/final.config"
```

## Failure handling

If the run fails:

```sh
gh run view "${RUN_ID}" \
  --repo fucknineteen/rax3000m-cloud-build \
  --log-failed

gh run download "${RUN_ID}" \
  --repo fucknineteen/rax3000m-cloud-build \
  --name build-failure-diagnostics \
  --dir "${WORK_ROOT}/failure" \
  || true
```

Do not edit the configuration blindly. Report:

- failed workflow step;
- first relevant error;
- last 100 relevant log lines;
- whether failure occurred during source checkout, feeds, configuration,
  download, compilation, or artifact collection.

## Final report

Return all of the following:

1. pushed commit SHA;
2. workflow run ID and URL;
3. success or failure;
4. source commit used;
5. final RAX3000M sysupgrade filename;
6. artifact SHA256;
7. confirmation that eMMC images were excluded;
8. confirmation that OpenClash and Nikki are both present;
9. confirmation that both are disabled by default;
10. any old Actions artifacts that could not be deleted.


## Additional final-image checks

```sh
MANIFEST="${WORK_ROOT}/artifact/metadata/rax3000m-nand.manifest"

grep -q '^kmod-mt_wifi ' "${MANIFEST}"
grep -q '^mihomo-meta ' "${MANIFEST}"

! grep -q '^kmod-mt7915e ' "${MANIFEST}"
! grep -q '^kmod-mt7981-firmware ' "${MANIFEST}"
! grep -q '^mt7981-wo-firmware ' "${MANIFEST}"
! grep -q '^mihomo-alpha ' "${MANIFEST}"
```
