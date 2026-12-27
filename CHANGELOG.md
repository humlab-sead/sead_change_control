# 📦 Changelog 
[![conventional commits](https://img.shields.io/badge/conventional%20commits-1.0.0-yellow.svg)](https://conventionalcommits.org)
[![semantic versioning](https://img.shields.io/badge/semantic%20versioning-2.0.0-green.svg)](https://semver.org)
> All notable changes to this project will be documented in this file


## [1.27.0](https://github.com/humlab-sead/sead_change_control/compare/v1.26.1...v1.27.0) (2026-12-27)

### 🍕 Features

* **sead_model:** drop the ID and UUID defaults of the tracked tables ([df8ea1f](https://github.com/humlab-sead/sead_change_control/commit/df8ea1f5180daaada9393281c0164ffbd3e73683)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526)
* **sead_model:** set tracked IDs and UUIDs to those of state S ([dcbe4a1](https://github.com/humlab-sead/sead_change_control/commit/dcbe4a17963af4d934605ae48ac5a6e1fbdbd41b)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526) [#527](https://github.com/humlab-sead/sead_change_control/issues/527)

### 🐛 Bug Fixes

* **sead_model:** lock tables before checking tracked rows ([9416039](https://github.com/humlab-sead/sead_change_control/commit/9416039e24cc8efc12e397bc8f6254d519a4bd6e)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526)
* **bin:** restore change request headers ([a6de42d](https://github.com/humlab-sead/sead_change_control/commit/a6de42d27c9163b012e58e8e762eefdf8057e516))
* **archaeobotany,bugs:** write literal dataset submission IDs ([ef39e02](https://github.com/humlab-sead/sead_change_control/commit/ef39e02d68b8d8a74b0d7c3cd914377ab0230378))

### ⏩ Reverts

* **sead_model:** remove the table locks added after the rehearsal ([378a477](https://github.com/humlab-sead/sead_change_control/commit/378a4776038a26df4312d324ece81e46acef6e9b)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526)

### 📝 Documentation

* add rules for tracked rows after state S ([0dfe946](https://github.com/humlab-sead/sead_change_control/commit/0dfe94620693dd2733cf28dcca792c19c32709df)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526)
* **release:** add the [@2027](https://github.com/2027).01 release notes ([0774996](https://github.com/humlab-sead/sead_change_control/commit/07749960c3cd65291715b85f57d35fe9b34c9cb7)), closes [#526](https://github.com/humlab-sead/sead_change_control/issues/526)

## [1.26.1](https://github.com/humlab-sead/sead_change_control/compare/v1.26.0...v1.26.1) (2026-12-19)

### 🐛 Bug Fixes

* **bin:** make deploy-staging snapshots restorable under another name ([8a99ef6](https://github.com/humlab-sead/sead_change_control/commit/8a99ef6a1fef4452957a86cc6576248361bdd6bb))
* **bin:** recognise the default starting point's line endings in deploy-staging ([75b064e](https://github.com/humlab-sead/sead_change_control/commit/75b064ed70367b708e066b247bc1935d5a76165c))

### 📝 Documentation

* **proposals:** propose tools for manual SIMS identity allocation ([93310bd](https://github.com/humlab-sead/sead_change_control/commit/93310bde65191ed6c7f4a51a7e8da44be316ff50))

## [1.26.0](https://github.com/humlab-sead/sead_change_control/compare/v1.25.0...v1.26.0) (2026-12-19)

### 🍕 Features

* **sead_model:** add tracked entity tables and UUID columns ([35ae4c8](https://github.com/humlab-sead/sead_change_control/commit/35ae4c87f80177390c53dc7ff50dbd26376c61dd)), closes [#512](https://github.com/humlab-sead/sead_change_control/issues/512)

### 🐛 Bug Fixes

* **sead_model:** match the tracked entity tables to issue 511 ([e0bd48e](https://github.com/humlab-sead/sead_change_control/commit/e0bd48e648540fa2d7f7d9b350a3244b59d074f6)), closes [#511](https://github.com/humlab-sead/sead_change_control/issues/511)

### 📝 Documentation

* **release:** add the [@2026](https://github.com/2026).12 release notes ([4ba841c](https://github.com/humlab-sead/sead_change_control/commit/4ba841cd9a90e78ee3592040d6778cb4d0a640a7))

## [1.25.0](https://github.com/humlab-sead/sead_change_control/compare/v1.24.0...v1.25.0) (2026-12-18)

### 🍕 Features

* **create-docs:** load excludes.txt next to the catalog by default ([021382b](https://github.com/humlab-sead/sead_change_control/commit/021382b22116c8192c091dd2079e487f270be4ff))

### 🐛 Bug Fixes

* **sead_model:** describe data_provider_code as required ([dc1f4ac](https://github.com/humlab-sead/sead_change_control/commit/dc1f4ac71a23135cc384a3a23ab18011fc10e3ef)), closes [#485](https://github.com/humlab-sead/sead_change_control/issues/485)
* **sead_model:** migrate historical submissions on a new build ([e81589a](https://github.com/humlab-sead/sead_change_control/commit/e81589a4bcafaf0af49f31a4b4e3255505a942c5)), closes [#502](https://github.com/humlab-sead/sead_change_control/issues/502)
* **sead_model:** seed afl_sth as provider 11 and add swedigarch ([dd0420d](https://github.com/humlab-sead/sead_change_control/commit/dd0420d8d08a170dc650783045103e336436a19d))

### 📝 Documentation

* note caveats of the submission migration fix ([df68746](https://github.com/humlab-sead/sead_change_control/commit/df687468bb84102bd99bc95d0e2f3bab556554ac))

## [1.24.0](https://github.com/humlab-sead/sead_change_control/compare/v1.23.0...v1.24.0) (2026-12-17)

### 🍕 Features

* **bin:** add backup-database for full database backup and restore ([c9c422e](https://github.com/humlab-sead/sead_change_control/commit/c9c422e27b32785e6b9c23491bd0dff8203fa59c))
* add comments to site type tables and columns for improved documentation ([c7ad686](https://github.com/humlab-sead/sead_change_control/commit/c7ad68678c92fe2a0ceb305f63f0df2e27f6c707))
* **sql:** add data provider code validation to fn_migrate_submission ([fd2f90c](https://github.com/humlab-sead/sead_change_control/commit/fd2f90c801fffd5a7245654c0205ec65a60feeed))
* add detailed comments to submission-related tables and columns for enhanced documentation ([ba4c968](https://github.com/humlab-sead/sead_change_control/commit/ba4c96836dbdb9b281b7ccc884e53856be9a6abe))
* **sqitch:** add disabled post-deploy hook for Lund Living Trees dendro submission ([bf01d0a](https://github.com/humlab-sead/sead_change_control/commit/bf01d0ab61d7c0df75f6dcb64877c600ad876d67))
* **bugs:** add draft site ID realignment change ([84a07d4](https://github.com/humlab-sead/sead_change_control/commit/84a07d420d69353ca7a54e8c627ce45f3e2865b4)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* add excludes.txt file to define resource exclusions for schema generation ([2bf6a95](https://github.com/humlab-sead/sead_change_control/commit/2bf6a95d45c2c186f8b5c2430af9a5bbe319653f))
* add instruction to update proposals index upon creation of a new proposal ([0c414ec](https://github.com/humlab-sead/sead_change_control/commit/0c414eccc8738683a2d28992a5362ffb2e9bda92))
* add investigation brief for historical SEAD site identity mismatches ([fb47c3b](https://github.com/humlab-sead/sead_change_control/commit/fb47c3bf93baa52dc98c7bbf50cf5f83ad63c219))
* add investigation findings on historical SEAD site identity mismatches ([13672bd](https://github.com/humlab-sead/sead_change_control/commit/13672bdd6d8361f46986ef503d9906a3aab5aa81))
* add investigation skills and templates for evidence-driven issue analysis ([a52eb45](https://github.com/humlab-sead/sead_change_control/commit/a52eb45d6a9b1f41e51b440c963c9146277caafa))
* add new tables and columns for abundance properties and data providers to enhance schema ([8c973ab](https://github.com/humlab-sead/sead_change_control/commit/8c973abdd0b6aa787511c564dfdb7a5b9424fe96))
* **workflow:** add PR workflow scripts and update docs for change and promotion flows ([fdb1d87](https://github.com/humlab-sead/sead_change_control/commit/fdb1d87fe6799dc87abb16a864a1d023b57c176c))
* add publish-docs script for deploying SchemaSpy site to GitHub Pages ([6d39c70](https://github.com/humlab-sead/sead_change_control/commit/6d39c704d90d6aacf44813d884441e095691b62b))
* add README for create-docs directory with workflow and script references ([2945780](https://github.com/humlab-sead/sead_change_control/commit/2945780928c8b8a781f15e3ddbe1455d4f897a9d))
* add realignment plan for 2023 Bugs site IDs to match 2019 assignments ([fca346c](https://github.com/humlab-sead/sead_change_control/commit/fca346c6f4bcab2ffc7e3fb0d2f2922dad088a31))
* add script to create and populate SEAD staging databases ([17c07ac](https://github.com/humlab-sead/sead_change_control/commit/17c07ac447cf19ee7e257d79f4ff00225a99ccef))
* **sql:** add select_to_insert utility function to generate INSERT statements from SELECT queries ([4f065f5](https://github.com/humlab-sead/sead_change_control/commit/4f065f54ec1c2b8ff40e2ec382233aec525a7818))
* **bin:** add shift_primary_key utility for renumbering TSV primary and foreign keys ([c431787](https://github.com/humlab-sead/sead_change_control/commit/c43178764fa718569e4259b7611d71eee32d55f7))
* add site identity mismatch investigation data directory to .gitignore ([a342074](https://github.com/humlab-sead/sead_change_control/commit/a3420749cbeed3a87b527a87dcb383f5ce8d60ac))
* add SQL checks for site ID block occupancy and integrity ([8fb063d](https://github.com/humlab-sead/sead_change_control/commit/8fb063d38b9064143771fcf93864d6acb4d7120c))
* add summary of SEAD site number changes between data imports ([dbc6b54](https://github.com/humlab-sead/sead_change_control/commit/dbc6b54436c3984572770e6d6e84c11b25c21096))
* add support for syncing table and column comments in deploy-staging script ([0b556cc](https://github.com/humlab-sead/sead_change_control/commit/0b556ccdeab64d9d8c8776d95b247a67e259efc0))
* **subsystem:** add the authority schema, fix sead_utility functions ([5fffde8](https://github.com/humlab-sead/sead_change_control/commit/5fffde877905a1883fca8208aaccd60f6490973f)), closes [#482](https://github.com/humlab-sead/sead_change_control/issues/482)
* add writing style instructions for documentation and code comments ([ddc2aad](https://github.com/humlab-sead/sead_change_control/commit/ddc2aad722912db002711823ea783c1bbbf08573))
* added load of national heritage board site register ([dc197f1](https://github.com/humlab-sead/sead_change_control/commit/dc197f1057dc464b2f02a7eebcb31578f48ec152))
* **bugs:** check the trace ledger before a full import and record link impact ([59dd335](https://github.com/humlab-sead/sead_change_control/commit/59dd3352d3216a70a15b04d0efb90d57f64f63a1))
* enhance create-dbs script for site-ID realignment with improved error handling and database validation ([ac954b1](https://github.com/humlab-sead/sead_change_control/commit/ac954b13d955b45f95dcbd2497b0091e52b84b47))
* enhance property tables with new structure and comments for clarity ([9559cce](https://github.com/humlab-sead/sead_change_control/commit/9559cce148c6ba7e00925d82b6ec3a976898b120))
* implement comments catalog management script and add unit tests for functionality ([36e36d2](https://github.com/humlab-sead/sead_change_control/commit/36e36d20119a995b74b792eb9ee6f4b091f97487))
* **bin:** let backup-database leave out schemas with --exclude-schema ([c984d47](https://github.com/humlab-sead/sead_change_control/commit/c984d47fd01803c2dff602cc49cf38d779d74a93))
* refactor generate-docs script for improved argument handling and documentation generation ([c8f07c5](https://github.com/humlab-sead/sead_change_control/commit/c8f07c5687da1feba993c412550ebeedf6cb3b7b))
* rewrite 2023 Bugs import payloads with realigned site IDs (Track A, Phase 2) ([305b468](https://github.com/humlab-sead/sead_change_control/commit/305b46884865694d890dc993b7eb5757c3e96283))
* simplify csv-to-sql script by delegating SQL comment generation to comments_catalog.py ([808fdfc](https://github.com/humlab-sead/sead_change_control/commit/808fdfc59137954e2d8a30058635f2280c1e53e2))
* update realignment plan with SQL validation checks and create-dbs script for staging database setup ([9080fcf](https://github.com/humlab-sead/sead_change_control/commit/9080fcfb939adb73aae8f575876ccb8ab0607c73))

### 🐛 Bug Fixes

* **sql:** assign explicit sequential analysis_value_id in dendro migration to avoid collisions ([1b7e177](https://github.com/humlab-sead/sead_change_control/commit/1b7e177ea5ced361a81275945f8cbaff1c9c5068))
* **sql:** enforce not null constraint on data_provider_code in tbl_data_providers ([5f9485a](https://github.com/humlab-sead/sead_change_control/commit/5f9485a703c8b9dc5ccbcda9ef95345b220bf518))
* **bugs:** find Track B sites through the ledger and filter on TSite ([0c332d3](https://github.com/humlab-sead/sead_change_control/commit/0c332d370af3ad1d201a66e4522c21a9955cbd7b)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bin:** fix mv-cr plan handling and add a script index ([1b1d5ba](https://github.com/humlab-sead/sead_change_control/commit/1b1d5ba54743ded32939835fb0bfe2796223e685))
* **makefile:** fix verify folder, default host and argument checks; update status examples ([e49c704](https://github.com/humlab-sead/sead_change_control/commit/e49c704585ec98fdb08cd16f5c52d440a300b737))
* implemented phase 1 ([799ad5c](https://github.com/humlab-sead/sead_change_control/commit/799ad5c6447e850f3d3786a89581cffc51fe566a))
* improve error handling and output for sqitch deploy in deploy_to_tag function ([51e492a](https://github.com/humlab-sead/sead_change_control/commit/51e492a955e12efbe2b8bd5135e9edcda25b9a32))
* **bugs:** keep foreign keys unchanged on a failed deploy and check is_called ([b1feddf](https://github.com/humlab-sead/sead_change_control/commit/b1feddfe6f1e58858230fd65a159a46ed466c39e)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **dendrochronology:** move [@2026](https://github.com/2026).10 after the Lund living trees commit ([03088cd](https://github.com/humlab-sead/sead_change_control/commit/03088cd5c75255a5289c657cafbfca48ad06133f))
* **utility:** patch the sead_utility entity name functions ([bb7a288](https://github.com/humlab-sead/sead_change_control/commit/bb7a288f2be40ccd4f17678cb865272274538c0c))
* **sead_model:** remove ID defaults from tracked tables (phase 3) ([acc9182](https://github.com/humlab-sead/sead_change_control/commit/acc91821f7aa10b6aa5f6151d280bd707c761f9a)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* remove leading slash from tmp entry in .gitignore ([a2f1eb4](https://github.com/humlab-sead/sead_change_control/commit/a2f1eb4e6063f546f5cf49bb53110e31d67c97bd))
* reorder columns in tbl_property_types for consistency ([9207f81](https://github.com/humlab-sead/sead_change_control/commit/9207f8133b9fe5e7734bb98df5553ef46189bfad))
* **sqitch:** reorder dendrochronology plan deployments and clean up tag spacing ([f901f3e](https://github.com/humlab-sead/sead_change_control/commit/f901f3e95541cd41acda633ce3c9cc606a5fd9fb))
* **dendro:** shift analysis_value_id start offset to 2310 to avoid collisions with existing values ([fbe28b5](https://github.com/humlab-sead/sead_change_control/commit/fbe28b5d75f18d2fbef61de3359ee73db64732b2))
* **bugs:** stop the 2023.12 deploy hooks from re-compressing the archives ([efca13c](https://github.com/humlab-sead/sead_change_control/commit/efca13c7806f95f6930650e79d3837b1b8159115))
* **adna:** update analysis_value data in ADNA pilot submission, shifted ids ([3e8178d](https://github.com/humlab-sead/sead_change_control/commit/3e8178d64dcb863ed83cd16a63077687e8136295))
* **bugs:** write fixed IDs in inserts into tracked tables (phase 2) ([e2d8c59](https://github.com/humlab-sead/sead_change_control/commit/e2d8c5996031c3e6a2688f6b0f738edede388e1b)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)

### 📝 Documentation

* **bugs:** add a short summary of what the site ID realignment changed ([42d1a05](https://github.com/humlab-sead/sead_change_control/commit/42d1a05efb287fed50d8dba87380afb13359041d))
* **proposals:** add fixed IDs phase 1 manifest and export script ([6cad8d5](https://github.com/humlab-sead/sead_change_control/commit/6cad8d5355e4b64873a58d2ff03baaa0b36d3284)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **proposals:** add fixed IDs phase 2 task plan ([b4eb35c](https://github.com/humlab-sead/sead_change_control/commit/b4eb35cc8ae255a85a3fbd7123cbbe6b257f402d))
* **agents:** add investigation rules and clarify agent instructions ([ce18137](https://github.com/humlab-sead/sead_change_control/commit/ce18137b7eeabdb3556c593ff94f87a5454b0b32))
* **bugs:** add Phase 6 task plan for the site ID realignment ([c1cbbca](https://github.com/humlab-sead/sead_change_control/commit/c1cbbca237b79ee01befb4971ea8317f585f24f9))
* **proposals:** add the Phase 4 task plan for fixed IDs ([f9bdbf6](https://github.com/humlab-sead/sead_change_control/commit/f9bdbf643f3fec49534e8ee07c2a9a81ddfbaf6e)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** add the Phase 5 task plan for staging and sign-off ([4270359](https://github.com/humlab-sead/sead_change_control/commit/4270359ee64d1c3c608b4cd1fdd059e18a26665d))
* **proposals:** approve fixed IDs proposal, add phase and Phase 1 task plans ([22d8c1d](https://github.com/humlab-sead/sead_change_control/commit/22d8c1d03f741bc014cbff5720c2d0630c17a8e5)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** approve site ID realignment and phase plan ([6a845f3](https://github.com/humlab-sead/sead_change_control/commit/6a845f38db0ae175b37bdbda2104eaff9e3f84df))
* **bugs:** archive historical investigation summaries ([307de13](https://github.com/humlab-sead/sead_change_control/commit/307de13b46ebc90724575bcfe123d211d7a22f63))
* **bugs:** close the Phase 3 task plan ([5962a9d](https://github.com/humlab-sead/sead_change_control/commit/5962a9d6523bc26ce2259e1ddb674141cbc7fb79)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** close the Phase 4 task plan after the merge to dev ([02bbcc8](https://github.com/humlab-sead/sead_change_control/commit/02bbcc8fd3b65dc3a0eca7e1490da9f13af31029)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** complete phase 1 task plan for site ID realignment ([0c13158](https://github.com/humlab-sead/sead_change_control/commit/0c13158d09b4fa0bb3a2f9da98e833ab93b5b0a9)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **makefile:** describe the argument-driven recipes in help and OPERATIONS.md ([44c43b4](https://github.com/humlab-sead/sead_change_control/commit/44c43b4cb5ab01f4f2329a23a6a80f05e0d5afc5))
* **facet:** drop the link to deleted issue 423 from the dataset methods CR header ([f9b0576](https://github.com/humlab-sead/sead_change_control/commit/f9b05766cd2b6c93608256f69350828c63c0e1f5))
* **bugs:** link investigation status to realignment work ([af2ac73](https://github.com/humlab-sead/sead_change_control/commit/af2ac73bc7e33af46b3182de38d065a8ab044192))
* **bugs:** mark investigation plan as historical ([2773694](https://github.com/humlab-sead/sead_change_control/commit/27736945dd39d0ba53bed5b1cf4e8af53fba7d6a))
* **proposals:** mark Phase 2 of fixed IDs as done in the phase plan ([59fdc63](https://github.com/humlab-sead/sead_change_control/commit/59fdc630ae22bf1e9ca12c7bf4c37f77e32199f0)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** mark Phase 6 complete after the issue updates ([9a0353e](https://github.com/humlab-sead/sead_change_control/commit/9a0353e0c6274305ea385df886775d9bf0861eeb))
* **bugs:** mark site ID realignment phase plan as approved ([e40e3c2](https://github.com/humlab-sead/sead_change_control/commit/e40e3c21f4491a8a885275a9cdb53862bec5e0e2))
* **bugs:** note the corrected 2023 payload in the wrapper and release notes ([66b5a2f](https://github.com/humlab-sead/sead_change_control/commit/66b5a2fec81ee113fb6b13e6fe639ca413cb48f5)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** plan phase 3 and 4 validation ([aa69c6e](https://github.com/humlab-sead/sead_change_control/commit/aa69c6e6050e8af0c6239b5fa59ef41f4758409d))
* **proposals:** propose fixed IDs for tracked tables ([811cae2](https://github.com/humlab-sead/sead_change_control/commit/811cae267a20e42b43a72b6d421ec3954f6747d8)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** record decision to synchronize the site sequence on revert ([9770eb1](https://github.com/humlab-sead/sead_change_control/commit/9770eb16e7e56f7d9951f3b6c068073ab201cf46)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** record phase 0 baseline acceptance ([91deda3](https://github.com/humlab-sead/sead_change_control/commit/91deda365ec996185a171abb10ce5afb4d6c64d7))
* **bugs:** record phase 1 mapping and relocate crosswalk ([2d9a5d7](https://github.com/humlab-sead/sead_change_control/commit/2d9a5d7a58cf0aa9afa46dc91704191c02ba01cb))
* **bugs:** record phase 2 payload checks ([a9c6a7f](https://github.com/humlab-sead/sead_change_control/commit/a9c6a7fef5715963d1270596c70f5348e3fb3d65))
* **bugs:** record Phase 3 Track B and Track C validation ([ce3c89d](https://github.com/humlab-sead/sead_change_control/commit/ce3c89d31eb584c7fca387e039086c6ae376f61c)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** record Phase 4 Track B and final-artifact checks ([71dcbdf](https://github.com/humlab-sead/sead_change_control/commit/71dcbdf0dbedd0098905ab6ad5d2f5011d6708a2)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **bugs:** record the [#460](https://github.com/humlab-sead/sead_change_control/issues/460) and [#162](https://github.com/humlab-sead/sead_change_control/issues/162) updates in the Phase 4 task plan ([afddb6c](https://github.com/humlab-sead/sead_change_control/commit/afddb6c3ab3314e6dc6d1414a1c7d67eaf3c8742))
* **proposals:** record the [#486](https://github.com/humlab-sead/sead_change_control/issues/486) comment and finish the Phase 4 task plan ([ceb7e8c](https://github.com/humlab-sead/sead_change_control/commit/ceb7e8cc2cbea2f744a7bfacff2c48bb3997fb6c))
* **bugs:** record the approved exception in the release note ([cb5777a](https://github.com/humlab-sead/sead_change_control/commit/cb5777af48a03c44a9924a427754497bd8c5e9e4)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **proposals:** record the Phase 1 baseline for fixed IDs in tracked tables ([96ede5d](https://github.com/humlab-sead/sead_change_control/commit/96ede5d5924d63e1162772f6fe0a3b63a458d1ab))
* **proposals:** record the Phase 2 build and checks for fixed IDs ([05177de](https://github.com/humlab-sead/sead_change_control/commit/05177de1c781ad6933b78ef946280e99a5c9a693)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **proposals:** record the Phase 3 build and checks for fixed IDs ([84e5e55](https://github.com/humlab-sead/sead_change_control/commit/84e5e55fc70f72df67bb4279c7670f65fee35a54)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **proposals:** record the Phase 4 build and checks and the release note for fixed IDs ([8dcd26c](https://github.com/humlab-sead/sead_change_control/commit/8dcd26c2c3687df0fef9d735d6663a8e31754e17)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** record the Phase 5 approvals and place [@2026](https://github.com/2026).10 after the realignment change ([71d036c](https://github.com/humlab-sead/sead_change_control/commit/71d036ce86d405a66676bb9461f9ffbcc637ba67))
* **bugs:** record the Phase 5 rebuild, verification, and sign-off ([b17f497](https://github.com/humlab-sead/sead_change_control/commit/b17f4972484c340106563c7fbf5eedc907d1b15a))
* **bugs:** record the Phase 5 staging build and read-only checks ([7da2c59](https://github.com/humlab-sead/sead_change_control/commit/7da2c59b17f935466c5f87e97b14328a372b7b98))
* **bugs:** record the read-only inspection of the Phase 3.2 replay database ([1fd38bf](https://github.com/humlab-sead/sead_change_control/commit/1fd38bffb08bc8b9e5141c7d02205e019b2c27a5)), closes [#460](https://github.com/humlab-sead/sead_change_control/issues/460)
* **proposals:** record V-9 to V-11 results for Phase 4 of fixed IDs ([7394499](https://github.com/humlab-sead/sead_change_control/commit/7394499bfac4b7aedd3f29b42c9da173a6c74518)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **clearinghouse:** rename  README for clearinghouse deploy ([e8dca41](https://github.com/humlab-sead/sead_change_control/commit/e8dca4119b8c2cd1a621ac2c3b098e1d3c32cd79))
* rename Bugs site ID proposal to match change request ([d3e9173](https://github.com/humlab-sead/sead_change_control/commit/d3e9173d8b4adaf310d5730a7ff6621db49f6c8a))
* **proposals:** revise the fixed IDs proposal after review ([ad95c98](https://github.com/humlab-sead/sead_change_control/commit/ad95c98f5d4cc695ceb8ea266cd2c21aec55dec5)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **proposals:** tick the phase plan item in the Phase 2 task plan ([18f3f79](https://github.com/humlab-sead/sead_change_control/commit/18f3f79f1a87802cbe5b5c4cf58022c6b0464e9d)), closes [#486](https://github.com/humlab-sead/sead_change_control/issues/486)
* **bugs:** update Phase 1 task plan commit reference after rebase ([b8e4fe0](https://github.com/humlab-sead/sead_change_control/commit/b8e4fe0681ec967c62a0ebad658652b78b42f17a))
* **agents:** use the staging database port 9033 in the psql example ([8ae173d](https://github.com/humlab-sead/sead_change_control/commit/8ae173d5725946272bc1c6ba59dcbf8994d07f94))

### 🎨 Styles

* **bugs:** format archived phase 1 tables ([5b82a91](https://github.com/humlab-sead/sead_change_control/commit/5b82a915d527f21b1598cf559ae065ae51f27135))
* **sql:** normalize blank line spacing in submission model migration ([976ca82](https://github.com/humlab-sead/sead_change_control/commit/976ca824af099b61dd29f9e9f76666a4e9a43c73))
* **sql:** normalize PL/pgSQL function body indentation in submission model migration ([4e0e659](https://github.com/humlab-sead/sead_change_control/commit/4e0e6592dac6713e006fca8d82c13b6f3d7ff2f8))

### 🧑‍💻 Code Refactoring

* **sead_model:** prefix migration functions with fn_ and fix sqitch plan tag ordering ([58fb6c4](https://github.com/humlab-sead/sead_change_control/commit/58fb6c411e2de2a225bc4821f991405f4f6f57a6))
* **sql:** rename fn_migrate_submission_datasets to fn_migrate_submission and fix entry-point call to fn_migrate_submissions ([160cc8b](https://github.com/humlab-sead/sead_change_control/commit/160cc8b8417a389de0cc6c64e9d8c579ab8dd6b9))
* **sql:** rename migration functions and replace hard-coded data provider IDs with variable in submission model migration ([3eaeb68](https://github.com/humlab-sead/sead_change_control/commit/3eaeb68ad32fce6b55fd61dce256fbb381b4b7ae))
* **sql:** replace dynamic provider migration with explicit seed data in submission model migration ([5a79ff0](https://github.com/humlab-sead/sead_change_control/commit/5a79ff0ab407a3b817a7b596745ff3769f24d91f))

## [1.23.0](https://github.com/humlab-sead/sead_change_control/compare/v1.22.0...v1.23.0) (2026-10-13)

### 🍕 Features

* enhance dump-database script to support multiple schemas and improve usage instructions ([03f1209](https://github.com/humlab-sead/sead_change_control/commit/03f12091bf3238a1872771f15576f4bdc932c78e))

### 🧑‍💻 Code Refactoring

* streamline SQL queries for dataset analysis and remove unused code ([dd2444c](https://github.com/humlab-sead/sead_change_control/commit/dd2444c3d5d8e382ce15c7dadfb8954ac43cc8e5))

## [1.22.0](https://github.com/humlab-sead/sead_change_control/compare/v1.21.0...v1.22.0) (2026-10-09)

### 🍕 Features

* improve instructions and templates for proposal and phase planning ([17ff673](https://github.com/humlab-sead/sead_change_control/commit/17ff67328bfa4c151ea079502d1915e78cb97ea1))

## [1.21.0](https://github.com/humlab-sead/sead_change_control/compare/v1.20.0...v1.21.0) (2026-10-07)

### 🍕 Features

* add DML submission model lookups and related SQL scripts ([0286c36](https://github.com/humlab-sead/sead_change_control/commit/0286c36490f09ac8e587840f8bb0ff9b09d3cef5))
* added placeholder for Arbodat submission ([62e30e7](https://github.com/humlab-sead/sead_change_control/commit/62e30e7e962bd102f32867e8a85ec95768d9b498))
* implement new submission model with data migration and lookups ([2110f51](https://github.com/humlab-sead/sead_change_control/commit/2110f51cf26f3ce3f3b0d87674692daa7c9ea5c1))
* remove the empty radiocarbon change request 20250401_RADIOCARBON_PILOT__COMMIT ([8b35f26](https://github.com/humlab-sead/sead_change_control/commit/8b35f2625fc99918ff392f9935239372931b049e))
* rename dendrchronology submissions and create placeholder for future data ([65b01ec](https://github.com/humlab-sead/sead_change_control/commit/65b01ec53924b0a7777263a5be69c2ea7c93ab4c))
* rename isotope submissions and create placeholder for future data ([ba09140](https://github.com/humlab-sead/sead_change_control/commit/ba091403fbcb5d691dcfd0dc64c4badd90dc2422))
* renamed submission name to conform to conventional naming ([5c32e5c](https://github.com/humlab-sead/sead_change_control/commit/5c32e5c78608d2511c311e2e86421ef4f7b864aa))
* streamline to contain only DDL statements ([f4ed29e](https://github.com/humlab-sead/sead_change_control/commit/f4ed29e43fc9ba25a624ee26deeab3287a2d9c50))

### 🐛 Bug Fixes

* update default port for database dump script ([1dfaaad](https://github.com/humlab-sead/sead_change_control/commit/1dfaaad4342f4d1848bef2f1d2020eace8b528db))

## [1.20.0](https://github.com/humlab-sead/sead_change_control/compare/v1.19.0...v1.20.0) (2026-10-05)

### 🍕 Features

* add 20261002_DML_ANALYSIS_ENTITY_AGES_PLAIN_BP ([a670bfa](https://github.com/humlab-sead/sead_change_control/commit/a670bfafb0f14cfa0f5bdd15190b1d36c1cb0e1f))

## [1.19.0](https://github.com/humlab-sead/sead_change_control/compare/v1.18.0...v1.19.0) (2026-09-24)

### 🍕 Features

* add 20260830_DDL_SUBMISSION_MODEL_REFACTOR ([825c2f1](https://github.com/humlab-sead/sead_change_control/commit/825c2f1c7a3afa772d0c0d77100fd187bb916b18))

## [1.18.0](https://github.com/humlab-sead/sead_change_control/compare/v1.17.0...v1.18.0) (2026-09-03)

### 🍕 Features

* added skills proposal ([ffea019](https://github.com/humlab-sead/sead_change_control/commit/ffea01968151650d4a281ec7b6e791fb30c9885d))
* remove obsolete restore-db script ([a1210f7](https://github.com/humlab-sead/sead_change_control/commit/a1210f77616f5692683370380a56b3ac4401c1b5))

## [1.17.0](https://github.com/humlab-sead/sead_change_control/compare/v1.16.0...v1.17.0) (2026-09-03)

### 🍕 Features

* added ai coding assistent skills ([916c810](https://github.com/humlab-sead/sead_change_control/commit/916c8109c4d3002e3b2a9132d9c2732a3a9ee73c))
* added Github listing script ([0eba12f](https://github.com/humlab-sead/sead_change_control/commit/0eba12fa9189d22027ee660610d573c4d9e763ab))
* added placeholder CRs for Glykou et.al. 2021 data ([2451251](https://github.com/humlab-sead/sead_change_control/commit/2451251fe2ae2e499f5650625609705320357457))
* added placeholder CRs for new dendro submissions ([eb7cffd](https://github.com/humlab-sead/sead_change_control/commit/eb7cffd915edaa682f12a5b80c6424dac9ef008d))
* added restore db script ([399e48a](https://github.com/humlab-sead/sead_change_control/commit/399e48ae1d6a024695749cd46774621a60b6fb6d))
* improved copy-table script ([b83ee0f](https://github.com/humlab-sead/sead_change_control/commit/b83ee0f70446a69f18cb62dab37258ff74740f8b))

### 📝 Documentation

* enhance clarity and consistency across multiple documentation files ([80c9bc8](https://github.com/humlab-sead/sead_change_control/commit/80c9bc83b834c66fcd40896e7e8a37759d3d1c5e))
* refine language and clarity in ARCHITECTURE.md ([457d52c](https://github.com/humlab-sead/sead_change_control/commit/457d52c8abda67fc06b1e52699e699d737b7fe0a))

## [1.16.0](https://github.com/humlab-sead/sead_change_control/compare/v1.15.2...v1.16.0) (2026-05-28)

### 🍕 Features

* add database dump and restore scripts ([aa3aba2](https://github.com/humlab-sead/sead_change_control/commit/aa3aba2872ce9f2f210cca93edcdf31f53aac133))
* add help option to dump-database script ([de4dc73](https://github.com/humlab-sead/sead_change_control/commit/de4dc73753837192b2c3d821445fa5c02ee5700b))
* add proposal template for design proposals ([37c5671](https://github.com/humlab-sead/sead_change_control/commit/37c5671db906af6e1975dc0885238d916776392b))
* implement schema dump script with PostgreSQL DDL generation ([33f9a01](https://github.com/humlab-sead/sead_change_control/commit/33f9a012ca518450eddf777e7c5804440a5d1ef7))

### 📝 Documentation

* **ai:** add scoped repo instructions ([1394bda](https://github.com/humlab-sead/sead_change_control/commit/1394bda64e493d506671729d74132b2f1877bfb9))
* add system documentation set ([0618188](https://github.com/humlab-sead/sead_change_control/commit/0618188d016a2d8f73785100b2ea878c3725e236))

## [1.15.2](https://github.com/humlab-sead/sead_change_control/compare/v1.15.1...v1.15.2) (2026-04-30)

### 🐛 Bug Fixes

* resolve submission command path in hook scripts ([f926a75](https://github.com/humlab-sead/sead_change_control/commit/f926a750b90dee2f519a21cae4b3f1390f49117b))

## [1.15.1](https://github.com/humlab-sead/sead_change_control/compare/v1.15.0...v1.15.1) (2026-04-02)

### 🐛 Bug Fixes

* **facet:** align analysis_entity_ages overlap with BP ranges ([a063e9a](https://github.com/humlab-sead/sead_change_control/commit/a063e9a7cf7e14d0f4d8eb4405106a4565d880d9))

## [1.15.0](https://github.com/humlab-sead/sead_change_control/compare/v1.14.1...v1.15.0) (2026-03-27)

### 🍕 Features

* update method descriptions and abbreviations in tbl_methods based on input from Johan Linderholm ([9609e68](https://github.com/humlab-sead/sead_change_control/commit/9609e688d4d62b4f2c244aa4e49b457a54f5b7f7))

## [1.14.1](https://github.com/humlab-sead/sead_change_control/compare/v1.14.0...v1.14.1) (2026-02-12)

### 🐛 Bug Fixes

* update comments and formatting in property value tables SQL script ([241e1ca](https://github.com/humlab-sead/sead_change_control/commit/241e1ca6afbe357a5945d8c1c29052c9e87c14bd))

## [1.14.0](https://github.com/humlab-sead/sead_change_control/compare/v1.13.2...v1.14.0) (2026-02-12)

### 🍕 Features

* add new tables for storing generic key-value properties ([#412](https://github.com/humlab-sead/sead_change_control/issues/412)) ([86d426a](https://github.com/humlab-sead/sead_change_control/commit/86d426a72230fec20f098a5758e6948d5ec70e70))

## [1.13.2](https://github.com/humlab-sead/sead_change_control/compare/v1.13.1...v1.13.2) (2026-02-12)

### 🐛 Bug Fixes

* correct SQL file references in SEAD_MODEL_COMMENTS and COUNTRY_CODES scripts ([8a4b71c](https://github.com/humlab-sead/sead_change_control/commit/8a4b71ccb63fa91335b30c9893d92b48564466b5))

## [1.13.1](https://github.com/humlab-sead/sead_change_control/compare/v1.13.0...v1.13.1) (2026-02-11)

### 🐛 Bug Fixes

* disable password (assume .pgpass) ([d292d8a](https://github.com/humlab-sead/sead_change_control/commit/d292d8ab9fc62dd614194419f83c2ff8f85f95a2))
* moved load of comments away from SEAD model ([#441](https://github.com/humlab-sead/sead_change_control/issues/441)) ([b1d92be](https://github.com/humlab-sead/sead_change_control/commit/b1d92be5676c898e760f4ae55b2b94abeed0680a))

## [1.13.0](https://github.com/humlab-sead/sead_change_control/compare/v1.12.0...v1.13.0) (2026-02-10)

### 🍕 Features

* add February 2026 release entries to sqitch plans across multiple projects ([3536770](https://github.com/humlab-sead/sead_change_control/commit/35367704660adb8bfaca6365a5fb7618067dcdd0))

### 🐛 Bug Fixes

* correct command execution in tag_projects function and ensure strict error handling ([6e5a87c](https://github.com/humlab-sead/sead_change_control/commit/6e5a87c468a3f1e2cd5fc5f249ca8c2d822f8dbb))

## [1.12.0](https://github.com/humlab-sead/sead_change_control/compare/v1.11.0...v1.12.0) (2026-02-10)

### 🍕 Features

* add country codes to utility table ([e6d1cca](https://github.com/humlab-sead/sead_change_control/commit/e6d1ccaddc8b23e6b1d62ebba90a000ca94bb962))
* add utility functions for singularization and entity name conversion, and create full-text search materialized view ([5c5b2de](https://github.com/humlab-sead/sead_change_control/commit/5c5b2dedaf98ac31c71a5b5b1f661209188d0fee))

## [1.11.0](https://github.com/humlab-sead/sead_change_control/compare/v1.10.0...v1.11.0) (2026-02-10)

### 🍕 Features

* add project review document for SEAD Change Control System ([16eb89f](https://github.com/humlab-sead/sead_change_control/commit/16eb89f542a0c0d32b3005d321df20e7f972a6ca))
* add script to update repository topics with a specified topic ([f224f61](https://github.com/humlab-sead/sead_change_control/commit/f224f61a4daa878c08b22aabe5126ceedd8f802c))
* add SQLFluff configuration for consistent SQL formatting ([b20658a](https://github.com/humlab-sead/sead_change_control/commit/b20658a066f59e8fa3bef4d940900076fd1867a0))
* iniial commit for radiocarbon pilot data ([59194bd](https://github.com/humlab-sead/sead_change_control/commit/59194bdb0f38804c8719420f793c3458df38c1bb))

## [1.10.0](https://github.com/humlab-sead/sead_change_control/compare/v1.9.0...v1.10.0) (2026-02-01)

### 🍕 Features

* add aDNA accession link deployment scripts ([#395](https://github.com/humlab-sead/sead_change_control/issues/395)) ([35030dc](https://github.com/humlab-sead/sead_change_control/commit/35030dcd629d5127d922429cebd38b8a05d74ed7))
* enhance aDNA accession link script with distinct selection ([c37b855](https://github.com/humlab-sead/sead_change_control/commit/c37b855150a56ec71073ca5e07bd7454163e41b1))

## [1.9.0](https://github.com/humlab-sead/sead_change_control/compare/v1.8.0...v1.9.0) (2026-02-01)

### 🍕 Features

* implement post-deploy hook for ancient DNA method and dataset updates ([43e60fd](https://github.com/humlab-sead/sead_change_control/commit/43e60fdada4d70e609d9e654bef23a32f2d677d7))

## [1.8.0](https://github.com/humlab-sead/sead_change_control/compare/v1.7.0...v1.8.0) (2026-02-01)

### 🍕 Features

* add dataset and method files for ancient DNA analysis ([e729851](https://github.com/humlab-sead/sead_change_control/commit/e729851654ee64180a559d910dd2af30d3af4f35))
* add post-deploy hook for ancient DNA dataset insertion ([3479f47](https://github.com/humlab-sead/sead_change_control/commit/3479f470fcad71630fe1e1a3c4f7366599da3aa7))
* add two separate methods for aDNA data ([#366](https://github.com/humlab-sead/sead_change_control/issues/366)) ([3f5def4](https://github.com/humlab-sead/sead_change_control/commit/3f5def484a89fa85f926065ce6c184dc2e83af34))

## [1.7.0](https://github.com/humlab-sead/sead_change_control/compare/v1.6.0...v1.7.0) (2026-01-20)

### 🍕 Features

* add AI agent guidelines for SEAD Change Control System ([9327005](https://github.com/humlab-sead/sead_change_control/commit/932700537538e927f4485002d58b47cb155149c4))
* add comprehensive release notes for December 2023 major release ([d396a09](https://github.com/humlab-sead/sead_change_control/commit/d396a0987e00e4fce0557d56c46a53b85cf4ce10))

## [1.6.0](https://github.com/humlab-sead/sead_change_control/compare/v1.5.0...v1.6.0) (2026-01-20)

### 🍕 Features

* add AI assistant instructions for SEAD Change Control System ([f1b987b](https://github.com/humlab-sead/sead_change_control/commit/f1b987b1feaa5ef53ce5a9c19cb46787ba355661))

### 🐛 Bug Fixes

* clean up psql.sh formatting and improve command echoing ([9582a3f](https://github.com/humlab-sead/sead_change_control/commit/9582a3f615268101cf1aba7cb3c8f1cfbd0a0539))
* remove 'docs' entry from .gitignore and ensure proper newline at end of file ([3525449](https://github.com/humlab-sead/sead_change_control/commit/35254494a56b9add71a71acecdb11c168cdb3e15))

## [1.5.0](https://github.com/humlab-sead/sead_change_control/compare/v1.4.4...v1.5.0) (2025-11-20)

### 🍕 Features

* add DDL for site types including tables and initial data ([82001c7](https://github.com/humlab-sead/sead_change_control/commit/82001c72f920cdc2c9cc0cd6a82aa35f5caacba0))
* add script to generate SQL comment statements from CSV ([a266049](https://github.com/humlab-sead/sead_change_control/commit/a266049d476bb09153472a34ebda67559fb31481))

### 🐛 Bug Fixes

* correct casing of 'Evaluation_date' to 'evaluation_date' in site preservation status table ([#217](https://github.com/humlab-sead/sead_change_control/issues/217)) ([2e3ed23](https://github.com/humlab-sead/sead_change_control/commit/2e3ed23f77fda4e32c17d7a1d891fc9fbfa86aae))
* correct environment variable loading and improve argument handling in psql script ([cbc7e0c](https://github.com/humlab-sead/sead_change_control/commit/cbc7e0cc229fcc023291a66ec41745eafcc572b0))
* remove duplicate issue reference in analysis ages facet description ([2a73122](https://github.com/humlab-sead/sead_change_control/commit/2a7312200d4af71c2dbec1c130a56dd0e0c0ba44))

### 🧑‍💻 Code Refactoring

* enhance fn_table_columns function to include additional metadata and improve view definition ([2482975](https://github.com/humlab-sead/sead_change_control/commit/2482975f08379d82f9cfbd1224d989d5fb450985))
* remove default values for source_filename and target_folder in export_excel_sheets function ([99dc133](https://github.com/humlab-sead/sead_change_control/commit/99dc133255559c8ff7e91157d345d1028c54e55b))
* simplify patch-cr script by using utility script ([4a92f45](https://github.com/humlab-sead/sead_change_control/commit/4a92f4543ff77471cde95e81cd10799749c75a57))
* streamline sync-comments script and improve usage instructions ([53c8198](https://github.com/humlab-sead/sead_change_control/commit/53c8198988e431a87bbdb7211910de1ea187b3a9))

## [1.4.4](https://github.com/humlab-sead/sead_change_control/compare/v1.4.3...v1.4.4) (2025-05-18)

### 🐛 Bug Fixes

* deployed changes in clearinghouse commit system related to explicit columns ([928b57a](https://github.com/humlab-sead/sead_change_control/commit/928b57a22f69d7ee22246e1d8c485eead7a23eec))
* fixes SQL syntax error ([#371](https://github.com/humlab-sead/sead_change_control/issues/371)) ([51ad21c](https://github.com/humlab-sead/sead_change_control/commit/51ad21c0f931d6249330ae1ffe76b28cad78f82d))
* move create extension postgis above change roll (resolves [#370](https://github.com/humlab-sead/sead_change_control/issues/370)) ([982203b](https://github.com/humlab-sead/sead_change_control/commit/982203b242ab442e81784b500362b2d35e78461b))
* resolves [#379](https://github.com/humlab-sead/sead_change_control/issues/379) ([d3c87d7](https://github.com/humlab-sead/sead_change_control/commit/d3c87d7b4d676104b6029d3ed1461ec6960ed51b))
* update database URIs for staging and production targets ([b3e3cdf](https://github.com/humlab-sead/sead_change_control/commit/b3e3cdf4a400c7aa552ea7a3e8302677d33deb9a))
* use explicit cplumns in import (Wrong site location accuracy ([#378](https://github.com/humlab-sead/sead_change_control/issues/378)) ([0868162](https://github.com/humlab-sead/sead_change_control/commit/086816224dfa6392465baa5d8ddb6e1609bd096d))

### 🧑‍💻 Code Refactoring

* renamed function dbexec to execute_sql ([cb7944b](https://github.com/humlab-sead/sead_change_control/commit/cb7944b10b51cfd4be8a49d80f32255fec2c95d7))

## [1.4.3](https://github.com/humlab-sead/sead_change_control/compare/v1.4.2...v1.4.3) (2025-05-14)

### 🐛 Bug Fixes

* install postgis when deploying from scratch ([#375](https://github.com/humlab-sead/sead_change_control/issues/375)) ([4c084bd](https://github.com/humlab-sead/sead_change_control/commit/4c084bd724edade8dee9517fbdfe4a32c2e44a2d))

## [1.4.2](https://github.com/humlab-sead/sead_change_control/compare/v1.4.1...v1.4.2) (2025-05-14)

### 🐛 Bug Fixes

* temporary patch added for ([#374](https://github.com/humlab-sead/sead_change_control/issues/374)) ([0d95a26](https://github.com/humlab-sead/sead_change_control/commit/0d95a26aa0c1995c70bce77f312d6c505c33bb4f))

## [1.4.1](https://github.com/humlab-sead/sead_change_control/compare/v1.4.0...v1.4.1) (2025-05-09)

### 🐛 Bug Fixes

* resolves [#374](https://github.com/humlab-sead/sead_change_control/issues/374) (constructions facet) ([9ad8241](https://github.com/humlab-sead/sead_change_control/commit/9ad8241905c93a7815fce2589f45143dbc8c2cef))

## [1.4.0](https://github.com/humlab-sead/sead_change_control/compare/v1.3.0...v1.4.0) (2025-04-24)

### 🍕 Features

* add check for existence before deleting from facet_children table ([57582a7](https://github.com/humlab-sead/sead_change_control/commit/57582a7050884381942d0c301cdf9fb2aac47274))
* add dump-table-data script for exporting table data to CSV files ([170b5b6](https://github.com/humlab-sead/sead_change_control/commit/170b5b67567d1cf792e52bffedfb8c2d21ff9dc2))
* add on delete cascade to FK in analysis tables (resolved [#371](https://github.com/humlab-sead/sead_change_control/issues/371)) ([7f5659b](https://github.com/humlab-sead/sead_change_control/commit/7f5659b605690bbd026a8dd01869c3bad7a9484d))
* add qualifier_id column to tbl_sample_[group_]dimensions (resolves [#334](https://github.com/humlab-sead/sead_change_control/issues/334)) ([9f15b46](https://github.com/humlab-sead/sead_change_control/commit/9f15b466583d0c04dff739641d23f36c45c308bf))
* create view for typed analysis values to enhance data retrieval ([c3be82f](https://github.com/humlab-sead/sead_change_control/commit/c3be82f453bca6eb94f6c0550b2013a8633e74a9))

### 🐛 Bug Fixes

* correct issue link formatting in sqitch.plan ([d518310](https://github.com/humlab-sead/sead_change_control/commit/d51831075823e0969eba22275080f9ae9f8ae316))
* removed newline in record type name ([3e1e7ad](https://github.com/humlab-sead/sead_change_control/commit/3e1e7adbed69e6a485a5078c44f06e7e2510b931))
* update gzip command in export-database script to use '-n' flag for better compatibility ([d64802f](https://github.com/humlab-sead/sead_change_control/commit/d64802f71cfb9a482d5a5270356c4f0579372794))

### 🧑‍💻 Code Refactoring

* replace typed_analysis_values view with a CTE ([46da430](https://github.com/humlab-sead/sead_change_control/commit/46da430400c9f443fbcbd07174011e9b804002dd))

## [1.3.0](https://github.com/humlab-sead/sead_change_control/compare/v1.2.2...v1.3.0) (2025-04-22)

### 🍕 Features

* add domain facet for aDNA (resolves [#369](https://github.com/humlab-sead/sead_change_control/issues/369)) ([f68af4e](https://github.com/humlab-sead/sead_change_control/commit/f68af4ed423947e299514e211e00502ba5e56cbc))
* add old tables and columns spreadsheet ([6b8612b](https://github.com/humlab-sead/sead_change_control/commit/6b8612bb193f3cf0887b664b60064d18b5b53e6a))

### 🐛 Bug Fixes

* improved logic when updating existing facet ([f7de5e9](https://github.com/humlab-sead/sead_change_control/commit/f7de5e95bd67dd734469172157e2b9f5b6a28103))

## [1.2.2](https://github.com/humlab-sead/sead_change_control/compare/v1.2.1...v1.2.2) (2025-04-22)

### 🐛 Bug Fixes

* update category_id_operator to use '&&' for facet type analysis_entity_ages ([684081a](https://github.com/humlab-sead/sead_change_control/commit/684081abe5adde865936d1ec82fde5e69a56be63))

## [1.2.1](https://github.com/humlab-sead/sead_change_control/compare/v1.2.0...v1.2.1) (2025-04-22)

### 🧑‍💻 Code Refactoring

* removed fix that submission's id when restored ([cb85475](https://github.com/humlab-sead/sead_change_control/commit/cb85475da4fd0f647562590af9c97635a8031252))

## [1.2.0](https://github.com/humlab-sead/sead_change_control/compare/v1.1.0...v1.2.0) (2025-04-22)

### 🍕 Features

* add transport system check before generating change request ([e032154](https://github.com/humlab-sead/sead_change_control/commit/e0321545e4b08da4899ff710324781ab5dfdbc9f))
* parameterize id assignment when loading dumped submissions ([429da7c](https://github.com/humlab-sead/sead_change_control/commit/429da7c8014670a30958c156b3c54ec62176cd55))
* update semantic-release and plugins to specific versions for consistency ([e36a45d](https://github.com/humlab-sead/sead_change_control/commit/e36a45d5ad3709d4861de72c7446fb0373c48e91))

### 🐛 Bug Fixes

* add call to refactoresd reset_public_sequence_ids in deployment scripts ([fc208f1](https://github.com/humlab-sead/sead_change_control/commit/fc208f1249d4140cb7fd3b5e00b2fa8f32eca9fa))
* add missing tbl_clearinghouse_submissions to  list in dump_submission function ([8da76cb](https://github.com/humlab-sead/sead_change_control/commit/8da76cb8798b66be43998248ca6ea76b5597d6b2))
* deployed transport system ([1b957af](https://github.com/humlab-sead/sead_change_control/commit/1b957afc81b663aa160da320204369cff7daa618))
* enhance usage messages ([7dff5ba](https://github.com/humlab-sead/sead_change_control/commit/7dff5baf4ab5c9486c490522e78071cdce0a00ee))
* improve log file naming ([ffd6958](https://github.com/humlab-sead/sead_change_control/commit/ffd69584fafb8a23b5c02e52037ae962ef5d74c9))
* improve log message for new submission ID in dump_submission function ([bb5794f](https://github.com/humlab-sead/sead_change_control/commit/bb5794f42f81c6fecc697bf1d5496ed2ad9f77a9))
* rename dump-submission to submission ([e323eec](https://github.com/humlab-sead/sead_change_control/commit/e323eec9325a4691730184fa3b90f10c1018602b))
* replace perform with call for reset_public_sequence_ids in multiple deployment scripts ([5a84b8c](https://github.com/humlab-sead/sead_change_control/commit/5a84b8c9f9ab9561551ea31d92517aa86da079b4))
* update faulty arguments in UDF call ([6728b65](https://github.com/humlab-sead/sead_change_control/commit/6728b656f9577c557bd4746f167e2a7e48f4a12e))
* update source database name and improve script structure in reset-adna ([8ab4bfd](https://github.com/humlab-sead/sead_change_control/commit/8ab4bfde5ab3fd9065b2124259039fad234f3289))
* update table exclusion condition in dump_submission function ([e9b1c2f](https://github.com/humlab-sead/sead_change_control/commit/e9b1c2ffe0d87abe2b3e177277f395a1076db4a6))

### 📝 Documentation

* add detailed documentation for commit-submission script ([f78487c](https://github.com/humlab-sead/sead_change_control/commit/f78487ca97da8a25395f3ddf0ccd937c9756ce7c))

### 🧑‍💻 Code Refactoring

* replace hardcoded table list with dynamic retrieval in dump_submission function ([443db08](https://github.com/humlab-sead/sead_change_control/commit/443db08b23580fad2adefe37c8ca66631c568f6b))

## [](https://github.com/humlab-sead/sead_change_control/compare/v1.1.0...v) (2025-04-19)
## [1.1.0](https://github.com/humlab-sead/sead_change_control/compare/v25.0.0...v1.1.0) (2025-04-19)

### Features

* add January 2025 release entry to sqitch plan ([b93673c](https://github.com/humlab-sead/sead_change_control/commit/b93673c564d287adf9556a6320f6aba27fc697c8))
* add release workflow and configuration for semantic-release ([fe3ed4e](https://github.com/humlab-sead/sead_change_control/commit/fe3ed4ee8270eb53f3099a760b8ae1a6f7573674))
* enhance release workflow with semantic-release plugins and configuration ([240eab4](https://github.com/humlab-sead/sead_change_control/commit/240eab490fc1ec94ff642ce74e8bbb082f5434fa))
* update release workflow with Node.js 20 and actions/checkout@v4 ([000fb04](https://github.com/humlab-sead/sead_change_control/commit/000fb04eaa35e0c67c4f9a137e882d950c21a5fa))
## [25.0.0](https://github.com/humlab-sead/sead_change_control/compare/v1.0.0...v25.0.0) (2025-04-15)

### Features

* add  `sync-comments` script setup/sync procedures for comments ([22860e4](https://github.com/humlab-sead/sead_change_control/commit/22860e44cbf02a0f1fecf5f48d7303e2a17505b7))
* add function to release allocated system IDs ([b42ba76](https://github.com/humlab-sead/sead_change_control/commit/b42ba76ed525a0c82915c5bb7fe26f93f5043cb2))
* add geonames import script for database integration ([bf3e8cb](https://github.com/humlab-sead/sead_change_control/commit/bf3e8cb11490be0ae2c4c2fb8e4f218e8b0de1a8))
* add index on geonames name column for improved query performance ([f69c9fb](https://github.com/humlab-sead/sead_change_control/commit/f69c9fb80363b5899328670abd513b484db20302))
* add initial .tbls.yml configuration for database schema documentation ([3d0d0e2](https://github.com/humlab-sead/sead_change_control/commit/3d0d0e2bb74b17aed8d4984cd9cd3a9dd95757e2))
* add ls-cr script for listing change requests with various options ([d5ceecf](https://github.com/humlab-sead/sead_change_control/commit/d5ceecfbbb508ab305bc8ee7bb43f78a28966f2a))
* add overide of schemaspy main.html ([79e9f96](https://github.com/humlab-sead/sead_change_control/commit/79e9f96166544bd94c76f4505eddd448b8249659))
* add patch-cr script for applying change requests to the database ([7bf9772](https://github.com/humlab-sead/sead_change_control/commit/7bf9772a2f077c907e3d0425ac70889b1925be3d))
* add pgsql wrapper script isql ([b56b2ca](https://github.com/humlab-sead/sead_change_control/commit/b56b2cad60fcbc3c94d8045bcd9aa621b5dbfd65))
* add qualifier_id column to tbl_sample_dimensions ([#356](https://github.com/humlab-sead/sead_change_control/issues/356)) ([7f526c6](https://github.com/humlab-sead/sead_change_control/commit/7f526c67e701f0f2ef541da6fe7ea97b6ae65cae))
* add resolve function for submission name and update copy script generation ([#367](https://github.com/humlab-sead/sead_change_control/issues/367)) ([0480408](https://github.com/humlab-sead/sead_change_control/commit/0480408304bc0291aa2023d52b32222195eb5cf8))
* add script for generating documentation using SchemaSpy with PostgreSQL support ([0b35665](https://github.com/humlab-sead/sead_change_control/commit/0b356655fb17bee25566b9360d28f846c69fe6a1))
* add support for generating only SQL scripts in dump_submission function ([0023ec1](https://github.com/humlab-sead/sead_change_control/commit/0023ec17c79efcf3d40b29c871a86e4ce3e16049))
* add sync-comments script for extracting and uploading comments from Excel to database ([29e6ead](https://github.com/humlab-sead/sead_change_control/commit/29e6ead2c33fda4f0c2cff34b949043d7e0e3d07))
* add update-adna-cr script for managing ADNA submissions and database updates ([ca021fa](https://github.com/humlab-sead/sead_change_control/commit/ca021fadca671dc03b92a23636d60a29c50d666b))
* Add utility for storing and restoring view definitions ([#324](https://github.com/humlab-sead/sead_change_control/issues/324)) ([6234f94](https://github.com/humlab-sead/sead_change_control/commit/6234f9455da5cf8afd92c32c12626ca47eab82c9))
* add UUID column to value types for improved data integrity ([f9241a0](https://github.com/humlab-sead/sead_change_control/commit/f9241a06890fbb32dfca4df11d0486f98ad6e337))
* add UUID columns to value qualifier and type tables, update clearinghouse system ([ce16c8b](https://github.com/humlab-sead/sead_change_control/commit/ce16c8b3758eefa8a4f7a1f9fd7190ecd3686d88))
* backported 20241023_ALLOCATE_SYSTEM_IDS to 20190401_DDL_UTILITY_SCHEMA ([96ab722](https://github.com/humlab-sead/sead_change_control/commit/96ab722b3b900e91863281848d1eeb5c4df58d07))
* create view for encoded dendro analysis values with enhanced data processing ([61d61db](https://github.com/humlab-sead/sead_change_control/commit/61d61dba45952960fc03198ae0f9fef702cbb7c0))
* enhance analysis value handling with new flags and improved data processing ([8bfe557](https://github.com/humlab-sead/sead_change_control/commit/8bfe557c5a6798b50f1a5d82a65a5bcf07e64de5))
* enhance analysis value processing with additional felling year estimations and uncertainty handling ([c219870](https://github.com/humlab-sead/sead_change_control/commit/c219870bd868148b95bccc7f2e0f6626174149e0))
* enhance analysis value processing with additional qualifiers and improved uncertainty handling ([d2fdd77](https://github.com/humlab-sead/sead_change_control/commit/d2fdd779d401c085ad337b158b9316b723600bb9))
* enhance dump-database script with additional options and improved usage instructions ([72229f7](https://github.com/humlab-sead/sead_change_control/commit/72229f7f27411ee89f077920ca699d4fc29c8599))
* enhance encoded dendro analysis values view with improved value handling and qualifiers ([4a26fd5](https://github.com/humlab-sead/sead_change_control/commit/4a26fd587c89adcda4a0744e999028b9ab7b3f5a))
* improve analysis value processing with case-insensitive qualifiers and uncertainty indicators ([5ddf906](https://github.com/humlab-sead/sead_change_control/commit/5ddf906c9e09f6945b5822d5b3a11bfbe85bb200))
* improved deployment script ([aebd6a5](https://github.com/humlab-sead/sead_change_control/commit/aebd6a540e27a4902e627cbf85732a752538ac88))
* Increase size of descriptive field in dimensions ([#323](https://github.com/humlab-sead/sead_change_control/issues/323)) ([861d149](https://github.com/humlab-sead/sead_change_control/commit/861d14900d140555e7e6ac192b4cf92bbcf8631e))
* release allocated IDs and update value types in new dendro lookups ([ce5cc26](https://github.com/humlab-sead/sead_change_control/commit/ce5cc265168b178b0e757299548c4099c99bf715))
* update documentation layout by removing unnecessary columns and adding a new columns page ([937bd3d](https://github.com/humlab-sead/sead_change_control/commit/937bd3d3b42d8937f58b4b13e9688b9939af53ba))
* update encoded dendro analysis values view with enhanced qualifiers and range handling ([de4f51c](https://github.com/humlab-sead/sead_change_control/commit/de4f51c13a351b99cc6b82daa660c1ed805b1ac9))

### Bug Fixes

* 20240924_DDL_MEASURED_VALUES_REFACTOR create table using clearinghouse_worker role ([#319](https://github.com/humlab-sead/sead_change_control/issues/319)) ([d8ce710](https://github.com/humlab-sead/sead_change_control/commit/d8ce710bd5aba6ed5704dea53334c38a8b1e6d52))
* add cascade option to sead_utility.drop_view and sead_utility.drop_table procedures for improved flexibility ([c3590c1](https://github.com/humlab-sead/sead_change_control/commit/c3590c147e7683f803725907e4710c912e364a0e))
* add missing semicolon in DML scripts for geochronology and sample group facets ([36107fc](https://github.com/humlab-sead/sead_change_control/commit/36107fc214450f2eda3399779348242218807a60))
* add source_name column to clearinghouse_submissions import in copy_in.sql ([5c13fa0](https://github.com/humlab-sead/sead_change_control/commit/5c13fa03a0b7a4998b5b9cc38c7a48dd91bdde18))
* change client_min_messages setting to error for stricter error handling ([b843ebf](https://github.com/humlab-sead/sead_change_control/commit/b843ebf1fa031fca8964d27fb3a955609b8526e2))
* change perform to call for clearing_house_commit in generate_data function ([c1caa21](https://github.com/humlab-sead/sead_change_control/commit/c1caa210644dbea8484233b86ac934380b0bb10a))
* correct comment syntax in comments.sql for site_location_accuracy column ([62450cd](https://github.com/humlab-sead/sead_change_control/commit/62450cd9e7146cffc2a1a770ada024d1e21bf29b))
* correct error message output and enhance colorize function for better usability ([3a8691f](https://github.com/humlab-sead/sead_change_control/commit/3a8691f0bc976d3e6e96b617d28098b185ba1557))
* correct folder existence check in commit-submission script ([0b9f6de](https://github.com/humlab-sead/sead_change_control/commit/0b9f6dece005220da43e1baa910e7988c06b7a77))
* correct folder existence check in post-deploy hook script ([c060568](https://github.com/humlab-sead/sead_change_control/commit/c0605687d7594e7ffe53c5fde777cb8d295f4aca))
* correct indentation in deploy script output ([36496f5](https://github.com/humlab-sead/sead_change_control/commit/36496f570325943c5df34faa70b530dc14872bf0))
* correct join condition in DML_NEW_DENDRO_LOOKUPS.sql ([c40c550](https://github.com/humlab-sead/sead_change_control/commit/c40c55035d5be1cb471f97c887b02911f1dabae1))
* correct sort expression in DML facets SQL script ([105dcd9](https://github.com/humlab-sead/sead_change_control/commit/105dcd95ccee63e69fa5d4617f14654dbb71f292))
* correct syntax error ([ab06208](https://github.com/humlab-sead/sead_change_control/commit/ab06208e5a0c4a7eb1bade840118912dcb2b30e2))
* correct syntax for dropping table in SQL script ([3e9b1d5](https://github.com/humlab-sead/sead_change_control/commit/3e9b1d5337e9cae3db8df7936f8e1d8c06e98aae))
* correct usage message for compress option and remove commented-out SQL queries ([e2ea119](https://github.com/humlab-sead/sead_change_control/commit/e2ea1192da7dba24deb08994b6f2d3af908ffe06))
* enhance view drop logic in 20220923_DDL_DEPRECATE_CHRON_CONTROLS.sql to prevent errors when views do not exist ([0104b7b](https://github.com/humlab-sead/sead_change_control/commit/0104b7bd510f0a8016e58678cbdd4042b51039f4))
* fix use of --force and source/target db in copy-database script ([6501e64](https://github.com/humlab-sead/sead_change_control/commit/6501e6435939c44584a56ebdc291f05dea0c70fa))
* fixed script ([#317](https://github.com/humlab-sead/sead_change_control/issues/317)) ([1f9cb8f](https://github.com/humlab-sead/sead_change_control/commit/1f9cb8f37f31a7f7c49b7726f4f03ac64379ab35))
* fixed typo ([d5e0282](https://github.com/humlab-sead/sead_change_control/commit/d5e0282921cb07a253222d7fbaa1839998ef998d))
* fixed typo in variable names ([dfbbf16](https://github.com/humlab-sead/sead_change_control/commit/dfbbf16e72e39a52f67be4ca2676db4863b1a8d8))
* handle empty deployment status in deploy-staging script ([4b663b0](https://github.com/humlab-sead/sead_change_control/commit/4b663b055653f228f9faf7a1180222a35bcba327))
* improve error handling for unspecified target database in isql script ([bbb6374](https://github.com/humlab-sead/sead_change_control/commit/bbb637469d9dae9d89c2351fed267c69ab7d5bcb))
* improve error handling in restore_submission function ([4e2c24f](https://github.com/humlab-sead/sead_change_control/commit/4e2c24f2ce40fd402cdbfd42db85a1379624915c))
* made idempotent ([#144](https://github.com/humlab-sead/sead_change_control/issues/144)) ([84c5501](https://github.com/humlab-sead/sead_change_control/commit/84c5501b41b0a332de51348b0ec0fde04f497e2f))
* remove hash symbol from note URL in add-change-request script ([7661886](https://github.com/humlab-sead/sead_change_control/commit/7661886b435f9e963012c0bf8ec867afcc9b11c0))
* remove redundant integer type check in analysis value processing ([204d722](https://github.com/humlab-sead/sead_change_control/commit/204d722ae7fc3fc2eaba41bd09aae7c7a3bf446b))
* remove trailing comma in clearing_house_commit procedure parameters ([aa7545c](https://github.com/humlab-sead/sead_change_control/commit/aa7545c0396717066b499854679b9ca635a64f31))
* remove trailing comma in tbl_chronologies table definition ([70031bc](https://github.com/humlab-sead/sead_change_control/commit/70031bcba99efd00ed8d12316404058fc8ea722b))
* remove trailing commas in SQL update statements for tbl_methods ([cebc8f9](https://github.com/humlab-sead/sead_change_control/commit/cebc8f975a07d9003324dab08dba9956d6134863))
* removed constraint ([#168](https://github.com/humlab-sead/sead_change_control/issues/168), cdc9aa3cfc9189cf8eb88141991be80615af14b4) ([cdee3a7](https://github.com/humlab-sead/sead_change_control/commit/cdee3a75fc7eee3ef04182c5c56630faf4406c5d))
* rename function for better clarity in utility script ([52fa60b](https://github.com/humlab-sead/sead_change_control/commit/52fa60b43e5d5574ec5369962edd929781ee9e52))
* reorder projects in deployment list for correct sequence ([9324086](https://github.com/humlab-sead/sead_change_control/commit/93240862825ddad5fac12dd3eba616b9bc140559))
* replace drop statements with sead_utility calls for consistency and improved error handling ([bdf7233](https://github.com/humlab-sead/sead_change_control/commit/bdf723339499a2cc3212011524f6cf481e04aa5c))
* replace drop table statement with sead_utility.drop_table call for consistency ([9f8d7b0](https://github.com/humlab-sead/sead_change_control/commit/9f8d7b057ea94252108d02aabba44d37c1375d67))
* replace drop table statement with sead_utility.drop_table call for consistency ([46e574e](https://github.com/humlab-sead/sead_change_control/commit/46e574e7416fba86c4c985a1a4046492835cd22f))
* replace drop view statements with sead_utility.drop_view calls for consistency and error handling ([8b216e9](https://github.com/humlab-sead/sead_change_control/commit/8b216e94e10742cb5d9f5fa8c8b3329fa81b403b))
* Resolves [#349](https://github.com/humlab-sead/sead_change_control/issues/349) [deploy-staging} Mutual exclusion check of use of options fail ([844d017](https://github.com/humlab-sead/sead_change_control/commit/844d017f79f207cd791e0b7cd16d3bd3a359b1ed))
* Resolves [#352](https://github.com/humlab-sead/sead_change_control/issues/352) ([6ea6b5b](https://github.com/humlab-sead/sead_change_control/commit/6ea6b5b94986ee99a9a51286e86a38a6586a4ab6))
* simplify post-deploy-hook argument handling ([51203cb](https://github.com/humlab-sead/sead_change_control/commit/51203cb59abce67c7bf0b5a680761f0d732994eb))
* streamline reset-adna script ([5de54b4](https://github.com/humlab-sead/sead_change_control/commit/5de54b405a5f0e6ccebbb19787c172f2c67a2300))
* update analysis value processing to use stripped values and enhance felling year estimations ([d7c882d](https://github.com/humlab-sead/sead_change_control/commit/d7c882dde2847c32253eecb9140f2f47680a9ea1))
* update clearing_house_commit call, add missing parameter ([433485f](https://github.com/humlab-sead/sead_change_control/commit/433485fdc97a21362708d31da506b55bcbd95f1b))
* update copy commands to include site_location_accuracy column in SQL scripts ([bf22564](https://github.com/humlab-sead/sead_change_control/commit/bf225648093d8185b9f68456523422574f83f98f))
* update database port from 5432 to 5433 ([e4835fd](https://github.com/humlab-sead/sead_change_control/commit/e4835fd48fdc5e7f49ea4ba0f12f5df84266bf01))
* update drop_database function to specify postgres for execution ([720057c](https://github.com/humlab-sead/sead_change_control/commit/720057cba025e722b4ccce4aef1a7b6a20982cdd))
* update function name for clarity in Clearinghouse Transport System SQL ([a3d45d5](https://github.com/humlab-sead/sead_change_control/commit/a3d45d51c47d0713245c3316a2ca9b69309296d2))
* update reset-adna script to include additional patch commands ([dbfe329](https://github.com/humlab-sead/sead_change_control/commit/dbfe32941fbca10520679ceaad72f5fb68908894))
* update root folder resolution and add warning for missing data folder in commit-submission script ([053202e](https://github.com/humlab-sead/sead_change_control/commit/053202e9919bc2b08e4174a41134904072ad681f))
* update view drop logic in 20221121_DML_QSE_DENDRO_DATING.sql to prevent breaking changes ([18d0601](https://github.com/humlab-sead/sead_change_control/commit/18d0601fb851d4168ec153f9ad1a1ce0e8bf436d))
