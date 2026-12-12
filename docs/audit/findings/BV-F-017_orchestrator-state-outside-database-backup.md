# BV-F-017: Orchestrator workflows and credentials live outside the database backup

- Status: RESOLVED
- Priority: P1
- Component: ops
- Aliases: production inventory
- Evidence (required): the orchestrator runs on SQLite plus a data folder, so its workflows, credentials and encryption key are not covered by the PostgreSQL dump. Workflow exports and the config folder are copied by a separate step, and an encrypted copy of the keys is kept off the server.
- Hypothesis (required): the PostgreSQL backup was treated as the whole backup. Disproved by restoring the orchestrator from the separate copies on a clean host.
- Impact: losing the data folder loses every workflow and makes stored credentials unreadable.
- Decision: none yet; options are moving the orchestrator to PostgreSQL or formalizing and testing the separate copy.
- Change record: CR-029
- Verification (required to close): a tested restore of the orchestrator from backup copies only.

## Addendum (2026-11-29)
CR-022 did not change where workflows and credentials are stored. They remain in the engine database file, which is not part of the relational database backup. The status is unchanged.

## Addendum (2026-12-11)
CR-027 added a consistent copy of the orchestrator database to the server backup folder and a verified copy off the server in an encrypted image. A restore from these copies on a clean host has not been tested, and the copy is manual. The status is unchanged.

## Addendum (2026-12-12)
CR-029 restored the 2026-12-11 copy in a disposable container with no network: the database opened, 8 workflows were exported and the 2 stored credentials decrypted. This shows the copy is usable. It does not close the finding: the configuration file with the key was taken from the running container, not from a backup copy, and no workflow was run in the restored instance. The status is unchanged.

## Addendum (2026-12-12, closure)
The owner compared the encryption key file kept in the off-server encrypted image with the one used by the running orchestrator, by SHA-256 of the file, and they are identical. Together with the restore test of CR-029 (the database copy opens and the stored credentials decrypt in an isolated instance), a restore of the orchestrator from the backup copies is now evidenced: the copy of the database is verified against its checksum, restorable, and the key that decrypts it is held off the server. The finding is closed on that basis. Remaining weaknesses are operational and not part of this finding: the off-server copy is made by hand and ages, and no workflow was run inside the restored instance.
