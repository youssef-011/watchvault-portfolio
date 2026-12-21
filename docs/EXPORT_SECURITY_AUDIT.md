# Portfolio export security audit

Use this addendum with the earlier private publication audit. The private repository and its audit record were preserved. That audit found absolute Windows temporary paths in `test/final_device_polish_test.dart` and `test/profile_photo_test.dart`. The export uses the ignored relative directory `build/test-captures` in both files.

## Export boundary

- Source was selected by path from the reviewed V2 revision. The export contains no Git objects, original commit metadata, PR records, Actions logs, or private operational documentation.
- Exclusions include academic APKs and the handoff package, signing files and templates, deployment and migration instructions specific to the academic environment, real Firebase identifiers and relay configuration, archived design and marketing media, and the bundled TMDB logo.
- The full app entry point still supports reader-owned services. The default source template has an empty Firebase config example and a closed Worker example. The fixture entry point supplies its own fictional data and uses the existing guest library.
- Published media include the WV13.5 guest Profile capture and archived WV16 fixture media. The Profile capture shows aggregate library counts. The fixture media show original demonstration artwork, fictional titles, and illustrative scores. Real catalog posters, trailer frames, live scores, and personal account details are excluded. Platform icon PNGs come from the Flutter platform scaffold. Font binaries are paired with their OFL files.

## Before publication

1. Approve this exact export and its [SHA-256 manifest](../EXPORT_MANIFEST.sha256). Review attribution, original-source MIT coverage, bundled fonts and platform asset notices.
2. Confirm that the public scope is source and fixture media only. Leave the APK, hosted live demo, relay endpoint and live artwork private until their separate use is cleared. Keep the current academic environment independent.
3. Approve the publisher’s public commit name and email. Use a new local repository with one accurately described initial snapshot commit only after approval. Preserve the private history and Draft PR independently.
4. Approve the destination and visibility explicitly before any push. Recheck the proposed first commit for ignored files, secrets, restricted media and private metadata. Verify the signed-out README only after an authorized publication.
5. Publish a CI badge only after a successful hosted run for the published revision. The original private workflow passed at source revision `46f24ba`. The portfolio export has separate local verification.
