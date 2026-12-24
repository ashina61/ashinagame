# Deneme APK'sı nasıl yapılır

Deneme (debug) APK'sı Godot 4.7.2 ile, Gradle olmadan çıkarılır:

1. Godot 4.7.2 dışa aktarma şablonlarından yalnız `android_debug.apk`, `android_release.apk`
   ve `version.txt` gerekir: `~/.local/share/godot/export_templates/4.7.2.stable/`.
2. İmzalama için `apksigner` (Ubuntu: `apt-get install apksigner`) ve bir hata ayıklama
   anahtarı (`keytool -genkeypair ... -alias androiddebugkey -storepass android`).
3. Godot editör ayarlarında (`~/.config/godot/editor_settings-4.tres`):
   `export/android/android_sdk_path` (içinde `platform-tools/adb` ve
   `build-tools/<sürüm>/apksigner` olan bir klasör), `java_sdk_path`, `debug_keystore`.
4. `godot --headless --export-debug "Android" build/android/Payitaht.apk`
5. `python3 tools/apk_sikistir.py build/android/Payitaht.apk --keystore <anahtar>`: Godot'un
   sıkıştırmadan koyduğu büyük resimleri sıkıştırır ve yeniden imzalar (238 MB → 172 MB).

Çentikli telefonlarda siyah şerit kalmasın diye dışa aktarmada `screen/edge_to_edge`
açık (Android 15+), oyun açılırken de `main.gd` pencereye "çentik tarafını kullan"
(`layoutInDisplayCutoutMode = SHORT_EDGES`, Android 9+) der. Düğmeler güvenli alanda kalır.

# Google Play paketi (AAB)

Dışa aktarma ayarı: `Google Play` (Gradle, arm64 + armv7, Android 16 / API 36, paket adı `com.payitaht.oyun`).
Deneme APK'sının paket adı başka (`com.payitaht.dikey`), ikisi telefonda yan yana durabilir; kayıtları ayrıdır.

**GitHub'da:** `.github/workflows/magaza.yml` her `dev` birleşmesinde paketi üretir ve imzalar.
Settings, Secrets and variables, Actions altında üç gizli değer ister: `YUKLEME_ANAHTARI`
(anahtar dosyasının base64 hâli), `YUKLEME_ADI`, `YUKLEME_SIFRESI`. Yoksa adım atlanır.

**Elle:** 4.7.2 şablonlarından `android_source.zip` da gerekir; Android SDK'da `platforms;android-36` ve
`build-tools;36.1.0` olmalı. Sonra:

    GODOT=~/godot KEYSTORE=yukleme.keystore KEY_ALIAS=payitaht KEY_PASSWORD=... tools/magaza/aab.sh Payitaht.aab

- Play'e giden her pakette `version/code` bir öncekinden büyük olmalı (`export_presets.cfg`, üç ayarda birden).
- Bu anahtar **yükleme anahtarıdır**: Play App Signing açıkken asıl imzayı Google saklar, yükleme anahtarı
  kaybolursa hesap sahibi Play Console'dan yenisini ister
  (https://support.google.com/googleplay/android-developer/answer/9842756). Anahtar ve şifre depoya **konmaz**.
