DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

DROP VIEW IF EXISTS daily_revenue;
DROP VIEW IF EXISTS order_details;
DROP VIEW IF EXISTS top_products;

CREATE TABLE customers (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,            
    phone       VARCHAR(20)  NOT NULL UNIQUE,      
    email       VARCHAR(120),                         
    city        VARCHAR(60)  NOT NULL DEFAULT 'Москва',
    created_at  TIMESTAMP    NOT NULL DEFAULT NOW()  
);

CREATE TABLE products (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(150) NOT NULL,           
    brand       VARCHAR(80)  NOT NULL,                
    category    VARCHAR(50)  NOT NULL CHECK (category IN ('уход', 'макияж', 'парфюмерия', 'волосы', 'тело')),
    price       NUMERIC(10,2) NOT NULL CHECK (price > 0), 
    stock_qty   INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0), 
    is_active   BOOLEAN NOT NULL DEFAULT TRUE,    
    CONSTRAINT uq_product_name UNIQUE (name)           
);

CREATE TABLE orders (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_number   VARCHAR(20)  NOT NULL UNIQUE,       
    customer_id    BIGINT,                             
    subtotal       NUMERIC(10,2) NOT NULL CHECK (subtotal >= 0),
    discount       NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
    total          NUMERIC(10,2) NOT NULL CHECK (total >= 0),
    payment_method VARCHAR(20)  NOT NULL
                   CHECK (payment_method IN ('карта', 'наличные', 'онлайн')),
    channel        VARCHAR(20)  NOT NULL DEFAULT 'магазин'
                   CHECK (channel IN ('магазин', 'онлайн')),
    created_at     TIMESTAMP    NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_order_customer
        FOREIGN KEY (customer_id) REFERENCES customers(id)
        ON DELETE SET NULL                             
);

CREATE TABLE order_items (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id   BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity   INTEGER NOT NULL CHECK (quantity > 0),
    price      NUMERIC(10,2) NOT NULL CHECK (price > 0),
    subtotal   NUMERIC(10,2) NOT NULL CHECK (subtotal > 0),
    CONSTRAINT fk_item_order
        FOREIGN KEY (order_id) REFERENCES orders(id)
        ON DELETE CASCADE,                            
    CONSTRAINT fk_item_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE RESTRICT                            
);

CREATE INDEX idx_orders_created_at ON orders(created_at);

--Первым делом на всякий пожарный я удалила таблицы из прошлых прокатов что б не мешались 
--с помощью DROP TABLE IF EXISTS и уже оканчательно  с помощью CASCADE заодно удалить всё, что ссылается на таблицу
-- на всякий случай что бы мне в дальнейшем не высветился какой то дурак с перфоратором который он задолжал.
--Далее я создала 4 таблицы, в которых у меня будут храниться мои значения, в 1 таблице у меня заложены значения 
--для клиентов которы заказывают где то свой товар, покупают и так далее.
--Для 2 таблицы у меня свои значения это так токавы продыкты, их цена которая должна быть боьше нуля, 
--какие товары активны, бренд.
--Для 3 таблицы я уже сделала для самих заказов это, номер заказа уникален, NULL = гость без регистрации,
--оплта карта или наличные и где покупали офлайн или онлайн, так же добавила такую штук как   ON DELETE SET NULL то есть 
--если клиента удалили то в заказе осталось пустое значение как nuul,
--Для 4 таблицы я уже сделала позицию заказа, там будут храниться номер заказа, номер конкретного товара из каталога,
--количество штук товара в заказе, цена за одну штуку товара, итоговая сумма, привязка к заказу тобиж если удалить сам заказ,
--все его товары из этой таблицы удалятся автоматически,привязка к товару если запрещает удалять товар из каталога, 
--если он есть хотя бы в одном заказе.