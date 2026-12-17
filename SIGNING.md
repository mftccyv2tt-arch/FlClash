# Android special-edition signing

Published APKs use the fixed `flclash-special-release` key and retain the application ID
`com.follow.clash.dev`. The public certificate is `android/special-signing-certificate.pem`.
Its SHA-256 fingerprint is:

```text
d6e4564a7a4ac9e36494baf63547effa414525167007e9a3e643a309c3529f83
```

The private PKCS12 keystore and its password are stored separately in the repository's
encrypted Actions Secrets, `SPECIAL_ANDROID_KEYSTORE` (base64) and
`SPECIAL_ANDROID_KEYSTORE_PASSWORD`. Both keystore passwords use that same password.
Keep the private backup outside the public repository and release assets. Restore these
same values when migrating the workflow; generating a replacement key breaks updates.

The special Android build and synchronization validation restore the key into ignored,
temporary files and set `FLCLASH_SPECIAL_EDITION=true`. Missing secrets or a certificate
mismatch stop the build. Every APK is verified with `apksigner` before it can be uploaded,
and each release includes `SIGNING_CERTIFICATE_SHA256`. Signing files are removed even
when validation fails. Upstream synchronization stops on source conflicts so Gradle
signing changes cannot silently replace the fork's configuration.

This fork uses a new long-term key starting with the 0.9.6 special edition.
For an installation signed by the previous publisher or a debug key, export your
configuration and confirm the backup is accessible outside the app before uninstalling.
Install the new APK, then import the backup. Subsequent builds signed with this
key can update the app in place.
