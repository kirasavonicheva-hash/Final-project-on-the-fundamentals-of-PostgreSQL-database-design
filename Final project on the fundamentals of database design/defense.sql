-- Далее защитка данных моей любимой компании MIXIT
-- Но мне кажеться с моими навыками она обонкротиться...
-- 1.Что я сделала это транзакцию с COMMIT, BEGIN начали а COMMIT сохранил всё разом.
-- Если между ними что-то сломается к сожелению ничего не сохранится.

BEGIN;

INSERT INTO orders (order_number, customer_id, subtotal, discount, total, payment_method, channel)
VALUES ('MX-000999', 1, 1290.00, 0.00, 1290.00, 'карта', 'магазин');

INSERT INTO order_items (order_id, product_id, quantity, price, subtotal)
VALUES (currval('orders_id_seq'), 1, 1, 1290.00, 1290.00);

COMMIT;

-- После COMMIT далее orders стало 16, order_items стало 29.

-- 2.Следущее это сравнение транзакций + ROLLBACK
-- Второй шаг нарочно ломается quantity = -1 нарушает CHECK (quantity > 0).
-- ROLLBACK отменили всё, он отменяет все действия в танзакции, что было после BEGIN.
BEGIN;

INSERT INTO orders (order_number, customer_id, subtotal, discount, total, payment_method, channel)
VALUES ('MX-001000', 1, 1290.00, 0.00, 1290.00, 'наличные', 'магазин');

-- Этот INSERT упадёт с ошибкой зашли огранчения quantity = -1 и нарушили CHECK
INSERT INTO order_items (order_id, product_id, quantity, price, subtotal)
VALUES (currval('orders_id_seq'), 1, -1, 1290.00, 1290.00);

ROLLBACK;

-- Числа до и после ROLLBACK совпадают и это доказательство того что оно целое
-- orders = 16 (15 + MX-000999 из п.1), order_items = 29 (28 + 1 из п.1).
-- Транзакция MX-001000 отменена целиком ни заказа, ни позиции.
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;

-- 3. Пользователь зашел только просмотреть товар 
-- CREATE ROLE создали пользователя гостя. GRANT SELECT разрешили только читать. Писать ему никак нельзя.
CREATE ROLE guest_readonly LOGIN PASSWORD 'guest123';
GRANT CONNECT ON DATABASE mixit_shop TO guest_readonly;
GRANT USAGE ON SCHEMA public TO guest_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO guest_readonly;

-- И проверка под гостем чтение работает только psql -U guest_readonly -d mixit_shop -c 
-- "SELECT COUNT(*) FROM orders;" Ответ: 16

-- И попытка записи отбивается psql -U guest_readonly -d mixit_shop -c 
-- "INSERT INTO orders (order_number, subtotal, total, payment_method) VALUES ('TEST', 100, 100, 'карта');"
-- ERROR: permission denied for table orders


-- 4.Безопасный вид без чувствительных колонок
-- Вид не содержит customer_id связь с клиентом скрыта.
-- Тесть код создаёт виртуальную таблицу safe_orders, которая работает как фильтр 
-- она показывает только безопасные данные о заказах номер, дату, способ оплаты, сумму, 
-- полностью скрывая личную информацию о клиенте customer_id и остальные технические колонки.
CREATE OR REPLACE VIEW safe_orders AS
SELECT
    order_number,
    TO_CHAR(created_at, 'DD.MM.YYYY') AS sale_date,
    payment_method,
    total
FROM orders;

GRANT SELECT ON safe_orders TO guest_readonly;

-- Попытка достать скрытую колонку через вид
-- psql -U guest_readonly -d mixit_shop -c "SELECT customer_id FROM safe_orders;"
-- ERROR: column "customer_id" does not exist
-- гость пытается через SELECT вытащить customer_id, но база отвечает, что такой колонки вообще не существует,
-- так как представление safe_orders работает как непрозрачная витрина для него

-- Уборка после проверки а именно
-- код полностью забирает все выданные ранее права у пользователя guest_readonly 
-- и удаляет его учётную запись из базы данных, делая всё в строго обратном порядке по сравнению с созданием
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM guest_readonly;
REVOKE ALL ON SCHEMA public FROM guest_readonly;
DROP ROLE guest_readonly;
