-- Усі скрипти лаб 2 і 3 в одному файлі (згенеровано з 01..19). Виконати цілком на порожньому сервері.

-- ############################## 01_create_tables.sql ##############################
-- Створюємо саму базу даних та робимо її активною
CREATE DATABASE DeliverySystem;
GO
USE DeliverySystem;
GO

-- 1. Таблиця "Клієнт"
CREATE TABLE Clients (
    ClientId INT PRIMARY KEY IDENTITY, -- Номер_клієнта (автоматичний лічильник)
    LastName NVARCHAR(50) NOT NULL,    -- Прізвище
    FirstName NVARCHAR(50) NOT NULL,   -- Ім'я
    MiddleName NVARCHAR(50),           -- По батькові (може бути пустим)
    ClientType NVARCHAR(20) DEFAULT 'Фізична особа', -- Тип клієнта
    Phone VARCHAR(20) UNIQUE NOT NULL, -- Телефон (унікальний)
    Email VARCHAR(50) UNIQUE,          -- Email (унікальний)
    Address NVARCHAR(200)              -- Адреса
);
GO

-- 2. Таблиця "Відділення"
CREATE TABLE Branches (
    BranchId INT PRIMARY KEY IDENTITY, -- Номер_відділення
    Address NVARCHAR(200) NOT NULL,    -- Адреса
    City NVARCHAR(50) NOT NULL,        -- Місто
    Phone VARCHAR(20),                 -- Телефон
    Schedule NVARCHAR(100)             -- Графік роботи (наприклад, 'Пн-Нд 08:00-20:00')
);
GO

