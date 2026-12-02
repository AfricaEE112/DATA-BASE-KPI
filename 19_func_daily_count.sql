USE DeliverySystem;
GO

-- ==========================================
-- ДОДАТКОВО: ФУНКЦІЯ — КІЛЬКІСТЬ ВІДПРАВЛЕНЬ ВІДДІЛЕННЯ ЗА ДЕНЬ
-- ==========================================

-- Скалярна функція з двома параметрами:
--   @BranchId — номер відділення
--   @Day      — дата (за замовчуванням NULL = сьогодні)
-- Повертає кількість відправлень, відправлених з цього відділення в цей день.
CREATE OR ALTER FUNCTION dbo.fn_BranchDailyShipments
(
    @BranchId INT,
    @Day      DATE = NULL
)
RETURNS INT
AS
BEGIN
    -- якщо дату не передали — беремо сьогоднішню
    IF @Day IS NULL
        SET @Day = CAST(GETDATE() AS DATE);

    DECLARE @Count INT;

    -- ShipmentDate має тип DATETIME (дата + час), тому беремо проміжок
    -- від початку дня до початку наступного дня
    SELECT @Count = COUNT(*)
    FROM Shipments
    WHERE DepartureBranchId = @BranchId
      AND ShipmentDate >= @Day
      AND ShipmentDate <  DATEADD(DAY, 1, @Day);

    RETURN @Count;
END;
GO

-- 1. Виклик для одного відділення: сьогодні (DEFAULT) і за конкретну дату
DECLARE @B1 INT = (SELECT MIN(BranchId) FROM Branches);

SELECT dbo.fn_BranchDailyShipments(@B1, DEFAULT)      AS TodayCount,
       dbo.fn_BranchDailyShipments(@B1, '2026-12-02') AS CountOnDate;
GO

-- 2. Функція в запиті: кількість відправлень за сьогодні для кожного відділення
SELECT b.BranchId,
       b.City,
       b.Address,
       dbo.fn_BranchDailyShipments(b.BranchId, DEFAULT) AS ShipmentsToday
FROM Branches b
ORDER BY ShipmentsToday DESC;
GO

-- 3. Перевірка: ті самі цифри звичайним запитом із групуванням
SELECT DepartureBranchId,
       CAST(ShipmentDate AS DATE) AS Day,
       COUNT(*)                   AS ShipmentsCount
FROM Shipments
GROUP BY DepartureBranchId, CAST(ShipmentDate AS DATE)
ORDER BY Day, DepartureBranchId;
GO
