codeunit 72996805 "VDVT Data Operations"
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
        SalesHeader: Record "Sales Header";
        DataOperations: Codeunit "VDV Data Operations";
        RecRef: RecordRef;
    begin
        // [SCENARIO 87] Inserting a record that already exists must raise an error instead of failing silently
        // Sales Header has a BLOB field, so the server does not buffer the insert and the error is raised at once.
        LibrarySales.CreateSalesHeader(SalesHeader, SalesHeader."Document Type"::Order, LibrarySales.CreateCustomerNo());
        RecRef.Get(SalesHeader.RecordId());

        asserterror DataOperations.InsertRecord(RecRef, false);

        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BufferedDuplicateInsertRaisesErrorOnRead()
    var
        Customer: Record Customer;
        RecRef: RecordRef;
    begin
        // [SCENARIO 87] On a table where the server buffers inserts, a duplicate insert must raise its error
        // as soon as the table is read, which is what the import does before it shows its result message.
        LibrarySales.CreateCustomer(Customer);
        RecRef.Get(Customer.RecordId());

        asserterror InsertThenReadTable(RecRef);

        Assert.ExpectedErrorCode('DB:RecordExists');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure ModifyMissingRecordRaisesError()
    var
        Customer: Record Customer;
        DataOperations: Codeunit "VDV Data Operations";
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
        DataOperations: Codeunit "VDV Data Operations";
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

    local procedure InsertThenReadTable(var RecRef: RecordRef)
    var
        Customer: Record Customer;
        DataOperations: Codeunit "VDV Data Operations";
    begin
        DataOperations.InsertRecord(RecRef, false);
        if Customer.FindFirst() then;
    end;
}
