codeunit 81150 "TDET Debug Data"
{
    Permissions = tabledata "Cust. Ledger Entry" = rim, tabledata "Sales Invoice Header" = rim;

    procedure CreateEntry(var CustLedgerEntry: Record "Cust. Ledger Entry")
    var
        LibraryUtility: Codeunit "Library - Utility";
        LibrarySales: Codeunit "Library - Sales";
    begin
        CustLedgerEntry.Init();
        CustLedgerEntry."Entry No." := LibraryUtility.GetNewRecNo(CustLedgerEntry, CustLedgerEntry.FieldNo("Entry No."));
        CustLedgerEntry."Customer No." := LibrarySales.CreateCustomerNo();
        CustLedgerEntry."Posting Date" := WorkDate();
        CustLedgerEntry.Description := 'old';
        CustLedgerEntry.Insert();
    end;
}
