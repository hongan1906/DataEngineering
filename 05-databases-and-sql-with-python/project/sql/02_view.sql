-- View exposing selected school columns under friendlier names
DROP VIEW IF EXISTS SCHOOL_INFO;
CREATE VIEW SCHOOL_INFO AS
SELECT NAME_OF_SCHOOL AS School_Name,
       Leaders_Icon   AS Leaders_Rating,
       Leaders_Score  AS Leaders_Score_Value,
       SAFETY_SCORE   AS Safety_Score
FROM CHICAGO_PUBLIC_SCHOOLS;

SELECT * FROM SCHOOL_INFO LIMIT 5;
