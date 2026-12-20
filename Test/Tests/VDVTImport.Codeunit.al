codeunit 72996806 "VDVT Import"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        LibrarySales: Codeunit "Library - Sales";
        LibraryUtility: Codeunit "Library - Utility";
        Assert: Codeunit "Library Assert";
        ExpectedResultLine: Text;
        InsertedLbl: Label 'Inserted: %1', Locked = true;

    [Test]
    [HandlerFunctions('ImportResultMessageHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ImportJSONInsertsNewRecords()
    var
        Customer: Record Customer;
        TempBlob: Codeunit "Temp Blob";
        DataEditorMgt: Codeunit "VDV Data Editor Mgt.";
        FileInStream: InStream;
        FirstNo, SecondNo : Code[20];
    begin
        // [SCENARIO 87] JSON import with Import On Find = Error inserts new records and reports the right count
        FirstNo := GenerateCustomerNo();
        SecondNo := GenerateCustomerNo();
        CreateJSONFile(TempBlob, FirstNo, SecondNo);
        TempBlob.CreateInStream(FileInStream, TextEncoding::UTF8);
        ExpectedResultLine := StrSubstNo(InsertedLbl, 2);

        DataEditorMgt.ImportJSON(FileInStream, Enum::"VDV Import On Find"::Error, false);

        Assert.IsTrue(Customer.Get(FirstNo), 'The first record must be inserted.');
        Assert.IsTrue(Customer.Get(SecondNo), 'The second record must be inserted.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ImportJSONLastRowDuplicateRaisesErrorBeforeResult()
    var
        Customer: Record Customer;
        ExistingCustomer: Record Customer;
        TempBlob: Codeunit "Temp Blob";
        DataEditorMgt: Codeunit "VDV Data Editor Mgt.";
        FileInStream: InStream;
        NewNo: Code[20];
    begin
        // [SCENARIO 87] When the last row of a JSON import already exists, the import fails before the result message
        // [SCENARIO 87] is shown and the rows inserted before it are rolled back.
        // No message handler: a result message shown before the error would fail the test.
        LibrarySales.CreateCustomer(ExistingCustomer);
        NewNo := GenerateCustomerNo();
        CreateJSONFile(TempBlob, NewNo, ExistingCustomer."No.");
        TempBlob.CreateInStream(FileInStream, TextEncoding::UTF8);

        asserterror DataEditorMgt.ImportJSON(FileInStream, Enum::"VDV Import On Find"::Error, false);

        Assert.ExpectedErrorCode('DB:RecordExists');
        Assert.IsFalse(Customer.Get(NewNo), 'The record inserted before the duplicate must be rolled back.');
    end;

    [Test]
    [HandlerFunctions('ImportResultMessageHandler')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ImportExcelInsertsNewRecords()
    var
        Customer: Record Customer;
        TempBlob: Codeunit "Temp Blob";
        DataEditorMgt: Codeunit "VDV Data Editor Mgt.";
        FileInStream: InStream;
        FirstNo, SecondNo : Code[20];
    begin
        // [SCENARIO 87] Excel import with Import On Find = Error inserts new records and reports the right count
        FirstNo := GenerateCustomerNo();
        SecondNo := GenerateCustomerNo();
        CreateExcelFile(TempBlob, FirstNo, SecondNo);
        TempBlob.CreateInStream(FileInStream);
        ExpectedResultLine := StrSubstNo(InsertedLbl, 2);

        DataEditorMgt.ImportExcel(FileInStream, Enum::"VDV Import On Find"::Error, false);

        Assert.IsTrue(Customer.Get(FirstNo), 'The first record must be inserted.');
        Assert.IsTrue(Customer.Get(SecondNo), 'The second record must be inserted.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ImportExcelLastRowDuplicateRaisesErrorBeforeResult()
    var
        Customer: Record Customer;
        ExistingCustomer: Record Customer;
        TempBlob: Codeunit "Temp Blob";
        DataEditorMgt: Codeunit "VDV Data Editor Mgt.";
        FileInStream: InStream;
        NewNo: Code[20];
    begin
        // [SCENARIO 87] When the last row of an Excel import already exists, the import fails before the result message
        // [SCENARIO 87] is shown and the rows inserted before it are rolled back.
        // No message handler: a result message shown before the error would fail the test.
        LibrarySales.CreateCustomer(ExistingCustomer);
        NewNo := GenerateCustomerNo();
        CreateExcelFile(TempBlob, NewNo, ExistingCustomer."No.");
        TempBlob.CreateInStream(FileInStream);

        asserterror DataEditorMgt.ImportExcel(FileInStream, Enum::"VDV Import On Find"::Error, false);

        Assert.ExpectedErrorCode('DB:RecordExists');
        Assert.IsFalse(Customer.Get(NewNo), 'The record inserted before the duplicate must be rolled back.');
    end;

    local procedure GenerateCustomerNo(): Code[20]
    var
        Customer: Record Customer;
    begin
        exit(CopyStr(LibraryUtility.GenerateRandomCode(Customer.FieldNo("No."), Database::Customer), 1, MaxStrLen(Customer."No.")));
    end;

    local procedure CreateJSONFile(var TempBlob: Codeunit "Temp Blob"; FirstNo: Code[20]; SecondNo: Code[20])
    var
        FileJObject: JsonObject;
        RecordsJArray: JsonArray;
        FileOutStream: OutStream;
    begin
        RecordsJArray.Add(CreateJSONCustomer(FirstNo));
        RecordsJArray.Add(CreateJSONCustomer(SecondNo));
        FileJObject.Add(Format(Database::Customer), RecordsJArray);

        TempBlob.CreateOutStream(FileOutStream, TextEncoding::UTF8);
        FileJObject.WriteTo(FileOutStream);
    end;

    local procedure CreateJSONCustomer(CustomerNo: Code[20]) CustomerJObject: JsonObject
    var
        Customer: Record Customer;
    begin
        CustomerJObject.Add(Format(Customer.FieldNo("No.")), Format(CustomerNo));
        CustomerJObject.Add(Format(Customer.FieldNo(Name)), Format(CustomerNo));
    end;

    local procedure CreateExcelFile(var TempBlob: Codeunit "Temp Blob"; FirstNo: Code[20]; SecondNo: Code[20])
    var
        Customer: Record Customer;
        TempExcelBuffer: Record "Excel Buffer" temporary;
        FileOutStream: OutStream;
    begin
        // Same layout as the export: table number in B1, table name in B2, field names in row 3, records from row 4.
        TempExcelBuffer.NewRow();
        TempExcelBuffer.AddColumn('Table Number', false, '', true, false, false, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.AddColumn(Database::Customer, false, '', false, false, false, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.NewRow();
        TempExcelBuffer.AddColumn('Table Name', false, '', true, false, false, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.AddColumn(Customer.TableName(), false, '', false, false, false, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.NewRow();
        TempExcelBuffer.AddColumn(Customer.FieldName("No."), false, '', true, false, true, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.AddColumn(Customer.FieldName(Name), false, '', true, false, true, '', TempExcelBuffer."Cell Type"::Text);
        AddExcelCustomerRow(TempExcelBuffer, FirstNo);
        AddExcelCustomerRow(TempExcelBuffer, SecondNo);

        TempExcelBuffer.CreateNewBook('Data');
        TempExcelBuffer.WriteSheet('Data', CompanyName(), UserId());
        TempExcelBuffer.CloseBook();
        TempBlob.CreateOutStream(FileOutStream);
        TempExcelBuffer.SaveToStream(FileOutStream, true);
    end;

    local procedure AddExcelCustomerRow(var TempExcelBuffer: Record "Excel Buffer" temporary; CustomerNo: Code[20])
    begin
        TempExcelBuffer.NewRow();
        TempExcelBuffer.AddColumn(CustomerNo, false, '', false, false, false, '', TempExcelBuffer."Cell Type"::Text);
        TempExcelBuffer.AddColumn(CustomerNo, false, '', false, false, false, '', TempExcelBuffer."Cell Type"::Text);
    end;

    [MessageHandler]
    procedure ImportResultMessageHandler(Message: Text)
    begin
        Assert.IsTrue(Message.Contains(ExpectedResultLine), StrSubstNo('The import result message must contain "%1", but it was "%2".', ExpectedResultLine, Message));
    end;
}
