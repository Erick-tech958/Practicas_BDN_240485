/*
CASO 3 — Compra con cancelación de un artículo y reembolso parcial
Requiere la migración, privilegios y ofertas vendedor-producto cargadas.
El usuario guarda un método Spin digital de prueba; el pago de esta compra se
registra en efectivo, tal como especifica el paso de pago del caso.
*/
USE db_test;
SET ROLE buyer;
SET @user_ID = (
    SELECT u.ID FROM tb_users u LEFT JOIN tb_carts c ON c.user_ID = u.ID
    WHERE u.status = b'1' AND c.ID IS NULL ORDER BY RAND() LIMIT 1
);
CREATE TEMPORARY TABLE tmp_caso3_assert (ok TINYINT NOT NULL CHECK (ok = 1));
INSERT INTO tmp_caso3_assert VALUES (IF(@user_ID IS NULL, 0, 1));

START TRANSACTION;
SELECT category_ID INTO @category_ID
FROM (
    SELECT pc.category_ID
    FROM tbd_products_categories pc
    JOIN tb_products p ON p.ID = pc.product_ID
    JOIN tbd_products_users_providers pp ON pp.product_ID = p.ID
    WHERE pc.status = b'1' AND p.status = b'1' AND p.current_stock >= 10
      AND pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP
    GROUP BY pc.category_ID HAVING COUNT(DISTINCT p.ID) >= 3
    ORDER BY RAND() LIMIT 1
) AS categorias_elegibles;

CREATE TEMPORARY TABLE tmp_caso3_productos (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID), UNIQUE KEY uk_caso3_product (product_ID)
);
INSERT INTO tmp_caso3_productos (provider_ID, product_ID, quantity)
SELECT provider_ID, product_ID, FLOOR(1 + RAND() * 10)
FROM (
    SELECT MIN(pp.user_ID) provider_ID, p.ID product_ID
    FROM tb_products p
    JOIN tbd_products_categories pc ON pc.product_ID = p.ID
    JOIN tbd_products_users_providers pp ON pp.product_ID = p.ID
    WHERE pc.category_ID = @category_ID AND pc.status = b'1'
      AND p.status = b'1' AND p.current_stock >= 10
      AND pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP
    GROUP BY p.ID ORDER BY RAND() LIMIT 3
) AS seleccion;
INSERT INTO tmp_caso3_assert
SELECT IF(@category_ID IS NOT NULL AND COUNT(*) = 3, 1, 0) FROM tmp_caso3_productos;

INSERT INTO tb_carts (user_ID) VALUES (@user_ID);
SET @cart_ID = LAST_INSERT_ID();
INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_ID, provider_ID, product_ID, quantity FROM tmp_caso3_productos;

INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone, delivery_instructions, is_default)
VALUES (@user_ID, 'Casa Papás', 'Usuario Caso Tres', '7710000003', 'Domicilio familiar', 0);
SET @address_ID = LAST_INSERT_ID();
INSERT INTO tbd_address_components (address_ID, value, component_type) VALUES
    (@address_ID, 'Calle de Prueba', 'street'), (@address_ID, '88', 'house_number'),
    (@address_ID, 'La Morena', 'neighborhood'), (@address_ID, 'Tulancingo', 'city'),
    (@address_ID, 'Hidalgo', 'state'), (@address_ID, '43600', 'postal_code'),
    (@address_ID, 'MX', 'country');

/* Registra la tarjeta digital Spin vinculada al usuario. */
SET @simulated_spin_number = '4111111111110093';
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref, label, last_four, is_default)
SELECT @user_ID, ID, 'SPIN_SIMULATED', CONCAT('CASE3-SPIN-', @user_ID),
       'Spin digital •••• 0093', RIGHT(@simulated_spin_number, 4), 0
FROM tbc_payment_methods_types WHERE code = 'DIGITAL_CARD';

CALL sp_create_order_from_cart(@cart_ID, @user_ID, @address_ID, 'HomeDelivery', @order_ID);
SELECT total_amount INTO @order_total FROM tb_orders WHERE ID = @order_ID;
INSERT INTO tb_payments
    (order_ID, amount, currency, payment_method, provider, provider_reference, payment_status)
VALUES (@order_ID, @order_total, 'MXN', 'Cash', 'SIMULATED_CASH',
        CONCAT('CASE3-CASH-', @order_ID), 'Pending');
SET @payment_ID = LAST_INSERT_ID();
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Created', @order_total, CONCAT('CASE3-CREATED-', @order_ID), 'Pago en efectivo');

