#!/usr/bin/env bash
set -euo pipefail

RES="android/app/src/main/res"
mkdir -p "$RES/drawable" "$RES/mipmap-anydpi-v26" "$RES/values"

cat > "$RES/drawable/ic_launcher_foreground.xml" <<'XML'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#2E7D32"
        android:pathData="M52,59 C33,60 22,49 22,31 C41,30 53,40 52,59 Z" />
    <path
        android:fillColor="#43A047"
        android:pathData="M56,47 C56,28 68,17 87,17 C88,36 76,48 56,47 Z" />
    <path
        android:fillColor="#66BB6A"
        android:pathData="M54,72 C38,76 29,69 27,55 C43,52 53,60 54,72 Z" />
    <path
        android:fillColor="#1B5E20"
        android:pathData="M51,82 C51,68 52,54 55,39 C56,34 58,30 61,26 L65,29 C60,38 57,49 56,61 C55,69 55,76 56,82 Z" />
    <path
        android:fillColor="#81C784"
        android:pathData="M58,58 C63,47 73,43 84,46 C80,58 70,64 58,62 Z" />
</vector>
XML

cat > "$RES/drawable/ic_launcher_background.xml" <<'XML'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:fillColor="#E8F5E9" android:pathData="M0,0h108v108h-108z" />
</vector>
XML

cat > "$RES/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
XML

cat > "$RES/mipmap-anydpi-v26/ic_launcher_round.xml" <<'XML'
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
XML

echo "Configured Meu Jardim AI plant launcher icon."
