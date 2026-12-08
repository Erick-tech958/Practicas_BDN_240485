/*
Práctica 04: extensiones de esquema para los casos de compra 1–5.
Base: db_test, respaldo 240485_28.10.26.sql, MySQL 8.0.

Aplicar una sola vez DESPUÉS de restaurar el respaldo. Las tablas de órdenes,
pagos, envíos, cancelaciones y devoluciones existentes están vacías en ese
respaldo. Se conserva el modelo por vendedor de tb_buyer_orders y se agrega
un encabezado de orden para agrupar los cargos, envío y pagos de la compra.
*/

USE db_test;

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

/* Evidencia estructural posterior a la migración. */
SHOW TABLES LIKE 'tb_orders';
SHOW TABLES LIKE 'tb_gift_coupons';
SHOW TABLES LIKE 'tb_coupon_redemptions';
SHOW TABLES LIKE 'tb_pickup_points';
SHOW TABLES LIKE 'tb_replacements';
SHOW CREATE TABLE tb_payments;
