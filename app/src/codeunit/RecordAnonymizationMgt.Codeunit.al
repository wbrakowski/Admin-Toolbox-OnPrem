namespace AdminToolbox;

using Microsoft.CRM.Contact;
using Microsoft.HumanResources.Employee;
using Microsoft.Purchases.Archive;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Archive;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using System.Diagnostics;
using System.Reflection;
using System.Security.Encryption;
using System.Utilities;

/// <summary>
/// Provides the anonymization workflow: field suggestion, validation of the flagged fields and the run that replaces the values.
/// </summary>
codeunit 51006 "Record Anonymization Mgt."
{
    Permissions = tabledata "Change Log Entry" = r,
                  tabledata Contact = rm,
                  tabledata Customer = rm,
                  tabledata "Customer Bank Account" = rm,
                  tabledata Employee = rm,
                  tabledata "Order Address" = rm,
                  tabledata "Purch. Cr. Memo Hdr." = rm,
                  tabledata "Purch. Inv. Header" = rm,
                  tabledata "Purch. Rcpt. Header" = rm,
                  tabledata "Purchase Header" = rm,
                  tabledata "Purchase Header Archive" = rm,
                  tabledata "Record Anonymization Field" = rimd,
                  tabledata "Return Receipt Header" = rm,
                  tabledata "Return Shipment Header" = rm,
                  tabledata "Sales Cr.Memo Header" = rm,
                  tabledata "Sales Header" = rm,
                  tabledata "Sales Header Archive" = rm,
                  tabledata "Sales Invoice Header" = rm,
                  tabledata "Sales Shipment Header" = rm,
                  tabledata "Ship-to Address" = rm,
                  tabledata "Table Backup" = r,
                  tabledata Vendor = rm,
                  tabledata "Vendor Bank Account" = rm;

    var
        AdminToolMgt: Codeunit "Admin Tool Mgt.";
        RunSalt: Text;

    procedure AnonymizeRecords()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
        ConfirmManagement: Codeunit "Confirm Management";
        TableIDs: List of [Integer];
        RunStartedAt: DateTime;
        AnonymizeRecordsQst: Label 'Anonymize the flagged fields in %1 table(s)?\\The original values are overwritten and cannot be restored.', Comment = '%1 = number of tables';
        NoFieldsFlaggedErr: Label 'No field is flagged for anonymization. Select the field %1 for the fields whose values you want to replace, and then run this action again.', Comment = '%1 = FieldCaption of Anonymize';
        RecordsAnonymizedMsg: Label 'Records in %1 table(s) were anonymized.', Comment = '%1 = number of tables';
    begin
        RecordAnonymizationField.SetRange(Anonymize, true);
        TableIDs := GetDistinctTableIDs(RecordAnonymizationField);
        if TableIDs.Count() = 0 then
            Error(NoFieldsFlaggedErr, RecordAnonymizationField.FieldCaption(Anonymize));

        // Fail before any dialog so the user is not asked to confirm something that cannot run.
        CheckFlaggedFieldsAllowed(RecordAnonymizationField);

        if not ConfirmManagement.GetResponseOrDefault(StrSubstNo(AnonymizeRecordsQst, TableIDs.Count()), false) then
            exit;
        if not ConfirmExistingBackups(TableIDs) then
            exit;

        RunStartedAt := CurrentDateTime();
        PerformAnonymization(RecordAnonymizationField);

        Message(RecordsAnonymizedMsg, TableIDs.Count());
        WarnAboutChangeLogEntries(TableIDs, RunStartedAt);
    end;

    // internal (not local) so the test app can run it without the confirm dialogs. Like PerformDeletion it only touches
    // the rows of the passed record that are flagged, so tests pass a record filtered to their own table.
    // Keep every table and its log in the caller's transaction. Propagate failures to roll back the run.
    [CommitBehavior(CommitBehavior::Error)]
    internal procedure PerformAnonymization(var RecordAnonymizationField: Record "Record Anonymization Field")
    var
        TempRecordAnonymizationField: Record "Record Anonymization Field" temporary;
        UpdateDialog: Dialog;
        TableIDs: List of [Integer];
        TableID: Integer;
        AnonymizingRecordsTxt: Label 'Anonymizing records...\Table ID: #1#######\Records: #2##########', Comment = '#1 = Table ID, #2 = number of processed records';
    begin
        RecordAnonymizationField.SetRange(Anonymize, true);
        // Repeated here (not only in AnonymizeRecords) so the internal entry point cannot bypass the checks.
        CheckFlaggedFieldsAllowed(RecordAnonymizationField);

        CollectFlaggedFields(RecordAnonymizationField, TempRecordAnonymizationField);
        TableIDs := GetDistinctTableIDs(TempRecordAnonymizationField);
        if TableIDs.Count() = 0 then
            exit;

        NewRunSalt();
        if GuiAllowed() then
            UpdateDialog.Open(AnonymizingRecordsTxt);

        foreach TableID in TableIDs do begin
            if GuiAllowed() then
                UpdateDialog.Update(1, Format(TableID));
            AnonymizeTable(TableID, TempRecordAnonymizationField, UpdateDialog);
        end;

        if GuiAllowed() then
            UpdateDialog.Close();
    end;

    local procedure AnonymizeTable(TableID: Integer; var TempRecordAnonymizationField: Record "Record Anonymization Field" temporary; var UpdateDialog: Dialog)
    var
        AuditLogMgt: Codeunit "Audit Log Mgt.";
        RecordRef: RecordRef;
        AuditLogOperationType: Enum "Audit Log Operation Type";
        AuditLogStatus: Enum "Audit Log Status";
        AuditLogEntryNo: Integer;
        NoOfRecords: Integer;
        ProcessedCount: Integer;
        AnonymizedRecordsLbl: Label 'Anonymized %1 field(s) in table %2', Comment = '%1 = number of fields, %2 = Table ID';
        TriggeredByTok: Label 'Admin Toolbox - Anonymize Records', Locked = true;
    begin
        TempRecordAnonymizationField.SetRange("Table ID", TableID);

        AuditLogEntryNo := AuditLogMgt.StartOperation(
            AuditLogOperationType::"Bulk Modify",
            TableID,
            CopyStr(StrSubstNo(AnonymizedRecordsLbl, TempRecordAnonymizationField.Count(), TableID), 1, 250),
            TriggeredByTok);

        RecordRef.Open(TableID);
        RecordRef.ReadIsolation(IsolationLevel::UpdLock);
        if RecordRef.FindSet(true) then
            repeat
                ProcessedCount += 1;
                if GuiAllowed() and (ProcessedCount mod 100 = 0) then
                    UpdateDialog.Update(2, Format(ProcessedCount));
                if AnonymizeRecord(RecordRef, TempRecordAnonymizationField) then begin
                    RecordRef.Modify(false);
                    NoOfRecords += 1;
                end;
            until RecordRef.Next() = 0;
        RecordRef.Close();

        AuditLogMgt.CompleteOperation(AuditLogEntryNo, AuditLogStatus::Success, NoOfRecords, 0, '');
        TempRecordAnonymizationField.SetRange("Table ID");
    end;

    local procedure AnonymizeRecord(var RecordRef: RecordRef; var TempRecordAnonymizationField: Record "Record Anonymization Field" temporary) Modified: Boolean
    var
        FieldRef: FieldRef;
        OriginalValue: Text;
        NewValue: Text;
    begin
        if not TempRecordAnonymizationField.FindSet() then
            exit(false);
        repeat
            FieldRef := RecordRef.Field(TempRecordAnonymizationField."Field No.");
            OriginalValue := Format(FieldRef.Value());
            NewValue := GetReplacementValue(OriginalValue, TempRecordAnonymizationField.Method, FieldRef.Length(), FieldRef.Type() = FieldType::Code);
            if NewValue <> OriginalValue then begin
                FieldRef.Value(NewValue);
                Modified := true;
            end;
        until TempRecordAnonymizationField.Next() = 0;
    end;

    local procedure GetReplacementValue(OriginalValue: Text; Method: Enum "Anonymization Method"; MaxLength: Integer; IsCodeField: Boolean): Text
    var
        Hash: Text;
        NewValue: Text;
    begin
        // Blank values stay blank, otherwise an empty field would get a replacement and look as if it had data
        if OriginalValue = '' then
            exit('');
        if Method = Method::Blank then
            exit('');

        Hash := GetHash(OriginalValue);
        case Method of
            Method::" ", Method::"Replacement Text":
                NewValue := BuildReplacementText(Hash, MaxLength);
            Method::"E-Mail":
                NewValue := BuildEmail(Hash, MaxLength);
            Method::Digits:
                NewValue := BuildDigits(Hash, StrLen(OriginalValue));
        end;

        if IsCodeField then
            NewValue := UpperCase(NewValue);
        exit(CopyStr(NewValue, 1, MaxLength));
    end;

    local procedure NewRunSalt()
    begin
        // Only kept in memory for this run: without the salt nobody can recompute which original a replacement belongs to
        RunSalt := Format(CreateGuid()) + Format(CurrentDateTime(), 0, 9);
    end;

    local procedure GetHash(OriginalValue: Text): Text
    var
        CryptographyManagement: Codeunit "Cryptography Management";
    begin
        // Case-insensitive so that e.g. Name and Search Name of the same customer still match after the run
        exit(UpperCase(CryptographyManagement.GenerateHash(RunSalt + UpperCase(OriginalValue), Enum::"Hash Algorithm"::SHA256.AsInteger())));
    end;

    local procedure BuildReplacementText(Hash: Text; MaxLength: Integer): Text
    var
        HashLength: Integer;
        PrefixTok: Label 'ANON-', Locked = true;
    begin
        HashLength := MaxLength - StrLen(PrefixTok);
        if HashLength > 16 then
            HashLength := 16;
        // Very short field: the prefix would leave too few characters to keep the replacements distinct
        if HashLength < 8 then
            exit(CopyStr(Hash, 1, MaxLength));
        exit(PrefixTok + CopyStr(Hash, 1, HashLength));
    end;

    local procedure BuildEmail(Hash: Text; MaxLength: Integer): Text
    var
        LocalPartLength: Integer;
        DomainTok: Label '@example.com', Locked = true;
    begin
        LocalPartLength := MaxLength - StrLen(DomainTok);
        if LocalPartLength > 16 then
            LocalPartLength := 16;
        if LocalPartLength < 4 then
            exit(LowerCase(CopyStr(Hash, 1, MaxLength)));
        exit(LowerCase(CopyStr(Hash, 1, LocalPartLength)) + DomainTok);
    end;

    local procedure BuildDigits(Hash: Text; Length: Integer): Text
    var
        Digits: Text;
        Index: Integer;
        HexValue: Integer;
        HexDigitsTok: Label '0123456789ABCDEF', Locked = true;
    begin
        for Index := 1 to Length do begin
            HexValue := StrPos(HexDigitsTok, CopyStr(Hash, ((Index - 1) mod StrLen(Hash)) + 1, 1)) - 1;
            Digits += Format(HexValue mod 10);
        end;
        exit(Digits);
    end;

    // Re-validates every flagged row, because rows can be written without validation (e.g. by configuration packages)
    local procedure CheckFlaggedFieldsAllowed(var RecordAnonymizationField: Record "Record Anonymization Field")
    begin
        if RecordAnonymizationField.FindSet() then
            repeat
                CheckTableAllowed(RecordAnonymizationField."Table ID");
                CheckFieldAllowed(RecordAnonymizationField."Table ID", RecordAnonymizationField."Field No.", RecordAnonymizationField.Method);
            until RecordAnonymizationField.Next() = 0;
    end;

    internal procedure CheckTableAllowed(TableID: Integer)
    var
        ProtectedTableErr: Label 'Table %1 %2 belongs to the Admin Toolbox or to the system and cannot be anonymized.', Comment = '%1 = Table ID, %2 = Table Caption';
        NotNormalTableErr: Label 'Table %1 %2 cannot be anonymized because it is not a normal table.', Comment = '%1 = Table ID, %2 = Table Caption';
    begin
        if TableID = 0 then
            exit;
        if AdminToolMgt.IsTableProtected(TableID) then
            Error(ProtectedTableErr, TableID, AdminToolMgt.GetTableCaption(TableID));
        if not AdminToolMgt.IsNormalTable(TableID) then
            Error(NotNormalTableErr, TableID, AdminToolMgt.GetTableCaption(TableID));
    end;

    internal procedure CheckFieldAllowed(TableID: Integer; FieldNo: Integer; Method: Enum "Anonymization Method")
    var
        Field: Record Field;
        RejectionReason: Text;
        FieldNotFoundErr: Label 'Field %1 does not exist in table %2.', Comment = '%1 = Field No., %2 = Table ID';
        FieldNotAllowedErr: Label 'Field %1 of table %2 cannot be anonymized: %3', Comment = '%1 = Field Caption, %2 = Table Name, %3 = reason';
    begin
        if FieldNo = 0 then
            exit;
        if not Field.Get(TableID, FieldNo) then
            Error(FieldNotFoundErr, FieldNo, TableID);
        RejectionReason := GetFieldRejectionReason(Field, Method);
        if RejectionReason <> '' then
            Error(FieldNotAllowedErr, Field."Field Caption", AdminToolMgt.GetTableCaption(TableID), RejectionReason);
    end;

    local procedure GetFieldRejectionReason(Field: Record Field; Method: Enum "Anonymization Method"): Text
    var
        NotTextOrCodeTxt: Label 'only fields of type Text or Code can be anonymized.';
        NotNormalFieldTxt: Label 'only normal fields can be anonymized, no FlowFields or FlowFilters.';
        ObsoleteFieldTxt: Label 'the field is obsolete.';
        PrimaryKeyFieldTxt: Label 'the field is part of the primary key.';
        RelationFieldTxt: Label 'a Code field with a table relation can only be blanked. Use the method Blank.';
    begin
        if not (Field.Type in [Field.Type::Text, Field.Type::Code]) then
            exit(NotTextOrCodeTxt);
        if Field.Class <> Field.Class::Normal then
            exit(NotNormalFieldTxt);
        if Field.ObsoleteState <> Field.ObsoleteState::No then
            exit(ObsoleteFieldTxt);
        if Field.IsPartOfPrimaryKey then
            exit(PrimaryKeyFieldTxt);
        if IsRelationCodeFieldWithReplacement(Field, Method) then
            exit(RelationFieldTxt);
        exit('');
    end;

    // Code fields with a relation are keys into another table (e.g. Post Code); a replacement would point nowhere.
    // Text fields with a relation (City, Sell-to Customer Name) are lookup helpers only and may be replaced.
    local procedure IsRelationCodeFieldWithReplacement(Field: Record Field; Method: Enum "Anonymization Method"): Boolean
    begin
        if Field.Type <> Field.Type::Code then
            exit(false);
        if Field.RelationTableNo = 0 then
            exit(false);
        exit(Method <> Method::Blank);
    end;

    local procedure CollectFlaggedFields(var RecordAnonymizationField: Record "Record Anonymization Field"; var TempRecordAnonymizationField: Record "Record Anonymization Field" temporary)
    begin
        if RecordAnonymizationField.FindSet() then
            repeat
                TempRecordAnonymizationField := RecordAnonymizationField;
                TempRecordAnonymizationField.Insert(false);
            until RecordAnonymizationField.Next() = 0;
    end;

    local procedure GetDistinctTableIDs(var RecordAnonymizationField: Record "Record Anonymization Field") TableIDs: List of [Integer]
    begin
        if RecordAnonymizationField.FindSet() then
            repeat
                if not TableIDs.Contains(RecordAnonymizationField."Table ID") then
                    TableIDs.Add(RecordAnonymizationField."Table ID");
            until RecordAnonymizationField.Next() = 0;
    end;

    // No backup is taken before the run (it would contain the original data), but older backups may still hold it.
    local procedure ConfirmExistingBackups(TableIDs: List of [Integer]): Boolean
    var
        TableBackup: Record "Table Backup";
        ConfirmManagement: Codeunit "Confirm Management";
        TableID: Integer;
        AffectedTablesText: Text;
        BackupsExistQst: Label 'Backups with the original data exist for the following table(s):\\%1\\The anonymization does not change these backups, so the original values remain readable there.\\Do you want to continue?', Comment = '%1 = Comma-separated list of tables';
        TableEntryLbl: Label '%1 %2', Comment = '%1 = Table ID, %2 = Table Caption', Locked = true;
    begin
        foreach TableID in TableIDs do begin
            TableBackup.SetRange("Table ID", TableID);
            if not TableBackup.IsEmpty() then begin
                if AffectedTablesText <> '' then
                    AffectedTablesText += ', ';
                AffectedTablesText += StrSubstNo(TableEntryLbl, TableID, AdminToolMgt.GetTableCaption(TableID));
            end;
        end;

        if AffectedTablesText = '' then
            exit(true);
        exit(ConfirmManagement.GetResponseOrDefault(StrSubstNo(BackupsExistQst, AffectedTablesText), false));
    end;

    local procedure WarnAboutChangeLogEntries(TableIDs: List of [Integer]; RunStartedAt: DateTime)
    var
        ChangeLogEntry: Record "Change Log Entry";
        TableID: Integer;
        ChangeLogHoldsOriginalValuesMsg: Label 'The change log recorded the anonymized changes, so the original values are still stored in the Change Log Entry table.\\Delete that table with the record deletion if the change log is not needed in this database.';
    begin
        if not GuiAllowed() then
            exit;
        ChangeLogEntry.SetFilter("Date and Time", '>=%1', RunStartedAt);
        foreach TableID in TableIDs do begin
            ChangeLogEntry.SetRange("Table No.", TableID);
            if not ChangeLogEntry.IsEmpty() then begin
                Message(ChangeLogHoldsOriginalValuesMsg);
                exit;
            end;
        end;
    end;

    procedure ClearFieldsToAnonymize()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
        FlagsClearedMsg: Label 'The field %1 was cleared for all fields.', Comment = '%1 = FieldCaption of Anonymize';
    begin
        RecordAnonymizationField.ModifyAll(Anonymize, false, true);
        Message(FlagsClearedMsg, RecordAnonymizationField.FieldCaption(Anonymize));
    end;

    procedure SuggestFields()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
        BeforeSuggestionCount: Integer;
        AfterSuggestionCount: Integer;
        FieldsWereSuggestedMsg: Label '%1 fields to anonymize were suggested.', Comment = '%1 = number of suggested fields';
    begin
        RecordAnonymizationField.SetRange(Anonymize, true);
        BeforeSuggestionCount := RecordAnonymizationField.Count();

        SuggestCustomerFields();
        SuggestVendorFields();
        SuggestContactFields();
        SuggestEmployeeFields();
        SuggestBankAccountFields(Database::"Customer Bank Account");
        SuggestBankAccountFields(Database::"Vendor Bank Account");
        SuggestAddressFields(Database::"Ship-to Address");
        SuggestAddressFields(Database::"Order Address");
        SuggestSalesDocumentFields();
        SuggestPurchaseDocumentFields();

        AfterSuggestionCount := RecordAnonymizationField.Count();
        Message(FieldsWereSuggestedMsg, AfterSuggestionCount - BeforeSuggestionCount);
    end;

    local procedure SuggestCustomerFields()
    var
        Customer: Record Customer;
    begin
        SuggestField(Database::Customer, Customer.FieldNo(Name), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo("Search Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo("Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Customer, Customer.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Customer, Customer.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Customer, Customer.FieldNo(Contact), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Customer, Customer.FieldNo("Mobile Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Customer, Customer.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Customer, Customer.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Customer, Customer.FieldNo("Home Page"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Customer, Customer.FieldNo("VAT Registration No."), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Customer, Customer.FieldNo("Registration Number"), Enum::"Anonymization Method"::"Replacement Text");
    end;

    local procedure SuggestVendorFields()
    var
        Vendor: Record Vendor;
    begin
        SuggestField(Database::Vendor, Vendor.FieldNo(Name), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo("Search Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo("Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Vendor, Vendor.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Vendor, Vendor.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Vendor, Vendor.FieldNo(Contact), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Vendor, Vendor.FieldNo("Mobile Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Vendor, Vendor.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Vendor, Vendor.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Vendor, Vendor.FieldNo("Home Page"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Vendor, Vendor.FieldNo("VAT Registration No."), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Vendor, Vendor.FieldNo("Registration Number"), Enum::"Anonymization Method"::"Replacement Text");
    end;

    local procedure SuggestContactFields()
    var
        Contact: Record Contact;
    begin
        SuggestField(Database::Contact, Contact.FieldNo(Name), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Search Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("First Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Middle Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo(Surname), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo(Initials), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Company Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Contact, Contact.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Contact, Contact.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Contact, Contact.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Contact, Contact.FieldNo("Mobile Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Contact, Contact.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Contact, Contact.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Contact, Contact.FieldNo("E-Mail 2"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Contact, Contact.FieldNo("Search E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Contact, Contact.FieldNo("Home Page"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Contact, Contact.FieldNo("VAT Registration No."), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Contact, Contact.FieldNo("Registration Number"), Enum::"Anonymization Method"::"Replacement Text");
    end;

    local procedure SuggestEmployeeFields()
    var
        Employee: Record Employee;
    begin
        SuggestField(Database::Employee, Employee.FieldNo("First Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo("Middle Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo("Last Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo(Initials), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo("Search Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(Database::Employee, Employee.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Employee, Employee.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Employee, Employee.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(Database::Employee, Employee.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo("Mobile Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo(Extension), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo(Pager), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Employee, Employee.FieldNo("Company E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(Database::Employee, Employee.FieldNo("Social Security No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo("Bank Account No."), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo(IBAN), Enum::"Anonymization Method"::Digits);
        SuggestField(Database::Employee, Employee.FieldNo("SWIFT Code"), Enum::"Anonymization Method"::Blank);
    end;

    // Customer Bank Account and Vendor Bank Account share the same field numbers
    local procedure SuggestBankAccountFields(TableID: Integer)
    var
        CustomerBankAccount: Record "Customer Bank Account";
    begin
        SuggestField(TableID, CustomerBankAccount.FieldNo(Name), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, CustomerBankAccount.FieldNo("Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, CustomerBankAccount.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, CustomerBankAccount.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, CustomerBankAccount.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, CustomerBankAccount.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, CustomerBankAccount.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, CustomerBankAccount.FieldNo(Contact), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, CustomerBankAccount.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, CustomerBankAccount.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, CustomerBankAccount.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(TableID, CustomerBankAccount.FieldNo("Home Page"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, CustomerBankAccount.FieldNo("Bank Branch No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, CustomerBankAccount.FieldNo("Bank Account No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, CustomerBankAccount.FieldNo(IBAN), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, CustomerBankAccount.FieldNo("SWIFT Code"), Enum::"Anonymization Method"::Blank);
    end;

    // Ship-to Address and Order Address share the same field numbers
    local procedure SuggestAddressFields(TableID: Integer)
    var
        ShipToAddress: Record "Ship-to Address";
    begin
        SuggestField(TableID, ShipToAddress.FieldNo(Name), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, ShipToAddress.FieldNo("Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, ShipToAddress.FieldNo(Address), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, ShipToAddress.FieldNo("Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, ShipToAddress.FieldNo(City), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, ShipToAddress.FieldNo(County), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, ShipToAddress.FieldNo("Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, ShipToAddress.FieldNo(Contact), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, ShipToAddress.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, ShipToAddress.FieldNo("Fax No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, ShipToAddress.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(TableID, ShipToAddress.FieldNo("Home Page"), Enum::"Anonymization Method"::Blank);
    end;

    local procedure SuggestSalesDocumentFields()
    begin
        SuggestSalesHeaderFields(Database::"Sales Header");
        SuggestSalesHeaderFields(Database::"Sales Header Archive");
        SuggestSalesHeaderFields(Database::"Sales Shipment Header");
        SuggestSalesHeaderFields(Database::"Sales Invoice Header");
        SuggestSalesHeaderFields(Database::"Sales Cr.Memo Header");
        SuggestSalesHeaderFields(Database::"Return Receipt Header");
    end;

    // Open, archived and posted sales documents share the field numbers of the Sales Header; fields missing in a table are skipped
    local procedure SuggestSalesHeaderFields(TableID: Integer)
    var
        SalesHeader: Record "Sales Header";
    begin
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Customer Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Customer Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to Phone No."), Enum::"Anonymization Method"::Digits);
        SuggestField(TableID, SalesHeader.FieldNo("Sell-to E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Bill-to Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, SalesHeader.FieldNo("Ship-to Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, SalesHeader.FieldNo("VAT Registration No."), Enum::"Anonymization Method"::"Replacement Text");
    end;

    local procedure SuggestPurchaseDocumentFields()
    begin
        SuggestPurchaseHeaderFields(Database::"Purchase Header");
        SuggestPurchaseHeaderFields(Database::"Purchase Header Archive");
        SuggestPurchaseHeaderFields(Database::"Purch. Rcpt. Header");
        SuggestPurchaseHeaderFields(Database::"Purch. Inv. Header");
        SuggestPurchaseHeaderFields(Database::"Purch. Cr. Memo Hdr.");
        SuggestPurchaseHeaderFields(Database::"Return Shipment Header");
    end;

    // Open, archived and posted purchase documents share the field numbers of the Purchase Header; fields missing in a table are skipped
    local procedure SuggestPurchaseHeaderFields(TableID: Integer)
    var
        PurchaseHeader: Record "Purchase Header";
    begin
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Vendor Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Vendor Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Buy-from Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Pay-to Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Name"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Name 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Address"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Address 2"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to City"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to County"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Post Code"), Enum::"Anonymization Method"::Blank);
        SuggestField(TableID, PurchaseHeader.FieldNo("Ship-to Contact"), Enum::"Anonymization Method"::"Replacement Text");
        SuggestField(TableID, PurchaseHeader.FieldNo("VAT Registration No."), Enum::"Anonymization Method"::"Replacement Text");
    end;

    // internal (not local) so the test app can verify the suggestion rules on its own table
    internal procedure SuggestField(TableID: Integer; FieldNo: Integer; SuggestedMethod: Enum "Anonymization Method")
    var
        Field: Record Field;
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        if not Field.Get(TableID, FieldNo) then
            exit;
        if (Field.Type = Field.Type::Code) and (Field.RelationTableNo <> 0) then
            SuggestedMethod := SuggestedMethod::Blank;
        if GetFieldRejectionReason(Field, SuggestedMethod) <> '' then
            exit;

        if not RecordAnonymizationField.Get(TableID, FieldNo) then begin
            RecordAnonymizationField.Init();
            RecordAnonymizationField."Table ID" := TableID;
            RecordAnonymizationField."Field No." := FieldNo;
            RecordAnonymizationField.Method := SuggestedMethod;
            RecordAnonymizationField.Anonymize := true;
            RecordAnonymizationField.Insert(true);
            exit;
        end;

        // An existing row keeps the method chosen by the user, only the flag is set again
        if RecordAnonymizationField.Anonymize then
            exit;
        RecordAnonymizationField.Anonymize := true;
        RecordAnonymizationField.Modify(true);
    end;
}
