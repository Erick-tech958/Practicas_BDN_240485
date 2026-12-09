/*
CASO 2 — Compra con rechazo de última mensualidad, reclamación y reenvío
Requiere la migración, privilegios y ofertas de proveedor del README de Practica04.
Selecciona un usuario activo sin carrito y diez productos aleatorios con stock
para compra y reposición. La orden queda atendida según el enunciado, aun cuando
la sexta mensualidad conserve el estado Failed.
*/
USE db_test;
SET ROLE buyer;
SET @user_ID = (
    SELECT u.ID FROM tb_users u
    LEFT JOIN tb_carts c ON c.user_ID = u.ID
    WHERE u.status = b'1' AND c.ID IS NULL
    ORDER BY RAND() LIMIT 1
);
CREATE TEMPORARY TABLE tmp_caso2_assert (ok TINYINT NOT NULL CHECK (ok = 1));
INSERT INTO tmp_caso2_assert VALUES (IF(@user_ID IS NULL, 0, 1));

START TRANSACTION;
CREATE TEMPORARY TABLE tmp_caso2_productos (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID), UNIQUE KEY uk_caso2_product (product_ID)
);
INSERT INTO tmp_caso2_productos (provider_ID, product_ID, quantity)
SELECT provider_ID, product_ID, FLOOR(1 + RAND() * 5)
FROM (
    SELECT MIN(pp.user_ID) provider_ID, p.ID product_ID
    FROM tb_products p
    JOIN tbd_products_users_providers pp ON pp.product_ID = p.ID
    WHERE p.status = b'1' AND p.current_stock >= 6
      AND pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP
    GROUP BY p.ID ORDER BY RAND() LIMIT 10
) AS seleccion;
INSERT INTO tmp_caso2_assert
SELECT IF(COUNT(*) = 10, 1, 0) FROM tmp_caso2_productos;

INSERT INTO tb_carts (user_ID) VALUES (@user_ID);
SET @cart_ID = LAST_INSERT_ID();
INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_ID, provider_ID, product_ID, quantity FROM tmp_caso2_productos;

/* Domicilio de trabajo distinto al hogar. */
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone, delivery_instructions, is_default)
VALUES (@user_ID, 'Trabajo', 'Usuario Caso Dos', '7710000002', 'Recepción de oficina', 0);
SET @address_ID = LAST_INSERT_ID();
INSERT INTO tbd_address_components (address_ID, value, component_type) VALUES
    (@address_ID, 'Avenida del Trabajo', 'street'), (@address_ID, '250', 'house_number'),
    (@address_ID, 'Industrial', 'neighborhood'), (@address_ID, 'Tulancingo', 'city'),
    (@address_ID, 'Hidalgo', 'state'), (@address_ID, '43640', 'postal_code'),
    (@address_ID, 'MX', 'country');

/* La tabla dependiente conserva token y últimos dígitos de la tarjeta de crédito ficticia. */
SET @simulated_card_number = '5555555555551881';
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref, label, last_four, is_default)
SELECT @user_ID, ID, 'SIMULATED_BANK', CONCAT('CASE2-CREDIT-', @user_ID),
       'Crédito simulado •••• 1881', RIGHT(@simulated_card_number, 4), 0
FROM tbc_payment_methods_types WHERE code = 'CREDIT_CARD';
SET @user_payment_method_ID = LAST_INSERT_ID();

CALL sp_create_order_from_cart(@cart_ID, @user_ID, @address_ID, 'HomeDelivery', @order_ID);
SELECT total_amount INTO @order_total FROM tb_orders WHERE ID = @order_ID;

CREATE TEMPORARY TABLE tmp_caso2_mensualidades (
    installment_number TINYINT UNSIGNED PRIMARY KEY,
    amount DECIMAL(12,2) NOT NULL
);
INSERT INTO tmp_caso2_mensualidades VALUES
    (1, ROUND(@order_total / 6, 2)), (2, ROUND(@order_total / 6, 2)),
    (3, ROUND(@order_total / 6, 2)), (4, ROUND(@order_total / 6, 2)),
    (5, ROUND(@order_total / 6, 2)),
    (6, @order_total - (ROUND(@order_total / 6, 2) * 5));

INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount, currency, payment_method,
     provider, provider_reference, installment_number, installment_count, payment_status)
SELECT @order_ID, @user_payment_method_ID, amount, 'MXN', 'Card', 'SIMULATED_BANK',
       CONCAT('CASE2-', @order_ID, '-', installment_number), installment_number, 6, 'Pending'
FROM tmp_caso2_mensualidades;

INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
SELECT p.ID, 'Created', p.amount, CONCAT('CASE2-CREATED-', p.ID), 'Mensualidad creada'
FROM tb_payments p WHERE p.order_ID = @order_ID;

