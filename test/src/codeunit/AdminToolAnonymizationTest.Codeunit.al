namespace AdminToolbox.Test;

using AdminToolbox;
using System.TestLibraries.Utilities;

codeunit 51107 "Admin Tool Anonymization Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        RecordAnonymizationMgt: Codeunit "Record Anonymization Mgt.";

    [Test]
    procedure EmptyMethodKeepsLegacyReplacement()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
        TestBuffer: Record "Admin Tool Test Buffer";
    begin
        // [GIVEN] A valid field with an explicitly cleared method
        PrepareTestBufferRun();
        RecordAnonymizationField.Init();
        RecordAnonymizationField.Validate("Table ID", Database::"Admin Tool Test Buffer");
        RecordAnonymizationField.Validate("Field No.", TestBuffer.FieldNo(Description));
        RecordAnonymizationField.Validate(Method, RecordAnonymizationField.Method::" ");
        Assert.AreEqual(4, RecordAnonymizationField.Method.AsInteger(), 'Validation should restore Replacement Text.');

        // [WHEN] A legacy caller bypasses method validation
        InsertTestBufferRecord('A001', 'Original');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::" ");
        FilterToTestBuffer(RecordAnonymizationField);
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The result still uses Replacement Text
        Assert.IsTrue(TestBuffer.Get('A001'), 'Expected test record.');
        Assert.IsTrue(TestBuffer.Description.StartsWith('ANON-'), 'Expected replacement prefix.');
        CleanUpTestBufferRun();
    end;

    [Test]
    procedure UpgradeMethodPreservesOtherValuesAndDefaults()
    var
        TempSelection: Record "Record Anonymization Field" temporary;
        DataUpgrade: Codeunit "Admin Tool Upgrade";
        Ordinal: Integer;
    begin
        Assert.IsTrue(DataUpgrade.NeedsMigration(Version.Create(29, 1, 0, 0)), 'Expected legacy upgrade.');
        Assert.IsFalse(DataUpgrade.NeedsMigration(Version.Create(29, 2, 0, 0)), 'Do not migrate new empty values.');

        // [GIVEN] One row per historical value and one using the new default
        for Ordinal := 0 to 4 do begin
            TempSelection.Init();
            Assert.AreEqual(4, TempSelection.Method.AsInteger(), 'Expected Replacement Text before upgrade.');
            TempSelection."Field No." := Ordinal + 1;
            if Ordinal < 4 then
                TempSelection.Method := Enum::"Anonymization Method".FromInteger(Ordinal);
            TempSelection.Insert(false);
        end;

        // [WHEN] The company migration runs twice
        DataUpgrade.MigrateMethod(TempSelection);
        DataUpgrade.MigrateMethod(TempSelection);

        // [THEN] Only the old zero changes, matching the default for new records
        Assert.AreEqual(5, TempSelection.Count(), 'Unexpected row count.');
        for Ordinal := 0 to 4 do begin
            Assert.IsTrue(TempSelection.Get(0, Ordinal + 1), 'Missing row.');
            if Ordinal = 0 then
                Assert.AreEqual(4, TempSelection.Method.AsInteger(), 'Legacy value was not migrated.')
            else
                Assert.AreEqual(Ordinal, TempSelection.Method.AsInteger(), 'Unexpected value after upgrade.');
        end;
    end;

    [Test]
    procedure SameTextGetsSameReplacementAndDifferentTextGetsDifferentReplacement()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        TestBuffer2: Record "Admin Tool Test Buffer";
        TestBuffer3: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] Three records, two with the same description, and the description flagged for the test table only
        PrepareTestBufferRun();
        InsertTestBufferRecord('A001', 'Adatum Corporation');
        InsertTestBufferRecord('A002', 'Adatum Corporation');
        InsertTestBufferRecord('A003', 'Contoso Ltd.');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] Equal originals get the same replacement, different originals get different ones, nothing keeps the original
        Assert.IsTrue(TestBuffer.Get('A001'), 'Record A001 should exist.');
        Assert.IsTrue(TestBuffer2.Get('A002'), 'Record A002 should exist.');
        Assert.IsTrue(TestBuffer3.Get('A003'), 'Record A003 should exist.');
        Assert.AreEqual(TestBuffer.Description, TestBuffer2.Description, 'The same original text must get the same replacement.');
        Assert.AreNotEqual(TestBuffer.Description, TestBuffer3.Description, 'Different original texts must get different replacements.');
        Assert.AreNotEqual('Adatum Corporation', TestBuffer.Description, 'The original text must be replaced.');
        Assert.IsTrue(TestBuffer.Description.StartsWith('ANON-'), 'The replacement should start with the ANON- prefix.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure SecondRunGivesDifferentReplacement()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
        FirstRunDescription: Text;
    begin
        // [GIVEN] A record that was anonymized once and then reset to its original text
        PrepareTestBufferRun();
        InsertTestBufferRecord('B001', 'Adatum Corporation');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        FilterToTestBuffer(RecordAnonymizationField);
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);
        Assert.IsTrue(TestBuffer.Get('B001'), 'Record B001 should exist.');
        FirstRunDescription := TestBuffer.Description;
        TestBuffer.Description := 'Adatum Corporation';
        TestBuffer.Modify(false);

        // [WHEN] The anonymization runs again
        FilterToTestBuffer(RecordAnonymizationField);
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The replacement differs, because every run uses a new secret salt
        Assert.IsTrue(TestBuffer.Get('B001'), 'Record B001 should exist.');
        Assert.AreNotEqual(FirstRunDescription, TestBuffer.Description, 'A second run must not reproduce the replacements of the first run.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure ReplacementDoesNotExceedFieldLength()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A record with a value in a Code[10] field, too short for prefix plus hash
        PrepareTestBufferRun();
        InsertTestBufferRecord('C001', '');
        Assert.IsTrue(TestBuffer.Get('C001'), 'Test record C001 should exist before modifying it.');
        TestBuffer."Short Code" := 'ABCDEFGHIJ';
        TestBuffer.Modify(false);
        FlagTestBufferField(TestBuffer.FieldNo("Short Code"), Enum::"Anonymization Method"::"Replacement Text");
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The value is replaced and fits into the field
        Assert.IsTrue(TestBuffer.Get('C001'), 'Record C001 should exist.');
        Assert.AreNotEqual('ABCDEFGHIJ', TestBuffer."Short Code", 'The original value must be replaced.');
        Assert.AreNotEqual('', TestBuffer."Short Code", 'A non-blank value must not become blank with the Replacement Text method.');
        Assert.IsTrue(StrLen(TestBuffer."Short Code") <= MaxStrLen(TestBuffer."Short Code"), 'The replacement must not exceed the field length.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure BlankValueStaysBlankAndIsNotCounted()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
        AuditLogEntry: Record "Audit Log Entry";
    begin
        // [GIVEN] A record whose flagged fields are all blank
        PrepareTestBufferRun();
        InsertTestBufferRecord('D001', '');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        FlagTestBufferField(TestBuffer.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        FlagTestBufferField(TestBuffer.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The fields stay blank and the audit log counts no affected record
        Assert.IsTrue(TestBuffer.Get('D001'), 'Record D001 should exist.');
        Assert.AreEqual('', TestBuffer.Description, 'A blank description must stay blank.');
        Assert.AreEqual('', TestBuffer."E-Mail", 'A blank e-mail must stay blank.');
        Assert.AreEqual('', TestBuffer."Phone No.", 'A blank phone number must stay blank.');
        FindAnonymizationAuditLogEntry(AuditLogEntry);
        Assert.AreEqual(0, AuditLogEntry."No. of Records Affected", 'A record without changed values must not be counted.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure EmailMethodReplacesWithExampleDomain()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A record with an e-mail address
        PrepareTestBufferRun();
        InsertTestBufferRecord('E001', '');
        Assert.IsTrue(TestBuffer.Get('E001'), 'Test record E001 should exist before modifying it.');
        TestBuffer."E-Mail" := 'john.doe@contoso.com';
        TestBuffer.Modify(false);
        FlagTestBufferField(TestBuffer.FieldNo("E-Mail"), Enum::"Anonymization Method"::"E-Mail");
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The address points to the reserved example.com domain
        Assert.IsTrue(TestBuffer.Get('E001'), 'Record E001 should exist.');
        Assert.IsTrue(TestBuffer."E-Mail".EndsWith('@example.com'), 'The replacement must end with @example.com.');
        Assert.AreNotEqual('john.doe@contoso.com', TestBuffer."E-Mail", 'The original address must be replaced.');
        Assert.IsFalse(TestBuffer."E-Mail".Contains('john'), 'The replacement must not contain parts of the original address.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure DigitsMethodKeepsLengthAndUsesDigitsOnly()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
        Index: Integer;
    begin
        // [GIVEN] A record with a phone number containing spaces and a plus sign
        PrepareTestBufferRun();
        InsertTestBufferRecord('F001', '');
        Assert.IsTrue(TestBuffer.Get('F001'), 'Test record F001 should exist before modifying it.');
        TestBuffer."Phone No." := '+49 30 1234567';
        TestBuffer.Modify(false);
        FlagTestBufferField(TestBuffer.FieldNo("Phone No."), Enum::"Anonymization Method"::Digits);
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The replacement has the same length and consists of digits only
        Assert.IsTrue(TestBuffer.Get('F001'), 'Record F001 should exist.');
        Assert.AreEqual(StrLen('+49 30 1234567'), StrLen(TestBuffer."Phone No."), 'The Digits method must keep the length.');
        Assert.AreNotEqual('+49 30 1234567', TestBuffer."Phone No.", 'The original number must be replaced.');
        for Index := 1 to StrLen(TestBuffer."Phone No.") do
            Assert.IsTrue(TestBuffer."Phone No."[Index] in ['0' .. '9'], 'The replacement must consist of digits only.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure BlankMethodClearsValue()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A record with a description, flagged with the Blank method
        PrepareTestBufferRun();
        InsertTestBufferRecord('G001', 'Adatum Corporation');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::Blank);
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The description is blank
        Assert.IsTrue(TestBuffer.Get('G001'), 'Record G001 should exist.');
        Assert.AreEqual('', TestBuffer.Description, 'The Blank method must clear the value.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure PrimaryKeyFieldIsRejected()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A new field row for the test table
        RecordAnonymizationField.Init();
        RecordAnonymizationField.Validate("Table ID", Database::"Admin Tool Test Buffer");

        // [WHEN] The primary key field is entered
        asserterror RecordAnonymizationField.Validate("Field No.", TestBuffer.FieldNo("No."));

        // [THEN] It is rejected
        Assert.ExpectedError('part of the primary key');
    end;

    [Test]
    procedure CodeFieldWithTableRelationOnlyAcceptsBlankMethod()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A field row for a Code field with a table relation, using the Blank method
        RecordAnonymizationField.Init();
        RecordAnonymizationField.Validate("Table ID", Database::"Admin Tool Test Buffer");
        RecordAnonymizationField.Method := RecordAnonymizationField.Method::Blank;
        RecordAnonymizationField.Validate("Field No.", TestBuffer.FieldNo("Related No."));

        // [WHEN] The method is changed to Replacement Text
        asserterror RecordAnonymizationField.Validate(Method, RecordAnonymizationField.Method::"Replacement Text");

        // [THEN] It is rejected, because a replacement would point to a non-existing related record
        Assert.ExpectedError('table relation');
    end;

    [Test]
    procedure ProtectedTableIsRejected()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A new field row
        RecordAnonymizationField.Init();

        // [WHEN] One of the Admin Toolbox tables is entered
        asserterror RecordAnonymizationField.Validate("Table ID", Database::"Table Backup");

        // [THEN] It is rejected
        Assert.ExpectedError('belongs to the Admin Toolbox or to the system');
    end;

    [Test]
    procedure PerformAnonymizationRejectsProtectedTableFlaggedWithoutValidation()
    var
        TableBackup: Record "Table Backup";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] A protected table flagged directly (bypassing the validation)
        RecordAnonymizationField.SetRange("Table ID", Database::"Table Backup");
        RecordAnonymizationField.DeleteAll(false);
        RecordAnonymizationField.Init();
        RecordAnonymizationField."Table ID" := Database::"Table Backup";
        RecordAnonymizationField."Field No." := TableBackup.FieldNo(Description);
        RecordAnonymizationField.Anonymize := true;
        RecordAnonymizationField.Insert(false);

        // [WHEN] The anonymization runs for that row
        RecordAnonymizationField.Reset();
        RecordAnonymizationField.SetRange("Table ID", Database::"Table Backup");
        asserterror RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] The run is rejected before anything is changed
        Assert.ExpectedError('belongs to the Admin Toolbox or to the system');

        RecordAnonymizationField.Reset();
        RecordAnonymizationField.SetRange("Table ID", Database::"Table Backup");
        RecordAnonymizationField.DeleteAll(false);
    end;

    [Test]
    procedure PerformAnonymizationWritesAuditLogEntryPerTable()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
        AuditLogEntry: Record "Audit Log Entry";
    begin
        // [GIVEN] Two records with a description and one with a blank description
        PrepareTestBufferRun();
        InsertTestBufferRecord('L001', 'Adatum Corporation');
        InsertTestBufferRecord('L002', 'Contoso Ltd.');
        InsertTestBufferRecord('L003', '');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        FilterToTestBuffer(RecordAnonymizationField);

        // [WHEN] The anonymization runs
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);

        // [THEN] One completed Bulk Modify audit log entry with the number of changed records exists
        FindAnonymizationAuditLogEntry(AuditLogEntry);
        Assert.AreEqual(Enum::"Audit Log Operation Type"::"Bulk Modify".AsInteger(), AuditLogEntry."Operation Type".AsInteger(), 'The audit log entry should be a bulk modify.');
        Assert.AreEqual(Enum::"Audit Log Status"::Success.AsInteger(), AuditLogEntry.Status.AsInteger(), 'The audit log entry should be completed successfully.');
        Assert.AreEqual(2, AuditLogEntry."No. of Records Affected", 'Only records with a changed value should be counted.');
        Assert.AreEqual('Admin Toolbox - Anonymize Records', AuditLogEntry."Triggered By", 'Unexpected triggered by.');

        CleanUpTestBufferRun();
    end;

    [Test]
    procedure SuggestFieldAppliesTheFieldRules()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        // [GIVEN] No field rows for the test table
        DeleteTestBufferFieldRows();

        // [WHEN] A primary key field, a Code field with a relation, a plain text field and an integer field are suggested
        RecordAnonymizationMgt.SuggestField(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("No."), Enum::"Anonymization Method"::"Replacement Text");
        RecordAnonymizationMgt.SuggestField(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("Related No."), Enum::"Anonymization Method"::"Replacement Text");
        RecordAnonymizationMgt.SuggestField(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        RecordAnonymizationMgt.SuggestField(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("Integer Value"), Enum::"Anonymization Method"::"Replacement Text");

        // [THEN] The primary key and the integer field are skipped, the relation field gets Blank, the text field keeps Replacement Text
        Assert.IsFalse(RecordAnonymizationField.Get(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("No.")), 'A primary key field must not be suggested.');
        Assert.IsFalse(RecordAnonymizationField.Get(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("Integer Value")), 'A non-text field must not be suggested.');
        Assert.IsTrue(RecordAnonymizationField.Get(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo("Related No.")), 'A Code field with a relation should be suggested.');
        Assert.AreEqual(RecordAnonymizationField.Method::Blank, RecordAnonymizationField.Method, 'A Code field with a relation must be suggested with the Blank method.');
        Assert.IsTrue(RecordAnonymizationField.Anonymize, 'A suggested field should be flagged.');
        Assert.IsTrue(RecordAnonymizationField.Get(Database::"Admin Tool Test Buffer", TestBuffer.FieldNo(Description)), 'A text field should be suggested.');
        Assert.AreEqual(RecordAnonymizationField.Method::"Replacement Text", RecordAnonymizationField.Method, 'A text field should keep the suggested method.');

        DeleteTestBufferFieldRows();
    end;

    [Test]
    procedure IsTableProtectedCoversAnonymizationFieldTable()
    var
        AdminToolMgt: Codeunit "Admin Tool Mgt.";
    begin
        // [WHEN/THEN] The field list of the anonymization is protected like the other Admin Toolbox tables
        Assert.IsTrue(AdminToolMgt.IsTableProtected(Database::"Record Anonymization Field"), 'Record Anonymization Field should be protected.');
    end;

    [Test]
    procedure SuccessfulRunUsesOneReplacementAcrossTables()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        Target: Record "Admin Tool Test PK Target";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        PrepareTwoTables(RecordAnonymizationField);
        RecordAnonymizationMgt.PerformAnonymization(RecordAnonymizationField);
        Assert.IsTrue(TestBuffer.Get('ATOMIC1'), 'Missing first test record.');
        Assert.IsTrue(Target.Get('ATOMIC2'), 'Missing second test record.');
        Assert.IsTrue(TestBuffer.Description.StartsWith('ANON-'), 'Original text must be replaced.');
        Assert.AreEqual(TestBuffer.Description, Target.Description, 'Both tables must use the same replacement.');
        CleanUpTarget();
        CleanUpTestBufferRun();
    end;

    local procedure PrepareTwoTables(var RecordAnonymizationField: Record "Record Anonymization Field")
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        Target: Record "Admin Tool Test PK Target";
    begin
        PrepareTestBufferRun();
        CleanUpTarget();
        InsertTestBufferRecord('ATOMIC1', 'Original');
        FlagTestBufferField(TestBuffer.FieldNo(Description), Enum::"Anonymization Method"::"Replacement Text");
        Target."Code & No. (Key)" := 'ATOMIC2';
        Target.Description := 'Original';
        Target.Insert(false);
        RecordAnonymizationField.Validate("Table ID", Database::"Admin Tool Test PK Target");
        RecordAnonymizationField.Method := Enum::"Anonymization Method"::"Replacement Text";
        RecordAnonymizationField.Validate("Field No.", Target.FieldNo(Description));
        RecordAnonymizationField.Anonymize := true;
        RecordAnonymizationField.Insert(true);
        RecordAnonymizationField.SetFilter("Table ID", '%1|%2', Database::"Admin Tool Test Buffer", Database::"Admin Tool Test PK Target");
        RecordAnonymizationField.SetRange(Anonymize, true);
        Assert.RecordCount(RecordAnonymizationField, 2);
    end;

    local procedure CleanUpTarget()
    var
        Target: Record "Admin Tool Test PK Target";
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        Target.SetRange("Code & No. (Key)", 'ATOMIC2');
        Target.DeleteAll(false);
        RecordAnonymizationField.SetRange("Table ID", Database::"Admin Tool Test PK Target");
        RecordAnonymizationField.SetRange("Field No.", Target.FieldNo(Description));
        RecordAnonymizationField.DeleteAll(false);
    end;

    local procedure PrepareTestBufferRun()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
    begin
        TestBuffer.DeleteAll(false);
        DeleteTestBufferFieldRows();
    end;

    local procedure CleanUpTestBufferRun()
    var
        TestBuffer: Record "Admin Tool Test Buffer";
    begin
        TestBuffer.DeleteAll(false);
        DeleteTestBufferFieldRows();
    end;

    local procedure DeleteTestBufferFieldRows()
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        RecordAnonymizationField.SetRange("Table ID", Database::"Admin Tool Test Buffer");
        RecordAnonymizationField.DeleteAll(false);
    end;

    // Like FlagOnlyTestBufferForDeletion: the run only ever sees the rows of the test table, so flags left
    // from interactive use in this database can never be anonymized by a test.
    local procedure FilterToTestBuffer(var RecordAnonymizationField: Record "Record Anonymization Field")
    begin
        RecordAnonymizationField.Reset();
        RecordAnonymizationField.SetRange("Table ID", Database::"Admin Tool Test Buffer");
        RecordAnonymizationField.SetRange(Anonymize, true);
        Assert.IsFalse(RecordAnonymizationField.IsEmpty(), 'At least one field of the test table should be flagged.');
    end;

    local procedure FlagTestBufferField(FieldNo: Integer; Method: Enum "Anonymization Method")
    var
        RecordAnonymizationField: Record "Record Anonymization Field";
    begin
        RecordAnonymizationField.Init();
        RecordAnonymizationField.Validate("Table ID", Database::"Admin Tool Test Buffer");
        RecordAnonymizationField.Method := Method;
        RecordAnonymizationField.Validate("Field No.", FieldNo);
        RecordAnonymizationField.Anonymize := true;
        RecordAnonymizationField.Insert(true);
    end;

    local procedure InsertTestBufferRecord(BufferNo: Code[20]; Description: Text[100])
    var
        TestBuffer: Record "Admin Tool Test Buffer";
    begin
        TestBuffer.Init();
        TestBuffer."No." := BufferNo;
        TestBuffer.Description := Description;
        TestBuffer.Insert(false);
    end;

    local procedure FindAnonymizationAuditLogEntry(var AuditLogEntry: Record "Audit Log Entry")
    begin
        AuditLogEntry.SetRange("Table ID", Database::"Admin Tool Test Buffer");
        AuditLogEntry.SetRange("Triggered By", 'Admin Toolbox - Anonymize Records');
        Assert.IsTrue(AuditLogEntry.FindLast(), 'An audit log entry for the anonymization should exist.');
    end;
}
