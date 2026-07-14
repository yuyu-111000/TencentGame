# 2026 Tencent Game Awards checklist

Last rule check: **2026-07-14**

Official source: <https://gameinstitute.qq.com/awards2026/rule>

## Submission baseline

- [ ] Entry target is confirmed as **Main Area — Free Creative Track**; recheck
      that track's form and special rules before final submission.
- [ ] The registrant is a natural person with full civil capacity, and all
      registration information is complete and accurate.
- [ ] Main creators (planning, engineering, and art) do not exceed 12 people.
- [ ] The work is original, and the team owns complete independent rights or can
      prove a complete rights chain for every included asset.
- [ ] Before **2026-01-01**, the entry had not been commercially operated through
      sale, in-product advertising, or any other revenue-producing function. If
      any commercialization occurred after that date, obtain written clarification
      from the organizer because the published wording is ambiguous.
- [ ] Content and registration materials comply with law and public order and do
      not misuse another person's portrait, reputation, privacy, personal data,
      trade secrets, trademarks, or other rights.
- [ ] The playable demo clearly shows the complete core gameplay loop.
- [ ] The demo contains at least 15 minutes of playable content.
- [ ] A clean review build runs on a fresh Windows x86_64 machine.
- [ ] Game introduction copy is complete.
- [ ] Promotional screenshots and key art are complete.
- [ ] The current registration-form video limit is met: no longer than 2 minutes,
      MP4, at least 1080p, and preferably no larger than 500 MB.
- [ ] An internal presentation covers positioning, core technology, creative
      points, and core gameplay. The current upload field is not clearly marked
      mandatory, so final requirements must follow the selected track's form.
- [ ] All submitted materials describe the same final build.
- [ ] The formal build contains no event branding, Tencent game assets, or other
      Tencent IP unless the team has explicit written permission and accepts the
      rule's special ownership and distribution restrictions.

The general rule page, culture page, and live registration form are not perfectly
consistent about media. The safe production decision is to prepare the demo,
copy, screenshots/KV, compliant video, and presentation, then recheck the chosen
track's live form before submission. Track-specific rules take precedence over
the general rules when they conflict.

## Recommended internal dates

- **2026-07-20:** technical slice boots, saves, and passes tests
- **2026-08-03:** one complete task → puzzle → memory loop is playable
- **2026-08-24:** all intended content is playable from start to ending
- **2026-09-01:** feature freeze; only polish and bug fixes afterward
- **2026-09-08:** release-candidate build and external playtest
- **2026-09-12:** all submission media and text complete
- **2026-09-14:** submit with a full-day buffer
- **Official deadline: 2026-09-15 23:59 (China time)**

## Every review build

- [ ] Export into a new, empty `builds/` subdirectory.
- [ ] Launch without the Godot editor installed.
- [ ] Test keyboard controls at minimum.
- [ ] Complete a new-game playthrough.
- [ ] Load a save made by the same build.
- [ ] Confirm there are no debug overlays or developer-only shortcuts.
- [ ] Scan logs for script, resource, and audio errors.
- [ ] Record build version, commit, tester, and known issues.
