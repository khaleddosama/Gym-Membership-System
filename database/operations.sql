-- 8. Sample training sessions

-- Run as GYM_STAFF. Add and save five sample sessions.
INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (1, 1, TO_DATE('2026-12-10 17:00', 'YYYY-MM-DD HH24:MI'), 250, 'BOOKED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (1, 1, TO_DATE('2026-11-20 17:00', 'YYYY-MM-DD HH24:MI'), 250, 'COMPLETED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (2, 1, TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI'), 350, 'CANCELLED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (3, 3, TO_DATE('2026-12-12 16:00', 'YYYY-MM-DD HH24:MI'), 200, 'BOOKED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (4, 4, TO_DATE('2026-11-21 16:00', 'YYYY-MM-DD HH24:MI'), 240, 'COMPLETED');

COMMIT;


-- 9. Check setup and sample sessions

-- Run as GYM_DEVELOPER. Check trainers, members and staff privileges.
SELECT TrainerID, Name, Specialty, SessionFee
FROM Trainers
ORDER BY TrainerID;

SELECT MemberID, Name, Phone
FROM Members
ORDER BY MemberID;

SELECT Table_Name, Privilege, Grantable
FROM USER_TAB_PRIVS_MADE
WHERE Grantee = 'GYM_STAFF'
ORDER BY Table_Name, Privilege;

-- Run as GYM_STAFF. Show the five sessions before the booking tests.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI') AS session_time,
       Fee, Status
FROM GYM_DEVELOPER.TrainingSessions
ORDER BY SessionID;


-- 10. Function tests and reports

-- Run as GYM_DEVELOPER. Test the functions before adding the test bookings.
SELECT AVG_SPECIALTY_FEE('Strength') AS strength_avg,
       AVG_SPECIALTY_FEE('Boxing') AS boxing_avg
FROM dual;

SELECT TOTAL_MEMBER_FEES(1) AS total_fees
FROM dual;

SELECT TOP_TRAINER() AS top_trainer
FROM dual;

-- Run as GYM_DEVELOPER. Print the details and status of each session.
SET SERVEROUTPUT ON

DECLARE
    v_status_label VARCHAR2(30);
BEGIN
    FOR session_row IN (
        SELECT t.Name AS trainer_name,
               m.Name AS member_name,
               t.Specialty,
               s.SessionDate,
               s.Fee,
               s.Status
        FROM TrainingSessions s
        JOIN Trainers t ON t.TrainerID = s.TrainerID
        JOIN Members m ON m.MemberID = s.MemberID
        ORDER BY s.SessionDate, s.SessionID
    ) LOOP
        IF session_row.Status = 'BOOKED' THEN
            v_status_label := 'Booked - upcoming session';
        ELSIF session_row.Status = 'COMPLETED' THEN
            v_status_label := 'Completed - session finished';
        ELSE
            v_status_label := 'Cancelled - session cancelled';
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            session_row.trainer_name || ' | ' ||
            session_row.member_name || ' | ' ||
            session_row.Specialty || ' | ' ||
            TO_CHAR(session_row.SessionDate, 'DD/MM/YYYY HH24:MI') || ' | ' ||
            session_row.Fee || ' | ' ||
            v_status_label
        );
    END LOOP;
END;
/

-- Run as GYM_DEVELOPER. Show session counts and total fees for each trainer.
SELECT t.TrainerID,
       t.Name AS trainer_name,
       COUNT(s.SessionID) AS session_count,
       NVL(SUM(s.Fee), 0) AS total_fees
FROM Trainers t
LEFT JOIN TrainingSessions s
    ON s.TrainerID = t.TrainerID
   AND s.Status IN ('BOOKED', 'COMPLETED')
GROUP BY t.TrainerID, t.Name
ORDER BY t.TrainerID;


-- 11. Booking tests

-- Run as GYM_STAFF. Book a free slot and reuse a cancelled slot.
BEGIN
    GYM_DEVELOPER.BOOK_SESSION(
        5, 5, TO_DATE('2026-12-13 15:00', 'YYYY-MM-DD HH24:MI')
    );

    GYM_DEVELOPER.BOOK_SESSION(
        2, 2, TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI')
    );
END;
/

COMMIT;

-- Run as GYM_STAFF. Show the two successful bookings.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI') AS session_time,
       Fee, Status
FROM GYM_DEVELOPER.TrainingSessions
WHERE (TrainerID = 5 AND MemberID = 5
       AND SessionDate = TO_DATE('2026-12-13 15:00', 'YYYY-MM-DD HH24:MI'))
   OR (TrainerID = 2 AND MemberID = 2
       AND SessionDate = TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI'))
ORDER BY SessionID;

-- Run each EXEC separately as GYM_STAFF.

-- Occupied slot. Expected: ORA-20001.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, 2, TO_DATE('2026-12-10 17:00', 'YYYY-MM-DD HH24:MI'));

-- Missing date. Expected: ORA-20002.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, 1, NULL);

-- Missing trainer. Expected: ORA-20003.
EXEC GYM_DEVELOPER.BOOK_SESSION(-1, 1, DATE '2026-12-14');

-- Missing member. Expected: ORA-20004.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, -1, DATE '2026-12-14');


-- 12. View results

-- Run as GYM_DEVELOPER. Show session details and totals by specialty.
SELECT * FROM V_TrainingSessions_DETAILS;

SELECT * FROM V_TrainingSessions_SUMMARY;


-- 13. Trigger test

-- Run as GYM_STAFF. Cancel the test booking and show its log entries.
UPDATE GYM_DEVELOPER.TrainingSessions
SET Status = 'CANCELLED'
WHERE SessionID = 6
  AND Status = 'BOOKED';

COMMIT;

SELECT LogID, SessionID, ActionType, ActionTime
FROM GYM_DEVELOPER.TrainingSessions_LOG
WHERE SessionID = 6
ORDER BY LogID;
