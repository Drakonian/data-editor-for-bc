codeunit 81151 "TDET Debug Permissions"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        LibraryLowerPermissions: Codeunit "Library - Lower Permissions";
        DebugData: Codeunit "TDET Debug Data";

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure EditLocalReadDET()
    begin
        TryAll(true, true, true);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure EditLocalDET()
    begin
        TryAll(true, false, true);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure EditLocalRead()
    begin
        TryAll(true, true, false);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DumpExpanded()
    begin
        LibraryLowerPermissions.SetOutsideO365Scope();
        Error('DUMP %1', Dump(2000000254));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DumpPermission()
    begin
        LibraryLowerPermissions.SetOutsideO365Scope();
        Error('DUMP %1', Dump(2000000005));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DumpMetadataPermission()
    begin
        LibraryLowerPermissions.SetOutsideO365Scope();
        Error('DUMP %1', Dump(2000000251));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DumpTenantPermission()
    begin
        LibraryLowerPermissions.SetOutsideO365Scope();
        Error('DUMP %1', Dump(2000000166));
    end;

    local procedure TryAll(AddLocal: Boolean; AddRead: Boolean; AddDET: Boolean)
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        DataOperations: Codeunit "DET Data Operations";
        RecRef: RecordRef;
        FieldRefVar: FieldRef;
        Result: TextBuilder;
    begin
        LibraryLowerPermissions.SetOutsideO365Scope();
        LibraryLowerPermissions.AddPermissionSet('DET DATA EDITOR TOOL');
        DebugData.CreateEntry(CustLedgerEntry);
        Commit();
        LibraryLowerPermissions.SetLocal();
        if AddRead then
            LibraryLowerPermissions.AddeRead();
        if AddDET then
            LibraryLowerPermissions.AddPermissionSet('DET DATA EDITOR TOOL');

        Result.Append(StrSubstNo('Read %1 Write %2 ', CustLedgerEntry.ReadPermission(), CustLedgerEntry.WritePermission()));

        asserterror
        begin
            CustLedgerEntry.Description := 'direct';
            CustLedgerEntry.Modify();
            Error('MODIFIED');
        end;
        Result.Append('Direct: ' + CopyStr(GetLastErrorText(), 1, 150) + ' ');

        asserterror
        begin
            RecRef.Get(CustLedgerEntry.RecordId());
            FieldRefVar := RecRef.Field(CustLedgerEntry.FieldNo(Description));
            FieldRefVar.Value('viaobject');
            DataOperations.ModifyRecord(RecRef, false);
            Error('MODIFIED');
        end;
        Result.Append('Object: ' + CopyStr(GetLastErrorText(), 1, 150) + ' ');

        Clear(RecRef);
        asserterror
        begin
            RecRef.Get(CustLedgerEntry.RecordId());
            FieldRefVar := RecRef.Field(CustLedgerEntry.FieldNo(Description));
            FieldRefVar.Value('viaobject');
            DataOperations.ModifyRecord(RecRef, true);
            Error('MODIFIED');
        end;
        Result.Append('Object with trigger: ' + CopyStr(GetLastErrorText(), 1, 150));
        Error('RESULT %1', Result.ToText());
    end;

    local procedure Dump(TableNo: Integer): Text
    var
        RecRef: RecordRef;
        Result: TextBuilder;
        Line: Text;
        i: Integer;
        LineCount: Integer;
        IsMatch: Boolean;
        RoleTxt: Text;
        ObjectIdTxt: Text;
        ValueTxt: Text;
    begin
        RecRef.Open(TableNo);
        if RecRef.FindSet() then
            repeat
                Line := '';
                RoleTxt := '';
                ObjectIdTxt := '';
                for i := 1 to RecRef.FieldCount() do begin
                    ValueTxt := Format(RecRef.FieldIndex(i).Value());
                    if RecRef.FieldIndex(i).Name() = 'Role ID' then
                        RoleTxt := UpperCase(ValueTxt);
                    if RecRef.FieldIndex(i).Name() = 'Object ID' then
                        ObjectIdTxt := ValueTxt;
                    if StrPos(RecRef.FieldIndex(i).Name(), 'Permission') > 0 then
                        Line += CopyStr(ValueTxt, 1, 3) + ',';
                end;
                IsMatch := (RoleTxt in ['LOCAL', 'D365 READ', 'DET DATA EDITOR TOOL', 'SUPER']) and (DelChr(ObjectIdTxt, '=', '., ') in ['0', '21', '112']);
                if IsMatch and (LineCount < 60) then begin
                    LineCount += 1;
                    Result.Append(RoleTxt + '/' + ObjectIdTxt + ':' + Line + ' | ');
                end;
            until RecRef.Next() = 0;
        exit(StrSubstNo('%1 lines=%2 total=%3: ', RecRef.Name(), LineCount, RecRef.Count()) + Result.ToText());
    end;
}