-- 3. Таблиця "Тип послуги"
CREATE TABLE ServiceTypes (
    ServiceCode INT PRIMARY KEY IDENTITY, -- Код_послуги
    Name NVARCHAR(100) NOT NULL,          -- Назва
    Description NVARCHAR(MAX),            -- Опис
    BasePrice MONEY NOT NULL CHECK (BasePrice >= 0) -- Базова ціна (тип MONEY і перевірка, щоб ціна не була від'ємною)
);
GO
GO

-- ############################## 02_create_relations.sql ##############################
USE DeliverySystem;
GO

-- 4. Таблиця "Кур'єр"
CREATE TABLE Couriers (
    CourierId INT PRIMARY KEY IDENTITY, -- Номер_кур'єра
    FullName NVARCHAR(100) NOT NULL,    -- ПІБ
    Phone VARCHAR(20) UNIQUE NOT NULL,  -- Телефон
    BranchId INT NOT NULL,              -- Номер_відділення (Зовнішній ключ)
    
    -- Встановлюємо зв'язок з таблицею Branches
    CONSTRAINT FK_Couriers_Branches FOREIGN KEY (BranchId) 
        REFERENCES Branches (BranchId)
);
GO

-- 5. Таблиця "Відправлення"
CREATE TABLE Shipments (
    ShipmentId INT PRIMARY KEY IDENTITY, -- Номер_відправлення
    ShipmentDate DATETIME DEFAULT GETDATE(), -- Дата_відправлення (за замовчуванням поточна дата/час)
    SenderId INT NOT NULL,               -- Номер_відправника
    ReceiverId INT NOT NULL,             -- Номер_отримувача
    DepartureBranchId INT NOT NULL,      -- Відділення_відправлення
    ArrivalBranchId INT NOT NULL,        -- Відділення_отримання
    Weight DECIMAL(6,2) CHECK (Weight > 0), -- Вага (з перевіркою, що вона більше нуля)
    DeclaredValue MONEY DEFAULT 0,       -- Оголошена вартість
    Status NVARCHAR(50) DEFAULT 'Створено', -- Статус

    -- Встановлюємо зв'язки (FOREIGN KEYS)
    CONSTRAINT FK_Shipments_Sender FOREIGN KEY (SenderId) 
        REFERENCES Clients (ClientId),
        
    CONSTRAINT FK_Shipments_Receiver FOREIGN KEY (ReceiverId) 
        REFERENCES Clients (ClientId),
        
    CONSTRAINT FK_Shipments_DepBranch FOREIGN KEY (DepartureBranchId) 
        REFERENCES Branches (BranchId),
        
    CONSTRAINT FK_Shipments_ArrBranch FOREIGN KEY (ArrivalBranchId) 
        REFERENCES Branches (BranchId)
);
GO

USE DeliverySystem;
GO

-- 6. Таблиця "Статус відправлення"
CREATE TABLE ShipmentStatuses (
    StatusRecordId INT PRIMARY KEY IDENTITY, -- Номер_запису
    ShipmentId INT NOT NULL,                 -- Номер_відправлення
    BranchId INT NULL,                       -- Номер_відділення (може бути NULL, якщо статус оновив кур'єр)
    Status NVARCHAR(50) NOT NULL,            -- Статус
    StatusDateTime DATETIME DEFAULT GETDATE(), -- Дата_час

    -- Використовуємо ON DELETE CASCADE: якщо видалити відправлення, всі його статуси видаляться автоматично
    CONSTRAINT FK_Status_Shipment FOREIGN KEY (ShipmentId) 
        REFERENCES Shipments (ShipmentId) ON DELETE CASCADE,
        
    CONSTRAINT FK_Status_Branch FOREIGN KEY (BranchId) 
        REFERENCES Branches (BranchId)
);
GO

-- 7. Таблиця "Послуги у відправленні"
CREATE TABLE ShipmentServices (
    ShipmentId INT NOT NULL,   -- Номер_відправлення
    ServiceCode INT NOT NULL,  -- Код_послуги
    Quantity INT DEFAULT 1 CHECK (Quantity > 0), -- Кількість
    Price MONEY NOT NULL,      -- Ціна

    -- Складений первинний ключ (обидва поля підкреслені на схемі)
    CONSTRAINT PK_ShipmentServices PRIMARY KEY (ShipmentId, ServiceCode),

    CONSTRAINT FK_Services_Shipment FOREIGN KEY (ShipmentId) 
        REFERENCES Shipments (ShipmentId) ON DELETE CASCADE,
        
    CONSTRAINT FK_Services_ServiceType FOREIGN KEY (ServiceCode) 
        REFERENCES ServiceTypes (ServiceCode)
);
GO

-- 8. Таблиця "Оплата"
CREATE TABLE Payments (
    PaymentId INT PRIMARY KEY IDENTITY, -- Номер_оплати
    ShipmentId INT NOT NULL,            -- Номер_відправлення
    Amount MONEY NOT NULL CHECK (Amount > 0), -- Сума
    PaymentDate DATETIME DEFAULT GETDATE(),   -- Дата_оплати
    PaymentMethod NVARCHAR(50) NOT NULL,      -- Спосіб_оплати

    CONSTRAINT FK_Payments_Shipment FOREIGN KEY (ShipmentId) 
        REFERENCES Shipments (ShipmentId)
);
GO
GO

-- ############################## 03_check_and_insert.sql ##############################
USE DeliverySystem;
GO

-- 1. Гарантовано видаляємо всі старі "зламані" записи
DELETE FROM Shipments;
DELETE FROM Couriers;
DELETE FROM Clients;
DELETE FROM Branches;
DELETE FROM ServiceTypes;
GO

-- 2. Додаємо дані з префіксом N (National) для кирилиці
INSERT INTO Clients (LastName, FirstName, Phone, Email)
VALUES 
(N'Шевченко', N'Тарас', '+380501234567', 'taras@example.com'),
(N'Косач', N'Лариса', '+380671234567', 'lesia@example.com');
GO

INSERT INTO Branches (Address, City, Phone, Schedule)
VALUES 
(N'вул. Хрещатик, 1', N'Київ', '+380441112233', N'Пн-Нд 08:00-21:00'),
(N'вул. Політехнічна, 14', N'Київ', '+380449998877', N'Пн-Сб 09:00-19:00');
GO

INSERT INTO ServiceTypes (Name, Description, BasePrice)
VALUES 
(N'Стандарт', N'Доставка за 2-3 дні', 50.00),
(N'Експрес', N'Доставка на наступний день', 100.00);
GO

-- 3. Перевіряємо результат
SELECT * FROM Clients;
SELECT * FROM Branches;
SELECT * FROM ServiceTypes;
GO
GO

-- ############################## 04_update_data.sql ##############################
USE DeliverySystem;
GO

-- Виправляємо знаки питання за допомогою оператора UPDATE (з пункту 4 лаби)
UPDATE Clients
SET ClientType = N'Фізична особа'
WHERE ClientType LIKE '%?%';
GO

-- Додамо ще один UPDATE для різноманітності в звіті:
-- Наприклад, Тарас Шевченко став VIP-клієнтом
UPDATE Clients
SET ClientType = N'VIP'
WHERE LastName = N'Шевченко';
GO

-- Перевіряємо результат
SELECT * FROM Clients;
GO
GO

-- ############################## 05_select_filters.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ПУНКТ 5 ЛАБИ: ФІЛЬТРАЦІЯ ДАНИХ (SELECT)
-- ==========================================

-- 1. Порівняння (оператори =, >, <, <>)
-- Отримуємо всі послуги, базова ціна яких строго більша за 60 грн
SELECT * FROM ServiceTypes
WHERE BasePrice > 60.00;
GO

-- Шукаємо клієнтів, які є 'VIP' (використовуємо N для кирилиці)
SELECT * FROM Clients
WHERE ClientType = N'VIP';
GO

-- 2. Фільтрація за шаблоном (LIKE)
-- Символ '%' означає будь-яку кількість будь-яких символів до або після слова
-- Знайдемо відділення, в адресі яких є слово "Політехнічна"
SELECT * FROM Branches
WHERE Address LIKE N'%Політехнічна%';
GO

-- Знайдемо клієнтів, чий номер телефону починається на '+38067'
SELECT * FROM Clients
WHERE Phone LIKE '+38067%';
GO

-- 3. Фільтрація за діапазоном (BETWEEN)
-- Отримуємо послуги, базова ціна яких знаходиться в межах від 40 до 120 грн (включно)
SELECT * FROM ServiceTypes
WHERE BasePrice BETWEEN 40.00 AND 120.00;
GO
GO

-- ############################## 06_select_projection.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ПУНКТ 6 ЛАБИ: ПРОЄКЦІЯ ТА СОРТУВАННЯ
-- ==========================================

-- 1. Використання AS (Псевдоніми)
-- За допомогою оператора AS можна визначити псевдонім вихідного стовпця або змінити його назву у вибірці
SELECT 
    LastName + ' ' + FirstName AS FullName, 
    Phone AS ContactNumber
FROM Clients;
GO

-- 2. Використання DISTINCT
-- Оператор DISTINCT дозволяє вибрати лише унікальні рядки (прибирає дублікати)
SELECT DISTINCT ClientType 
FROM Clients;
GO

-- 3. Використання ORDER BY (Сортування)
-- Сортуємо відділення за містом (за замовчуванням за зростанням) та за адресою за спаданням (DESC)
SELECT * FROM Branches
ORDER BY City ASC, Address DESC;
GO

-- 4. Використання TOP
-- Оператор TOP дозволяє вибрати певну кількість рядків із таблиці (наприклад, 1 найдорожчу послугу)
SELECT TOP 1 * FROM ServiceTypes
ORDER BY BasePrice DESC;
GO

-- 5. Використання OFFSET та FETCH (Посторінкова навігація)
-- Ці оператори застосовуються лише у відсортованому наборі після ORDER BY. 
-- OFFSET вказує скільки рядків пропустити, а FETCH NEXT - скільки отримати.
-- Пропускаємо першого клієнта і беремо наступного (другого)
SELECT * FROM Clients
ORDER BY ClientId
OFFSET 1 ROWS
FETCH NEXT 1 ROWS ONLY;
GO
GO

-- ############################## 07_set_operations.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ПУНКТ 7 ЛАБИ: UNION, EXCEPT, INTERSECT
-- ==========================================

-- 1. Оператор UNION (Об'єднання)
-- Об'єднує результати двох запитів і видаляє дублікати (якщо треба залишити дублікати, пишуть UNION ALL).
-- Наприклад, зберемо всі контактні номери телефонів (і клієнтів, і відділень) у єдиний довідник
SELECT Phone AS ContactPhone, N'Клієнт' AS OwnerType 
FROM Clients
UNION
SELECT Phone, N'Відділення' 
FROM Branches;
GO

-- 2. Оператор INTERSECT (Перетин)
-- Повертає лише ті рядки, які присутні одночасно в обох запитах.
-- Знайдемо ідентифікатори клієнтів, які одночасно є VIP і мають пошту на '@example.com'
SELECT ClientId FROM Clients WHERE ClientType = N'VIP'
INTERSECT
SELECT ClientId FROM Clients WHERE Email LIKE '%@example.com%';
GO

-- 3. Оператор EXCEPT (Різниця)
-- Повертає рядки з першого запиту, яких НЕМАЄ у другому.
-- Отримаємо всіх клієнтів, КРІМ тих, хто є VIP (тобто отримаємо звичайних клієнтів)
SELECT ClientId, LastName, FirstName FROM Clients
EXCEPT
SELECT ClientId, LastName, FirstName FROM Clients WHERE ClientType = N'VIP';
GO
GO

-- ############################## 08_joins.sql ##############################
USE DeliverySystem;
GO

-- Отримуємо реальні існуючі ID за допомогою вкладених запитів
DECLARE @FirstBranchId INT = (SELECT TOP 1 BranchId FROM Branches ORDER BY BranchId ASC);
DECLARE @SecondBranchId INT = (SELECT TOP 1 BranchId FROM Branches ORDER BY BranchId DESC);
DECLARE @SenderId INT = (SELECT TOP 1 ClientId FROM Clients WHERE LastName = N'Шевченко');
DECLARE @ReceiverId INT = (SELECT TOP 1 ClientId FROM Clients WHERE LastName = N'Косач');

-- Додаємо кур'єра, прив'язуючи його до реального першого відділення
INSERT INTO Couriers (FullName, Phone, BranchId)
VALUES (N'Іван Франко', '+380991112233', @FirstBranchId);

-- Робимо відправлення з реальними ID клієнтів та відділень
INSERT INTO Shipments (SenderId, ReceiverId, DepartureBranchId, ArrivalBranchId, Weight, DeclaredValue, Status)
VALUES (@SenderId, @ReceiverId, @FirstBranchId, @SecondBranchId, 5.50, 1000.00, N'В дорозі');
GO

-- ==========================================
-- ПУНКТ 8 ЛАБИ: З'ЄДНАННЯ ТАБЛИЦЬ (JOIN)
-- ==========================================

-- 1. INNER JOIN (Внутрішнє з'єднання)
SELECT s.ShipmentId, c.LastName + ' ' + c.FirstName AS SenderName, s.Status
FROM Shipments s
INNER JOIN Clients c ON s.SenderId = c.ClientId;
GO

-- 2. LEFT JOIN (Ліве з'єднання)
SELECT c.LastName, s.ShipmentId, s.Weight
FROM Clients c
LEFT JOIN Shipments s ON c.ClientId = s.SenderId;
GO

-- 3. RIGHT JOIN (Праве з'єднання)
SELECT cr.FullName AS CourierName, b.Address AS BranchAddress
FROM Couriers cr
RIGHT JOIN Branches b ON cr.BranchId = b.BranchId;
GO

-- 4. FULL JOIN (Повне з'єднання)
SELECT c.LastName, s.ShipmentId
FROM Clients c
FULL JOIN Shipments s ON c.ClientId = s.SenderId;
GO

-- 5. CROSS JOIN (Декартовий добуток)
SELECT b.Address AS BranchAddress, st.Name AS ServiceName
FROM Branches b
CROSS JOIN ServiceTypes st;
GO
GO

-- ############################## 09_subqueries.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ПУНКТ 9 ЛАБИ: ВКЛАДЕНІ ЗАПИТИ
-- ==========================================

-- 1. Оператор IN
-- Знайти клієнтів, які відправляли хоча б одну посилку (їх ClientId є в списку SenderId)
SELECT LastName, FirstName, Phone
FROM Clients
WHERE ClientId IN (SELECT SenderId FROM Shipments);
GO

-- 2. Оператор EXISTS
-- Знайти відділення, за якими закріплений хоча б один кур'єр. 
-- EXISTS повертає TRUE, якщо підзапит знаходить хоча б один рядок.
SELECT Address, City 
FROM Branches b
WHERE EXISTS (SELECT 1 FROM Couriers c WHERE c.BranchId = b.BranchId);
GO

-- 3. Оператор ALL
-- Знайти послугу з найвищою базовою ціною 
-- (ціна якої більша або дорівнює ВСІМ іншим цінам у таблиці)
SELECT Name, BasePrice 
FROM ServiceTypes
WHERE BasePrice >= ALL (SELECT BasePrice FROM ServiceTypes);
GO

-- 4. Оператор ANY 
-- Знайти послуги, які дорожчі за БУДЬ-ЯКУ (ANY) послугу з назвою 'Стандарт'
-- (тобто дорожчі за мінімальну ціну Стандарту)
SELECT Name, BasePrice 
FROM ServiceTypes
WHERE BasePrice > ANY (SELECT BasePrice FROM ServiceTypes WHERE Name = N'Стандарт');
GO
GO

-- ############################## 10_aggregation.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ПУНКТ 10 ЛАБИ: ГРУПУВАННЯ ТА АГРЕГАТНІ ФУНКЦІЇ
-- ==========================================

-- 1. COUNT та GROUP BY
-- Порахуємо кількість відправлень для кожного статусу (згрупуємо за статусом)
SELECT Status, COUNT(ShipmentId) AS ShipmentsCount
FROM Shipments
GROUP BY Status;
GO

-- 2. SUM
-- Знайдемо загальну суму оголошеної вартості всіх відправлень у базі
SELECT SUM(DeclaredValue) AS TotalDeclaredValue
FROM Shipments;
GO

-- 3. MIN, MAX, AVG
-- Знайдемо мінімальну, максимальну та середню базову ціну на наші послуги
SELECT 
    MIN(BasePrice) AS MinPrice,
    MAX(BasePrice) AS MaxPrice,
    AVG(BasePrice) AS AveragePrice
FROM ServiceTypes;
GO

-- 4. GROUP BY + HAVING
-- HAVING працює так само як WHERE, але застосовується вже до згрупованих даних.
-- Знайдемо відправників (SenderId), які відправили сумарно 5 або більше кілограмів (Weight)
SELECT SenderId, SUM(Weight) AS TotalWeight
FROM Shipments
GROUP BY SenderId
HAVING SUM(Weight) >= 5.00;
GO
GO

-- ############################## 11_views.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 3: СТВОРЕННЯ І ВИКОРИСТАННЯ VIEW
-- ==========================================

-- 1. Представлення, що збирає повну інформацію про відправлення з кількох таблиць.
--    Замість того, щоб щоразу писати 4 JOIN, звертаємось до представлення як до таблиці.
CREATE OR ALTER VIEW vShipmentDetails
AS
SELECT
    s.ShipmentId,
    s.ShipmentDate,
    CONCAT(snd.LastName, N' ', snd.FirstName) AS Sender,
    CONCAT(rcv.LastName, N' ', rcv.FirstName) AS Receiver,
    CONCAT(dep.City, N', ', dep.Address)      AS DepartureBranch,
    CONCAT(arr.City, N', ', arr.Address)      AS ArrivalBranch,
    s.Weight,
    s.DeclaredValue,
    s.Status
FROM Shipments s
INNER JOIN Clients  snd ON s.SenderId          = snd.ClientId
INNER JOIN Clients  rcv ON s.ReceiverId        = rcv.ClientId
INNER JOIN Branches dep ON s.DepartureBranchId = dep.BranchId
INNER JOIN Branches arr ON s.ArrivalBranchId   = arr.BranchId;
GO

-- Використання: працюємо з представленням як зі звичайною таблицею
SELECT * FROM vShipmentDetails;
GO

-- ORDER BY не можна писати всередині VIEW, тому сортуємо при вибірці
SELECT Sender, Receiver, Weight, Status
FROM vShipmentDetails
WHERE Weight > 1
ORDER BY Weight DESC;
GO

-- 2. Оновлюване представлення з WITH CHECK OPTION.
--    Показує лише відділення Києва; через нього можна додавати/змінювати рядки,
--    але CHECK OPTION не дасть вставити відділення з іншого міста.
CREATE OR ALTER VIEW vKyivBranches
AS
SELECT BranchId, Address, City, Phone, Schedule
FROM Branches
WHERE City = N'Київ'
WITH CHECK OPTION;
GO

SELECT * FROM vKyivBranches;
GO

-- Оновлення даних через представлення (зміна потрапляє в базову таблицю Branches)
UPDATE vKyivBranches
SET Schedule = N'Пн-Нд 08:00-22:00'
WHERE Address = N'вул. Хрещатик, 1';
GO

-- Ця вставка буде ВІДХИЛЕНА через WITH CHECK OPTION (місто не Київ):
-- INSERT INTO vKyivBranches (Address, City) VALUES (N'вул. Городоцька, 5', N'Львів');

SELECT * FROM Branches;
GO

GO

-- ############################## 12_proc_default_params.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 4: ЗБЕРЕЖЕНА ПРОЦЕДУРА З ПАРАМЕТРАМИ ЗА ЗАМОВЧУВАННЯМ
--                  ТА УМОВНИМИ ОПЕРАТОРАМИ
-- ==========================================

-- Додамо ще одного клієнта, щоб було більше даних для прикладів
IF NOT EXISTS (SELECT 1 FROM Clients WHERE Phone = '+380631234567')
    INSERT INTO Clients (LastName, FirstName, MiddleName, Phone, Email)
    VALUES (N'Сковорода', N'Григорій', N'Савич', '+380631234567', 'skovoroda@example.com');
GO

-- Процедура створює відправлення та одразу додає до нього послугу.
-- Параметри @DeclaredValue, @ServiceCode та @Status мають значення за замовчуванням,
-- тому при виклику їх можна не передавати.
CREATE OR ALTER PROCEDURE usp_CreateShipment
    @SenderId          INT,
    @ReceiverId        INT,
    @DepartureBranchId INT,
    @ArrivalBranchId   INT,
    @Weight            DECIMAL(6,2),
    @DeclaredValue     MONEY         = 0,           -- за замовчуванням без оголошеної вартості
    @ServiceCode       INT           = NULL,        -- NULL => буде обрано послугу 'Стандарт'
    @Status            NVARCHAR(50)  = N'Створено'
AS
BEGIN
    SET NOCOUNT ON;

    -- Умова 1: відправник і отримувач мають бути різними людьми
    IF @SenderId = @ReceiverId
    BEGIN
        PRINT N'Помилка: відправник і отримувач не можуть співпадати.';
        RETURN -1;
    END;

    -- Умова 2: обидва клієнти повинні існувати
    IF NOT EXISTS (SELECT 1 FROM Clients WHERE ClientId = @SenderId)
       OR NOT EXISTS (SELECT 1 FROM Clients WHERE ClientId = @ReceiverId)
    BEGIN
        PRINT N'Помилка: відправника або отримувача не знайдено.';
        RETURN -2;
    END;

    -- Умова 3: якщо послугу не передали — беремо 'Стандарт'
    IF @ServiceCode IS NULL
        SELECT @ServiceCode = ServiceCode FROM ServiceTypes WHERE Name = N'Стандарт';

    -- Умова 4: коефіцієнт ціни залежить від ваги (IF ... ELSE IF ... ELSE)
    DECLARE @Coef DECIMAL(4,2);
    IF @Weight <= 5
        SET @Coef = 1.0;
    ELSE IF @Weight <= 20
        SET @Coef = 1.5;
    ELSE
    BEGIN
        SET @Coef = 2.0;
        PRINT N'Увага: вантажне відправлення (понад 20 кг), ціна подвоюється.';
    END;

    DECLARE @Price MONEY = (SELECT BasePrice FROM ServiceTypes WHERE ServiceCode = @ServiceCode) * @Coef;

    -- Обидві вставки виконуємо в одній транзакції: або все, або нічого
    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Shipments (SenderId, ReceiverId, DepartureBranchId, ArrivalBranchId,
                               Weight, DeclaredValue, Status)
        VALUES (@SenderId, @ReceiverId, @DepartureBranchId, @ArrivalBranchId,
                @Weight, @DeclaredValue, @Status);

        DECLARE @NewId INT = SCOPE_IDENTITY();

        INSERT INTO ShipmentServices (ShipmentId, ServiceCode, Quantity, Price)
        VALUES (@NewId, @ServiceCode, 1, @Price);

        COMMIT TRANSACTION;
        PRINT CONCAT(N'Створено відправлення №', @NewId, N', вартість доставки: ', @Price, N' грн');
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT N'Помилка при створенні відправлення: ' + ERROR_MESSAGE();
        RETURN -3;
    END CATCH;
END;
GO

-- Виклики процедури
DECLARE @Shevchenko INT = (SELECT ClientId FROM Clients WHERE LastName = N'Шевченко');
DECLARE @Kosach     INT = (SELECT ClientId FROM Clients WHERE LastName = N'Косач');
DECLARE @Skovoroda  INT = (SELECT ClientId FROM Clients WHERE LastName = N'Сковорода');
DECLARE @B1 INT = (SELECT MIN(BranchId) FROM Branches);
DECLARE @B2 INT = (SELECT MAX(BranchId) FROM Branches);
DECLARE @Express INT = (SELECT ServiceCode FROM ServiceTypes WHERE Name = N'Експрес');

-- а) лише обов'язкові параметри — решта береться за замовчуванням
EXEC usp_CreateShipment @Kosach, @Skovoroda, @B2, @B1, 2.00;

-- б) явно передаємо всі параметри, вантаж > 20 кг
EXEC usp_CreateShipment
    @SenderId = @Skovoroda, @ReceiverId = @Shevchenko,
    @DepartureBranchId = @B1, @ArrivalBranchId = @B2,
    @Weight = 25.00, @DeclaredValue = 3000, @ServiceCode = @Express, @Status = N'В дорозі';

-- в) помилковий виклик: відправник = отримувач (спрацює умова 1)
DECLARE @rc INT;
EXEC @rc = usp_CreateShipment @Kosach, @Kosach, @B1, @B2, 1.00;
PRINT CONCAT(N'Код повернення: ', @rc);

SELECT * FROM vShipmentDetails;
SELECT * FROM ShipmentServices;
GO

GO

-- ############################## 13_proc_output_params.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 5: ЗБЕРЕЖЕНА ПРОЦЕДУРА З ВИХІДНИМИ ПАРАМЕТРАМИ
-- ==========================================

-- Процедура рахує статистику клієнта і повертає її через OUTPUT-параметри
CREATE OR ALTER PROCEDURE usp_GetClientStats
    @ClientId      INT,
    @SentCount     INT           OUTPUT,  -- скільки відправлень надіслав
    @ReceivedCount INT           OUTPUT,  -- скільки відправлень отримав
    @TotalWeight   DECIMAL(10,2) OUTPUT,  -- сумарна вага надісланого
    @TotalCost     MONEY         OUTPUT   -- сумарна вартість послуг у його відправленнях
AS
BEGIN
    SET NOCOUNT ON;

    SELECT @SentCount   = COUNT(*),
           @TotalWeight = ISNULL(SUM(Weight), 0)
    FROM Shipments
    WHERE SenderId = @ClientId;

    SELECT @ReceivedCount = COUNT(*)
    FROM Shipments
    WHERE ReceiverId = @ClientId;

    SELECT @TotalCost = ISNULL(SUM(ss.Price * ss.Quantity), 0)
    FROM ShipmentServices ss
    INNER JOIN Shipments s ON ss.ShipmentId = s.ShipmentId
    WHERE s.SenderId = @ClientId;
END;
GO

-- Виклик: для OUTPUT-параметрів заздалегідь оголошуємо змінні
-- і передаємо їх із ключовим словом OUTPUT
DECLARE @Id INT = (SELECT ClientId FROM Clients WHERE LastName = N'Сковорода');
DECLARE @Sent INT, @Received INT, @Weight DECIMAL(10,2), @Cost MONEY;

EXEC usp_GetClientStats
    @ClientId      = @Id,
    @SentCount     = @Sent     OUTPUT,
    @ReceivedCount = @Received OUTPUT,
    @TotalWeight   = @Weight   OUTPUT,
    @TotalCost     = @Cost     OUTPUT;

PRINT CONCAT(N'Надіслано відправлень: ', @Sent);
PRINT CONCAT(N'Отримано відправлень: ', @Received);
PRINT CONCAT(N'Загальна вага надісланого: ', @Weight, N' кг');
PRINT CONCAT(N'Сума за послуги: ', @Cost, N' грн');

SELECT @Sent AS SentCount, @Received AS ReceivedCount, @Weight AS TotalWeight, @Cost AS TotalCost;
GO

GO

-- ############################## 14_proc_cursor.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 6: ЗБЕРЕЖЕНА ПРОЦЕДУРА З КУРСОРОМ
-- ==========================================

-- Процедура проходить курсором по всіх відділеннях і для кожного
-- формує рядок звіту: кількість кур'єрів, вихідних і вхідних відправлень.
-- Етапи роботи з курсором: DECLARE -> OPEN -> FETCH -> CLOSE -> DEALLOCATE.
CREATE OR ALTER PROCEDURE usp_BranchReport
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BranchId INT,
            @City     NVARCHAR(50),
            @Address  NVARCHAR(200),
            @Couriers INT,
            @Outgoing INT,
            @Incoming INT,
            @Total    INT = 0;

    -- 1. Оголошення курсору (FAST_FORWARD = лише вперед і лише читання, найшвидший тип)
    DECLARE branch_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT BranchId, City, Address
        FROM Branches
        ORDER BY City, Address;

    -- 2. Відкриття
    OPEN branch_cursor;

    -- 3. Читання першого рядка
    FETCH NEXT FROM branch_cursor INTO @BranchId, @City, @Address;

    PRINT N'===== ЗВІТ ПО ВІДДІЛЕННЯХ =====';

    -- @@FETCH_STATUS = 0, поки рядки успішно зчитуються
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @Couriers = COUNT(*) FROM Couriers  WHERE BranchId          = @BranchId;
        SELECT @Outgoing = COUNT(*) FROM Shipments WHERE DepartureBranchId = @BranchId;
        SELECT @Incoming = COUNT(*) FROM Shipments WHERE ArrivalBranchId   = @BranchId;

        PRINT CONCAT(@City, N', ', @Address,
                     N' | кур''єрів: ', @Couriers,
                     N' | відправлено: ', @Outgoing,
                     N' | очікується: ', @Incoming,
                     CASE WHEN @Couriers = 0 THEN N' | УВАГА: немає кур''єрів!' ELSE N'' END);

        SET @Total = @Total + @Outgoing;

        FETCH NEXT FROM branch_cursor INTO @BranchId, @City, @Address;
    END;

    -- 4. Закриття та 5. звільнення ресурсів
    CLOSE branch_cursor;
    DEALLOCATE branch_cursor;

    PRINT CONCAT(N'Всього відправлень у системі: ', @Total);
END;
GO

EXEC usp_BranchReport;
GO

GO

-- ############################## 15_func_scalar.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 7: ФУНКЦІЯ З ПАРАМЕТРАМИ, ЩО ПОВЕРТАЄ СКАЛЯРНЕ ЗНАЧЕННЯ
-- ==========================================

-- Функція розраховує повну вартість доставки:
--   базова ціна послуги
-- + 10 грн за кожен кілограм понад перший
-- + страхування 0.5% від оголошеної вартості
CREATE OR ALTER FUNCTION dbo.fn_CalcDeliveryCost
(
    @Weight        DECIMAL(6,2),
    @ServiceCode   INT,
    @DeclaredValue MONEY = 0
)
RETURNS MONEY
AS
BEGIN
    DECLARE @BasePrice MONEY = (SELECT BasePrice FROM ServiceTypes WHERE ServiceCode = @ServiceCode);

    IF @BasePrice IS NULL
        RETURN NULL;   -- невідома послуга

    DECLARE @WeightFee MONEY = CASE WHEN @Weight > 1 THEN (@Weight - 1) * 10 ELSE 0 END;
    DECLARE @Insurance MONEY = ISNULL(@DeclaredValue, 0) * 0.005;

    RETURN ROUND(@BasePrice + @WeightFee + @Insurance, 2);
END;
GO

-- Виклик скалярної функції: обов'язково вказуємо схему dbo.
-- Для параметра зі значенням за замовчуванням у функції пишемо DEFAULT
DECLARE @Express INT = (SELECT ServiceCode FROM ServiceTypes WHERE Name = N'Експрес');
SELECT dbo.fn_CalcDeliveryCost(3.00, @Express, DEFAULT) AS CostWithoutInsurance,
       dbo.fn_CalcDeliveryCost(3.00, @Express, 2000)    AS CostWithInsurance;
GO

-- Використання функції у запиті: порівняємо реально нараховану ціну з розрахунковою
SELECT s.ShipmentId,
       s.Weight,
       s.DeclaredValue,
       st.Name                                                         AS Service,
       ss.Price                                                        AS ChargedPrice,
       dbo.fn_CalcDeliveryCost(s.Weight, ss.ServiceCode, s.DeclaredValue) AS FullCost
FROM Shipments s
INNER JOIN ShipmentServices ss ON s.ShipmentId   = ss.ShipmentId
INNER JOIN ServiceTypes     st ON ss.ServiceCode = st.ServiceCode;
GO

GO

-- ############################## 16_func_table.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 8: ФУНКЦІЯ, ЩО ПОВЕРТАЄ ТАБЛИЧНЕ ЗНАЧЕННЯ
-- ==========================================

-- 1. Вбудована (inline) таблична функція: тіло — один SELECT.
--    Повертає всі відправлення клієнта (і надіслані, і отримані) із зазначенням ролі.
CREATE OR ALTER FUNCTION dbo.fn_ClientShipments (@ClientId INT)
RETURNS TABLE
AS
RETURN
(
    SELECT s.ShipmentId,
           s.ShipmentDate,
           CASE WHEN s.SenderId = @ClientId THEN N'Відправник' ELSE N'Отримувач' END AS Role,
           s.Weight,
           s.DeclaredValue,
           s.Status
    FROM Shipments s
    WHERE s.SenderId = @ClientId OR s.ReceiverId = @ClientId
);
GO

-- Таблична функція використовується у FROM, як звичайна таблиця
DECLARE @Id INT = (SELECT ClientId FROM Clients WHERE LastName = N'Шевченко');
SELECT * FROM dbo.fn_ClientShipments(@Id)
ORDER BY ShipmentDate;
GO

-- Можна з'єднувати з іншими таблицями через OUTER APPLY:
-- для кожного клієнта — кількість його відправлень
SELECT c.LastName, c.FirstName, COUNT(f.ShipmentId) AS ShipmentsCount
FROM Clients c
OUTER APPLY dbo.fn_ClientShipments(c.ClientId) f
GROUP BY c.LastName, c.FirstName;
GO

-- 2. Багатооператорна (multi-statement) таблична функція:
--    явно описуємо структуру результату і заповнюємо її кількома інструкціями.
--    Повертає статистику по відділеннях вказаного міста (NULL = всі міста).
CREATE OR ALTER FUNCTION dbo.fn_BranchStats (@City NVARCHAR(50) = NULL)
RETURNS @Result TABLE
(
    BranchId      INT,
    Address       NVARCHAR(200),
    CouriersCount INT,
    Outgoing      INT,
    TotalWeight   DECIMAL(10,2),
    LoadLevel     NVARCHAR(20)
)
AS
BEGIN
    INSERT INTO @Result (BranchId, Address, CouriersCount, Outgoing, TotalWeight)
    SELECT b.BranchId,
           b.Address,
           (SELECT COUNT(*) FROM Couriers c WHERE c.BranchId = b.BranchId),
           (SELECT COUNT(*) FROM Shipments s WHERE s.DepartureBranchId = b.BranchId),
           (SELECT ISNULL(SUM(s.Weight), 0) FROM Shipments s WHERE s.DepartureBranchId = b.BranchId)
    FROM Branches b
    WHERE @City IS NULL OR b.City = @City;

    -- Друга інструкція: визначаємо рівень завантаженості відділення
    UPDATE @Result
    SET LoadLevel = CASE
                   WHEN Outgoing = 0 THEN N'Немає'
                   WHEN Outgoing < 3 THEN N'Низька'
                   ELSE N'Висока'
               END;

    RETURN;
END;
GO

SELECT * FROM dbo.fn_BranchStats(N'Київ');
SELECT * FROM dbo.fn_BranchStats(DEFAULT);
GO

GO

-- ############################## 17_trigger_inserted_deleted.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 9: ТРИГЕР, ЩО ВИКОРИСТОВУЄ ТАБЛИЦІ inserted ТА deleted
-- ==========================================

-- AFTER-тригер на таблиці Shipments автоматично веде історію статусів
-- у таблиці ShipmentStatuses.
--   inserted — нові значення рядків (після INSERT/UPDATE)
--   deleted  — старі значення рядків (до UPDATE/DELETE)
-- При INSERT таблиця deleted порожня, тому LEFT JOIN дає d.ShipmentId IS NULL.
CREATE OR ALTER TRIGGER trg_Shipments_StatusHistory
ON Shipments
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO ShipmentStatuses (ShipmentId, BranchId, Status, StatusDateTime)
    SELECT i.ShipmentId,
           -- якщо посилку доставлено — фіксуємо відділення отримання, інакше відправлення
           CASE WHEN i.Status IN (N'Прибуло у відділення', N'Доставлено')
                THEN i.ArrivalBranchId ELSE i.DepartureBranchId END,
           i.Status,
           GETDATE()
    FROM inserted i
    LEFT JOIN deleted d ON i.ShipmentId = d.ShipmentId
    WHERE d.ShipmentId IS NULL          -- новий рядок (INSERT)
       OR d.Status <> i.Status;         -- статус змінився (UPDATE)

    -- Інформаційне повідомлення про зміну статусу (старе -> нове значення)
    DECLARE @msg NVARCHAR(400);
    SELECT TOP 1 @msg = CONCAT(N'Відправлення №', i.ShipmentId, N': ', d.Status, N' -> ', i.Status)
    FROM inserted i
    INNER JOIN deleted d ON i.ShipmentId = d.ShipmentId
    WHERE d.Status <> i.Status;

    IF @msg IS NOT NULL PRINT @msg;
END;
GO

-- Перевірка 1: нове відправлення -> у журнал потрапляє статус 'Створено'
DECLARE @S INT = (SELECT ClientId FROM Clients WHERE LastName = N'Косач');
DECLARE @R INT = (SELECT ClientId FROM Clients WHERE LastName = N'Шевченко');
DECLARE @B1 INT = (SELECT MIN(BranchId) FROM Branches);
DECLARE @B2 INT = (SELECT MAX(BranchId) FROM Branches);
EXEC usp_CreateShipment @S, @R, @B2, @B1, 1.20;
GO

-- Перевірка 2: змінюємо статус останнього відправлення двічі
DECLARE @LastId INT = (SELECT MAX(ShipmentId) FROM Shipments);

UPDATE Shipments SET Status = N'В дорозі'             WHERE ShipmentId = @LastId;
UPDATE Shipments SET Status = N'Прибуло у відділення' WHERE ShipmentId = @LastId;

-- Оновлення без зміни статусу (змінюємо лише вагу) НЕ додає запис до історії
UPDATE Shipments SET Weight = 1.25 WHERE ShipmentId = @LastId;

SELECT ss.StatusRecordId, ss.ShipmentId, ss.Status, b.Address AS Branch, ss.StatusDateTime
FROM ShipmentStatuses ss
LEFT JOIN Branches b ON ss.BranchId = b.BranchId
WHERE ss.ShipmentId = @LastId
ORDER BY ss.StatusRecordId;
GO

GO

-- ############################## 18_trigger_instead_of.sql ##############################
USE DeliverySystem;
GO

-- ==========================================
-- ЛАБА 3, ПУНКТ 10: ТРИГЕР INSTEAD OF
-- ==========================================

-- INSTEAD OF DELETE на таблиці Clients виконується ЗАМІСТЬ видалення.
-- Клієнтів, які мають відправлення (як відправники чи отримувачі), видаляти не можна —
-- тригер їх пропускає й виводить повідомлення. Решту клієнтів видаляє сам тригер.
CREATE OR ALTER TRIGGER trg_Clients_InsteadOfDelete
ON Clients
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Повідомляємо про клієнтів, яких видалити не можна
    DECLARE @Blocked NVARCHAR(MAX);
    SELECT @Blocked = STRING_AGG(CONCAT(d.LastName, N' ', d.FirstName), N', ')
    FROM deleted d
    WHERE EXISTS (SELECT 1 FROM Shipments s
                  WHERE s.SenderId = d.ClientId OR s.ReceiverId = d.ClientId);

    IF @Blocked IS NOT NULL
        PRINT N'Не можна видалити клієнтів, що мають відправлення: ' + @Blocked;

    -- 2. Реально видаляємо лише клієнтів без відправлень
    DELETE c
    FROM Clients c
    INNER JOIN deleted d ON c.ClientId = d.ClientId
    WHERE NOT EXISTS (SELECT 1 FROM Shipments s
                      WHERE s.SenderId = d.ClientId OR s.ReceiverId = d.ClientId);

    PRINT CONCAT(N'Видалено клієнтів: ', @@ROWCOUNT);
END;
GO

-- Перевірка: додаємо тимчасового клієнта без відправлень
IF NOT EXISTS (SELECT 1 FROM Clients WHERE Phone = '+380509999999')
    INSERT INTO Clients (LastName, FirstName, Phone)
    VALUES (N'Тестовий', N'Клієнт', '+380509999999');
GO

SELECT ClientId, LastName, FirstName FROM Clients;

-- Намагаємось видалити двох клієнтів одним запитом:
--  'Шевченко' має відправлення -> тригер його залишить
--  'Тестовий' відправлень не має -> буде видалений
DELETE FROM Clients
WHERE LastName IN (N'Шевченко', N'Тестовий');

SELECT ClientId, LastName, FirstName FROM Clients;
GO

GO

-- ############################## 19_func_daily_count.sql ##############################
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

GO
