# Proposals

Decision documents for proposed changes. Investigation records and implementation plans live alongside their respective work, not in this index.

| Proposal | Status | Decision summary |
| --- | --- | --- |
| [Realign Bugs site IDs across existing and rebuilt SEAD databases](./REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS.md) | Approved | Correct site IDs across fresh builds, existing databases, and future imports, including the released-payload exception. |
| [Write fixed IDs for tracked tables in all Sqitch changes](./FIXED_IDS_FOR_TRACKED_TABLES/FIXED_IDS_FOR_TRACKED_TABLES.md) | Approved | Write every tracked ID in the change files and remove ID defaults from tracked tables; prove it with a full build and a compare against a baseline export. |
