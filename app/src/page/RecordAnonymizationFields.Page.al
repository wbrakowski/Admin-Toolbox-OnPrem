namespace AdminToolbox;

using System.Security.User;

page 51010 "Record Anonymization Fields"
{
    ApplicationArea = All;
    Caption = 'Record Anonymization Fields';
    PageType = List;
    SourceTable = "Record Anonymization Field";
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Table ID"; Rec."Table ID")
                {
                }
                field("Table Name"; Rec."Table Name")
                {
                }
                field("Field No."; Rec."Field No.")
                {
                }
                field("Field Name"; Rec."Field Name")
                {
                }
                field(Method; Rec.Method)
                {
                }
                field(Anonymize; Rec.Anonymize)
                {
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SuggestFields)
            {
                Caption = 'Suggest Fields';
                Image = Suggest;
                ToolTip = 'Adds the name, address, contact, e-mail, phone and bank fields of customers, vendors, contacts, employees, bank accounts, addresses and sales and purchase documents and flags them for anonymization.';
                trigger OnAction()
                begin
                    RecordAnonymizationMgt.SuggestFields();
                end;
            }
            action(ClearFields)
            {
                Caption = 'Clear Anonymize Flags';
                Image = ClearLog;
                ToolTip = 'Clears the Anonymize flag on all fields.';
                trigger OnAction()
                begin
                    RecordAnonymizationMgt.ClearFieldsToAnonymize();
                end;
            }
            action(AnonymizeRecords)
            {
                Caption = 'Anonymize Records';
                Image = Lock;
                ToolTip = 'Replaces the values of all flagged fields in all records of their tables. The original values cannot be restored.';
                trigger OnAction()
                begin
                    RecordAnonymizationMgt.AnonymizeRecords();
                end;
            }
            action(ViewAuditLog)
            {
                Caption = 'View Audit Log';
                Image = EntryStatistics;
                RunObject = page "Audit Log Entries";
                ToolTip = 'Opens the audit log where every anonymization run is recorded per table.';
            }
        }
        area(Promoted)
        {
            group(Category_Fields)
            {
                Caption = 'Fields';

                actionref(SuggestFields_Promoted; SuggestFields)
                {
                }
                actionref(ClearFields_Promoted; ClearFields)
                {
                }
            }
            group(Category_Anonymization)
            {
                Caption = 'Anonymization';

                actionref(AnonymizeRecords_Promoted; AnonymizeRecords)
                {
                }
                actionref(ViewAuditLog_Promoted; ViewAuditLog)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        UserPermissions: Codeunit "User Permissions";
    begin
        if not UserPermissions.IsSuper(UserSecurityId()) then
            Error('');
    end;

    var
        RecordAnonymizationMgt: Codeunit "Record Anonymization Mgt.";
}