SET ROLE order_processor;
UPDATE tb_payments SET payment_status = 'Paid', paid_date = CURRENT_TIMESTAMP WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Captured', @order_total, CONCAT('CASE3-CAPTURE-', @order_ID), 'Pago en efectivo recibido');
UPDATE tb_products p JOIN tmp_caso3_productos i ON i.product_ID = p.ID
SET p.current_stock = p.current_stock - i.quantity WHERE p.current_stock >= i.quantity;
SET @inventory_changes = ROW_COUNT();
INSERT INTO tmp_caso3_assert VALUES (IF(@inventory_changes = 3, 1, 0));

/* Cancela una unidad de un producto antes de enviar el pedido. */
SELECT oi.ID, bo.ID, oi.unit_price
INTO @cancelled_item_ID, @cancelled_buyer_order_ID, @cancelled_unit_price
FROM tbd_order_items oi
JOIN tb_buyer_orders bo ON bo.ID = oi.seller_order_ID
WHERE bo.order_ID = @order_ID ORDER BY oi.ID LIMIT 1;
SELECT quantity INTO @cancelled_quantity FROM tbd_order_items WHERE ID = @cancelled_item_ID;
SET @cancelled_amount = @cancelled_unit_price * @cancelled_quantity;
INSERT INTO tb_cancellations (buyer_order_ID, user_ID, cancellation_reason, cancellation_status)
VALUES (@cancelled_buyer_order_ID, @user_ID, 'Cancelación de un producto solicitada por el cliente', 'Completed');
SET @cancellation_ID = LAST_INSERT_ID();
INSERT INTO tbd_cancellation_items
    (cancellation_ID, order_item_ID, quantity, unit_amount, item_reason)
VALUES (@cancellation_ID, @cancelled_item_ID, @cancelled_quantity,
        @cancelled_unit_price, 'Se cancela el producto y todas sus unidades');
UPDATE tbd_order_items SET cancelled_quantity = quantity
WHERE ID = @cancelled_item_ID;
UPDATE tb_buyer_orders SET subtotal = subtotal - @cancelled_amount
WHERE ID = @cancelled_buyer_order_ID;
UPDATE tb_orders SET subtotal = subtotal - @cancelled_amount,
       total_amount = total_amount - @cancelled_amount,
       order_status = 'PartiallyRefunded'
WHERE ID = @order_ID;
UPDATE tb_products p JOIN tbd_order_items oi ON oi.product_offer_ID = p.ID
SET p.current_stock = p.current_stock + @cancelled_quantity WHERE oi.ID = @cancelled_item_ID;

INSERT INTO tb_refunds (payment_ID, cancellation_ID, amount, refund_reason, refund_status,
                        provider_reference, processed_date, resolution_notes)
VALUES (@payment_ID, @cancellation_ID, @cancelled_amount,
        'Reembolso del producto cancelado', 'Completed',
        CONCAT('CASE3-REFUND-', @order_ID), CURRENT_TIMESTAMP, 'Reembolso parcial simulado');
SET @refund_ID = LAST_INSERT_ID();
UPDATE tb_payments SET payment_status = 'PartiallyRefunded' WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'PartiallyRefunded', @cancelled_amount,
        CONCAT('CASE3-REFUND-', @refund_ID), 'Reembolso parcial del producto cancelado');

/* Se envían los productos restantes del pedido. */
INSERT INTO tb_shipments
    (buyer_order_ID, address_ID, carrier, tracking_number, shipment_status, shipped_date, delivered_date)
SELECT bo.ID, @address_ID, 'Paquetería simulada', CONCAT('CASE3-', bo.ID),
       'Delivered', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
FROM tb_buyer_orders bo WHERE bo.order_ID = @order_ID;
UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered' WHERE order_ID = @order_ID;
UPDATE tb_carts SET status = b'0' WHERE ID = @cart_ID;

SELECT o.ID AS order_ID, o.order_status, o.total_amount,
       p.payment_status, r.amount AS refunded_amount, c.cancellation_status
FROM tb_orders o JOIN tb_payments p ON p.order_ID = o.ID
JOIN tb_refunds r ON r.payment_ID = p.ID
JOIN tb_cancellations c ON c.ID = r.cancellation_ID
WHERE o.ID = @order_ID;
SELECT oi.product_name, oi.quantity, oi.cancelled_quantity,
       (oi.quantity - oi.cancelled_quantity) AS quantity_to_deliver
FROM tb_buyer_orders bo JOIN tbd_order_items oi ON oi.seller_order_ID = bo.ID
WHERE bo.order_ID = @order_ID ORDER BY oi.ID;

COMMIT;
DROP TEMPORARY TABLE tmp_caso3_productos;
DROP TEMPORARY TABLE tmp_caso3_assert;
