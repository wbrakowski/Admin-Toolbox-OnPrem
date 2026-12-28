# Changelog

All notable changes to the Admin Toolbox are documented in this file. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Fixed

- Keep the deletion progress dialog available after the backup prompt and the warning about unsupported fields, including when cancelling.

### Added

- Show the record key and reference value in each affected row instead of a repeated field caption.
- Explain why a field cannot be checked automatically. List unavailable sources separately before adding eligible tables to the deletion list.
- Analyze incoming references, inspect matching records and add multiple selected source tables to the deletion list after one confirmation. A progress dialog tracks the analysis.

- Preview Deletion shows counts, shared tables, effective delete permissions, backup timestamps and field limitations without changing data.
- Shared deletion profiles on the Admin Toolbox page with five defaults, generation by area, validation, and version 1 JSON exchange with Record Deletion Tool. Applying a profile only updates the current company selection.

### Changed

- The upgrade migrates Anonymization Method 0 (Replacement Text) to 4 in each company. Zero is now empty. Other numbers and field defaults are unchanged. Recompile dependent extensions and update numeric mappings before deployment. Use a data upgrade for existing installations.

### Fixed

- An interrupted anonymization rolls back changes and log entries for the whole run in the current company. Restart the run after correcting the error.

### Changed

- Table backups now stream version 2 JSON with a table ID and record count. Import and restore validate the data before writing. Legacy arrays remain readable and ambiguous decimal values require a choice before restore.
- Import reads multiline files. Restore handles large integers and empty text keys without truncating overlong fields.

## [29.1.0.0] - 2026-12-01

### Added

- Record anonymization for test databases: the page **Record Anonymization Fields** (ribbon group Anonymization) lists the fields whose values are replaced. **Suggest Fields** flags the name, address, contact, e-mail, phone and bank fields of customers, vendors, contacts, employees, customer and vendor bank accounts, ship-to and order addresses and of open, archived and posted sales and purchase documents. **Anonymize Records** replaces the values with the methods Replacement Text (`ANON-` plus a hash), Blank, E-Mail (hash plus `@example.com`) or Digits (same length). Within one run the same original value gets the same replacement in every table, so a customer name stays consistent across posted documents; the replacement is derived from a secret value per run and cannot be traced back. Only Text and Code fields outside the primary key are allowed, Code fields with a table relation can only be blanked. Every table is written to the audit log as Bulk Modify, committed per table. Before the run the app warns about existing backups of the affected tables, after the run about change log entries that still hold the original values.
- Test codeunit `Admin Tool Anonymization Test` (object ID 51107).

### Changed

- The protected tables of the Admin Toolbox include the new table `Record Anonymization Field`.

## [29.0.0.0] - 2026-11-26

Release for Business Central 29 (platform 29.0, runtime 18.0).

### Added

- Automated test app `Admin-Toolbox Tests` (object IDs 51100 to 51149) with tests for backup and restore, record deletion, the table relation check, the audit log, the Table Editor logic, the setup and the main pages.
- Table Editor logic in its own codeunit `Table Editor Mgt.`. It checks the SUPER permission set, writes the audit log and can create a backup before records are deleted.
- Protection of the tables of the Admin Toolbox and of system tables. They cannot be deleted or changed by the record deletion or the Table Editor.
- Audit log entry for every table whose records are deleted by the record deletion.
- Filter dialog for the filter view of a backup. The backup of a table with field types that cannot be backed up (BLOB, Media, RecordID) requires a confirmation.
- Streaming JSON export of backups, which writes record by record instead of holding the whole table in memory.
- Table relation check that shows table name and percentage in the progress dialog.
- Changelog file `CHANGELOG.md`.

### Changed

- The table relation check follows the logic of the Record-Deletion-Tool. The field metadata is read once per table, the related table is opened once per field, and relations to system tables and to tables that cannot be opened are skipped.
- The dashboard reads the record counts with one query on the table information instead of one lookup per table. Opening the dashboard takes seconds instead of minutes on databases with many tables.
- Messages, confirmations, dialog texts and error messages are reworded for consistent and clearer wording, and typos are corrected. The German and Spanish translations are updated.
- The retention days of the setup are used by **Delete Old Backups** and **Delete Old Entries**.
- All objects are in the namespace `AdminToolbox`, including the DotNet declaration for the PowerShell Runner.
- The permissions of the dashboard no longer contain the unused table `Record Deletion`.
- The README names the source of the PowerShell Runner assembly for each Business Central version.
- The README is rewritten and all screenshots are renewed. The documentation of the backup types and the table relation check describes the actual behavior.
- The field **Compression Enabled** of the setup is obsolete and not used.

### Fixed

- Backup and restore store values independent of the language and region settings. Closing dates, durations, date formulas and options are restored correctly.
- Fields of type Blob, Media and RecordID are skipped during backup and restore instead of breaking the restore.
- The restore shows its result message once.
- The table relation check no longer reports empty GUID fields as missing records.
- The table relation check no longer fails for tables whose primary key name contains special characters such as parentheses or an ampersand.
- The corrupted symbol in the welcome text of the Admin Toolbox page is replaced.

## Earlier releases

- Table backup and restore with the backup types JSON Export, Snapshot and Full Backup.
- Audit log with field level change history.
- Admin Toolbox Dashboard.
- Table Editor with rename function and audit log integration.
- Automatic backups before deletion, which can be configured.
- Admin Toolbox Setup page with retention settings.
- Languages English, German and Spanish.
