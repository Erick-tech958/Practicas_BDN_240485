/*
Práctica 04: extensiones de esquema para los casos de compra 1–5.
Base: db_test, respaldo 240485_28.10.26.sql, MySQL 8.0.

Aplicar una sola vez DESPUÉS de restaurar el respaldo. Las tablas de órdenes,
pagos, envíos, cancelaciones y devoluciones existentes están vacías en ese
respaldo. Se conserva el modelo por vendedor de tb_buyer_orders y se agrega
un encabezado de orden para agrupar los cargos, envío y pagos de la compra.
*/

USE db_test;

/* La asociación vendedor-producto es una oferta explícita. */
ALTER TABLE tbd_carts_items
    MODIFY cart_ID INT UNSIGNED NOT NULL,
    MODIFY provider_ID INT UNSIGNED NOT NULL,
    MODIFY product_ID INT UNSIGNED NOT NULL,
    MODIFY quantity INT UNSIGNED NOT NULL,
    ADD KEY idx_cart_items_offer (provider_ID, product_ID),
    ADD CONSTRAINT fk_cart_items_cart FOREIGN KEY (cart_ID) REFERENCES tb_carts(ID),
    ADD CONSTRAINT fk_cart_items_product FOREIGN KEY (product_ID) REFERENCES tb_products(ID),
    ADD CONSTRAINT fk_cart_items_offer FOREIGN KEY (provider_ID, product_ID)
        REFERENCES tbd_products_users_providers(user_ID, product_ID),
    ADD CONSTRAINT chk_cart_item_quantity CHECK (quantity > 0);

ALTER TABLE tbd_order_items
    ADD COLUMN cancelled_quantity INT UNSIGNED NOT NULL DEFAULT 0 AFTER quantity,
    ADD CONSTRAINT fk_order_items_product FOREIGN KEY (product_offer_ID) REFERENCES tb_products(ID),
    ADD CONSTRAINT chk_order_items_quantity CHECK (quantity > 0),
    ADD CONSTRAINT chk_order_items_unit_price CHECK (unit_price >= 0),
    ADD CONSTRAINT chk_order_items_cancelled_quantity CHECK (cancelled_quantity <= quantity);

