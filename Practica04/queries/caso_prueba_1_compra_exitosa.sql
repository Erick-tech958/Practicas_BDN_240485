/*
Caso de prueba 1: Compra exitosa sin modificaciones
MySQL 8.0 / db_test

Ejecutar conectado como app_web o app_movil. Sustituya los datos de prueba
antes de ejecutar. El hash debe generarse con el mismo algoritmo que usa la
aplicación. El caso crea una cuenta, sus datos personales, un único carrito y
 agrega cinco productos activos con existencia y proveedor disponible, cada
 uno con una cantidad distinta (de 1 a 5).

Nota: luego del registro se activa buyer; user_not_registered no tiene
permisos para crear carritos ni agregar artículos.
*/

USE db_test;

SET ROLE user_not_registered;

SET @email = 'prueba.caso1@example.test';
SET @nick = 'comprador_caso1';
SET @password_hash = 'REEMPLAZAR_POR_HASH_COMPATIBLE_CON_LA_APLICACION';
SET @given_names = 'Comprador';
SET @family_names = 'Caso Uno';

START TRANSACTION;

INSERT INTO tb_users (email, nick, password)
VALUES (@email, @nick, @password_hash);
SET @user_id = LAST_INSERT_ID();

INSERT INTO tb_people (user_ID, given_names, family_names, country_code)
VALUES (@user_id, @given_names, @family_names, 'MX');

/* La conexión app_web/app_movil tiene asignados ambos roles. */
SET ROLE buyer;

/* La tabla temporal permite verificar y conservar exactamente cinco ofertas. */
CREATE TEMPORARY TABLE tmp_caso1_productos (
    provider_ID INT UNSIGNED NOT NULL,
    product_ID INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    PRIMARY KEY (provider_ID, product_ID)
);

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
    ) AS ofertas_disponibles
) AS productos_ordenados
WHERE current_stock >= quantity
ORDER BY product_ID
LIMIT 5;

/* Revise que el resultado sea 5 antes de continuar. Si es menor, haga ROLLBACK. */
SELECT COUNT(*) AS productos_disponibles_seleccionados
FROM tmp_caso1_productos;

/* Se crea un solo carrito para el nuevo usuario. */
INSERT INTO tb_carts (user_ID) VALUES (@user_id);
SET @cart_id = LAST_INSERT_ID();

INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @cart_id, provider_ID, product_ID, quantity
FROM tmp_caso1_productos;

/* Evidencia esperada: una fila de carrito y cinco artículos sin modificar. */
SELECT c.ID AS cart_ID, c.user_ID, c.status,
       COUNT(ci.product_ID) AS total_productos
FROM tb_carts AS c
LEFT JOIN tbd_carts_items AS ci ON ci.cart_ID = c.ID
WHERE c.ID = @cart_id
GROUP BY c.ID, c.user_ID, c.status;

SELECT p.ID AS product_ID, p.name, p.current_stock, p.status,
       ci.quantity, pp.user_ID AS provider_ID
FROM tbd_carts_items AS ci
JOIN tb_products AS p ON p.ID = ci.product_ID
JOIN tbd_products_users_providers AS pp
  ON pp.product_ID = ci.product_ID AND pp.user_ID = ci.provider_ID
WHERE ci.cart_ID = @cart_id
ORDER BY p.ID;

/* Confirme cinco productos y cantidades distintas: 1, 2, 3, 4 y 5. */
COMMIT;

DROP TEMPORARY TABLE tmp_caso1_productos;
