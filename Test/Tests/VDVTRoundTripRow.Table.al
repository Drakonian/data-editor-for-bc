table 72996800 "VDVT Round Trip Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Description; Text[50]) { }
        field(3; Reference; BigInteger) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByDescription; Description) { }
    }
}
