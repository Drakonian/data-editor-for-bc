codeunit 72996807 "VDVT Round Trips"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure MissingSourceStopsRequiredRead()
    var
        Row: Record "VDVT Round Trip Row";
        Operations: Codeunit "VDV Data Operations";
        Source: RecordRef;
        Missing: RecordId;
    begin
        AddRow(Row, 'A', 'previous');
        Source.Get(Row.RecordId());
        AddRow(Row, 'B', 'removed');
        Missing := Row.RecordId();
        Row.Delete();
        asserterror Operations.RequireRecord(Source, Missing);
        Assert.ExpectedErrorCode('DB:RecordNotFound');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RefreshDropsDeletedRows()
    var
        Row: Record "VDVT Round Trip Row";
        Buffer: TestPage "VDV Data Editor Buffer";
    begin
        AddRow(Row, 'A', 'gone');
        OpenBuffer(Buffer);
        Assert.IsTrue(Buffer.First(), 'Expected one row before deletion.');
        Row.Delete();
        Buffer.Refresh.Invoke();
        Assert.IsFalse(Buffer.First(), 'A deleted row must not remain in the buffer.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RefreshReplacesDeletedRowWithNewRow()
    var
        Row: Record "VDVT Round Trip Row";
        Buffer: TestPage "VDV Data Editor Buffer";
    begin
        // The source count stays the same, so the new row must be read before counting.
        AddRow(Row, 'A', 'gone');
        OpenBuffer(Buffer);
        Row.Delete();
        AddRow(Row, 'B', 'new');
        Buffer.Refresh.Invoke();
        Assert.IsTrue(Buffer.First(), 'Expected the new row.');
        Assert.AreEqual('B', Buffer."Text Value 2".Value(), 'Only the new row must remain.');
        Assert.IsFalse(Buffer.Next(), 'The deleted row must not remain in the buffer.');
    end;

    [Test]
    [HandlerFunctions('SelectDescriptionKey')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure SortRebuildsUnchangedRows()
    var
        Row: Record "VDVT Round Trip Row";
        Buffer: TestPage "VDV Data Editor Buffer";
    begin
        AddRow(Row, 'A', 'Zebra');
        AddRow(Row, 'B', 'Amber');
        OpenBuffer(Buffer);
        Assert.IsTrue(Buffer.First(), 'Expected rows.');
        Assert.AreEqual('A', Buffer."Text Value 2".Value(), 'Initial key');
        Buffer."VDV Sort".Invoke();
        Assert.IsTrue(Buffer.First(), 'Expected rows after sorting.');
        Assert.AreEqual('B', Buffer."Text Value 2".Value(), 'Description key');
    end;

    [ModalPageHandler]
    procedure SelectDescriptionKey(var Keys: TestPage "VDV Key")
    begin
        Keys.First();
        Keys.Next();
        Keys.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ConfirmDelete')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure MissingRowIsNotLoggedAsDeleted()
    var
        Row: Record "VDVT Round Trip Row";
        Log: Record "VDV Data Editor Log";
        Buffer: TestPage "VDV Data Editor Buffer";
    begin
        EnableLog();
        AddRow(Row, 'A', 'removed');
        OpenBuffer(Buffer);
        Log.SetRange("Record Id", Row.RecordId());
        Log.SetRange("Action Type", Log."Action Type"::Delete);
        Row.Delete();
        Buffer."VDV Delete All".Invoke();
        Assert.IsTrue(Log.IsEmpty(), 'The source had already disappeared.');
    end;

    [ConfirmHandler]
    procedure ConfirmDelete(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RenamePreservesValidationMode()
    var
        Row: Record "VDVT Round Trip Row";
        Log: Record "VDV Data Editor Log";
        Buffer: TestPage "VDV Data Editor Buffer";
    begin
        EnableLog();
        AddRow(Row, 'A', 'before');
        OpenBuffer(Buffer);
        Buffer.First();
        Buffer."Text Value 2".SetValue('B');
        Log.SetRange("Table No.", Database::"VDVT Round Trip Row");
        Log.SetRange("Action Type", Log."Action Type"::Rename);
        Log.FindLast();
        Assert.IsFalse(Log."With Validation", 'The buffer opened without validation.');
        Assert.AreEqual('A', Log."Old Value", 'Old key');
        Assert.AreEqual('B', Log."New Value", 'New key');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('HandleSummary')]
    procedure MatchCaseKeepsLowerCaseText()
    var
        Row: Record "VDVT Round Trip Row";
        Finder: Page "VDV Find and Replace";
        View: TestPage "VDV Find and Replace";
    begin
        AddRow(Row, 'A', 'Cat cat');
        Finder.SetRecordInfo(Database::"VDVT Round Trip Row", Row.TableName(), true, '');
        View.Trap();
        Finder.Run();
        View.FindWhat.SetValue('Cat');
        View.ReplaceWith.SetValue('Dog');
        View.MatchCase.SetValue(true);
        View.FindReplaceAll.Invoke();
        Row.Get('A');
        Assert.AreEqual('Dog cat', Row.Description, 'The lowercase token must stay unchanged.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('HandleEmptyFindWhat')]
    procedure EmptyFindWhatShowsMessage()
    var
        Row: Record "VDVT Round Trip Row";
        Finder: Page "VDV Find and Replace";
        View: TestPage "VDV Find and Replace";
    begin
        AddRow(Row, 'A', 'Cat');
        Finder.SetRecordInfo(Database::"VDVT Round Trip Row", Row.TableName(), true, '');
        View.Trap();
        Finder.Run();
        View.ReplaceWith.SetValue('Dog');
        View.FindReplaceAll.Invoke();
        Row.Get('A');
        Assert.AreEqual('Cat', Row.Description, 'Nothing must be replaced.');
    end;

    [MessageHandler]
    procedure HandleEmptyFindWhat(Message: Text[1024])
    begin
        Assert.AreEqual('Enter the text to find in the Find What field.', Message, 'Unexpected message.');
    end;

    [SendNotificationHandler]
    procedure HandleSummary(var Notification: Notification): Boolean
    begin
        exit(true);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ReplaceOnlyOriginalMatches()
    var
        Finder: Page "VDV Find and Replace";
        Value: Text;
    begin
        Value := 'aabb';
        Finder.ReplaceNoCase(Value, 'ab', '');
        Assert.AreEqual('ab', Value, 'Do not match across the join.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BigIntegerEditorRoundTrip()
    var
        Row: Record "VDVT Round Trip Row";
        FieldInfo: Record Field;
        Editor: Page "VDV Edit Value";
        Result: Variant;
    begin
        FieldInfo.Get(Database::"VDVT Round Trip Row", Row.FieldNo(Reference));
        Editor.SetFieldInfo(FieldInfo);
        Editor.SetInitValue('4294967296');
        Editor.GetResult(Result);
        Assert.IsTrue(Result.IsBigInteger(), 'Expected a BigInteger.');
        Assert.AreEqual('4294967296', Format(Result, 0, 9), 'Incorrect value.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ExportKeepsIdentifierDigits()
    begin
        CheckExcelInteger('42', false);
        CheckExcelInteger('999999999999999', false);
        CheckExcelInteger('-999999999999999', false);
        CheckExcelInteger('1000000000000000', true);
        CheckExcelInteger('9007199254740993', true);
        CheckExcelInteger('-9007199254740993', true);
    end;

    local procedure CheckExcelInteger(ValueText: Text; ExpectText: Boolean)
    var
        Row: Record "VDVT Round Trip Row";
        TempExcel: Record "Excel Buffer" temporary;
        Mgt: Codeunit "VDV Data Editor Mgt.";
        Source: RecordRef;
        Fields: List of [Integer];
    begin
        Evaluate(Row.Reference, ValueText, 9);
        Source.GetTable(Row);
        Fields.Add(Row.FieldNo(Reference));
        Mgt.CreateExcelRow(Source, TempExcel, Fields, false, false);
        TempExcel.FindFirst();
        if ExpectText then begin
            Assert.AreEqual(TempExcel."Cell Type"::Text, TempExcel."Cell Type", 'Do not send a floating-point cell.');
            Assert.AreEqual(ValueText, TempExcel."Cell Value as Text", 'Exact decimal digits');
        end else
            Assert.AreEqual(TempExcel."Cell Type"::Number, TempExcel."Cell Type", 'Keep short integers numeric.');
    end;

    local procedure EnableLog()
    var
        Setup: Record "VDV Data Editor Setup";
    begin
        if not Setup.Get() then
            Setup.Insert();
        Setup."Enable Data Editor Log" := true;
        Setup.Modify();
    end;

    local procedure AddRow(var Row: Record "VDVT Round Trip Row"; CodeValue: Code[10]; Description: Text[50])
    begin
        Row.Init();
        Row.Id := CodeValue;
        Row.Description := Description;
        Row.Insert();
    end;

    local procedure OpenBuffer(var Buffer: TestPage "VDV Data Editor Buffer")
    var
        Editor: Page "VDV Data Editor Buffer";
    begin
        Editor.LoadRecords(Database::"VDVT Round Trip Row", '', '1..3', true, true, false, false);
        Buffer.Trap();
        Editor.Run();
    end;
}