CREATE TABLE tb_orders (
    ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_ID INT UNSIGNED NOT NULL,
    shipping_address_ID BIGINT UNSIGNED NOT NULL,
    fulfillment_method ENUM('HomeDelivery','PickupPoint') NOT NULL DEFAULT 'HomeDelivery',
    order_status ENUM('Pending','Paid','Processing','Fulfilled','PartiallyCancelled','Cancelled','PartiallyRefunded','Refunded') NOT NULL DEFAULT 'Pending',
    subtotal DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    shipping_cost DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_update DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (ID),
    KEY idx_orders_user (user_ID),
    KEY idx_orders_address (shipping_address_ID),
    CONSTRAINT fk_orders_user FOREIGN KEY (user_ID) REFERENCES tb_users(ID),
    CONSTRAINT fk_orders_address FOREIGN KEY (shipping_address_ID) REFERENCES tb_user_addresses(ID),
    CONSTRAINT chk_orders_amounts CHECK (subtotal >= 0 AND shipping_cost >= 0 AND total_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO tbc_payment_methods_types (code, description) VALUES
    ('DEBIT_CARD', 'Tarjeta de débito simulada para pruebas'),
    ('CREDIT_CARD', 'Tarjeta de crédito simulada para pruebas'),
    ('DIGITAL_CARD', 'Tarjeta digital simulada para pruebas'),
    ('SPEI', 'Transferencia SPEI simulada para pruebas'),
    ('CASH', 'Pago en efectivo registrado para pruebas'),
    ('GIFT_COUPON', 'Cupón de regalo simulado para pruebas');

ALTER TABLE tb_buyer_orders
    ADD KEY idx_buyer_orders_order (order_ID),
    ADD CONSTRAINT fk_buyer_orders_order FOREIGN KEY (order_ID) REFERENCES tb_orders(ID);

/*
tb_payments.order_ID apuntaba a tb_buyer_orders. El pago pertenece a la orden
del comprador y puede tener varios cargos (mensualidades) y transacciones.
*/
ALTER TABLE tb_payments
    DROP FOREIGN KEY fk_payments_buyer_orders,
    MODIFY payment_method ENUM('Card','SPEI','Transfer','Cash','Coupon') NOT NULL,
    ADD COLUMN user_payment_method_ID BIGINT UNSIGNED NULL AFTER order_ID,
    ADD COLUMN installment_number TINYINT UNSIGNED NULL AFTER provider_reference,
    ADD COLUMN installment_count TINYINT UNSIGNED NULL AFTER installment_number,
    ADD KEY idx_payments_order (order_ID),
    ADD KEY idx_payments_user_method (user_payment_method_ID),
    ADD CONSTRAINT fk_payments_order_header FOREIGN KEY (order_ID) REFERENCES tb_orders(ID),
    ADD CONSTRAINT fk_payments_saved_method FOREIGN KEY (user_payment_method_ID) REFERENCES tbd_user_payment_methods(ID),
    ADD CONSTRAINT chk_payment_installment CHECK (
        (installment_number IS NULL AND installment_count IS NULL)
        OR (installment_number BETWEEN 1 AND installment_count AND installment_count > 0)
    );

/* Punto de recolección para el caso 4. */
CREATE TABLE tb_pickup_points (
    ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(120) NOT NULL,
    address_text VARCHAR(500) NOT NULL,
    status BIT(1) NOT NULL DEFAULT b'1',
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

ALTER TABLE tb_shipments
    MODIFY shipment_status ENUM('Pending','Preparing','Shipped','InTransit','ReadyForPickup','Delivered','Collected','Failed','Returned') NOT NULL DEFAULT 'Pending',
    ADD COLUMN pickup_point_ID INT UNSIGNED NULL AFTER address_ID,
    ADD KEY idx_shipments_pickup_point (pickup_point_ID),
    ADD CONSTRAINT fk_shipments_pickup_point FOREIGN KEY (pickup_point_ID) REFERENCES tb_pickup_points(ID);

/*
Cupones: se conserva el cupón reservado al intentar pagar y se libera si la
orden no puede atenderse por inventario insuficiente (caso 5).
*/
CREATE TABLE tb_gift_coupons (
    ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    coupon_code VARCHAR(40) NOT NULL,
    initial_amount DECIMAL(12,2) NOT NULL,
    remaining_amount DECIMAL(12,2) NOT NULL,
    coupon_status ENUM('Available','Reserved','Redeemed','Expired','Disabled') NOT NULL DEFAULT 'Available',
    expiration_date DATETIME NULL,
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_update DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (ID),
    UNIQUE KEY uk_gift_coupon_code (coupon_code),
    CONSTRAINT chk_coupon_amounts CHECK (initial_amount >= 0 AND remaining_amount >= 0 AND remaining_amount <= initial_amount)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE tb_coupon_redemptions (
    ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    coupon_ID BIGINT UNSIGNED NOT NULL,
    order_ID INT UNSIGNED NOT NULL,
    user_ID INT UNSIGNED NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    redemption_status ENUM('Reserved','Redeemed','Released') NOT NULL DEFAULT 'Reserved',
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_update DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (ID),
    KEY idx_coupon_redemptions_order (order_ID),
    CONSTRAINT fk_coupon_redemptions_coupon FOREIGN KEY (coupon_ID) REFERENCES tb_gift_coupons(ID),
    CONSTRAINT fk_coupon_redemptions_order FOREIGN KEY (order_ID) REFERENCES tb_orders(ID),
    CONSTRAINT fk_coupon_redemptions_user FOREIGN KEY (user_ID) REFERENCES tb_users(ID),
    CONSTRAINT chk_coupon_redemption_amount CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

/* Reenvío de una unidad/producto dañado, vinculado con la reclamación. */
CREATE TABLE tb_replacements (
    ID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    return_ID INT UNSIGNED NOT NULL,
    order_item_ID INT UNSIGNED NOT NULL,
    replacement_status ENUM('Requested','Approved','Preparing','Shipped','Delivered','Cancelled') NOT NULL DEFAULT 'Requested',
    shipment_ID INT UNSIGNED NULL,
    notes VARCHAR(500) NULL,
    creation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_update DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (ID),
    KEY idx_replacements_return (return_ID),
    KEY idx_replacements_order_item (order_item_ID),
    KEY idx_replacements_shipment (shipment_ID),
    CONSTRAINT fk_replacements_return FOREIGN KEY (return_ID) REFERENCES tb_returns(ID),
    CONSTRAINT fk_replacements_order_item FOREIGN KEY (order_item_ID) REFERENCES tbd_order_items(ID),
    CONSTRAINT fk_replacements_shipment FOREIGN KEY (shipment_ID) REFERENCES tb_shipments(ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

/* Convierte el único carrito del usuario en una orden con subórdenes por proveedor. */
DROP PROCEDURE IF EXISTS sp_create_order_from_cart;
DELIMITER $$
CREATE PROCEDURE sp_create_order_from_cart(
    IN p_cart_ID INT UNSIGNED,
    IN p_user_ID INT UNSIGNED,
    IN p_address_ID BIGINT UNSIGNED,
    IN p_fulfillment_method VARCHAR(20),
    OUT p_order_ID INT UNSIGNED
)
SQL SECURITY INVOKER
BEGIN
    DECLARE v_item_count INT DEFAULT 0;
    DECLARE v_valid_count INT DEFAULT 0;
    DECLARE v_subtotal DECIMAL(12,2) DEFAULT 0.00;

    SELECT COUNT(*) INTO v_item_count
    FROM tb_carts_items ci
    JOIN tb_carts c ON c.ID = ci.cart_ID
    WHERE ci.cart_ID = p_cart_ID AND c.user_ID = p_user_ID AND c.status = b'1';

    IF v_item_count = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El carrito no existe, está vacío o no pertenece al usuario';
    END IF;

    SELECT COUNT(*) INTO v_valid_count
    FROM tb_carts_items ci
    JOIN tb_products p ON p.ID = ci.product_ID
    JOIN tbd_products_users_providers pp
      ON pp.user_ID = ci.provider_ID AND pp.product_ID = ci.product_ID
    JOIN tb_user_addresses a ON a.ID = p_address_ID AND a.user_ID = p_user_ID AND a.status = b'1'
    WHERE ci.cart_ID = p_cart_ID AND p.status = b'1'
      AND pp.status = b'1' AND pp.avalaible_date <= CURRENT_TIMESTAMP;

    IF v_valid_count <> v_item_count THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hay artículos o domicilio no disponibles para la orden';
    END IF;

    IF p_fulfillment_method NOT IN ('HomeDelivery','PickupPoint') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Método de entrega no válido';
    END IF;

    SELECT SUM(p.current_price * ci.quantity) INTO v_subtotal
    FROM tb_carts_items ci JOIN tb_products p ON p.ID = ci.product_ID
    WHERE ci.cart_ID = p_cart_ID;

    INSERT INTO tb_orders
        (user_ID, shipping_address_ID, fulfillment_method, order_status, subtotal, shipping_cost, total_amount)
    VALUES (p_user_ID, p_address_ID, p_fulfillment_method, 'Pending', v_subtotal, 0.00, v_subtotal);
    SET p_order_ID = LAST_INSERT_ID();

    INSERT INTO tb_buyer_orders (order_ID, seller_ID, subtotal, shipping_cost, fulfillment_status)
    SELECT p_order_ID, ci.provider_ID, SUM(p.current_price * ci.quantity), 0.00, 'Pending'
    FROM tb_carts_items ci JOIN tb_products p ON p.ID = ci.product_ID
    WHERE ci.cart_ID = p_cart_ID GROUP BY ci.provider_ID;

    INSERT INTO tbd_order_items
        (seller_order_ID, product_offer_ID, product_name, quantity, unit_price)
    SELECT bo.ID, p.ID, p.name, ci.quantity, p.current_price
    FROM tb_carts_items ci
    JOIN tb_products p ON p.ID = ci.product_ID
    JOIN tb_buyer_orders bo ON bo.order_ID = p_order_ID AND bo.seller_ID = ci.provider_ID
    WHERE ci.cart_ID = p_cart_ID;
END$$
DELIMITER ;

/* Evidencia estructural posterior a la migración. */
SHOW TABLES LIKE 'tb_orders';
SHOW TABLES LIKE 'tb_gift_coupons';
SHOW TABLES LIKE 'tb_coupon_redemptions';
SHOW TABLES LIKE 'tb_pickup_points';
SHOW TABLES LIKE 'tb_replacements';
SHOW PROCEDURE STATUS WHERE Db = 'db_test' AND Name = 'sp_create_order_from_cart';
SHOW CREATE TABLE tb_payments;
