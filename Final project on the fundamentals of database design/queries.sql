-- Задание 1, JOIN, цепочка из трёх таблиц
-- Связи: orders.customer_id и customers.id, order_items.order_id и orders.id,
-- order_items.product_id и products.id.

SELECT c.name AS customer, o.order_number, p.name AS product, oi.quantity
FROM orders o
JOIN customers c ON o.customer_id = c.id
JOIN order_items oi ON o.id = oi.order_id
JOIN products p ON oi.product_id = p.id
WHERE o.customer_id IS NOT NULL
ORDER BY c.name, o.order_number
LIMIT 5;

-- Задание 2, JOIN двух таблиц
-- Вернётся 2 строки это будет крем для лица (1290) и тоник винёвый (790).
SELECT o.order_number, p.name, oi.quantity, oi.price
FROM order_items oi
JOIN products p ON oi.product_id = p.id
JOIN orders o ON oi.order_id = o.id
WHERE o.order_number = 'MX-000001';

-- Задание 3, GROUP BY + агрегат
-- Через группировку я сделаю вывод о том что оплата картой принесет больше выручки
-- COUNT подсчитал и SUM выдал естественно сумму более не выгодной покупки 
SELECT payment_method, COUNT(*) AS sales_count, SUM(total) AS revenue
FROM orders
GROUP BY payment_method
ORDER BY revenue DESC;

-- Задание 4, 
-- Для выполнения я использовала GROUP BY + HAVING
-- HAVING фильтрует уже посчитанные группы, а WHERE строки до группировки.
-- Вернётся 5 клиентов это будет Екатерина (8704), Сергей (5832), Маргарита (5533),
-- Иван (5193), Алексей (4143). Дмитрий (3702) не попадёт уже потоу что меньше порога.
SELECT c.name, COUNT(o.id) AS order_count, SUM(o.total) AS total_spent
FROM customers c
JOIN orders o ON c.id = o.customer_id
GROUP BY c.id, c.name
HAVING SUM(o.total) > 4000
ORDER BY total_spent DESC;

-- Задание 5,
-- Ну тут по классике оператор ILIKE который поможет мне откопать нужный товар 
-- Я искала крема
-- Вернётся 2 строки: Крем для лица (1290) и Крем для рук (390).
SELECT name, brand, price
FROM products
WHERE name ILIKE '%крем%'
ORDER BY price DESC, name ASC;

-- Задание 6,
-- Больше всех потратила Екатерина Вагина 8704. Использовала 
-- оператор CTE и подзаброс для нахождения
-- CIE тут идеально как по мне подходит он читает запрос сверху вниз 
-- тоесть он берет все данные из таблицы а далее ищет для меня 
-- уже то что мне нужно а именно тот кто больше всех раскошеился
WITH spending AS (
    SELECT customer_id, SUM(total) AS total_spent
    FROM orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT c.name, s.total_spent
FROM spending s
JOIN customers c ON s.customer_id = c.id
WHERE s.total_spent = (SELECT MAX(total_spent) FROM spending);

-- Так же по заданию требовалась меню 3 вида
-- Вид 1 это ежедневная выручка
CREATE OR REPLACE VIEW daily_revenue AS
SELECT
    DATE(created_at) AS sale_date,
    COUNT(*) AS orders_count,
    SUM(total) AS revenue,
    ROUND(AVG(total), 2) AS avg_order
FROM orders
GROUP BY DATE(created_at)
ORDER BY sale_date DESC;

-- Вид 2 это детали заказа идут даты и числа 
CREATE OR REPLACE VIEW order_details AS
SELECT
    o.order_number,
    COALESCE(c.name, 'Гость') AS customer_name,
    TO_CHAR(o.created_at, 'DD.MM.YYYY HH24:MI') AS formatted_date,
    o.channel,
    ROUND(o.subtotal, 2) AS subtotal_rub,
    ROUND(o.discount, 2) AS discount_rub,
    ROUND(o.total, 2) AS total_rub
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.id;

-- Вид 3 это топ товаров по продажам
-- кто что больше покупает 
CREATE OR REPLACE VIEW top_products AS
SELECT
    p.name,
    p.brand,
    p.category,
    SUM(oi.quantity) AS total_sold,
    ROUND(SUM(oi.subtotal), 2) AS total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.id
GROUP BY p.id, p.name, p.brand, p.category
ORDER BY total_sold DESC;

-- И проверка видов нужны для того что бы увидеть что они работают
-- это доказательство того что выручка по дням считается правильно.
-- Даты выводятся по человечески, а вместо NULL пишется Гость.
-- И доказать, что топ товаров по продажам собирается верно.
-- И в конце я прописала LIMIT для вывода нужных мне строк.
SELECT * FROM daily_revenue LIMIT 3;
SELECT * FROM order_details LIMIT 3;
SELECT * FROM top_products LIMIT 3;


-- Далее идут индексы до и после
-- Индекс idx_orders_created_at уже создан в build.sql.
-- EXPLAIN ANALYZE показывает, КАК база выполнит запрос.
-- Если в выводит Index Scan то индекс работает.
-- Если Seq Scan база перебирает всю таблицу.
EXPLAIN ANALYZE SELECT * FROM orders WHERE created_at >= '2025-11-01';

-- Дальше UPDATE и DELETE
-- SELECT с тем же WHERE я посмотрела, что изменим
-- Под условие price < 700 попадут 4 товара это Шампунь (690),
-- Гель для душа (490), Крем для рук (390) и всё.
SELECT id, name, price FROM products WHERE price < 700;

-- UPDATE с тем же WHERE после проверки
UPDATE products SET price = ROUND(price * 1.10, 2) WHERE price < 700;

-- SELECT перед DELETE
SELECT id, order_number FROM orders WHERE total = 0;

-- DELETE с тем же WHERE вернёт DELETE 0 заказов с total = 0 нет.
-- Пустой вывод и тоже вывод под условие сегодня нет строк.
DELETE FROM orders WHERE total = 0;
