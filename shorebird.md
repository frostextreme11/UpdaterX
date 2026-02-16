shorebird login
shorebird init

# 1. Release (First Time or Major Update)
# Default (AAB - for Play Store)
shorebird release android

# For APK (Direct Install/Test)
shorebird release android --artifact=apk

# 2. Patch (OTA Update for Logic/UI Changes)
# This will update the *existing* installed APK/AAB without re-install
shorebird patch android

# 3. Preview/Test
# Check if patch works locally
shorebird preview