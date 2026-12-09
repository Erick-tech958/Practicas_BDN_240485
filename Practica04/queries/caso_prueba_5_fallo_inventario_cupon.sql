/*
CASO 5 — Compra no atendida por inventario insuficiente y liberación de cupón
Requiere la migración, privilegios y ofertas vendedor-producto preparadas.
El producto seleccionado conserva estatus activo, pero su stock es menor que
la cantidad pedida (de 1 a 5 unidades).
*/
USE db_test;
SET ROLE buyer;
SET @user_ID = (
    SELECT u.ID FROM tb_users u LEFT JOIN tb_carts c ON c.user_ID = u.ID
    WHERE u.status = b'1' AND c.ID IS NULL ORDER BY RAND() LIMIT 1
);
CREATE TEMPORARY TABLE tmp_caso5_assert (ok TINYINT NOT NULL CHECK (ok = 1));
INSERT INTO tmp_caso5_assert VALUES (IF(@user_ID IS NULL, 0, 1));

START TRANSACTION;
CREATE TEMPORARY TABLE tmp_caso5_producto (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    stock_before INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID), UNIQUE KEY uk_caso5_product (product_ID)
);
INSERT INTO tmp_caso5_producto (provider_ID, product_ID, quantity, stock_before)
SELECT pp.user_ID, p.ID, p.current_stock + 1, p.current_stock
FROM tb_products p
JOIN tbd_products_users_providers pp ON pp.product_ID = p.ID
WHERE p.status = b'1' AND p.current_stock < 5
  AND pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP
ORDER BY RAND() LIMIT 1;
INSERT INTO tmp_caso5_assert
SELECT IF(COUNT(*) = 1 AND MIN(quantity) BETWEEN 1 AND 5
          AND MIN(quantity) > MIN(stock_before), 1, 0)
FROM tmp_caso5_producto;

INSERT INTO tb_carts (user_ID) VALUES (@user_ID);
SET @cart_ID = LAST_INSERT_ID();
INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_ID, provider_ID, product_ID, quantity FROM tmp_caso5_producto;

INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone, delivery_instructions, is_default)
VALUES (@user_ID, 'Casa', 'Usuario Caso Cinco', '7710000005', 'Domicilio habitual', 1);
SET @address_ID = LAST_INSERT_ID();
INSERT INTO tbd_address_components (address_ID, value, component_type) VALUES
    (@address_ID, 'Calle de Prueba', 'street'), (@address_ID, '5', 'house_number'),
    (@address_ID, 'Centro', 'neighborhood'), (@address_ID, 'Tulancingo', 'city'),
    (@address_ID, 'Hidalgo', 'state'), (@address_ID, '43600', 'postal_code'),
    (@address_ID, 'MX', 'country');

CALL sp_create_order_from_cart(@cart_ID, @user_ID, @address_ID, 'HomeDelivery', @order_ID);
SELECT total_amount INTO @order_total FROM tb_orders WHERE ID = @order_ID;
/* El cupón de prueba se emite desde el rol interno del procesador. */
SET ROLE order_processor;
INSERT INTO tb_gift_coupons (coupon_code, initial_amount, remaining_amount, coupon_status)
VALUES (CONCAT('CASE5-', @order_ID), @order_total, @order_total, 'Reserved');
SET @coupon_ID = LAST_INSERT_ID();

SET ROLE buyer;
INSERT INTO tb_payments
    (order_ID, amount, currency, payment_method, provider, provider_reference, payment_status)
VALUES (@order_ID, @order_total, 'MXN', 'Coupon', 'SIMULATED_COUPON',
        CONCAT('CASE5-PAYMENT-', @order_ID), 'Pending');
SET @payment_ID = LAST_INSERT_ID();
INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Created', @order_total, CONCAT('CASE5-CREATED-', @order_ID), 'Cupón reservado para el checkout');
INSERT INTO tb_coupon_redemptions
    (coupon_ID, order_ID, user_ID, amount, redemption_status)
VALUES (@coupon_ID, @order_ID, @user_ID, @order_total, 'Reserved');
SET @redemption_ID = LAST_INSERT_ID();

/* El procesador intenta reservar stock y confirma que no alcanza. */
SET ROLE order_processor;
UPDATE tb_products p JOIN tmp_caso5_producto i ON i.product_ID = p.ID
SET p.current_stock = p.current_stock - i.quantity WHERE p.current_stock >= i.quantity;
SET @inventory_changes = ROW_COUNT();
INSERT INTO tmp_caso5_assert VALUES (IF(@inventory_changes = 0, 1, 0));

UPDATE tb_payments SET payment_status = 'Failed' WHERE ID = @payment_ID;
INSERT INTO tb_payment_transactions
    (payment_ID, event_type, amount, event_reference, remarks)
VALUES (@payment_ID, 'Failed', @order_total, CONCAT('CASE5-FAILED-', @order_ID),
        'Orden cancelada: inventario insuficiente');
INSERT INTO tb_cancellations (buyer_order_ID, user_ID, cancellation_reason, cancellation_status)
SELECT ID, @user_ID, 'Cancelación automática: inventario insuficiente', 'Completed'
FROM tb_buyer_orders WHERE order_ID = @order_ID;
UPDATE tb_orders SET order_status = 'Cancelled' WHERE ID = @order_ID;
UPDATE tb_buyer_orders SET fulfillment_status = 'Canceled' WHERE order_ID = @order_ID;
UPDATE tb_coupon_redemptions SET redemption_status = 'Released' WHERE ID = @redemption_ID;
UPDATE tb_gift_coupons SET coupon_status = 'Available' WHERE ID = @coupon_ID;
UPDATE tb_carts SET status = b'0' WHERE ID = @cart_ID;

SELECT o.ID AS order_ID, o.order_status, p.payment_status,
       g.coupon_status, cr.redemption_status, cr.amount AS coupon_amount,
       i.quantity AS requested_quantity, i.stock_before
FROM tb_orders o
JOIN tb_payments p ON p.order_ID = o.ID
JOIN tb_coupon_redemptions cr ON cr.order_ID = o.ID
JOIN tb_gift_coupons g ON g.ID = cr.coupon_ID
JOIN tmp_caso5_producto i ON TRUE
WHERE o.ID = @order_ID;

COMMIT;
DROP TEMPORARY TABLE tmp_caso5_producto;
DROP TEMPORARY TABLE tmp_caso5_assert;
