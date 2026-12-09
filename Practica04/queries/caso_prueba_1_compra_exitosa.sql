/*
CASO 1 — Compra exitosa sin modificaciones
Requisitos previos:
  1. Restaurar backups/240485_28.10.26.sql.
  2. Ejecutar scripts/practica04_compras_migration.sql.
  3. Ejecutar scripts/remote_users_privileges_creation.sql.
  4. Ejecutar scripts/seed_products_provider.sql.
  5. Conectarse como app_web o app_movil.

El número de tarjeta se usa sólo como dato ficticio de esta simulación; en la
tabla dependiente se guarda una referencia de prueba y los últimos 4 dígitos.
Cambie correo, nick y hash si necesita repetir el escenario.
*/

USE db_test;
SET ROLE user_not_registered;

SET @email = 'caso1.comprador@example.test';
SET @nick = 'comprador_caso1';
SET @password_hash = MD5('Practica04!');
SET @simulated_card_number = '4000000000004242';

START TRANSACTION;

INSERT INTO tb_users (email, nick, password)
VALUES (@email, @nick, @password_hash);
SET @user_ID = LAST_INSERT_ID();

INSERT INTO tb_people (user_ID, given_names, family_names, country_code)
VALUES (@user_ID, 'Comprador', 'Caso Uno', 'MX');

/* El usuario registrado cambia al rol buyer para continuar la compra. */
SET ROLE buyer;

CREATE TEMPORARY TABLE tmp_caso1_productos (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID),
    UNIQUE KEY uk_caso1_product (product_ID)
);
CREATE TEMPORARY TABLE tmp_caso1_assert (ok TINYINT NOT NULL CHECK (ok = 1));

/* Selecciona 5 productos distintos con inventario para cantidades 1, 2, 3, 4 y 5. */
INSERT INTO tmp_caso1_productos (provider_ID, product_ID, quantity)
SELECT provider_ID, product_ID, quantity
FROM (
    SELECT provider_ID, product_ID, current_stock,
           ROW_NUMBER() OVER (ORDER BY product_ID) AS quantity
    FROM (
        SELECT MIN(pp.user_ID) AS provider_ID, p.ID AS product_ID,
               p.current_stock
        FROM tb_products AS p
        JOIN tbd_products_users_providers AS pp ON pp.product_ID = p.ID
        WHERE p.status = b'1'
          AND p.current_stock >= 5
          AND pp.status = b'1'
          AND pp.avalaible_date <= CURRENT_TIMESTAMP
        GROUP BY p.ID, p.current_stock
    ) AS ofertas
) AS productos
WHERE current_stock >= quantity
ORDER BY product_ID
LIMIT 5;

SELECT COUNT(*) AS productos_seleccionados FROM tmp_caso1_productos;
SELECT product_ID, provider_ID, quantity FROM tmp_caso1_productos ORDER BY product_ID;
INSERT INTO tmp_caso1_assert
SELECT IF(COUNT(*) = 5 AND SUM(quantity) = 15, 1, 0)
FROM tmp_caso1_productos;

INSERT INTO tb_carts (user_ID) VALUES (@user_ID);
SET @cart_ID = LAST_INSERT_ID();
INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_ID, provider_ID, product_ID, quantity FROM tmp_caso1_productos;

/* Domicilio del usuario y sus componentes. */
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone, delivery_instructions, is_default)
VALUES
    (@user_ID, 'Casa', 'Comprador Caso Uno', '7710000000', 'Entrega en domicilio', 1);
SET @address_ID = LAST_INSERT_ID();
INSERT INTO tbd_address_components (address_ID, value, component_type) VALUES
    (@address_ID, 'Calle de Prueba', 'street'),
    (@address_ID, '123', 'house_number'),
    (@address_ID, 'Centro', 'neighborhood'),
    (@address_ID, 'Tulancingo', 'city'),
    (@address_ID, 'Hidalgo', 'state'),
    (@address_ID, '43600', 'postal_code'),
    (@address_ID, 'MX', 'country');

/* Método dependiente del usuario: nunca se guarda el número completo. */
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref, label, last_four, is_default)
SELECT @user_ID, pmt.ID, 'SIMULATED_BANK', CONCAT('CASE1-DEBIT-', @user_ID),
       'Débito simulado •••• 4242', RIGHT(@simulated_card_number, 4), 1
