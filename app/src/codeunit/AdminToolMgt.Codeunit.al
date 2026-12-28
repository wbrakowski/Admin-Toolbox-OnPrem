namespace AdminToolbox;

using Microsoft.Assembly.Comment;
using Microsoft.Assembly.Document;
using Microsoft.Assembly.History;
using Microsoft.Bank.Check;
using Microsoft.Bank.DirectDebit;
using Microsoft.Bank.Ledger;
using Microsoft.Bank.Payment;
using Microsoft.Bank.Reconciliation;
using Microsoft.Bank.Statement;
using Microsoft.CashFlow.Forecast;
using Microsoft.CashFlow.Setup;
using Microsoft.CashFlow.Worksheet;
using Microsoft.CostAccounting.Budget;
using Microsoft.CostAccounting.Journal;
using Microsoft.CostAccounting.Ledger;
using Microsoft.CRM.Campaign;
using Microsoft.CRM.Interaction;
using Microsoft.CRM.Opportunity;
using Microsoft.CRM.Segment;
using Microsoft.CRM.Task;
using Microsoft.EServices.EDocument;
using Microsoft.Finance.Analysis;
using Microsoft.Finance.Currency;
using Microsoft.Finance.Dimension;
using Microsoft.Finance.GeneralLedger.Budget;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Reversal;
using Microsoft.Finance.VAT.Ledger;
using Microsoft.Finance.VAT.RateChange;
using Microsoft.Finance.VAT.Registration;
using Microsoft.Finance.VAT.Reporting;
using Microsoft.FixedAssets.Insurance;
using Microsoft.FixedAssets.Journal;
using Microsoft.FixedAssets.Ledger;
using Microsoft.FixedAssets.Maintenance;
using Microsoft.Foundation.Comment;
using Microsoft.Foundation.Navigate;
using Microsoft.Foundation.Period;
using Microsoft.HumanResources.Absence;
using Microsoft.Intercompany.Comment;
using Microsoft.Intercompany.Dimension;
using Microsoft.Intercompany.Inbox;
using Microsoft.Intercompany.Outbox;
using Microsoft.Inventory.Analysis;
using Microsoft.Inventory.Availability;
using Microsoft.Inventory.Costing;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Planning;
using Microsoft.Inventory.Reconciliation;
using Microsoft.Inventory.Requisition;
using Microsoft.Inventory.Setup;
using Microsoft.Inventory.Tracking;
using Microsoft.Inventory.Transfer;
using Microsoft.Manufacturing.Capacity;
using Microsoft.Manufacturing.Document;
using Microsoft.Manufacturing.Forecast;
using Microsoft.Manufacturing.Routing;
using Microsoft.Manufacturing.Setup;
using Microsoft.Projects.Project.Job;
using Microsoft.Projects.Project.Journal;
using Microsoft.Projects.Project.Ledger;
using Microsoft.Projects.Project.Planning;
using Microsoft.Projects.Project.WIP;
using Microsoft.Projects.Resources.Journal;
using Microsoft.Projects.Resources.Ledger;
using Microsoft.Projects.Resources.Resource;
using Microsoft.Projects.TimeSheet;
using Microsoft.Purchases.Archive;
using Microsoft.Purchases.Comment;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Payables;
using Microsoft.Sales.Archive;
using Microsoft.Sales.Comment;
using Microsoft.Sales.Document;
using Microsoft.Sales.FinanceCharge;
using Microsoft.Sales.History;
using Microsoft.Sales.Receivables;
using Microsoft.Sales.Reminder;
using Microsoft.Service.Comment;
using Microsoft.Service.Contract;
using Microsoft.Service.Document;
using Microsoft.Service.History;
using Microsoft.Service.Item;
using Microsoft.Service.Ledger;
using Microsoft.Service.Loaner;
using Microsoft.Service.Pricing;
using Microsoft.Utilities;
using Microsoft.Warehouse.Activity;
using Microsoft.Warehouse.Activity.History;
using Microsoft.Warehouse.Document;
using Microsoft.Warehouse.History;
using Microsoft.Warehouse.InternalDocument;
using Microsoft.Warehouse.InventoryDocument;
using Microsoft.Warehouse.Journal;
using Microsoft.Warehouse.Ledger;
using Microsoft.Warehouse.Request;
using Microsoft.Warehouse.Tracking;
using Microsoft.Warehouse.Worksheet;
using System.Automation;
using System.Diagnostics;
using System.EMail;
using System.Environment;
using System.Environment.Configuration;
using System.Reflection;
using System.Security.AccessControl;
using System.Threading;
using System.Utilities;