/* Cinco autorizaciones y rechazo de la sexta por límite de crédito. */
SET ROLE order_processor;
UPDATE tb_payments SET payment_status = 'Authorized'
WHERE order_ID = @order_ID AND installment_number BETWEEN 1 AND 5;
UPDATE tb_payments SET payment_status = 'Failed'
WHERE order_ID = @order_ID AND installment_number = 6;
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
SELECT ID, 'Authorized', amount, CONCAT('CASE2-AUTH-', ID), 'Mensualidad autorizada'
FROM tb_payments WHERE order_ID = @order_ID AND installment_number BETWEEN 1 AND 5;
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
SELECT ID, 'Failed', amount, CONCAT('CASE2-DECLINED-', ID), 'Límite excedido de crédito'
FROM tb_payments WHERE order_ID = @order_ID AND installment_number = 6;

/* Se atiende la orden como solicita el caso y se registran los envíos iniciales. */
UPDATE tb_products p JOIN tmp_caso2_productos i ON i.product_ID = p.ID
SET p.current_stock = p.current_stock - i.quantity
WHERE p.current_stock >= i.quantity;
SET @inventory_changes = ROW_COUNT();
INSERT INTO tmp_caso2_assert VALUES (IF(@inventory_changes = 10, 1, 0));
INSERT INTO tb_shipments
    (buyer_order_ID, address_ID, carrier, tracking_number, shipment_status, shipped_date, delivered_date)
SELECT ID, @address_ID, 'Paquetería simulada', CONCAT('CASE2-DELIVERY-', ID),
       'Delivered', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
FROM tb_buyer_orders WHERE order_ID = @order_ID;
UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered' WHERE order_ID = @order_ID;
UPDATE tb_orders SET order_status = 'Fulfilled' WHERE ID = @order_ID;
UPDATE tb_carts SET status = b'0' WHERE ID = @cart_ID;

/* Reclama un artículo dañado y genera un envío de reemplazo. */
SELECT oi.ID, bo.ID, oi.unit_price
INTO @damaged_item_ID, @damaged_buyer_order_ID, @replacement_unit_price
FROM tbd_order_items oi
JOIN tb_buyer_orders bo ON bo.ID = oi.seller_order_ID
WHERE bo.order_ID = @order_ID ORDER BY oi.ID LIMIT 1;
INSERT INTO tb_returns
    (buyer_order_ID, order_item_ID, user_ID, quantity, return_reason, return_status)
VALUES (@damaged_buyer_order_ID, @damaged_item_ID, @user_ID, 1,
        'El producto llegó dañado', 'Requested');
SET @return_ID = LAST_INSERT_ID();
INSERT INTO tbd_return_items (return_ID, order_item_ID, quantity, unit_amount, item_reason, item_condition)
VALUES (@return_ID, @damaged_item_ID, 1, @replacement_unit_price,
        'Daño detectado al recibirlo', 'Damaged');
UPDATE tb_returns SET return_status = 'Authorized', received_date = CURRENT_TIMESTAMP
WHERE ID = @return_ID;

/* Reserva una unidad del mismo producto para preparar el reemplazo. */
UPDATE tb_products p
JOIN tbd_order_items oi ON oi.product_offer_ID = p.ID
SET p.current_stock = p.current_stock - 1
WHERE oi.ID = @damaged_item_ID AND p.current_stock >= 1;
SET @replacement_stock_change = ROW_COUNT();
INSERT INTO tmp_caso2_assert VALUES (IF(@replacement_stock_change = 1, 1, 0));

INSERT INTO tb_shipments
    (buyer_order_ID, address_ID, carrier, tracking_number, shipment_status, shipped_date, delivered_date)
VALUES (@damaged_buyer_order_ID, @address_ID, 'Paquetería simulada',
        CONCAT('CASE2-REPLACEMENT-', @order_ID), 'Delivered', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
SET @replacement_shipment_ID = LAST_INSERT_ID();
INSERT INTO tb_replacements (return_ID, order_item_ID, replacement_status, shipment_ID, notes)
VALUES (@return_ID, @damaged_item_ID, 'Delivered', @replacement_shipment_ID,
        'Reenvío de reemplazo en buenas condiciones');
UPDATE tb_returns SET return_status = 'Completed', resolved_date = CURRENT_TIMESTAMP,
       resolution_notes = 'Se envió un reemplazo al domicilio de trabajo'
WHERE ID = @return_ID;

SELECT o.ID AS order_ID, o.order_status,
       SUM(p.payment_status = 'Authorized') AS mensualidades_autorizadas,
       SUM(p.payment_status = 'Failed') AS mensualidades_rechazadas
FROM tb_orders o JOIN tb_payments p ON p.order_ID = o.ID
WHERE o.ID = @order_ID GROUP BY o.ID, o.order_status;
SELECT r.ID AS return_ID, r.return_status, rp.replacement_status, s.shipment_status
FROM tb_returns r
JOIN tb_replacements rp ON rp.return_ID = r.ID
JOIN tb_shipments s ON s.ID = rp.shipment_ID
WHERE r.ID = @return_ID;

COMMIT;
DROP TEMPORARY TABLE tmp_caso2_productos;
DROP TEMPORARY TABLE tmp_caso2_mensualidades;
DROP TEMPORARY TABLE tmp_caso2_assert;
