-------------QUESTION 1---------------------------------------------
SELECT TOP (5) c.CustomerID,c.Name AS CustomerName,
    CAST(SUM(so.TotalAmount) AS DECIMAL(18,2)) AS TotalSpent FROM dbo.Customer c
JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name
ORDER BY TotalSpent DESC;

--------------- QUESTION 2-------------------


SELECT 
    s.SupplierID, s.Name AS SupplierName,
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM dbo.Supplier s
INNER JOIN dbo.PurchaseOrder po ON s.SupplierID = po.SupplierID
INNER JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID
GROUP BY 
    s.SupplierID,s.Name
HAVING 
    COUNT(DISTINCT pod.ProductID) > 10
ORDER BY ProductCount desc

    -------------QUESTION 3-------------------------------
SELECT 
    p.ProductID,
    p.Name AS ProductName,
    SUM(sod.Quantity) AS TotalOrderQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
LEFT JOIN dbo.Returns r ON sod.OrderID = r.OrderID
LEFT JOIN dbo.ReturnDetail rd ON r.ReturnID = rd.ReturnID AND p.ProductID = rd.ProductID
WHERE rd.ProductID IS NULL    
GROUP BY 
    p.ProductID, p.Name
ORDER BY TotalOrderQuantity DESC;

    -----------QUESTION no 4------------------------
SELECT  c.CategoryID, c.Name AS CategoryName,p.Name AS ProductName,p.Price
FROM dbo.Product p
JOIN dbo.Category c ON p.CategoryID = c.CategoryID
WHERE p.Price = (
    SELECT MAX(p2.Price) FROM dbo.Product p2
    WHERE p2.CategoryID = p.CategoryID
)
ORDER BY 
    c.CategoryID;

    ----QUESTION NO 5____
    SELECT  so.OrderID,c.Name AS CustomerName,p.Name AS ProductName,cat.Name AS CategoryName,
    s.Name AS SupplierName,
    sod.Quantity
FROM dbo.SalesOrder so
JOIN dbo.Customer c ON so.CustomerID = c.CustomerID
JOIN dbo.SalesOrderDetail sod ON so.OrderID = sod.OrderID
JOIN dbo.Product p ON sod.ProductID = p.ProductID
JOIN dbo.Category cat ON p.CategoryID = cat.CategoryID
JOIN dbo.Supplier s ON p.ManufacturerID = s.SupplierID  
ORDER BY so.OrderID;
------------------QUESTION NO 6 -------------------------

SELECT
    sh.ShipmentID,COALESCE(loc.Name, 'Unknown Warehouse') AS WarehouseName,
    emp.Name AS ManagerName,p.Name AS ProductName,sd.Quantity      AS QuantityShipped,sh.TrackingNumber
FROM dbo.Shipment       AS sh
JOIN dbo.ShipmentDetail AS sd ON sh.ShipmentID = sd.ShipmentID
JOIN dbo.Product        AS p  ON sd.ProductID = p.ProductID
LEFT JOIN dbo.Warehouse AS w  ON sh.WarehouseID = w.WarehouseID
LEFT JOIN dbo.Location  AS loc ON w.LocationID = loc.LocationID
LEFT JOIN dbo.Employee  AS emp ON w.ManagerID = emp.EmployeeID

ORDER BY sh.ShipmentID, p.Name;

------------question no 7-------------------------


WITH OrderTotals AS (
    SELECT 
        so.OrderID,so.CustomerID,SUM(sod.Quantity * sod.UnitPrice) AS TotalAmount
    FROM dbo.SalesOrder so
    JOIN dbo.SalesOrderDetail sod ON so.OrderID = sod.OrderID
    GROUP BY  so.OrderID, so.CustomerID
),
RankedOrders AS (
    SELECT  ot.CustomerID,c.Name AS CustomerName,ot.OrderID,ot.TotalAmount,
        RANK() OVER (PARTITION BY ot.CustomerID ORDER BY ot.TotalAmount DESC) AS OrderRank
    FROM OrderTotals ot
    JOIN dbo.Customer c 
        ON ot.CustomerID = c.CustomerID
)
SELECT top(3) CustomerID,CustomerName,OrderID,TotalAmount, OrderRank
FROM RankedOrders
WHERE OrderRank <= 3
ORDER BY  CustomerID,TotalAmount DESC;

------------------------QUESTION NO 8---------------------------------
SELECT p.ProductID,p.Name AS ProductName,so.OrderID,so.OrderDate,sod.Quantity,
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS NextQuantity
FROM dbo.SalesOrderDetail sod
JOIN dbo.SalesOrder so ON sod.OrderID = so.OrderID
JOIN dbo.Product p ON sod.ProductID = p.ProductID
ORDER BY p.ProductID, so.OrderDate;

-----------------------------QUESTION 9--------------------------------------------

CREATE VIEW dbo.vw_CustomerOrderSummary AS
SELECT 
    c.CustomerID,
    c.Name AS CustomerName,
    COUNT(DISTINCT so.OrderID) AS TotalOrders,
    SUM(sod.Quantity * sod.UnitPrice) AS TotalAmountSpent,
    MAX(so.OrderDate) AS LastOrderDate
FROM dbo.Customer AS c
INNER JOIN dbo.SalesOrder AS so 
    ON c.CustomerID = so.CustomerID
INNER JOIN dbo.SalesOrderDetail AS sod 
    ON so.OrderID = sod.OrderID
GROUP BY 
    c.CustomerID, 
    c.Name;
select * from dbo.vw_CustomerOrderSummary;

--------------------------QUESTION NO 10----------------------------------------
CREATE PROCEDURE dbo.sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TotalSalesAmount DECIMAL(18,2);
    SELECT @TotalSalesAmount = ISNULL(SUM(sod.Quantity * sod.UnitPrice), 0)
    FROM dbo.SalesOrderDetail sod
      WHERE sod.ProductID IN (
        SELECT DISTINCT pod.ProductID
        FROM dbo.PurchaseOrderDetail pod
        JOIN dbo.PurchaseOrder po ON pod.OrderID = po.OrderID
        WHERE po.SupplierID = @SupplierID
    );
    SELECT  s.SupplierID, s.Name AS SupplierName,
        @TotalSalesAmount AS TotalSalesAmount FROM dbo.Supplier s
    WHERE s.SupplierID = @SupplierID;
END;
GO
EXEC dbo.sp_GetSupplierSales @SupplierID = 1;