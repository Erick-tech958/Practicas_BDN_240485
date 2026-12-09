/*
CASO 4 — Tres productos del mismo proveedor y recolección en punto
Requiere migración, privilegios y ofertas de proveedor preparadas.
El enunciado menciona SPEI y después efectivo; aquí el método y pago quedan
registrados como SPEI, que es el medio de pago indicado explícitamente.
*/
USE db_test;
SET ROLE buyer;
SET @user_ID = (
    SELECT u.ID FROM tb_users u LEFT JOIN tb_carts c ON c.user_ID = u.ID
    WHERE u.status = b'1' AND c.ID IS NULL ORDER BY RAND() LIMIT 1
);
CREATE TEMPORARY TABLE tmp_caso4_assert (ok TINYINT NOT NULL CHECK (ok = 1));
INSERT INTO tmp_caso4_assert VALUES (IF(@user_ID IS NULL, 0, 1));

START TRANSACTION;
SET @provider_ID = (
    SELECT pp.user_ID
    FROM tbd_products_users_providers pp
    JOIN tb_products p ON p.ID = pp.product_ID
    WHERE pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP
      AND p.status = b'1' AND p.current_stock >= 3
    GROUP BY pp.user_ID HAVING COUNT(DISTINCT p.ID) >= 3
    ORDER BY RAND() LIMIT 1
);
INSERT INTO tmp_caso4_assert VALUES (IF(@provider_ID IS NULL, 0, 1));

CREATE TEMPORARY TABLE tmp_caso4_productos (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID), UNIQUE KEY uk_caso4_product (product_ID)
);
INSERT INTO tmp_caso4_productos (provider_ID, product_ID, quantity)
SELECT @provider_ID, product_ID, FLOOR(1 + RAND() * 3)
FROM (
    SELECT p.ID product_ID FROM tb_products p
    JOIN tbd_products_users_providers pp ON pp.product_ID = p.ID
    WHERE pp.user_ID = @provider_ID AND pp.status = b'1'
      AND pp.avalaible_date <= CURRENT_TIMESTAMP AND p.status = b'1'
      AND p.current_stock >= 3
    ORDER BY RAND() LIMIT 3
) AS seleccion;
INSERT INTO tmp_caso4_assert
SELECT IF(COUNT(*) = 3, 1, 0) FROM tmp_caso4_productos;

INSERT INTO tb_carts (user_ID) VALUES (@user_ID);
SET @cart_ID = LAST_INSERT_ID();
INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_ID, provider_ID, product_ID, quantity FROM tmp_caso4_productos;

INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone, delivery_instructions, is_default)
VALUES (@user_ID, 'Casa', 'Usuario Caso Cuatro', '7710000004', 'Domicilio habitual', 1);
SET @address_ID = LAST_INSERT_ID();
INSERT INTO tbd_address_components (address_ID, value, component_type) VALUES
    (@address_ID, 'Calle de Prueba', 'street'), (@address_ID, '19', 'house_number'),
    (@address_ID, 'Centro', 'neighborhood'), (@address_ID, 'Tulancingo', 'city'),
    (@address_ID, 'Hidalgo', 'state'), (@address_ID, '43600', 'postal_code'),
    (@address_ID, 'MX', 'country');

SET @simulated_spei_account = '1234567890123456';
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref, label, last_four, is_default)
SELECT @user_ID, ID, 'SIMULATED_SPEI', CONCAT('CASE4-SPEI-', @user_ID),
       CONCAT('SPEI simulado •••• ', RIGHT(@simulated_spei_account, 4)),
       RIGHT(@simulated_spei_account, 4), 0
FROM tbc_payment_methods_types WHERE code = 'SPEI';
SET @user_payment_method_ID = LAST_INSERT_ID();

CALL sp_create_order_from_cart(@cart_ID, @user_ID, @address_ID, 'PickupPoint', @order_ID);
SELECT total_amount INTO @order_total FROM tb_orders WHERE ID = @order_ID;
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount, currency, payment_method,
     provider, provider_reference, payment_status)
VALUES (@order_ID, @user_payment_method_ID, @order_total, 'MXN', 'SPEI',
        'SIMULATED_SPEI', CONCAT('CASE4-SPEI-', @order_ID), 'Pending');
SET @payment_ID = LAST_INSERT_ID();
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Created', @order_total, CONCAT('CASE4-CREATED-', @order_ID), 'Pago SPEI simulado');

SET ROLE order_processor;
UPDATE tb_payments SET payment_status = 'Authorized', paid_date = CURRENT_TIMESTAMP WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Authorized', @order_total, CONCAT('CASE4-AUTH-', @order_ID), 'SPEI autorizado');
UPDATE tb_payments SET payment_status = 'Paid' WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Captured', @order_total, CONCAT('CASE4-CAPTURE-', @order_ID), 'SPEI liquidado');
UPDATE tb_products p JOIN tmp_caso4_productos i ON i.product_ID = p.ID
SET p.current_stock = p.current_stock - i.quantity WHERE p.current_stock >= i.quantity;
SET @inventory_changes = ROW_COUNT();
INSERT INTO tmp_caso4_assert VALUES (IF(@inventory_changes = 3, 1, 0));

INSERT INTO tb_pickup_points (name, address_text)
VALUES ('Punto de recolección Centro', 'Centro de Tulancingo, Hidalgo');
SET @pickup_point_ID = LAST_INSERT_ID();
INSERT INTO tb_shipments
    (buyer_order_ID, address_ID, pickup_point_ID, carrier, tracking_number,
     shipment_status, shipped_date)
SELECT ID, @address_ID, @pickup_point_ID, 'Paquetería simulada',
       CONCAT('CASE4-PICKUP-', ID), 'Failed', CURRENT_TIMESTAMP
FROM tb_buyer_orders WHERE order_ID = @order_ID;
UPDATE tb_shipments SET shipment_status = 'ReadyForPickup'
WHERE tracking_number LIKE CONCAT('CASE4-PICKUP-', '%')
  AND buyer_order_ID IN (SELECT ID FROM tb_buyer_orders WHERE order_ID = @order_ID);
/* El cliente recoge el paquete después de que no hubo quién lo recibiera en casa. */
UPDATE tb_shipments SET shipment_status = 'Collected', delivered_date = CURRENT_TIMESTAMP
WHERE buyer_order_ID IN (SELECT ID FROM tb_buyer_orders WHERE order_ID = @order_ID);
UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered' WHERE order_ID = @order_ID;
UPDATE tb_orders SET order_status = 'Fulfilled' WHERE ID = @order_ID;
UPDATE tb_carts SET status = b'0' WHERE ID = @cart_ID;

SELECT o.ID AS order_ID, o.fulfillment_method, o.order_status,
       s.shipment_status, pp.name AS pickup_point, COUNT(oi.ID) AS total_items
FROM tb_orders o
JOIN tb_buyer_orders bo ON bo.order_ID = o.ID
JOIN tb_shipments s ON s.buyer_order_ID = bo.ID
JOIN tb_pickup_points pp ON pp.ID = s.pickup_point_ID
JOIN tbd_order_items oi ON oi.seller_order_ID = bo.ID
WHERE o.ID = @order_ID
GROUP BY o.ID, o.fulfillment_method, o.order_status, s.shipment_status, pp.name;

COMMIT;
DROP TEMPORARY TABLE tmp_caso4_productos;
DROP TEMPORARY TABLE tmp_caso4_assert;