codeunit 51000 "Admin Tool Mgt."
{
    Permissions = tabledata "Admin Toolbox Setup" = ri,
                  tabledata "Bank Account Ledger Entry" = imd,
                  tabledata "Cust. Ledger Entry" = imd,
                  tabledata "Detailed Cust. Ledg. Entry" = imd,
                  tabledata "Detailed Vendor Ledg. Entry" = imd,
                  tabledata "G/L Entry" = imd,
                  tabledata "G/L Entry - VAT Entry Link" = imd,
                  tabledata "G/L Register" = imd,
                  tabledata "Gen. Journal Line" = imd,
                  tabledata "Item Application Entry" = imd,
                  tabledata "Item Ledger Entry" = imd,
                  tabledata "Item Register" = imd,
                  tabledata "Job Ledger Entry" = imd,
                  tabledata "Purch. Cr. Memo Hdr." = imd,
                  tabledata "Purch. Cr. Memo Line" = imd,
                  tabledata "Purch. Inv. Header" = imd,
                  tabledata "Purch. Inv. Line" = imd,
                  tabledata "Purch. Rcpt. Header" = imd,
                  tabledata "Purch. Rcpt. Line" = imd,
                  tabledata "Purchase Header" = imd,
                  tabledata "Purchase Line" = imd,
                  tabledata "Record Deletion" = rim,
                  tabledata "Record Deletion Rel. Error" = rid,
                  tabledata "Return Receipt Header" = imd,
                  tabledata "Return Shipment Header" = imd,
                  tabledata "Sales Cr.Memo Header" = imd,
                  tabledata "Sales Cr.Memo Line" = imd,
                  tabledata "Sales Header" = imd,
                  tabledata "Sales Invoice Header" = imd,
                  tabledata "Sales Invoice Line" = imd,
                  tabledata "Sales Line" = imd,
                  tabledata "Sales Shipment Header" = imd,
                  tabledata "Sales Shipment Line" = imd,
                  tabledata "Value Entry" = imd,
                  tabledata "VAT Entry" = imd,
                  tabledata "Vendor Ledger Entry" = imd;

    procedure CalcRecordsInTable(TableNoToCheck: Integer): Integer
    var
        Field: Record Field;
        RecordRef: RecordRef;
        NoOfRecords: Integer;
    begin
        Field.SetRange(TableNo, TableNoToCheck);
        if not Field.IsEmpty() then begin
            RecordRef.Open(TableNoToCheck);
            RecordRef.ReadIsolation(IsolationLevel::ReadUncommitted);
            NoOfRecords := RecordRef.Count();
            RecordRef.Close();
            exit(NoOfRecords);
        end;
        exit(0);
    end;

    procedure CheckTableRelations()
    var
        RecordDeletion: Record "Record Deletion";
        RecordDeletionRelError: Record "Record Deletion Rel. Error";
        ConfirmManagement: Codeunit "Confirm Management";
        UpdateDialog: Dialog;
        ProcessedCount: Integer;
        TotalCount: Integer;
        CheckingRelationsTxt: Label 'Checking table relations...\Table ID: #1#######\Table name: #2##################\Progress: #3##########', Comment = '%1 = Table ID, %2 = Table name, %3 = Progress in percent';
        CheckRelationsQst: Label 'Do you want to check the table relations of all listed tables?';
    begin
        if not ConfirmManagement.GetResponseOrDefault(CheckRelationsQst, false) then
            exit;

        UpdateDialog.Open(CheckingRelationsTxt);
        RecordDeletionRelError.DeleteAll(false);

        RecordDeletion.SetLoadFields("Table ID");
        RecordDeletion.SetAutoCalcFields("Table Name");
        TotalCount := RecordDeletion.Count();
        if RecordDeletion.FindSet() then
            repeat
                ProcessedCount += 1;
                UpdateDialog.Update(1, Format(RecordDeletion."Table ID"));
                UpdateDialog.Update(2, RecordDeletion."Table Name");
                UpdateDialog.Update(3, Format(ProcessedCount * 100 div TotalCount) + '%');
                CheckTableRelationsForTable(RecordDeletion."Table ID");
            until RecordDeletion.Next() = 0;

        UpdateDialog.Close();
    end;

    // internal (not local) so the test app can run the relation check for one table without the confirm dialog
    internal procedure CheckTableRelationsForTable(TableID: Integer)
    var
        TempRelationField: Record Field temporary;
        RecordRef: RecordRef;
    begin
        // Only normal tables: skips TableType MicrosoftGraph, CRM etc.
        if not IsNormalTable(TableID) then
            exit;

        CollectRelationFields(TableID, TempRelationField);
        if TempRelationField.IsEmpty() then
            exit;

        RecordRef.Open(TableID);
        CheckRelationsForFields(RecordRef, TempRelationField);
        RecordRef.Close();
    end;

    // internal (not local) so the anonymization applies the same table type rule
    internal procedure IsNormalTable(TableID: Integer): Boolean
    var
        TableMetadata: Record "Table Metadata";
    begin
        TableMetadata.SetRange(ID, TableID);
        TableMetadata.SetRange(TableType, TableMetadata.TableType::Normal);
        exit(not TableMetadata.IsEmpty());
    end;

    // Reads the field metadata once per table instead of once per record.
    local procedure CollectRelationFields(TableID: Integer; var TempRelationField: Record Field temporary)
    var
        Field: Record Field;
    begin
        Field.SetRange(TableNo, TableID);
        Field.SetRange(Class, Field.Class::Normal);
        Field.SetRange(ObsoleteState, Field.ObsoleteState::No);
        // System tables cannot be opened for every target type
        Field.SetFilter(RelationTableNo, '1..%1', SystemTableIdStart() - 1);

        // Avoids "Table connection for table type CRM must be registered using RegisterTableConnection or cmdlet New-NAVTableConnection before it can be used"
        if TableID in [5330, 7200] then
            Field.SetFilter("No.", '<> %1', 124);

        if Field.FindSet() then
            repeat
                TempRelationField := Field;
                TempRelationField.Insert(false);
            until Field.Next() = 0;
    end;

    local procedure CheckRelationsForFields(var RecordRef: RecordRef; var TempRelationField: Record Field temporary)
    begin
        if TempRelationField.FindSet() then
            repeat
                CheckRelationsForField(RecordRef, TempRelationField);
            until TempRelationField.Next() = 0;
    end;

    // Opens the related table and resolves the target field once per field, not once per record.
    local procedure CheckRelationsForField(var RecordRef: RecordRef; Field: Record Field)
    var
        RecordRef2: RecordRef;
        FieldRef: FieldRef;
        FieldRef2: FieldRef;
    begin
        // CRM, Graph and other non-normal related tables cannot be opened
        if not IsNormalTable(Field.RelationTableNo) then
            exit;

        RecordRef2.Open(Field.RelationTableNo);
        if not ResolveRelationFieldRef(Field, RecordRef2, FieldRef2) then begin
            RecordRef2.Close();
            exit;
        end;

        FieldRef := RecordRef.Field(Field."No.");
        if (FieldRef.Type() = FieldRef2.Type()) and (FieldRef.Length() = FieldRef2.Length()) then
            if RecordRef.FindSet() then
                repeat
                    CheckFieldRelationForRecord(RecordRef, FieldRef, RecordRef2, FieldRef2);
                until RecordRef.Next() = 0;

        RecordRef2.Close();
    end;

    local procedure ResolveRelationFieldRef(Field: Record Field; var RecordRef2: RecordRef; var FieldRef2: FieldRef): Boolean
    begin
        if Field.RelationFieldNo <> 0 then begin
            FieldRef2 := RecordRef2.Field(Field.RelationFieldNo);
            exit(true);
        end;
        exit(GetPrimaryKeyFieldRef(RecordRef2, FieldRef2));
    end;

    local procedure CheckFieldRelationForRecord(var RecordRef: RecordRef; var FieldRef: FieldRef; var RecordRef2: RecordRef; var FieldRef2: FieldRef)
    begin
        if IsBlankRelationValue(FieldRef) then
            exit;

        CheckRelationExists(RecordRef, FieldRef, RecordRef2, FieldRef2);
    end;

    local procedure IsBlankRelationValue(var FieldRef: FieldRef): Boolean
    var
        GuidValue: Guid;
    begin
        // An empty GUID is formatted as 00000000-0000-..., so it needs its own check
        if FieldRef.Type() = FieldType::GUID then begin
            GuidValue := FieldRef.Value();
            exit(IsNullGuid(GuidValue));
        end;

        exit((Format(FieldRef.Value()) = '') or (Format(FieldRef.Value()) = '0'));
    end;

    local procedure GetPrimaryKeyFieldRef(var RecordRef2: RecordRef; var FieldRef2: FieldRef): Boolean
    var
        PrimaryKeyRef: KeyRef;
    begin
        PrimaryKeyRef := RecordRef2.KeyIndex(1);
        // A composite primary key cannot be matched against a single value
        if PrimaryKeyRef.FieldCount() <> 1 then
            exit(false);

        FieldRef2 := PrimaryKeyRef.FieldIndex(1);
        exit(true);
    end;

    local procedure CheckRelationExists(var RecordRef: RecordRef; var FieldRef: FieldRef; var RecordRef2: RecordRef; var FieldRef2: FieldRef)
    var
        RecordDeletionRelError: Record "Record Deletion Rel. Error";
        EntryNo: Integer;
        NotExistsTxt: Label 'The record %1 refers to the value ''%3'', which does not exist in field ''%2'' of table ''%4''.', Comment = '%1 = Primary key of the source record, %2 = Target field name, %3 = Field value, %4 = Target table name';
    begin
        FieldRef2.SetRange(FieldRef.Value());
        if RecordRef2.FindFirst() then
            exit;

        RecordDeletionRelError.SetRange("Table ID", RecordRef.Number());
        if RecordDeletionRelError.FindLast() then
            EntryNo := RecordDeletionRelError."Entry No." + 1
        else
            EntryNo := 1;

        RecordDeletionRelError.Init();
        RecordDeletionRelError."Table ID" := RecordRef.Number();
        RecordDeletionRelError."Entry No." := EntryNo;
        RecordDeletionRelError."Field No." := FieldRef.Number();
        RecordDeletionRelError.Error := CopyStr(StrSubstNo(NotExistsTxt, Format(RecordRef.GetPosition()), Format(FieldRef2.Name()), Format(FieldRef.Value()), Format(RecordRef2.Name())), 1, 250);
        RecordDeletionRelError.Insert(false);
    end;

    procedure ClearRecordsToDelete()
    var
        RecordDeletion: Record "Record Deletion";
        MarkDeletionRemovedMsg: Label 'The field %1 was cleared for all tables.', Comment = '%1 = FieldCaption of "Delete Records"';
    begin
        ClearSelection();
        Message(MarkDeletionRemovedMsg, RecordDeletion.FieldCaption("Delete Records"));
    end;

    internal procedure ClearSelection()
    var
        RecordDeletion: Record "Record Deletion";
    begin
        RecordDeletion.ModifyAll("Delete Records", false, false);
    end;

    procedure DeleteRecords()
    var
        RecordDeletion: Record "Record Deletion";
        RecordDeletionRelError: Record "Record Deletion Rel. Error";
        RunTrigger: Boolean;
        UpdateDialog: Dialog;
        Selection: Integer;
        OptionsLbl: Label 'Delete records without running table triggers,Delete records and run table triggers';
    begin
        Selection := StrMenu(OptionsLbl, 1);
        if not ProcessDeletionSelection(Selection, RunTrigger) then
            exit;

        UpdateDialog.Open(GetDeletingRecordsText());

        ValidateRecordsMarkedForDeletion(RecordDeletion, UpdateDialog);
        CreateBackupsAndCommit(RecordDeletion, UpdateDialog);
        PerformDeletion(RecordDeletion, RecordDeletionRelError, RunTrigger, UpdateDialog);

        UpdateDialog.Close();
        ShowDeletionSuccessMessage(RecordDeletion);
    end;

    local procedure ProcessDeletionSelection(Selection: Integer; var RunTrigger: Boolean): Boolean
    begin
        case Selection of
            0: // Cancelled
                exit(false);
            1: // Without trigger
                Clear(RunTrigger);
            2: // With trigger
                RunTrigger := true;
        end;
        exit(true);
    end;

    local procedure GetDeletingRecordsText(): Text
    var
        DeletingRecordsTxt: Label 'Deleting records...\Table ID: #1#######', Comment = '%1 = Table ID';
    begin
        exit(DeletingRecordsTxt);
    end;

    local procedure ValidateRecordsMarkedForDeletion(var RecordDeletion: Record "Record Deletion"; var UpdateDialog: Dialog)
    var
        NoRecsFoundErr: Label 'No tables are marked for deletion. Select the field %1 for the tables whose records you want to delete, and then run this action again.',
                        Comment = '%1 = FieldCaption of "Delete Records"';
    begin
        RecordDeletion.SetRange("Delete Records", true);
        if RecordDeletion.IsEmpty() then begin
            UpdateDialog.Close();
            Error(NoRecsFoundErr, RecordDeletion.FieldCaption("Delete Records"));
        end;

        CheckTablesAreDeletable(RecordDeletion);
        ConfirmDeletion(RecordDeletion, UpdateDialog);
    end;

    // The backups are committed before the deletion, so they survive an error during the deletion.
    local procedure CreateBackupsAndCommit(var RecordDeletion: Record "Record Deletion"; var UpdateDialog: Dialog)
    var
        BackupCount: Integer;
        CancelledByUserErr: Label 'The operation was cancelled by the user.';
    begin
        if not CreateBackupsBeforeDeletion(RecordDeletion, UpdateDialog, BackupCount) then begin
            UpdateDialog.Close();
            Error(CancelledByUserErr);
        end;

        if BackupCount > 0 then
            Commit();
    end;

    local procedure SystemTableIdStart(): Integer
    begin
        exit(2000000000);
    end;

    // Tables of the Admin Toolbox itself (audit log, backups, deletion list, anonymization fields) and the system tables are never deleted or anonymized.
    internal procedure IsTableProtected(TableID: Integer): Boolean
    begin
        if TableID >= SystemTableIdStart() then
            exit(true);

        exit(TableID in [
            Database::"Admin Toolbox Setup", Database::"Audit Log Entry", Database::"Field Change History", Database::"Deletion Profile", Database::"Deletion Profile Line", Database::"Deletion Preview Buffer", Database::"Deletion Dependency Buffer", Database::"Dependency Match",
            Database::"Record Anonymization Field", Database::"Record Deletion", Database::"Record Deletion Rel. Error", Database::"Table Backup"]);
    end;

    local procedure CheckTablesAreDeletable(var RecordDeletion: Record "Record Deletion")
    var
        ProtectedTables: Text;
        ProtectedTablesErr: Label 'The following tables belong to the Admin Toolbox or to the system and cannot be deleted: %1.\\Clear the field %2 for these tables and try again.', Comment = '%1 = Table names, %2 = FieldCaption of "Delete Records"';
    begin
        RecordDeletion.SetRange("Delete Records", true);
        RecordDeletion.SetLoadFields("Table ID");
        if RecordDeletion.FindSet() then
            repeat
                if IsTableProtected(RecordDeletion."Table ID") then begin
                    if ProtectedTables <> '' then
                        ProtectedTables += ', ';
                    ProtectedTables += StrSubstNo('%1 %2', RecordDeletion."Table ID", GetTableCaption(RecordDeletion."Table ID"));
                end;
            until RecordDeletion.Next() = 0;
        RecordDeletion.SetLoadFields();

        if ProtectedTables <> '' then
            Error(ProtectedTablesErr, ProtectedTables, RecordDeletion.FieldCaption("Delete Records"));
    end;

    local procedure ConfirmDeletion(var RecordDeletion: Record "Record Deletion"; var UpdateDialog: Dialog)
    var
        ConfirmManagement: Codeunit "Confirm Management";
        CancelledByUserErr: Label 'The operation was cancelled by the user.';
        DeleteRecordsQst: Label '%1 table(s) are marked for deletion. All records in these tables will be permanently deleted.\\Do you want to continue?', Comment = '%1 = No. of tables';
        ConfirmMessage: Text;
    begin
        ConfirmMessage := StrSubstNo(DeleteRecordsQst, RecordDeletion.Count());
        if not ConfirmManagement.GetResponseOrDefault(ConfirmMessage, false) then begin
            UpdateDialog.Close();
            Error(CancelledByUserErr);
        end;
    end;

    // internal (not local) so the test app can run the deletion without the StrMenu and confirm dialogs
    internal procedure PerformDeletion(var RecordDeletion: Record "Record Deletion"; var RecordDeletionRelError: Record "Record Deletion Rel. Error"; RunTrigger: Boolean; var UpdateDialog: Dialog)
    var
        AuditLogMgt: Codeunit "Audit Log Mgt.";
        RecordRef: RecordRef;
        AuditLogOperationType: Enum "Audit Log Operation Type";
        AuditLogStatus: Enum "Audit Log Status";
        RecordCount: Integer;
        TableAuditLogEntryNo: Integer;
        DeletedRecordsLbl: Label 'Deleted all records from table %1 (%2)', Comment = '%1 = Table ID, %2 = Record count';
    begin
        // Never touch tables that are not marked for deletion, even if the caller passes an unfiltered record
        RecordDeletion.SetRange("Delete Records", true);
        CheckTablesAreDeletable(RecordDeletion);
        if RecordDeletion.FindSet() then
            repeat
                UpdateDialog.Update(1, Format(RecordDeletion."Table ID"));
                RecordRef.Open(RecordDeletion."Table ID");

                RecordCount := RecordRef.Count();

                // Start audit log for this table deletion
                TableAuditLogEntryNo := AuditLogMgt.StartOperation(
                    AuditLogOperationType::Delete,
                    RecordDeletion."Table ID",
                    StrSubstNo(DeletedRecordsLbl, RecordDeletion."Table ID", RecordCount),
                    'Admin Toolbox - Delete Records');

                RecordRef.DeleteAll(RunTrigger);

                // Complete audit log for this table
                AuditLogMgt.CompleteOperation(TableAuditLogEntryNo, AuditLogStatus::Success, RecordCount, 0, '');

                RecordRef.Close();
                RecordDeletionRelError.SetRange("Table ID", RecordDeletion."Table ID");
                RecordDeletionRelError.DeleteAll(false);
            until RecordDeletion.Next() = 0;
    end;

    // internal (not local) so the test app can create the backups without the confirm dialogs.
    // Returns false if the user cancels because of tables with field types that cannot be backed up.
    internal procedure CreateBackupsBeforeDeletion(var RecordDeletion: Record "Record Deletion"; var UpdateDialog: Dialog; var BackupCount: Integer): Boolean
    var
        AdminToolboxSetup: Record "Admin Toolbox Setup";
        ContinueDeletion: Boolean;
    begin
        BackupCount := 0;
        RecordDeletion.SetRange("Delete Records", true);
        CheckTablesAreDeletable(RecordDeletion);
        InitializeBackupSetup(AdminToolboxSetup);

        if not AdminToolboxSetup."Auto Backup Before Deletion" then
            exit(true);

        // This scope owns the dialog while both confirmation prompts are displayed.
        UpdateDialog.Close();
        ContinueDeletion := ConfirmAndCreateBackups(RecordDeletion, AdminToolboxSetup, BackupCount);
        UpdateDialog.Open(GetDeletingRecordsText());
        exit(ContinueDeletion);
    end;

    local procedure ConfirmAndCreateBackups(var RecordDeletion: Record "Record Deletion"; AdminToolboxSetup: Record "Admin Toolbox Setup"; var BackupCount: Integer): Boolean
    var
        TableBackupMgt: Codeunit "Table Backup Mgt.";
        BackupOperationType: Enum "Backup Operation Type";
    begin
        if not ConfirmBackupCreation(AdminToolboxSetup) then
            exit(true);
        if not ConfirmTablesWithUnsupportedFields(RecordDeletion, TableBackupMgt) then
            exit(false);

        BackupCount := CreateBackupsForTables(RecordDeletion, AdminToolboxSetup, TableBackupMgt, BackupOperationType);
        ShowBackupCompletionMessage(BackupCount);
        exit(true);
    end;

    // One question for all flagged tables that contain field types that are skipped by the backup (BLOB, Media, RecordID, ...)
    local procedure ConfirmTablesWithUnsupportedFields(var RecordDeletion: Record "Record Deletion"; var TableBackupMgt: Codeunit "Table Backup Mgt."): Boolean
    var
        ConfirmManagement: Codeunit "Confirm Management";
        AffectedTables: Text;
        UnsupportedFieldsQst: Label 'The following tables contain fields of a type that cannot be backed up (for example BLOB, Media or RecordID): %1.\\These fields are skipped in the backup and cannot be restored.\\Do you want to continue?', Comment = '%1 = Table names';
    begin
        if RecordDeletion.FindSet() then
            repeat
                if TableBackupMgt.TableHasUnsupportedFields(RecordDeletion."Table ID") then begin
                    if AffectedTables <> '' then
                        AffectedTables += ', ';
                    AffectedTables += StrSubstNo('%1 %2', RecordDeletion."Table ID", GetTableCaption(RecordDeletion."Table ID"));
                end;
            until RecordDeletion.Next() = 0;

        if AffectedTables = '' then
            exit(true);

        exit(ConfirmManagement.GetResponseOrDefault(StrSubstNo(UnsupportedFieldsQst, AffectedTables), true));
    end;

    local procedure InitializeBackupSetup(var AdminToolboxSetup: Record "Admin Toolbox Setup")
    var
        BackupType: Enum "Backup Type";
    begin
        if not AdminToolboxSetup.Get() then begin
            AdminToolboxSetup.Init();
            AdminToolboxSetup."Auto Backup Before Deletion" := true;
            AdminToolboxSetup."Prompt for Backup" := true;
            AdminToolboxSetup."Auto Backup Type" := BackupType::"JSON Export";
            AdminToolboxSetup.Insert(true);
        end;
    end;

    local procedure ConfirmBackupCreation(var AdminToolboxSetup: Record "Admin Toolbox Setup"): Boolean
    var
        ConfirmManagement: Codeunit "Confirm Management";
        BackupSkippedMsg: Label 'No backup was created. The records will be deleted without a backup.';
        CreateBackupQst: Label 'Do you want to create a backup of the tables before the records are deleted?\\A backup is recommended so that the data can be restored if needed.';
    begin
        if not AdminToolboxSetup."Prompt for Backup" then
            exit(true);

        if not ConfirmManagement.GetResponseOrDefault(CreateBackupQst, true) then begin
            Message(BackupSkippedMsg);
            exit(false);
        end;

        exit(true);
    end;

    local procedure CreateBackupsForTables(var RecordDeletion: Record "Record Deletion"; var AdminToolboxSetup: Record "Admin Toolbox Setup"; var TableBackupMgt: Codeunit "Table Backup Mgt."; BackupOperationType: Enum "Backup Operation Type"): Integer
    var
        BackupType: Enum "Backup Type";
        BackupCount: Integer;
        BackupTypeToUse: Enum "Backup Type";
        AutoBackupLbl: Label 'Auto backup before deletion of table %1', Comment = '%1 = Table ID';
    begin
        // Ensure a valid backup type is used (fallback to JSON Export if not set)
        BackupTypeToUse := AdminToolboxSetup."Auto Backup Type";
        // Check if BackupType is 0 (blank/unset) or invalid
        if BackupTypeToUse.AsInteger() = 0 then
            BackupTypeToUse := BackupType::"JSON Export";

        if RecordDeletion.FindSet() then
            repeat
                TableBackupMgt.CreateBackup(
                    RecordDeletion."Table ID",
                    BackupTypeToUse,
                    BackupOperationType::"Before Deletion",
                    StrSubstNo(AutoBackupLbl, RecordDeletion."Table ID"),
                    false);
                BackupCount += 1;
            until RecordDeletion.Next() = 0;

        exit(BackupCount);
    end;

    local procedure ShowBackupCompletionMessage(BackupCount: Integer)
    var
        BackupsCreatedMsg: Label '%1 backup(s) were created before deletion.', Comment = '%1 = No. of backups';
    begin
        if BackupCount > 0 then
            Message(BackupsCreatedMsg, BackupCount);
    end;

    local procedure ShowDeletionSuccessMessage(var RecordDeletion: Record "Record Deletion")
    var
        DeletionSuccessMsg: Label 'The records of %1 table(s) were deleted successfully.', Comment = '%1 = No. of tables';
    begin
        Message(DeletionSuccessMsg, RecordDeletion.Count());
    end;

    procedure InsertUpdateTables()
    var
        AllObjWithCaption: Record AllObjWithCaption;
        RecordDeletion: Record "Record Deletion";
        UpdateDialog: Dialog;
        CurrRec, NoOfRecs : Integer;
        NoRecordFoundMsg: Label 'No records were found in table %1.', Comment = '%1 = Table Caption';
        ProcessingDataTxt: Label 'Updating the table list... @1@@@@@@';
        UpdateFinishedMsg: Label 'The table list was updated successfully (%1 tables).', Comment = '%1 = No. of tables';

    begin
        AllObjWithCaption.SetRange("Object Type", AllObjWithCaption."Object Type"::Table);
        // Do not include system tables
        AllObjWithCaption.SetFilter("Object ID", '< %1', SystemTableIdStart());
        if AllObjWithCaption.FindSet() then begin
            UpdateDialog.Open(ProcessingDataTxt);
            NoOfRecs := AllObjWithCaption.Count();
            repeat
                CurrRec += 1;
                if NoOfRecs <= 100 then
                    UpdateDialog.Update(1, (CurrRec / NoOfRecs * 10000) div 1)
                else
                    if CurrRec mod (NoOfRecs div 100) = 0 then
                        UpdateDialog.Update(1, (CurrRec / NoOfRecs * 10000) div 1);

                RecordDeletion.Init();
                RecordDeletion."Table ID" := AllObjWithCaption."Object ID";
                RecordDeletion.Company := CopyStr(CompanyName(), 1, MaxStrLen(RecordDeletion.Company));
                if IsTableProtected(RecordDeletion."Table ID") then
                    continue;
                if not RecordDeletion.Insert(false) then
                    continue; // Ignore if already exists
            until AllObjWithCaption.Next() = 0;
            Message(UpdateFinishedMsg, CurrRec);
        end else
            Message(NoRecordFoundMsg, AllObjWithCaption.TableCaption());
    end;

    procedure OpenTable(TableId: Integer)
    var
        Url2Txt: Label '%1&table=%2', Comment = '%1 = Web URL, %2 = Table ID';
        UrlTxt: Label '%1/?table=%2', Comment = '%1 = Web URL, %2 = Table ID';
        WebUrl: Text;
    begin
        WebUrl := System.GetUrl(ClientType::Web);
        if WebUrl.Contains('?') then
            WebUrl := StrSubstNo(Url2Txt, WebUrl, TableId)
        else
            WebUrl := StrSubstNo(UrlTxt, WebUrl, TableId);
        Hyperlink(WebUrl);
    end;

    procedure PublishApp()
    var
        Selection: Integer;
        InstructionsLbl: Label 'Publishing an app requires the external deployer to be installed on the server instance. Select how you want to proceed.';
        OptionsLbl: Label 'Continue publishing (opens a new browser tab),Learn how to install the external deployer';
        PageUrlTxt: Label '%1/?page=%2', Comment = '%1 = Web URL, %2 = Page ID';
        WebUrl: Text;
    begin
        Selection := StrMenu(OptionsLbl, 1, InstructionsLbl);
        case Selection of
            1:
                begin
                    WebUrl := StrSubstNo(PageUrlTxt, System.GetUrl(ClientType::Web), 2507);
                    Hyperlink(WebUrl);
                end;
            2:
                OpenDeployerReadme();
            else
                exit;
        // Error(CancelledByUserErr);
        end;
    end;

    procedure SetSuggestedTable(TableID: Integer)
    var
        RecordDeletion: Record "Record Deletion";
    begin
        if IsTableProtected(TableID) then
            exit;

        if RecordDeletion.Get(TableID) then begin
            RecordDeletion."Delete Records" := true;
            RecordDeletion.Modify(false);
        end;
    end;

    procedure SuggestRecordsToDelete()
    var
        Selection: Integer;
        OptionsLbl: Label 'Suggest all transactional tables for deletion,Suggest unlicensed partner or custom tables for deletion';
    begin
        Selection := StrMenu(OptionsLbl, 1);
        case Selection of
            1: // Transactional
                SuggestTransactionalRecordsToDelete();
            2: // Unlicensed
                SuggestUnlicensedPartnerOrCustomRecordsToDelete();
        end;
    end;

    procedure SuggestUnlicensedPartnerOrCustomRecordsToDelete()
    var
        ConfirmManagement: Codeunit "Confirm Management";
        PowershellMgt: Codeunit "Powershell Mgt.";
        RecsSuggestedCount: Integer;
        ImportCustLicenseQst: Label 'A developer license is currently imported. This function is intended for use with a customer license.\\Do you want to import a different license now?';
        ImportLicenseQst: Label 'A developer license is required to delete the marked unlicensed records.\\Do you want to import a different license now?';
        RecordsSuggestedMsg: Label '%1 unlicensed partner or custom tables were suggested for deletion.', Comment = '%1 = No. of suggested tables';
    begin
#if OnPrem
        PromptForLicenseImportIfDeveloperLicense(PowershellMgt, ImportCustLicenseQst);
#endif

        RecsSuggestedCount := SuggestUnlicensedCustomTables();

        Message(RecordsSuggestedMsg, RecsSuggestedCount);
#if OnPrem
        if ConfirmManagement.GetResponseOrDefault(ImportLicenseQst, false) then
            PowershellMgt.ImportLicense();
#endif
    end;

    local procedure PromptForLicenseImportIfDeveloperLicense(var PowershellMgt: Codeunit "Powershell Mgt."; PromptMessage: Text)
    var
        ConfirmManagement: Codeunit "Confirm Management";
    begin
        if IsDeveloperLicense() then
            if ConfirmManagement.GetResponseOrDefault(PromptMessage, false) then
                PowershellMgt.ImportLicense();
    end;

    local procedure SuggestUnlicensedCustomTables(): Integer
    var
        RecordDeletion: Record "Record Deletion";
        RecsSuggestedCount: Integer;
    begin
        RecordDeletion.SetFilter("Table ID", '> %1', 49999);
        if RecordDeletion.FindSet(false) then
            repeat
                if ShouldSuggestTable(RecordDeletion."Table ID") then begin
                    SetSuggestedTable(RecordDeletion."Table ID");
                    RecsSuggestedCount += 1;
                end;
            until RecordDeletion.Next() = 0;
        exit(RecsSuggestedCount);
    end;

    local procedure ShouldSuggestTable(TableID: Integer): Boolean
    begin
        if IsRecordStandardTable(TableID) then
            exit(false);
        if IsRecordInLicense(TableID) then
            exit(false);
        exit(true);
    end;

    procedure ViewRecords(RecordDeletion: Record "Record Deletion")
    begin
        Hyperlink(GetUrl(ClientType::Current, CompanyName(), ObjectType::Table, RecordDeletion."Table ID"));
    end;

    internal procedure GetTableCaption(TableID: Integer): Text[249]
    var
        AllObjWithCaption: Record AllObjWithCaption;
    begin
        AllObjWithCaption.SetRange("Object Type", AllObjWithCaption."Object Type"::Table);
        AllObjWithCaption.SetRange("Object ID", TableID);
        if AllObjWithCaption.FindFirst() then
            exit(AllObjWithCaption."Object Caption");
        exit('');
    end;

#if OnPrem
    [Scope('OnPrem')]
    internal procedure IsDeveloperLicense(): Boolean
    var

        LicenseInformation: Record "License Information";
        EnvironmentInformation: Codeunit "Environment Information";
    begin
        if not EnvironmentInformation.IsOnPrem() then
            exit(false);
        LicenseInformation.SetFilter(Text, '@*solution developer*');
        exit(not LicenseInformation.IsEmpty());
    end;
#endif

    local procedure IsRecordInLicense(TableID: Integer): Boolean
    var
        LicensePermission: Record "License Permission";
    begin
        // LicensePermission.Get(LicensePermission."Object Type"::Table, TableID);
        if not LicensePermission.Get(LicensePermission."Object Type"::TableData, TableID) then
            exit(false);

        if (LicensePermission."Read Permission" = LicensePermission."Read Permission"::" ") and
            (LicensePermission."Insert Permission" = LicensePermission."Insert Permission"::" ") and
            (LicensePermission."Modify Permission" = LicensePermission."Modify Permission"::" ") and
            (LicensePermission."Delete Permission" = LicensePermission."Delete Permission"::" ") and
            (LicensePermission."Execute Permission" = LicensePermission."Execute Permission"::" ")
        then
            exit(false)
        else
            exit(true);
    end;

    local procedure IsRecordStandardTable(TableID: Integer): Boolean
    begin
        if IsGermanLocalization(TableID) then
            exit(true);

        if IsSpanishLocalization(TableID) then
            exit(true);

        if IsManufacturingTable(TableID) then
            exit(true);

        if IsMicrosoftLocalization(TableID) then
            exit(true);

        exit(false);
    end;

    local procedure IsGermanLocalization(TableID: Integer): Boolean
    begin
        // German localization (5005270 - 5005363)
        exit((TableID >= 5005270) and (TableID <= 5005363));
    end;

    local procedure IsSpanishLocalization(TableID: Integer): Boolean
    begin
        // Spanish localization (7000002 - 7000024)
        exit((TableID >= 7000002) and (TableID <= 7000024));
    end;

    local procedure IsManufacturingTable(TableID: Integer): Boolean
    begin
        // Manufacturing (99000750 - 99008535)
        exit((TableID >= Database::"Work Shift") and (TableID <= 99008535));
    end;

    local procedure IsMicrosoftLocalization(TableID: Integer): Boolean
    begin
        // Microsoft Localizations (100000 - 999999)
        exit((TableID >= 100000) and (TableID <= 999999));
    end;

    local procedure OpenDeployerReadme()
    begin
        Hyperlink('https://github.com/wbrakowski/Admin-Toolbox-OnPrem/blob/main/README.md#how-to-install-the-external-deployer');
    end;

    internal procedure OpenReadme()
    begin
        Hyperlink('https://github.com/wbrakowski/Admin-Tool-OnPrem/blob/main/README.md');
    end;

    internal procedure OpenTableEditor(TableNo: Integer)
    var
        TableEditor: Page "Table Editor";
    begin
        TableEditor.SetParameters(TableNo);
        TableEditor.Run();
    end;

#if OnPrem
    [Scope('OnPrem')]
    internal procedure ShowDevLicenseMessageIfNeeded()
    var
        AdminToolboxSetup: Record "Admin Toolbox Setup";
        AdminToolMgt: Codeunit "Admin Tool Mgt.";
        DevLicenseMsg: Label 'A developer license is currently active.';
    begin
        if not AdminToolboxSetup.Get() then
            exit;

        if AdminToolMgt.IsDeveloperLicense() and AdminToolboxSetup."Developer License Warning" then
            Message(DevLicenseMsg);
    end;
#endif

    local procedure SuggestTransactionalRecordsToDelete()
    var
        RecordDeletion: Record "Record Deletion";
        AfterSuggestionDeleteCount, BeforeSuggestionDeleteCount : Integer;
        RecordsWereSuggestedMsg: Label '%1 tables were suggested for deletion.', Comment = '%1 = No. of suggested tables';
    begin
        RecordDeletion.SetRange("Delete Records", true);
        BeforeSuggestionDeleteCount := RecordDeletion.Count();

        SetSuggestedTablesForDeletion();

        RecordDeletion.SetRange("Delete Records", true);
        AfterSuggestionDeleteCount := RecordDeletion.Count();
        Message(RecordsWereSuggestedMsg, AfterSuggestionDeleteCount - BeforeSuggestionDeleteCount);
    end;

    local procedure SetSuggestedTablesForDeletion()
    var
        TableIDs: List of [Integer];
        TableID: Integer;
    begin
        GetSuggestions("Deletion Profile Source"::"All", TableIDs);
        foreach TableID in TableIDs do
            SetSuggestedTable(TableID);
    end;

    internal procedure GetSuggestions(Source: Enum "Deletion Profile Source"; var TableIDs: List of [Integer])
    begin
        Clear(TableIDs);
        if Source in [Source::"All", Source::"Finance"] then
            CollectFinanceTables(TableIDs);
        if Source in [Source::"All", Source::"Sales"] then
            CollectSalesTables(TableIDs);
        if Source in [Source::"All", Source::"Purchase"] then
            CollectPurchaseTables(TableIDs);
        if Source in [Source::"All", Source::"Inventory"] then
            CollectInventoryTables(TableIDs);
        CollectOperations(Source, TableIDs);
    end;

    local procedure CollectOperations(Source: Enum "Deletion Profile Source"; var TableIDs: List of [Integer])
    begin
        if Source in [Source::"All", Source::"Service"] then
            CollectServiceTables(TableIDs);
        if Source in [Source::"All", Source::"Warehouse"] then
            CollectWarehouseTables(TableIDs);
        if Source in [Source::"All", Source::"Job"] then
            CollectJobTables(TableIDs);
        if Source in [Source::"All", Source::"Manufacturing"] then
            CollectManufacturingTables(TableIDs);
        if Source in [Source::"All", Source::"CRM"] then
            CollectCRMTables(TableIDs);
        if Source in [Source::"All", Source::"Other"] then
            CollectOtherTables(TableIDs);
    end;

    local procedure CollectFinanceTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"VAT Registration Log");
        TableIDs.Add(Database::"Bank Acc. Reconciliation Line");
        TableIDs.Add(Database::"Bank Acc. Reconciliation");
        TableIDs.Add(Database::"Bank Account Ledger Entry");
        TableIDs.Add(Database::"Bank Account Statement Line");
        TableIDs.Add(Database::"Bank Account Statement");
        TableIDs.Add(Database::"Bank Stmt Multiple Match Line");
        TableIDs.Add(Database::"Cash Flow Manual Revenue");
        TableIDs.Add(Database::"Cash Flow Manual Expense");
        TableIDs.Add(Database::"Cash Flow Forecast Entry");
        TableIDs.Add(Database::"Cash Flow Worksheet Line");
        TableIDs.Add(Database::"Certificate of Supply");
        TableIDs.Add(Database::"Change Log Entry");
        TableIDs.Add(Database::"Check Ledger Entry");
        TableIDs.Add(Database::"Cost Budget Entry");
        TableIDs.Add(Database::"Cost Budget Register");
        TableIDs.Add(Database::"Cost Entry");
        TableIDs.Add(Database::"Cost Journal Line");
        TableIDs.Add(Database::"Cost Register");
        TableIDs.Add(Database::"Credit Trans Re-export History");
        TableIDs.Add(Database::"Credit Transfer Entry");
        TableIDs.Add(Database::"Credit Transfer Register");
        TableIDs.Add(Database::"Cust. Ledger Entry");
        TableIDs.Add(Database::"Date Compr. Register");
        TableIDs.Add(Database::"Detailed Cust. Ledg. Entry");
        TableIDs.Add(Database::"Detailed Vendor Ledg. Entry");
        TableIDs.Add(Database::"Direct Debit Collection Entry");
        TableIDs.Add(Database::"Direct Debit Collection");
        TableIDs.Add(Database::"Exch. Rate Adjmt. Reg.");
        TableIDs.Add(Database::"FA G/L Posting Buffer");
        TableIDs.Add(Database::"FA Ledger Entry");
        TableIDs.Add(Database::"FA Register");
        TableIDs.Add(Database::"Fin. Charge Comment Line");
        TableIDs.Add(Database::"Finance Charge Memo Header");
        TableIDs.Add(Database::"Finance Charge Memo Line");
        TableIDs.Add(Database::"G/L - Item Ledger Relation");
        TableIDs.Add(Database::"G/L Budget Entry");
        TableIDs.Add(Database::"G/L Budget Name");
        TableIDs.Add(Database::"G/L Entry - VAT Entry Link");
        TableIDs.Add(Database::"G/L Entry");
        TableIDs.Add(Database::"G/L Register");
        TableIDs.Add(Database::"Gen. Jnl. Allocation");
        TableIDs.Add(Database::"Gen. Journal Line");
        TableIDs.Add(Database::"Ins. Coverage Ledger Entry");
        TableIDs.Add(Database::"Insurance Register");
        TableIDs.Add(Database::"Issued Fin. Charge Memo Header");
        TableIDs.Add(Database::"Issued Fin. Charge Memo Line");
        TableIDs.Add(Database::"Issued Reminder Header");
        TableIDs.Add(Database::"Issued Reminder Line");
        TableIDs.Add(Database::"Payable Vendor Ledger Entry");
        TableIDs.Add(Database::"Payment Application Proposal");
        TableIDs.Add(Database::"Payment Export Data");
        TableIDs.Add(Database::"Payment Jnl. Export Error Text");
        TableIDs.Add(Database::"Payment Matching Details");
        TableIDs.Add(Database::"Post Value Entry to G/L");
        TableIDs.Add(Database::"Posted Payment Recon. Hdr");
        TableIDs.Add(Database::"Posted Payment Recon. Line");
        TableIDs.Add(Database::"Reminder Comment Line");
        TableIDs.Add(Database::"Reminder Header");
        TableIDs.Add(Database::"Reminder Line");
        TableIDs.Add(Database::"Reminder/Fin. Charge Entry");
        TableIDs.Add(Database::"Reversal Entry");
        TableIDs.Add(Database::"Rounding Residual Buffer");
        TableIDs.Add(Database::"VAT Entry");
        TableIDs.Add(Database::"VAT Rate Change Log Entry");
        TableIDs.Add(Database::"VAT Report Header");
        TableIDs.Add(Database::"VAT Report Line");
        TableIDs.Add(Database::"VAT Report Line Relation");
        TableIDs.Add(Database::"VAT Report Error Log");
        TableIDs.Add(Database::"Vendor Ledger Entry");
    end;

    local procedure CollectSalesTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Returns-Related Document");
        TableIDs.Add(Database::"Return Receipt Header");
        TableIDs.Add(Database::"Return Receipt Line");
        TableIDs.Add(Database::"Sales Comment Line Archive");
        TableIDs.Add(Database::"Sales Comment Line");
        TableIDs.Add(Database::"Sales Cr.Memo Header");
        TableIDs.Add(Database::"Sales Cr.Memo Line");
        TableIDs.Add(Database::"Sales Header Archive");
        TableIDs.Add(Database::"Sales Header");
        TableIDs.Add(Database::"Sales Invoice Header");
        TableIDs.Add(Database::"Sales Invoice Line");
        TableIDs.Add(Database::"Sales Line Archive");
        TableIDs.Add(Database::"Sales Line");
        TableIDs.Add(Database::"Sales Planning Line");
        TableIDs.Add(Database::"Sales Shipment Header");
        TableIDs.Add(Database::"Sales Shipment Line");
    end;

    local procedure CollectPurchaseTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Purch. Comment Line Archive");
        TableIDs.Add(Database::"Purch. Comment Line");
        TableIDs.Add(Database::"Purch. Cr. Memo Hdr.");
        TableIDs.Add(Database::"Purch. Cr. Memo Line");
        TableIDs.Add(Database::"Purch. Inv. Header");
        TableIDs.Add(Database::"Purch. Inv. Line");
        TableIDs.Add(Database::"Purch. Rcpt. Header");
        TableIDs.Add(Database::"Purch. Rcpt. Line");
        TableIDs.Add(Database::"Purchase Header Archive");
        TableIDs.Add(Database::"Purchase Header");
        TableIDs.Add(Database::"Purchase Line Archive");
        TableIDs.Add(Database::"Purchase Line");
        TableIDs.Add(Database::"Return Shipment Header");
        TableIDs.Add(Database::"Return Shipment Line");
    end;

    local procedure CollectInventoryTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Avg. Cost Adjmt. Entry Point");
        TableIDs.Add(Database::"Inventory Adjmt. Entry (Order)");
        TableIDs.Add(Database::"Inventory Period Entry");
        TableIDs.Add(Database::"Inventory Report Entry");
        TableIDs.Add(Database::"Item Analysis View Budg. Entry");
        TableIDs.Add(Database::"Item Analysis View Entry");
        TableIDs.Add(Database::"Item Analysis View");
        TableIDs.Add(Database::"Item Application Entry History");
        TableIDs.Add(Database::"Item Application Entry");
        TableIDs.Add(Database::"Item Budget Entry");
        TableIDs.Add(Database::"Item Charge Assignment (Purch)");
        TableIDs.Add(Database::"Item Charge Assignment (Sales)");
        TableIDs.Add(Database::"Item Entry Relation");
        TableIDs.Add(Database::"Item Journal Line");
        TableIDs.Add(Database::"Item Ledger Entry");
        TableIDs.Add(Database::"Item Register");
        TableIDs.Add(Database::"Item Tracking Comment");
        TableIDs.Add(Database::"Lot No. Information");
        TableIDs.Add(Database::"Phys. Inventory Ledger Entry");
        TableIDs.Add(Database::"Serial No. Information");
        TableIDs.Add(Database::"Tracking Specification");
        TableIDs.Add(Database::"Transfer Header");
        TableIDs.Add(Database::"Transfer Line");
        TableIDs.Add(Database::"Transfer Receipt Header");
        TableIDs.Add(Database::"Transfer Receipt Line");
        TableIDs.Add(Database::"Transfer Shipment Header");
        TableIDs.Add(Database::"Transfer Shipment Line");
        TableIDs.Add(Database::"Value Entry Relation");
        TableIDs.Add(Database::"Value Entry");
    end;

    local procedure CollectServiceTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Contract Change Log");
        TableIDs.Add(Database::"Contract Gain/Loss Entry");
        TableIDs.Add(Database::"Contract/Service Discount");
        TableIDs.Add(Database::"Filed Contract Line");
        TableIDs.Add(Database::"Filed Service Contract Header");
        TableIDs.Add(Database::"Loaner Entry");
        TableIDs.Add(Database::"Maintenance Ledger Entry");
        TableIDs.Add(Database::"Maintenance Registration");
        TableIDs.Add(Database::"Service Comment Line");
        TableIDs.Add(Database::"Service Contract Header");
        TableIDs.Add(Database::"Service Contract Line");
        TableIDs.Add(Database::"Service Cr.Memo Header");
        TableIDs.Add(Database::"Service Cr.Memo Line");
        TableIDs.Add(Database::"Service Document Log");
        TableIDs.Add(Database::"Service Document Register");
        TableIDs.Add(Database::"Service Header");
        TableIDs.Add(Database::"Service Invoice Header");
        TableIDs.Add(Database::"Service Invoice Line");
        TableIDs.Add(Database::"Service Item Component");
        TableIDs.Add(Database::"Service Item Line");
        TableIDs.Add(Database::"Service Item Log");
        TableIDs.Add(Database::"Service Item");
        TableIDs.Add(Database::"Service Ledger Entry");
        TableIDs.Add(Database::"Service Line Price Adjmt.");
        TableIDs.Add(Database::"Service Line");
        TableIDs.Add(Database::"Service Order Allocation");
        TableIDs.Add(Database::"Service Register");
        TableIDs.Add(Database::"Service Shipment Header");
        TableIDs.Add(Database::"Service Shipment Item Line");
        TableIDs.Add(Database::"Service Shipment Line");
        TableIDs.Add(Database::"Warranty Ledger Entry");
    end;

    local procedure CollectWarehouseTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Internal Movement Header");
        TableIDs.Add(Database::"Internal Movement Line");
        TableIDs.Add(Database::"Posted Invt. Pick Header");
        TableIDs.Add(Database::"Posted Invt. Pick Line");
        TableIDs.Add(Database::"Posted Invt. Put-away Header");
        TableIDs.Add(Database::"Posted Invt. Put-away Line");
        TableIDs.Add(Database::"Posted Whse. Receipt Header");
        TableIDs.Add(Database::"Posted Whse. Receipt Line");
        TableIDs.Add(Database::"Posted Whse. Shipment Header");
        TableIDs.Add(Database::"Posted Whse. Shipment Line");
        TableIDs.Add(Database::"Registered Invt. Movement Hdr.");
        TableIDs.Add(Database::"Registered Invt. Movement Line");
        TableIDs.Add(Database::"Registered Whse. Activity Hdr.");
        TableIDs.Add(Database::"Registered Whse. Activity Line");
        TableIDs.Add(Database::"Warehouse Activity Header");
        TableIDs.Add(Database::"Warehouse Activity Line");
        TableIDs.Add(Database::"Warehouse Entry");
        TableIDs.Add(Database::"Warehouse Journal Line");
        TableIDs.Add(Database::"Warehouse Receipt Header");
        TableIDs.Add(Database::"Warehouse Receipt Line");
        TableIDs.Add(Database::"Warehouse Register");
        TableIDs.Add(Database::"Warehouse Request");
        TableIDs.Add(Database::"Warehouse Shipment Header");
        TableIDs.Add(Database::"Warehouse Shipment Line");
        TableIDs.Add(Database::"Whse. Internal Pick Header");
        TableIDs.Add(Database::"Whse. Internal Pick Line");
        TableIDs.Add(Database::"Whse. Internal Put-away Header");
        TableIDs.Add(Database::"Whse. Internal Put-away Line");
        TableIDs.Add(Database::"Whse. Item Entry Relation");
        TableIDs.Add(Database::"Whse. Item Tracking Line");
        TableIDs.Add(Database::"Whse. Pick Request");
        TableIDs.Add(Database::"Whse. Put-away Request");
        TableIDs.Add(Database::"Whse. Worksheet Line");
    end;

    local procedure CollectJobTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Job Entry No.");
        TableIDs.Add(Database::"Job Journal Line");
        TableIDs.Add(Database::"Job Ledger Entry");
        TableIDs.Add(Database::"Job Planning Line Invoice");
        TableIDs.Add(Database::"Job Planning Line");
        TableIDs.Add(Database::"Job Queue Log Entry");
        TableIDs.Add(Database::"Job Register");
        TableIDs.Add(Database::"Job Task Dimension");
        TableIDs.Add(Database::"Job Task");
        TableIDs.Add(Database::"Job Usage Link");
        TableIDs.Add(Database::"Job WIP Entry");
        TableIDs.Add(Database::"Job WIP G/L Entry");
        TableIDs.Add(Database::"Job WIP Total");
        TableIDs.Add(Database::"Job WIP Warning");
        TableIDs.Add(Database::Job);
        TableIDs.Add(Database::"Res. Capacity Entry");
        TableIDs.Add(Database::"Res. Journal Line");
        TableIDs.Add(Database::"Res. Ledger Entry");
        TableIDs.Add(Database::"Resource Register");
        TableIDs.Add(Database::"Time Sheet Cmt. Line Archive");
        TableIDs.Add(Database::"Time Sheet Comment Line");
        TableIDs.Add(Database::"Time Sheet Detail Archive");
        TableIDs.Add(Database::"Time Sheet Detail");
        TableIDs.Add(Database::"Time Sheet Header Archive");
        TableIDs.Add(Database::"Time Sheet Header");
        TableIDs.Add(Database::"Time Sheet Line Archive");
        TableIDs.Add(Database::"Time Sheet Line");
        TableIDs.Add(Database::"Time Sheet Posting Entry");
    end;

    local procedure CollectManufacturingTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Action Message Entry");
        TableIDs.Add(Database::"Capacity Ledger Entry");
        TableIDs.Add(Database::"Order Promising Line");
        TableIDs.Add(Database::"Order Tracking Entry");
        TableIDs.Add(Database::"Planning Assignment");
        TableIDs.Add(Database::"Planning Component");
        TableIDs.Add(Database::"Planning Error Log");
        TableIDs.Add(Database::"Planning Routing Line");
        TableIDs.Add(Database::"Prod. Order Capacity Need");
        TableIDs.Add(Database::"Prod. Order Comment Line");
        TableIDs.Add(Database::"Prod. Order Comp. Cmt Line");
        TableIDs.Add(Database::"Prod. Order Component");
        TableIDs.Add(Database::"Prod. Order Line");
        TableIDs.Add(Database::"Prod. Order Routing Line");
        TableIDs.Add(Database::"Prod. Order Routing Personnel");
        TableIDs.Add(Database::"Prod. Order Routing Tool");
        TableIDs.Add(Database::"Prod. Order Rtng Comment Line");
        TableIDs.Add(Database::"Prod. Order Rtng Qlty Meas.");
        TableIDs.Add(Database::"Production Forecast Entry");
        TableIDs.Add(Database::"Production Order");
        TableIDs.Add(Database::"Requisition Line");
        TableIDs.Add(Database::"Reservation Entry");
        TableIDs.Add(Database::"Unplanned Demand");
        TableIDs.Add(Database::"Untracked Planning Element");
    end;

    local procedure CollectCRMTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Campaign Entry");
        TableIDs.Add(Database::"Inter. Log Entry Comment Line");
        TableIDs.Add(Database::"Interaction Log Entry");
        TableIDs.Add(Database::"Opportunity Entry");
        TableIDs.Add(Database::"Segment Criteria Line");
        TableIDs.Add(Database::"Segment Header");
        TableIDs.Add(Database::"Segment History");
        TableIDs.Add(Database::"Segment Interaction Language");
        TableIDs.Add(Database::"Segment Line");
        TableIDs.Add(Database::"To-do");
        TableIDs.Add(Database::Attachment);
        TableIDs.Add(Database::Attendee);
        TableIDs.Add(Database::Opportunity);
    end;

    local procedure CollectOtherTables(var TableIDs: List of [Integer])
    begin
        TableIDs.Add(Database::"Error Message");
        TableIDs.Add(Database::"Error Message Register");
        TableIDs.Add(Database::"My Notifications");
        TableIDs.Add(Database::"Analysis View Budget Entry");
        TableIDs.Add(Database::"Analysis View Entry");
        TableIDs.Add(Database::"Analysis View");
        TableIDs.Add(Database::"Approval Comment Line");
        TableIDs.Add(Database::"Approval Entry");
        TableIDs.Add(Database::"Assemble-to-Order Link");
        TableIDs.Add(Database::"Assembly Comment Line");
        TableIDs.Add(Database::"Assembly Header");
        TableIDs.Add(Database::"Assembly Line");
        TableIDs.Add(Database::"Comment Line");
        TableIDs.Add(Database::"Dimension Set Entry");
        TableIDs.Add(Database::"Dimension Set Tree Node");
        TableIDs.Add(Database::"Document Entry");
        TableIDs.Add(Database::"Email Item");
        TableIDs.Add(Database::"Employee Absence");
        TableIDs.Add(Database::"Error Buffer");
        TableIDs.Add(Database::"Handled IC Inbox Jnl. Line");
        TableIDs.Add(Database::"Handled IC Inbox Purch. Header");
        TableIDs.Add(Database::"Handled IC Inbox Purch. Line");
        TableIDs.Add(Database::"Handled IC Inbox Sales Header");
        TableIDs.Add(Database::"Handled IC Inbox Sales Line");
        TableIDs.Add(Database::"Handled IC Inbox Trans.");
        TableIDs.Add(Database::"Handled IC Outbox Jnl. Line");
        TableIDs.Add(Database::"Handled IC Outbox Purch. Hdr");
        TableIDs.Add(Database::"Handled IC Outbox Purch. Line");
        TableIDs.Add(Database::"Handled IC Outbox Sales Header");
        TableIDs.Add(Database::"Handled IC Outbox Sales Line");
        TableIDs.Add(Database::"Handled IC Outbox Trans.");
        TableIDs.Add(Database::"IC Comment Line");
        TableIDs.Add(Database::"IC Document Dimension");
        TableIDs.Add(Database::"IC Inbox Jnl. Line");
        TableIDs.Add(Database::"IC Inbox Purchase Header");
        TableIDs.Add(Database::"IC Inbox Purchase Line");
        TableIDs.Add(Database::"IC Inbox Sales Header");
        TableIDs.Add(Database::"IC Inbox Sales Line");
        TableIDs.Add(Database::"IC Inbox Transaction");
        TableIDs.Add(Database::"IC Inbox/Outbox Jnl. Line Dim.");
        TableIDs.Add(Database::"IC Outbox Jnl. Line");
        TableIDs.Add(Database::"IC Outbox Purchase Header");
        TableIDs.Add(Database::"IC Outbox Purchase Line");
        TableIDs.Add(Database::"IC Outbox Sales Header");
        TableIDs.Add(Database::"IC Outbox Sales Line");
        TableIDs.Add(Database::"IC Outbox Transaction");
        TableIDs.Add(Database::"Incoming Document");
        TableIDs.Add(Database::"Posted Approval Comment Line");
        TableIDs.Add(Database::"Posted Approval Entry");
        TableIDs.Add(Database::"Posted Assemble-to-Order Link");
        TableIDs.Add(Database::"Posted Assembly Header");
        TableIDs.Add(Database::"Posted Assembly Line");
    end;
}
