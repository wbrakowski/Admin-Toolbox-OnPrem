namespace AdminToolbox.Test;

// Bound only for the rollback test. Never subscribe to business tables.
codeunit 51108 "Admin Tool Abort Anonymization"
{
    EventSubscriberInstance = Manual;
    Permissions = tabledata "Admin Tool Test Buffer" = r;

    [EventSubscriber(ObjectType::Table, Database::"Admin Tool Test PK Target", OnAfterModifyEvent, '', false, false)]
    local procedure "Admin Tool Test PK Target_OnAfterModifyEvent"(var Rec: Record "Admin Tool Test PK Target")
    var
        TestBuffer: Record "Admin Tool Test Buffer";
        InterruptedErr: Label 'Test interruption after both changes.', Locked = true;
    begin
        if Rec."Code & No. (Key)" <> 'ATOMIC2' then
            exit;
        if TestBuffer.Get('ATOMIC1') then
            if TestBuffer.Description.StartsWith('ANON-') and (TestBuffer.Description = Rec.Description) then
                Error(InterruptedErr);
    end;
}
