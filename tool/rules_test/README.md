# Firestore rules tests

Checks `firestore.rules` against the Firebase emulator (needs Java and Node).

```bash
cd tool/rules_test
npm install
# terminal 1 (from the project root, where firebase.json lives):
firebase emulators:start --only firestore --project demo-test
# terminal 2:
npm test
```

The emulator listens on its default port, 8080, so `firebase.json` does not need to change.
