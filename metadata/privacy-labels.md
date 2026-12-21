# Plot Twist — App Privacy (Nutrition Label) Answers

For the App Store Connect "App Privacy" questionnaire. The accurate
declaration is **Data Not Collected**.

## Why "Data Not Collected" is correct
- **No analytics SDKs.** The app and both extensions ship zero
  third-party SDKs.
- **No accounts.** There is no signup, login, or user identifier.
- **No ads, no tracking.** Nothing leaves the device for advertising or
  analytics purposes.
- **No servers at all.** Plot Twist operates no backend. Saved URLs,
  titles, and screenshots are stored only in the on-device App Group
  container (`Library/index.json` + `Library/Images/`).
- **No iCloud sync in v1.** There is no cloud copy of the library, ours
  or Apple's.
- **The Safari extension reads only on Save.** It reads the current
  page's address, title, and preview image when the user taps Save, and
  writes straight into the on-device library. No browsing history is
  collected or transmitted.
- **Purchases via Apple.** Payment is processed entirely by the App
  Store; the developer receives no payment details.
- **Crash reports** (if the user opts into sharing with developers) go to
  Apple first; declaring Data Not Collected remains standard for apps
  with no first-party collection.

## Questionnaire walkthrough
1. "Do you or your third-party partners collect data from this app?" → **No**
2. Result: the store page shows **"Data Not Collected"** — a genuine
   advantage over bookmark/read-later rivals that sync through accounts.

## Keep it true
If a future version adds iCloud sync, analytics, crash-reporting SDKs,
or any account system, this label must be revisited before that version
ships. (iCloud sync is a v2 candidate — see `../SPEC.md`.)
