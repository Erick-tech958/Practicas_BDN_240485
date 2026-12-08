/*
Relaciona los productos con un vendedor para habilitar ofertas en los casos.
El respaldo incluye 5,000 productos, pero tbd_products_users_providers está
vacía. Jonhy existe como usuario vendedor en tb_users. Ejecutar después de
restaurar el respaldo y antes de ejecutar los casos de compra.
*/

USE db_test;

SET @provider_ID = (
    SELECT ID
    FROM tb_users
    WHERE nick = 'Jonhy' AND status = b'1'
    ORDER BY ID
    LIMIT 1
);

SELECT @provider_ID AS proveedor_de_prueba,
       CASE WHEN @provider_ID IS NULL
            THEN 'ERROR: no se encontró el usuario vendedor Jonhy'
            ELSE 'Proveedor listo'
       END AS resultado;

INSERT IGNORE INTO tbd_products_users_providers
    (user_ID, product_ID, type_ownership, status, avalaible_date)
SELECT @provider_ID, p.ID, 'Owner', b'1', CURRENT_TIMESTAMP
FROM tb_products AS p
WHERE @provider_ID IS NOT NULL;

SELECT COUNT(*) AS ofertas_del_proveedor
FROM tbd_products_users_providers
WHERE user_ID = @provider_ID AND status = b'1';
