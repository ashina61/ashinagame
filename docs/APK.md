# Deneme APK'sı nasıl yapılır

Deneme (debug) APK'sı Godot 4.5.1 ile, Gradle olmadan çıkarılır:

1. Godot 4.5.1 dışa aktarma şablonlarından yalnız `android_debug.apk`, `android_release.apk`
   ve `version.txt` gerekir: `~/.local/share/godot/export_templates/4.5.1.stable/`.
2. İmzalama için `apksigner` (Ubuntu: `apt-get install apksigner`) ve bir hata ayıklama
   anahtarı (`keytool -genkeypair ... -alias androiddebugkey -storepass android`).
3. Godot editör ayarlarında (`~/.config/godot/editor_settings-4.tres`):
   `export/android/android_sdk_path` (içinde `platform-tools/adb` ve
   `build-tools/<sürüm>/apksigner` olan bir klasör), `java_sdk_path`, `debug_keystore`.
4. `godot --headless --export-debug "Android" build/android/Payitaht.apk`

Çentikli telefonlarda siyah şerit kalmasın diye dışa aktarmada `screen/edge_to_edge`
açık (Android 15+), oyun açılırken de `main.gd` pencereye "çentik tarafını kullan"
(`layoutInDisplayCutoutMode = SHORT_EDGES`, Android 9+) der. Düğmeler güvenli alanda kalır.

Play Store için ayrı bir **yayın anahtarı** (release keystore) üretilir ve depoya
**konmaz**; kaybedilirse oyun bir daha güncellenemez. Mağaza için ayrıca AAB
(Gradle derlemesi) gerekir; o adım yayın hazırlığında yapılacak.
