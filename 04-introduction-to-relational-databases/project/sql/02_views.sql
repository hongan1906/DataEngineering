-- Reporting objects

-- Staff and the store each one works at
CREATE VIEW staff_locations_view AS
SELECT s.staff_id,
       s.staff_name,
       l.location_name,
       l.address,
       l.city,
       l.state
FROM staff s
JOIN location l ON s.location_id = l.location_id;

-- Product list with category/type, stored for fast reads
CREATE MATERIALIZED VIEW product_info_mview AS
SELECT p.product_id,
       p.product_name,
       pt.category,
       pt.type_name,
       p.price
FROM product p
JOIN product_type pt ON p.product_type_id = pt.product_type_id;

-- Run after product or price changes
REFRESH MATERIALIZED VIEW product_info_mview;
