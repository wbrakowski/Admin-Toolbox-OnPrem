namespace AdminToolbox;

enum 51005 "Anonymization Method"
{
    Extensible = false;

    value(0; " ")
    {
        Caption = ' ', Locked = true;
    }
    value(4; "Replacement Text")
    {
        Caption = 'Replacement Text';
    }
    value(1; Blank)
    {
        Caption = 'Blank';
    }
    value(2; "E-Mail")
    {
        Caption = 'E-Mail';
    }
    value(3; Digits)
    {
        Caption = 'Digits';
    }
}
