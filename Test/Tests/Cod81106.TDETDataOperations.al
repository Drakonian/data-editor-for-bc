codeunit 81106 "TDET Data Operations"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        LibrarySales: Codeunit "Library - Sales";
        Assert: Codeunit "Library Assert";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InsertExistingRecordRaisesError()
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
        RecRef: RecordRef;
    begin
        // [SCENARIO 87] Inserting a record that already exists must raise an error instead of failing silently
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());

        asserterror InsertAndFlush(RecRef, Customer."No.");

        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ModifyMissingRecordRaisesError()
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
        RecRef: RecordRef;
    begin
        // [SCENARIO 87] Modifying a record that does not exist must raise an error instead of failing silently
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());
        Customer.Delete(false);

        asserterror DataOperations.ModifyRecord(RecRef, false);

        Assert.ExpectedErrorCode('DB:RecordNotFound');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InsertNewRecordSucceeds()
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
        RecRef: RecordRef;
        CustomerNo: Code[20];
    begin
        // [SCENARIO 87] Inserting a new record still works and returns true
        LibrarySales.CreateCustomer(Customer);
        CustomerNo := Customer."No.";
        RecRef.Get(Customer.RecordId());
        Customer.Delete(false);

        Assert.IsTrue(DataOperations.InsertRecord(RecRef, false), 'InsertRecord must return true on success.');
        Assert.IsTrue(Customer.Get(CustomerNo), 'The record must be inserted.');
    end;

    local procedure InsertAndFlush(var RecRef: RecordRef; CustomerNo: Code[20])
    var
        Customer: Record Customer;
        DataOperations: Codeunit "DET Data Operations";
    begin
        DataOperations.InsertRecord(RecRef, false);
        // An insert whose return value is not used can be buffered by the server, so a duplicate key
        // error is raised only when the buffer is flushed. Reading the table forces the flush here.
        Customer.Get(CustomerNo);
    end;
}
