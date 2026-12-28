namespace AdminToolbox;

/// <summary>
/// Preserves persisted enum values when zero becomes the empty choice.
/// </summary>
codeunit 51007 "Admin Tool Upgrade"
{
    Access = Internal;
    Subtype = Upgrade;
    Permissions = tabledata "Record Anonymization Field" = rm;

    trigger OnUpgradePerCompany()
    var
        Selection: Record "Record Anonymization Field";
        CurrentModule: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(CurrentModule);
        if not NeedsMigration(CurrentModule.DataVersion()) then
            exit;

        MigrateMethod(Selection);
    end;

    internal procedure NeedsMigration(DataVersion: Version): Boolean
    begin
        exit(DataVersion < Version.Create(29, 2, 0, 0));
    end;

    internal procedure MigrateMethod(var Selection: Record "Record Anonymization Field")
    begin
        Selection.SetRange(Method, Selection.Method::" ");
        Selection.ModifyAll(Method, Selection.Method::"Replacement Text", false);
        Selection.SetRange(Method);
    end;
}
