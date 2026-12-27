#!/bin/sh
# Runs in Release builds only. Lists everything that must be replaced before the App Store, as Xcode warnings.
plist="$SRCROOT/Config/Info.plist"
policy="$SRCROOT/Resources/PrivacyPolicy.html"

note() { echo "warning: NOT READY FOR THE APP STORE: $1 See \"Go live\" in README.md."; }

if grep -q 'ca-app-pub-3940256099942544' "$plist"; then note "Config/Info.plist still has Google's test ad IDs."; fi
if grep -q '<string>com\.example\.' "$plist"; then note "Config/Info.plist still has placeholder product IDs."; fi
case "$PRODUCT_BUNDLE_IDENTIFIER" in
  com.example.*) note "The bundle identifier is still a placeholder." ;;
esac
if ! grep -A 1 '<key>PrivacyPolicyURL</key>' "$plist" | grep -q 'https://'; then note "Config/Info.plist has no PrivacyPolicyURL."; fi
if grep -q '\[YOUR' "$policy"; then note "Resources/PrivacyPolicy.html still has [YOUR ...] placeholders."; fi
exit 0
