# LEDGER · Codex Desktop handoff

This branch carries an encrypted 484-file workspace for the owner. Clone it separately from the working game. The four files under `archive/` belong to one authenticated archive. Keep all four together.

## Restore with Node.js 18 or newer

Save the key file from the private conversation outside the repository. From the folder containing the key, run the following commands.

```sh
git clone --single-branch --depth 1 --branch handoff/desktop https://github.com/aashu035/LEDGER.git LEDGER-Handoff
node LEDGER-Handoff/restore.mjs LEDGER-Desktop.key
```

Extract the resulting `LEDGER-Desktop.zip` to a fresh folder and open `LEDGER-Desktop/START-HERE.md`. The restored workspace contains the game snapshot, town reconstruction, reference documents, evidence and individual file checksums. Use the game branch for active development. Keep decrypted material and the key out of Git.

The restore command verifies AES-256-GCM authentication and the original ZIP SHA-256 before writing. It refuses to overwrite an existing file. Supply a second argument after the key path to choose a different output ZIP. For a future restore, use the script from the pinned commit or verify its hash against the private handoff first.
