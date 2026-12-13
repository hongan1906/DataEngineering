-- MySQL target table for the streaming pipeline
CREATE DATABASE IF NOT EXISTS tolldata;
USE tolldata;
CREATE TABLE IF NOT EXISTS livetolldata (
    timestamp     DATETIME    NOT NULL,   -- when the vehicle passed the plaza
    vehicle_id    INT         NOT NULL,
    vehicle_type  CHAR(15)    NOT NULL,   -- car, truck, van, bus, motorcycle
    toll_plaza_id SMALLINT    NOT NULL
);

-- Check what arrived
SELECT * FROM livetolldata ORDER BY timestamp DESC LIMIT 10;
SELECT vehicle_type, COUNT(*) FROM livetolldata GROUP BY vehicle_type;
