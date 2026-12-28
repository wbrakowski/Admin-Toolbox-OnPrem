namespace AdminToolbox;

using System.Environment;
using System.Environment.Configuration;
using System.Integration;
using System.Reflection;
using System.Security.AccessControl;
using System.Security.User;
using System.Utilities;

page 51001 "Admin Toolbox"
{
    AboutText = 'This toolbox assists you with the following tasks: deleting or editing records, viewing or importing licenses, running tables, publishing apps.';
    AboutTitle = 'About the Admin Toolbox';
    ApplicationArea = All;
    Caption = 'Admin Toolbox';
    DataCaptionExpression = '';
    InherentEntitlements = X;
    InherentPermissions = X;
    InsertAllowed = false;
    PageType = Document;
    Permissions = tabledata "Admin Toolbox Setup" = ri;
    SaveValues = true;
    SourceTable = Integer;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            group(Welcome)
            {
                Caption = 'Welcome to Admin Toolbox';
                Visible = ShowInlineHelp;

                field(WelcomeText1; WelcomeText1)
                {
                    Editable = false;
                    MultiLine = true;
                    ShowCaption = false;
                    StyleExpr = 'Standard';
                }
                field(HowToLbl; HowToLbl)
                {
                    AboutText = 'Click on the link to open the documentation for the Admin Toolbox.';
                    AboutTitle = 'How to use this app';
                    ApplicationArea = Basic, Suite;
                    Editable = false;
                    ShowCaption = false;
                    ToolTip = 'Specifies a link to the comprehensive documentation for the Admin Toolbox with examples, best practices, and step-by-step guides for all functions.';

                    trigger OnDrillDown()
                    begin
                        AdminToolMgt.OpenReadme();
                    end;
                }
                field(WelcomeText2; WelcomeText2)
                {
                    Editable = false;
                    MultiLine = true;
                    ShowCaption = false;
                    StyleExpr = 'Attention';
                }
                field(WelcomeText3; WelcomeText3)
                {
                    Editable = false;
                    MultiLine = true;
                    ShowCaption = false;
                    StyleExpr = 'Favorable';
                }
                field(WelcomeText4; WelcomeText4)
                {
                    Editable = false;
                    MultiLine = true;
                    ShowCaption = false;
                    StyleExpr = 'Standard';
                }
            }
            group(Howto)
            {
                Caption = 'How To';
            }
            part(Tables; "Record Deletion")
            {
                AboutText = 'This is an overview of all the tables in the system. You can run the table, delete all records from a table, edit specific records, delete a selection of records.';
                AboutTitle = 'About tables';
            }
#if OnPrem
            part(LicenseInformation; "License Information")
            {
                AboutText = 'View the details of your current license or import a new license.';
                AboutTitle = 'About license information';
                UpdatePropagation = Both;
                Visible = IsOnPrem;
            }
#endif

            group(Information)
            {
                AboutText = 'The links in this fast tab will run the different tables.';
                AboutTitle = 'About information';
                Caption = 'Information';
                Editable = false;
                group(Session)
                {
                    Caption = 'Session';
                    field(SessionInformationLbl; SessionInformationLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Session".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::Session);
                        end;
                    }
                    field(ActiveSessionLbl; ActiveSessionLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Active Session".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Active Session");
                        end;
                    }
                    field(SessionEventLbl; SessionEventLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Session Event".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Session Event");
                        end;
                    }
                }
                group(Metadata)
                {
                    Caption = 'Metadata';
                    field(TableMetadataLbl; TableMetadataLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Table Metadata".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Table Metadata");
                        end;
                    }
                    field(CodeunitMetadataLbl; CodeunitMetadataLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Codeunit Metadata".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"CodeUnit Metadata");
                        end;
                    }
                    field(PageMetadataLbl; PageMetadataLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Page Metadata".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Page Metadata");
                        end;
                    }
                }
                group(Object)
                {
                    Caption = 'Object';
                    field(AllObjectsLbl; AllObjectsLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "AllObj".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::AllObj);
                        end;
                    }
                    field(FieldLbl; FieldLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Field".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::Field);
                        end;
                    }
                    field(KeyLbl; KeyLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Key".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Key");
                        end;
                    }
                    field(RecordLinkLbl; RecordLinkLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "Record Link".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"Record Link");
                        end;
                    }
                }
                group(API)
                {
                    Caption = 'API';
                    field(APIWebhookSubscriptionLbl; APIWebhookSubscriptionLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "API Webhook Subscription".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"API Webhook Subscription");
                        end;
                    }
                    field(APIWebhookNotificationLbl; APIWebhookNotificationLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "API Webhook Notification".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"API Webhook Notification");
                        end;
                    }
                }
                group(License)
                {
                    Caption = 'License';
                    field(LicensePermissionLbl; LicensePermissionLbl)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the link that will run the table "License Permission".';

                        trigger OnDrillDown()
                        begin
                            AdminToolMgt.OpenTable(Database::"License Permission");
                        end;
                    }
                }
                group(Select)
                {
                    AboutText = 'Use the table selector if you want to run a specific table.';
                    AboutTitle = 'About Table Selector';
                    Caption = 'Table Selector';

                    field(SelectedTableNoText; SelectedTableNoText)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the table no. that you want to run with the table selector.';

                        trigger OnAssistEdit()
                        var
                            AllObjWithCaption: Record AllObjWithCaption;
                        begin
                            if Page.RunModal(Page::"Table Objects", AllObjWithCaption) = Action::LookupOK then begin
                                SelectedTableNo := AllObjWithCaption."Object ID";
                                SelectedTableNoText := Format(SelectedTableNo);
                                SelectedTableTxt := AllObjWithCaption."Object Caption";
                            end;
                        end;
                    }
                    field(SelectedTableTxt; SelectedTableTxt)
                    {
                        ApplicationArea = Basic, Suite;
                        Editable = false;
                        ShowCaption = false;
                        ToolTip = 'Specifies the table name that you want to run with the table selector.';

                        trigger OnDrillDown()
                        var
                            NoTableNoSelectedErr: Label 'Select a table in the field "Table No." before you run this link.';
                        begin
                            if SelectedTableNo <> 0 then
                                AdminToolMgt.OpenTable(SelectedTableNo)
                            else
                                Error(NoTableNoSelectedErr);
                        end;
                    }
                }
            }
        }
        area(FactBoxes)
        {
            part(TableBackups; "Table Backup FactBox")
            {
                Caption = 'Table Backups';
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OpenDashboard)
            {
                Caption = 'Open Dashboard';
                Image = ViewDetails;
                ToolTip = 'Opens the Admin Toolbox Dashboard with statistics, quick actions, and color-coded operations by risk level.';

                trigger OnAction()
                begin
                    Page.Run(Page::"Admin Toolbox Dashboard");
                end;
            }
            group(TableManagement)
            {
                Caption = 'Table Management';
                Image = Table;

                action(InsertUpdateTables)
                {
                    AboutText = 'Use this function if your want to see the tables in the system or want to edit/delete records';
                    AboutTitle = 'Fills or updates the "Table" sub page';
                    Caption = 'Refresh Table List';
                    Image = Refresh;
                    ToolTip = 'Inserts or updates the table information in the fast tab "Tables" for all the tables in the system.';

                    trigger OnAction()
                    begin
                        AdminToolMgt.InsertUpdateTables();
                        CurrPage.Update(false);
                    end;
                }
                action(ViewRecords)
                {
                    AboutText = 'This will run the selected table in a separate window.';
                    AboutTitle = 'View the records of the table';
                    Caption = 'View Records';
                    Image = Table;
                    ToolTip = 'Runs the selected table in a separate window.';
                    trigger OnAction()
                    var
                        RecordDeletion: Record "Record Deletion";
                    begin
                        CurrPage.Tables.Page.GetRecord(RecordDeletion);
                        AdminToolMgt.ViewRecords(RecordDeletion);
                    end;
                }
                action(EditTable)
                {
                    AboutText = 'Use this action to open the table editor where you can edit or delete selected records.';
                    AboutTitle = 'A very powerful table editor';
                    Caption = 'Edit Table';
                    Image = EditLines;
                    ToolTip = 'Opens the table editor where you can edit or delete selected records.';
                    trigger OnAction()
                    begin
                        AdminToolMgt.OpenTableEditor(CurrPage.Tables.Page.GetSelectedTableNo());
                        CurrPage.Update(false);
                    end;
                }
                action(CheckTableRelations)
                {
                    AboutText = 'Runs through all records and uses the field relations defined in the table "Field" in Business Central to validate the table relations.';
                    AboutTitle = 'Check your tables for relation errors';
                    Caption = 'Check Table Relations';
                    Image = Relationship;
                    ToolTip = 'This function runs through all records and uses the field relations defined in the table "Field" in Business Central to validate the table relations.';
                    trigger OnAction()
                    begin
                        AdminToolMgt.CheckTableRelations();
                        CurrPage.Update(false);
                    end;
                }
            }
            group(RecordDeletion)
            {
                Caption = 'Record Deletion';
                Image = Delete;

                action(SuggestsRecords)
                {
                    AboutText = 'Suggests you records that you may want to delete by checking off the field "Delete Records". This is useful if you want to "clean" a company from transactional data.';
                    AboutTitle = 'Your assistant if you want to delete all records from tables';
                    Caption = 'Suggest Records';
                    Ellipsis = true;
                    Image = Suggest;
                    ToolTip = 'Opens a dialog and ask you which records you want to delete. If you continue, the field "Delete records" of the suggested tables will be checked off in the table overview.';
                    trigger OnAction()
                    begin
                        AdminToolMgt.SuggestRecordsToDelete();
                        CurrPage.Update(false);
                    end;
                }
                action(PreviewDeletion)
                {
                    Caption = 'Preview Deletion';
                    Image = View;
                    ToolTip = 'Counts records in all marked tables without deleting data or running triggers.';

                    trigger OnAction()
                    begin
                        Page.RunModal(Page::"Deletion Preview");
                    end;
                }
                action(DeleteRecords)
                {
                    AboutText = 'Use this action to delete the records that were suggested to you or that you marked for deletion yourself.';
                    AboutTitle = 'The bad evil executioner';
                    Caption = 'Delete Marked Records';
                    Ellipsis = true;
                    Image = Delete;
                    ToolTip = 'Opens a dialog and if confirmed deletes the records from the tables where the field "Delete Records" is checked off.';
                    trigger OnAction()
                    begin
                        AdminToolMgt.DeleteRecords();
                        CurrPage.Update(false);
                    end;
                }
                action(ClearRecords)
                {
                    AboutText = 'Clears the checkboxes of the field "Delete Records" in all tables.';
                    AboutTitle = 'Your fellow cleaning service';
                    Caption = 'Clear Selection';
                    Image = ClearFilter;
                    ToolTip = 'Clears the checkboxes of the field "Delete Records" in all tables.';
                    trigger OnAction()
                    begin
                        AdminToolMgt.ClearRecordsToDelete();
                        CurrPage.Update(false);
                    end;
                }
            }
            group(ProfileActions)
            {
                Caption = 'Profiles';
                action(ApplyProfile)
                {
                    Caption = 'Apply Profile';
                    Image = Apply;
                    ToolTip = 'Select a profile and replace or extend the marked tables without deleting records.';

                    trigger OnAction()
                    var
                        ApplyDialog: Page "Apply Deletion Profile";
                    begin
                        if ApplyDialog.RunModal() <> Action::OK then
                            exit;
                        ApplyDialog.ApplySelection();
                        CurrPage.Update(false);
                    end;
                }
                action(SaveSelection)
                {
                    Caption = 'Save as Profile';
                    Image = Save;
                    ToolTip = 'Save all marked tables in this company as a new shared profile.';

                    trigger OnAction()
                    var
                        DialogPage: Page "New Deletion Profile";
                        Source: Enum "Deletion Profile Source";
                        NewCode: Code[20];
                        Description: Text[100];
                    begin
                        if DialogPage.RequestNew(false, NewCode, Description, Source) then
                            Profiles.SaveSelection(NewCode, Description, false);
                    end;
                }
                action(UpdateSelection)
                {
                    Caption = 'Update Profile';
                    Image = Refresh;
                    ToolTip = 'Replace the profile contents across all companies with the marked tables.';

                    trigger OnAction()
                    var
                        Profile: Record "Deletion Profile";
                        ConfirmManagement: Codeunit "Confirm Management";
                        ProfileLookup: Page "Deletion Profiles";
                        UpdateQst: Label 'Replace all tables in profile %1 for every company with this company''s selection?', Comment = '%1 = profile code';
                    begin
                        ProfileLookup.LookupMode(true);
                        if ProfileLookup.RunModal() <> Action::LookupOK then
                            exit;
                        ProfileLookup.GetRecord(Profile);
                        Profile.TestField(Code);
                        if ConfirmManagement.GetResponseOrDefault(StrSubstNo(UpdateQst, Profile.Code), false) then
                            Profiles.SaveSelection(Profile.Code, Profile.Description, true);
                    end;
                }
                action(GenerateProfile)
                {
                    Caption = 'Generate Profile';
                    Image = Suggest;
                    ToolTip = 'Generate a new profile from standard suggestions for one area or all areas.';

                    trigger OnAction()
                    var
                        DialogPage: Page "New Deletion Profile";
                        Source: Enum "Deletion Profile Source";
                        NewCode: Code[20];
                        Description: Text[100];
                    begin
                        if DialogPage.RequestNew(true, NewCode, Description, Source) then
                            Profiles.Generate(NewCode, Description, Source);
                    end;
                }
                action(ManageProfiles)
                {
                    Caption = 'Manage Profiles';
                    Image = List;
                    ToolTip = 'Edit, copy, validate, import, export or delete shared profiles.';

                    trigger OnAction()
                    begin
                        Page.RunModal(Page::"Deletion Profiles");
                        CurrPage.Update(false);
                    end;
                }
            }
            group(Anonymization)
            {
                Caption = 'Anonymization';
                Image = Lock;

                action(AnonymizeRecords)
                {
                    AboutText = 'Replace names, addresses, e-mail addresses, phone numbers and bank data in a test database with anonymous values. The same original value always gets the same replacement within one run.';
                    AboutTitle = 'Anonymize Records';
                    Caption = 'Anonymize Records';
                    Image = Lock;
                    RunObject = page "Record Anonymization Fields";
                    ToolTip = 'Opens the list of fields to anonymize, where you can also start the anonymization run.';
                }
            }
            group(BackupRestore)
            {
                Caption = 'Backup & Restore';
                Image = Archive;

                action(ManageBackups)
                {
                    AboutText = 'View, create, restore and manage backups of your table data.';
                    AboutTitle = 'Manage Table Backups';
                    Caption = 'Manage Backups';
                    Image = Archive;
                    ToolTip = 'Opens the table backup management where you can view, create, restore and export/import backups.';

                    trigger OnAction()
                    begin
                        Page.Run(Page::"Table Backup List");
                    end;
                }
                action(ViewAuditLog)
                {
                    AboutText = 'View the audit log of all delete and modify operations including field changes.';
                    AboutTitle = 'View Audit Log';
                    Caption = 'View Audit Log';
                    Image = EntryStatistics;
                    ToolTip = 'Opens the audit log where you can see all operations performed in the Admin Toolbox including who did what and when.';

                    trigger OnAction()
                    begin
                        Page.Run(Page::"Audit Log Entries");
                    end;
                }
            }
            group(AppManagement)
            {
                Caption = 'App Management';
                Image = Installments;
                Visible = IsOnPrem;

                action(PublishApp)
                {
                    AboutText = 'Instead of using powershell, you can use this action to publish and install apps. The action will use the powershellrunner to publish and install the app.';
                    AboutTitle = 'Publish and Install apps without powershell';
                    Caption = 'Publish & Install App';
                    Ellipsis = true;
                    Image = Installments;
                    ToolTip = 'Publishes and installs the selected app by using the powershell runner.';

                    trigger OnAction()
                    var
                        AdminToolMgt: Codeunit "Admin Tool Mgt.";
                    begin
                        AdminToolMgt.PublishApp();
                    end;
                }
            }
        }
        area(Navigation)
        {
            action(Setup)
            {
                AboutText = 'Open the setup if you want to set up additional functionalities of the Admin Toolbox.';
                AboutTitle = 'About the setup';
                Caption = 'Setup';
                Image = Setup;
                RunObject = page "Admin Toolbox Setup";
                ToolTip = 'Opens the setup of the Admin Toolbox.';
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(OpenDashboard_Promoted; OpenDashboard)
                {
                }
                actionref(Setup_Promoted; Setup)
                {
                }
            }
            group(Category_Tables)
            {
                Caption = 'Tables';

                actionref(InsertUpdateTables_Promoted; InsertUpdateTables)
                {
                }
                actionref(ViewRecords_Promoted; ViewRecords)
                {
                }
                actionref(EditTable_Promoted; EditTable)
                {
                }
                actionref(CheckTableRelations_Promoted; CheckTableRelations)
                {
                }
            }
            group(Category_Deletion)
            {
                Caption = 'Deletion';

                actionref(SuggestsRecords_Promoted; SuggestsRecords)
                {
                }
                actionref(PreviewDeletion_Promoted; PreviewDeletion)
                {
                }
                actionref(DeleteRecords_Promoted; DeleteRecords)
                {
                }
                actionref(ClearRecords_Promoted; ClearRecords)
                {
                }
            }
            group(Category_Profiles)
            {
                Caption = 'Profiles';

                actionref(ApplyProfile_Promoted; ApplyProfile) { }
                actionref(SaveSelection_Promoted; SaveSelection) { }
                actionref(UpdateSelection_Promoted; UpdateSelection) { }
                actionref(GenerateProfile_Promoted; GenerateProfile) { }
                actionref(ManageProfiles_Promoted; ManageProfiles) { }
            }
            group(Category_Anonymization)
            {
                Caption = 'Anonymization';

                actionref(AnonymizeRecords_Promoted; AnonymizeRecords)
                {
                }
            }
            group(Category_AuditAndBackup)
            {
                Caption = 'Audit & Backup';

                actionref(ManageBackups_Promoted; ManageBackups)
                {
                }
                actionref(ViewAuditLog_Promoted; ViewAuditLog)
                {
                }
            }
            group(Category_Apps)
            {
                Caption = 'Apps';

                actionref(PublishApp_Promoted; PublishApp)
                {
                }
            }
        }
    }
    var
        Profiles: Codeunit "Deletion Profile Mgt.";
        AdminToolMgt: Codeunit "Admin Tool Mgt.";
        EnvironmentInformation: Codeunit "Environment Information";
        IsOnPrem: Boolean;
        ShowInlineHelp: Boolean;
        CurrentTableID: Integer;
        SelectedTableNo: Integer;
        ActiveSessionLbl: Label 'Active Session';
        AllObjectsLbl: Label 'All Objects';
        APIWebhookNotificationLbl: Label 'API Webhook Notification';
        APIWebhookSubscriptionLbl: Label 'API Webhook Subscription';
        CodeunitMetadataLbl: Label 'Codeunit Metadata';
        FieldLbl: Label 'Field';
        HowToLbl: Label 'Learn how to use this tool';
        KeyLbl: Label 'Key';
        LicensePermissionLbl: Label 'License Permission';
        PageMetadataLbl: Label 'Page Metadata';
        RecordLinkLbl: Label 'Record Link';
        SessionEventLbl: Label 'Session Event';
        SessionInformationLbl: Label 'Session Information';
        TableMetadataLbl: Label 'Table Metadata';
        SelectedTableNoText, SelectedTableTxt : Text;
        WelcomeText1: Text;
        WelcomeText2: Text;
        WelcomeText3: Text;
        WelcomeText4: Text;

    trigger OnOpenPage()
    var
        AdminToolboxSetup: Record "Admin Toolbox Setup";
        UserPermissions: Codeunit "User Permissions";
        NoTableSelectedLbl: Label 'No table to run selected';
        ThreeDotsLbl: Label 'Use the three dots on the right to select a table that you want to run';
    begin
        if not UserPermissions.IsSuper(UserSecurityId()) then
            Error('');
        SelectedTableTxt := NoTableSelectedLbl;
        SelectedTableNoText := ThreeDotsLbl;
        IsOnPrem := EnvironmentInformation.IsOnPrem();

        // Load UI settings
        if not AdminToolboxSetup.Get() then begin
            AdminToolboxSetup.Init();
            AdminToolboxSetup.Insert(false);
        end;

        ShowInlineHelp := AdminToolboxSetup."Enable Inline Documentation";
        InitializeWelcomeTexts();
    end;

    local procedure InitializeWelcomeTexts()
    var
        Welcome1Lbl: Label '🛠️ Admin Toolbox provides powerful tools for system administration.';
        Welcome2Lbl: Label '⚠️ IMPORTANT: Always create backups before modifying or deleting data!';
        Welcome3Lbl: Label '✅ All operations are logged in the Audit Log for compliance.';
        Welcome4Lbl: Label '📊 Use the Dashboard for an overview of your system statistics.';
        ReadThisLbl: Label ' Please read this before proceeding:';
    begin
        WelcomeText1 := Welcome1Lbl + ReadThisLbl;
        WelcomeText2 := Welcome2Lbl;
        WelcomeText3 := Welcome3Lbl;
        WelcomeText4 := Welcome4Lbl;
    end;

    trigger OnAfterGetCurrRecord()
    var
        RecDeletion: Record "Record Deletion";
    begin
        CurrPage.Tables.Page.GetRecord(RecDeletion);
        if RecDeletion."Table ID" <> CurrentTableID then begin
            CurrentTableID := RecDeletion."Table ID";
            CurrPage.TableBackups.Page.SetTableFilter(CurrentTableID);
        end;
    end;
}
