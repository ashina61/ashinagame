# Deneme APK'sı nasıl yapılır

Deneme (debug) APK'sı Godot 4.3 ile, Gradle olmadan çıkarılır:

1. Godot 4.3 dışa aktarma şablonlarından yalnız `android_debug.apk`, `android_release.apk`
   ve `version.txt` gerekir: `~/.local/share/godot/export_templates/4.3.stable/`.
2. İmzalama için `apksigner` (Ubuntu: `apt-get install apksigner`) ve bir hata ayıklama
   anahtarı (`keytool -genkeypair ... -alias androiddebugkey -storepass android`).
3. Godot editör ayarlarında (`~/.config/godot/editor_settings-4.3.tres`):
   `export/android/android_sdk_path` (içinde `platform-tools/adb` ve
   `build-tools/<sürüm>/apksigner` olan bir klasör), `java_sdk_path`, `debug_keystore`.
4. `godot --headless --export-debug "Android" build/android/Payitaht.apk`

Play Store için ayrı bir **yayın anahtarı** (release keystore) üretilir ve depoya
**konmaz**; kaybedilirse oyun bir daha güncellenemez. Mağaza için ayrıca AAB
(Gradle derlemesi) gerekir; o adım yayın hazırlığında yapılacak.
