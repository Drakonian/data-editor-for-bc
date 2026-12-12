// Temporary diagnostics for issue #87: shows when a duplicate insert raises its error. Remove before merge.
codeunit 81107 "TDET Insert Diagnostics"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        LibrarySales: Codeunit "Library - Sales";
        Assert: Codeunit "Library Assert";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagReturnValueIsFalseForDuplicate()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        Assert.IsFalse(RecRef.Insert(false), 'Insert of an existing record must return false.');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagPlainInsertWithoutReturnValue()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        asserterror RecRef.Insert(false);
        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagFreshRecRefDuplicate()
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Open(Database::Customer);
        RecRef.Init();
        FldRef := RecRef.Field(Customer.FieldNo("No."));
        FldRef.Value := Customer."No.";
        asserterror DataOperations.InsertRecord(RecRef, false);
        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagFlushByGet()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        asserterror InsertThenGet(RecRef, Customer."No.");
        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagFlushByCount()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        asserterror InsertThenCount(RecRef);
        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure DiagFlushByLockTableFindFirst()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        asserterror InsertThenLockedFindFirst(RecRef);
        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    local procedure InsertThenGet(var RecRef: RecordRef; CustomerNo: Code[20])
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
    begin
        DataOperations.InsertRecord(RecRef, false);
        Customer.Get(CustomerNo);
    end;

    local procedure InsertThenCount(var RecRef: RecordRef)
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
    begin
        DataOperations.InsertRecord(RecRef, false);
        if Customer.Count() = 0 then;
    end;

    local procedure InsertThenLockedFindFirst(var RecRef: RecordRef)
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
    begin
        DataOperations.InsertRecord(RecRef, false);
        Customer.LockTable();
        if Customer.FindFirst() then;
    end;
}
