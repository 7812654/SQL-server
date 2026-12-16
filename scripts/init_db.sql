IF DB_ID('PracticeDB') IS NULL
    CREATE DATABASE PracticeDB;
GO

USE PracticeDB;
GO

IF OBJECT_ID('dbo.orders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.orders (
        order_id    INT IDENTITY(1,1) PRIMARY KEY,
        customer    NVARCHAR(64)  NOT NULL,
        amount      DECIMAL(10,2) NOT NULL,
        created_at  DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
    );
    INSERT INTO dbo.orders (customer, amount) VALUES
        (N'alice', 100.00),
        (N'bob',   250.50),
        (N'carol',  80.00);
END
GO
