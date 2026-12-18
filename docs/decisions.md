# Engineering decisions

| Date | Decision | Effect |
|---|---|---|
| 2026-12-18 | No sound library and no audio assets. The app teaches the level and the technique, and points at sounds the phone already has. | Guide sections only; no bundled audio. |
| 2026-12-18 | Loudness and distress are two separate log fields, because a loud quiet day and a quiet distressing day need different answers. | Two scale fields plus sleep and sound used. |
| 2026-12-18 | The four urgent patterns are a red-flag screen, not a footnote, because they change the referral pathway. | Red flags plus the first section. |
| 2026-12-18 | No cure claim anywhere, and unregulated devices and supplements are named as such. | Wording in the appointments section and disclaimer. |
| 2026-12-18 | Arabic and English, RTL, Latin digits. | Strings in data/app_spec.dart. |
