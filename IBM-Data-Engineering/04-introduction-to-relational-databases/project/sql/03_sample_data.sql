-- Small made-up dataset to test the schema and views (not course data)
INSERT INTO location VALUES
 (1, 'Downtown', '12 Main St', 'Springfield', 'IL'),
 (2, 'Riverside', '8 River Rd', 'Springfield', 'IL');
INSERT INTO staff VALUES
 (1, 'Ana Lopez', 'Barista', '2024-03-01', 1),
 (2, 'Ben Kim',   'Manager', '2023-06-15', 2);
INSERT INTO product_type VALUES
 (1, 'Coffee', 'Hot drinks'),
 (2, 'Bakery', 'Pastry');
INSERT INTO product VALUES
 (1, 'Latte',     'Espresso with steamed milk', 4.50, 1),
 (2, 'Croissant', 'Butter croissant',           3.00, 2);
INSERT INTO sales_transaction VALUES
 (1, '2026-05-06 08:15', 1, 1, 'card', 7.50);
INSERT INTO sales_detail VALUES
 (1, 1, 1, 1, 4.50),
 (2, 1, 2, 1, 3.00);

REFRESH MATERIALIZED VIEW product_info_mview;
SELECT * FROM staff_locations_view;
SELECT * FROM product_info_mview;
