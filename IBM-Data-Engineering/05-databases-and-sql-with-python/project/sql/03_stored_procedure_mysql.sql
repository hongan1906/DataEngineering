-- MySQL: stored procedure that updates a school's Leaders score and icon
-- inside a transaction, rolling back if the score is out of range.
DELIMITER $$

DROP PROCEDURE IF EXISTS UPDATE_LEADERS_SCORE $$
CREATE PROCEDURE UPDATE_LEADERS_SCORE(IN in_School_ID INT, IN in_Leader_Score INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    UPDATE CHICAGO_PUBLIC_SCHOOLS
    SET Leaders_Score = in_Leader_Score
    WHERE School_ID = in_School_ID;

    IF in_Leader_Score > 0 AND in_Leader_Score < 20 THEN
        UPDATE CHICAGO_PUBLIC_SCHOOLS SET Leaders_Icon = 'Very weak' WHERE School_ID = in_School_ID;
    ELSEIF in_Leader_Score < 40 THEN
        UPDATE CHICAGO_PUBLIC_SCHOOLS SET Leaders_Icon = 'Weak'      WHERE School_ID = in_School_ID;
    ELSEIF in_Leader_Score < 60 THEN
        UPDATE CHICAGO_PUBLIC_SCHOOLS SET Leaders_Icon = 'Average'   WHERE School_ID = in_School_ID;
    ELSEIF in_Leader_Score < 80 THEN
        UPDATE CHICAGO_PUBLIC_SCHOOLS SET Leaders_Icon = 'Strong'    WHERE School_ID = in_School_ID;
    ELSEIF in_Leader_Score < 100 THEN
        UPDATE CHICAGO_PUBLIC_SCHOOLS SET Leaders_Icon = 'Very strong' WHERE School_ID = in_School_ID;
    ELSE
        -- invalid score: undo the score update
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Leaders score must be between 1 and 99';
    END IF;

    COMMIT;
END $$

DELIMITER ;

-- Try it
CALL UPDATE_LEADERS_SCORE(610038, 50);
SELECT School_ID, Leaders_Score, Leaders_Icon FROM CHICAGO_PUBLIC_SCHOOLS WHERE School_ID = 610038;
