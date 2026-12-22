#!/usr/bin/env bash
set -euo pipefail

# Idempotently enforce fork-specific customizations after merging upstream:
# 1. Android / iOS package name -> com.mingtianbian.coursehelper
# 2. Remove Chaoxing-only files if re-introduced by upstream
# 3. Verify Rain Classroom pull-to-refresh and R8 obfuscation remain intact

OLD_PKG="com.anerycoft.coursehelper"
NEW_PKG="com.mingtianbian.coursehelper"
TARGET_KOTLIN_DIR="android/app/src/main/kotlin/com/mingtianbian/coursehelper"

# 1. Remove Chaoxing-only MyApplication.kt (Baidu Map init) and move any other old-package Kotlin files
rm -f \
  "android/app/src/main/kotlin/com/anerycoft/course_helper/MyApplication.kt" \
  "android/app/src/main/kotlin/com/anerycoft/coursehelper/MyApplication.kt" \
  "$TARGET_KOTLIN_DIR/MyApplication.kt"

for old_dir in \
  "android/app/src/main/kotlin/com/anerycoft/course_helper" \
  "android/app/src/main/kotlin/com/anerycoft/coursehelper"; do
  if [ -d "$old_dir" ]; then
    mkdir -p "$TARGET_KOTLIN_DIR"
    for f in "$old_dir"/*; do
      [ -e "$f" ] || continue
      base="$(basename "$f")"
      mv -f "$f" "$TARGET_KOTLIN_DIR/$base"
    done
    rm -rf "android/app/src/main/kotlin/com/anerycoft"
  fi
done

# 2. Enforce package name / bundle identifier in Android & iOS project files
replace_in_file() {
  local file="$1"
  if [ -f "$file" ] && grep -q "$OLD_PKG" "$file"; then
    sed -i "s/${OLD_PKG//./\\.}/${NEW_PKG}/g" "$file"
    echo "Updated package name in $file"
  fi
}

replace_in_file "android/app/build.gradle.kts"
replace_in_file "ios/Runner.xcodeproj/project.pbxproj"

if [ -d "$TARGET_KOTLIN_DIR" ]; then
  for kt_file in "$TARGET_KOTLIN_DIR"/*.kt; do
    [ -f "$kt_file" ] || continue
    replace_in_file "$kt_file"
  done
fi

# 3. Sanity-check that no com.anerycoft references leaked back into android/ or ios/
if grep -rn "com\.anerycoft" android/ ios/ >/dev/null 2>&1; then
  echo "ERROR: Found remaining com.anerycoft references:" >&2
  grep -rn "com\.anerycoft" android/ ios/ >&2
  exit 1
fi

# 4. Sanity-check Rain Classroom pull-to-refresh and R8 obfuscation
if ! grep -q "AlwaysScrollableScrollPhysics" lib/pages/courses/list.dart; then
  echo "ERROR: AlwaysScrollableScrollPhysics missing from lib/pages/courses/list.dart" >&2
  exit 1
fi

if ! grep -q "isMinifyEnabled = true" android/app/build.gradle.kts; then
  echo "ERROR: R8 minify is not enabled in android/app/build.gradle.kts" >&2
  exit 1
fi

if ! grep -q "android.enableR8.fullMode=true" android/gradle.properties; then
  echo "ERROR: R8 fullMode is not enabled in android/gradle.properties" >&2
  exit 1
fi

echo "Fork customizations verified successfully."