FROM tbc_payment_methods_types AS pmt
WHERE pmt.code = 'DEBIT_CARD';
SET @user_payment_method_ID = LAST_INSERT_ID();

/* Crea la orden principal, las subórdenes por proveedor y sus artículos. */
CALL sp_create_order_from_cart(@cart_ID, @user_ID, @address_ID, 'HomeDelivery', @order_ID);
SELECT total_amount INTO @subtotal FROM tb_orders WHERE ID = @order_ID;

/* Pago único, transacción bancaria autorizada y capturada. */
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount, currency, payment_method,
     provider, provider_reference, payment_status)
VALUES
    (@order_ID, @user_payment_method_ID, @subtotal, 'MXN', 'Card',
     'SIMULATED_BANK', CONCAT('CASE1-AUTH-', @order_ID), 'Pending');
SET @payment_ID = LAST_INSERT_ID();

INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES
    (@payment_ID, 'Created', @subtotal, CONCAT('CASE1-CREATED-', @order_ID), 'Pago único de débito simulado');

/* El sistema procesa la autorización y el resto del checkout. */
SET ROLE order_processor;

UPDATE tb_payments
SET payment_status = 'Authorized', paid_date = CURRENT_TIMESTAMP
WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES
    (@payment_ID, 'Authorized', @subtotal, CONCAT('CASE1-AUTH-', @order_ID), 'Autorización bancaria simulada');

/* El banco captura el pago y el sistema descuenta existencias. */
UPDATE tb_payments SET payment_status = 'Paid' WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES
    (@payment_ID, 'Captured', @subtotal, CONCAT('CASE1-CAPTURE-', @order_ID), 'Pago capturado');

UPDATE tb_products AS p
JOIN tmp_caso1_productos AS i ON i.product_ID = p.ID
SET p.current_stock = p.current_stock - i.quantity
WHERE p.current_stock >= i.quantity;
SET @inventory_rows_updated = ROW_COUNT();
INSERT INTO tmp_caso1_assert VALUES (IF(@inventory_rows_updated = 5, 1, 0));

/* El envío se registra entregado; la orden queda atendida y el carrito cerrado. */
INSERT INTO tb_shipments
    (buyer_order_ID, address_ID, carrier, tracking_number, shipment_status, shipped_date, delivered_date)
SELECT bo.ID, @address_ID, 'Paquetería simulada', CONCAT('CASE1-', bo.ID),
       'Delivered', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
FROM tb_buyer_orders AS bo
WHERE bo.order_ID = @order_ID;

UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered' WHERE order_ID = @order_ID;
UPDATE tb_orders SET order_status = 'Fulfilled' WHERE ID = @order_ID;
UPDATE tb_carts SET status = b'0' WHERE ID = @cart_ID;

/* Evidencias: una orden, cinco artículos con cantidad diferente y entrega final. */
SELECT o.ID AS order_ID, o.user_ID, o.order_status, o.total_amount,
       COUNT(DISTINCT bo.ID) AS seller_orders, COUNT(DISTINCT oi.ID) AS order_items,
       COUNT(DISTINCT s.ID) AS shipments
FROM tb_orders AS o
JOIN tb_buyer_orders AS bo ON bo.order_ID = o.ID
JOIN tbd_order_items AS oi ON oi.seller_order_ID = bo.ID
JOIN tb_shipments AS s ON s.buyer_order_ID = bo.ID
WHERE o.ID = @order_ID
GROUP BY o.ID, o.user_ID, o.order_status, o.total_amount;

SELECT p.ID AS product_ID, p.name, oi.quantity, oi.unit_price, oi.subtotal,
       s.shipment_status, s.delivered_date
FROM tb_buyer_orders AS bo
JOIN tbd_order_items AS oi ON oi.seller_order_ID = bo.ID
JOIN tb_products AS p ON p.ID = oi.product_offer_ID
JOIN tb_shipments AS s ON s.buyer_order_ID = bo.ID
WHERE bo.order_ID = @order_ID
ORDER BY p.ID;

COMMIT;
DROP TEMPORARY TABLE tmp_caso1_productos;
DROP TEMPORARY TABLE tmp_caso1_assert;
