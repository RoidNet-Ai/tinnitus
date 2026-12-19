# tinnitus

Tinnitus management plan: sound enrichment, attention retraining, sleep, trigger log and the hearing checks that matter, in English and Arabic.

- Package: `com.roidnet.tinnitus`
- Name: Tinnitus: Sound & Sleep Plan / طنين الأذن: خطة الصوت والنوم
- Content: 64 guide entries in English and Arabic, 11 sections, 8 programme weeks, 7 log fields.
- Languages: English and Arabic, full RTL, Latin digits.
- Storage: on device only (shared_preferences). No account, no network calls, no analytics, no ads.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

`test/owner_rules_guard_test.dart` is the fleet guard. `test/content_test.dart` fails when a section or entry is thin, when Arabic is missing, or when the sources and disclaimer are not there.

## Sources

- NICE NG155: Tinnitus, assessment and management: https://www.nice.org.uk/guidance/ng155
- NHS: Tinnitus: https://www.nhs.uk/conditions/tinnitus/
- NHS: Insomnia: https://www.nhs.uk/conditions/insomnia/
- NHS: Hearing loss: https://www.nhs.uk/conditions/hearing-loss/

## Status

Built, analysed and tested locally. Not uploaded to Google Play or the App Store, not signed with his keys, not published. Store copy is in `docs/store-copy.md`.
