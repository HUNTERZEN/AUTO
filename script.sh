#!/bin/bash
set -o pipefail

# ================= TIMEZONE =================
echo "🕒 Switching system timezone to Asia/Kolkata (IST)"
sudo rm -f /etc/localtime
sudo ln -s /usr/share/zoneinfo/Asia/Kolkata /etc/localtime
echo "🕒 Current system time: $(date)"

# ================= ROM INFO =================
ROM_NAME="The Clover Project"
DEVICE="spartan"
BUILD_TYPE="user"
ANDROID_VERSION="v16 QPR2"
SECURITY_PATCH="March ASB 2026"
ROM_VERSION="v3.8"
MAINTAINER="NITROX"

OUT_DIR="out/target/product/${DEVICE}"
START_TIME=$(date +%s)

# ================= FAIL =================
on_fail() {
    echo "❎ ${ROM_NAME} build failed!"
    echo "📱 Codename: ${DEVICE}"
    echo "🔧 Step: Build"
    [ -f out/error.log ] && echo "📄 Error log: out/error.log"
    exit 1
}

# ================= BUILD START =================
echo "✨ Starting ${ROM_NAME} build"
echo "📱 Codename     : ${DEVICE}"
echo "🧪 Build Type   : ${BUILD_TYPE}"
echo "⚙️  Version      : ${ROM_VERSION}"
echo "⚓️  Android      : ${ANDROID_VERSION}"
echo "🛡  Patch        : ${SECURITY_PATCH}"
echo "👤 Maintainer   : ${MAINTAINER}"
echo "🌏 $(date +"%d %b %Y %I:%M %p IST")"

# ================= BUILD =================
echo ">>>> [STEP] Remove old device/vendor/kernel repos"
rm -rf device/realme
rm -rf vendor/realme
rm -rf kernel/realme
rm -rf hardware/oplus
rm -rf hardware/dolby
rm -rf vendor/oplus
rm -rf vendor/clover-priv*

echo ">>>> [STEP] Repo Init"
repo init -u https://github.com/The-Clover-Project/manifest.git -b 16-qpr2 --git-lfs --depth=1

echo ">>>> [STEP] Local Manifests"
git clone https://github.com/provasish/manifest.git .repo/local_manifests

echo ">>>> [STEP] Repo Sync"
if [ -f /opt/crave/resync.sh ]; then
    /opt/crave/resync.sh
else
    repo sync -c --force-sync --no-tags --no-clone-bundle -j$(nproc --all)
fi

echo ">>>> [STEP] Export info & Build"
. build/envsetup.sh
export TZ=Asia/Kolkata
export BUILD_USERNAME=NITROX
export BUILD_HOSTNAME=HUNTERZEN
lunch clover_spartan-bp4a-user
mka installclean
mka clover -j$(nproc --all) 2>&1 | tee build.log
[ "${PIPESTATUS[0]}" -ne 0 ] && on_fail

# ================= SUCCESS =================
END_TIME=$(date +%s)
DUR=$((END_TIME - START_TIME))

ROM_ZIP=$(ls -1 ${OUT_DIR}/*.zip 2>/dev/null | sort | tail -n 1)

if [ -n "$ROM_ZIP" ]; then
    BUILD_ID=$(basename "$ROM_ZIP" .zip)
    ROM_SIZE=$(du -h "$ROM_ZIP" | awk '{print $1}')
else
    BUILD_ID="UNKNOWN"
    ROM_SIZE="Unknown"
fi

echo ""
echo "🌠 Build finished!"
echo "📱 Codename   : ${DEVICE}"
echo "🧩 Build Type : ${BUILD_TYPE}"
echo "🆔 Build ID   : ${BUILD_ID}"
echo "📦 Size       : ${ROM_SIZE}"
echo "👤 Maintainer : ${MAINTAINER}"
echo "⏳ Compilation took $((DUR/3600))h $(((DUR%3600)/60))min"
echo ""

# ================= OUTPUT SUMMARY =================
echo ">>>> [STEP] Build Artifacts Summary"

for ZIP in ${OUT_DIR}/Clover*.zip; do
    [ -f "$ZIP" ] && echo "📄 ROM ZIP     : $ZIP"
done

for IMG in boot.img recovery.img; do
    FILE="${OUT_DIR}/${IMG}"
    [ -f "$FILE" ] && echo "🧩 Image       : $FILE"
done

for OTA_JSON in ${OUT_DIR}/*.json; do
    [ -f "$OTA_JSON" ] && echo "📑 OTA JSON    : $OTA_JSON"
done

echo ""
echo "✅ All done. Artifacts are in: ${OUT_DIR}"