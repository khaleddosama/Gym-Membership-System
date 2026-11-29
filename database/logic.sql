-- 3. Functions

-- Run as GYM_DEVELOPER. Get the average fee for a specialty.
CREATE OR REPLACE FUNCTION AVG_SPECIALTY_FEE (
    p_specialty IN Trainers.Specialty%TYPE
) RETURN NUMBER
IS
    v_avg_fee NUMBER;
BEGIN
    SELECT NVL(AVG(SessionFee), 0)
    INTO v_avg_fee
    FROM Trainers
    WHERE Specialty = p_specialty;

    RETURN v_avg_fee;
END;
/

-- Run as GYM_DEVELOPER. Sum the fees for a member's non-cancelled sessions.
CREATE OR REPLACE FUNCTION TOTAL_MEMBER_FEES (
    p_member_id IN Members.MemberID%TYPE
) RETURN NUMBER
IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(Fee), 0)
    INTO v_total
    FROM TrainingSessions
    WHERE MemberID = p_member_id
      AND Status IN ('BOOKED', 'COMPLETED');

    RETURN v_total;
END;
/

-- Run as GYM_DEVELOPER. Find the trainer with the most non-cancelled sessions.
CREATE OR REPLACE FUNCTION TOP_TRAINER
RETURN VARCHAR2
IS
    v_trainer_name Trainers.Name%TYPE;
BEGIN
    SELECT t.Name
    INTO v_trainer_name
    FROM Trainers t
    JOIN TrainingSessions s ON s.TrainerID = t.TrainerID
    WHERE s.Status IN ('BOOKED', 'COMPLETED')
    GROUP BY t.TrainerID, t.Name
    ORDER BY COUNT(*) DESC, t.TrainerID ASC
    FETCH FIRST 1 ROW ONLY;

    RETURN v_trainer_name;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END;
/


-- 4. Booking procedure

-- Run as GYM_DEVELOPER. Book a session if the trainer's slot is free.
CREATE OR REPLACE PROCEDURE BOOK_SESSION (
    p_trainer_id   IN Trainers.TrainerID%TYPE,
    p_member_id    IN Members.MemberID%TYPE,
    p_session_date IN TrainingSessions.SessionDate%TYPE
)
IS
    v_fee          Trainers.SessionFee%TYPE;
    v_member_count NUMBER;
    v_slot_count   NUMBER;
BEGIN
    IF p_session_date IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Session date is required.');
    END IF;

    BEGIN
        SELECT SessionFee
        INTO v_fee
        FROM Trainers
        WHERE TrainerID = p_trainer_id
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Trainer does not exist.');
    END;

    SELECT COUNT(*)
    INTO v_member_count
    FROM Members
    WHERE MemberID = p_member_id;

    IF v_member_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Member does not exist.');
    END IF;

    SELECT COUNT(*)
    INTO v_slot_count
    FROM TrainingSessions
    WHERE TrainerID = p_trainer_id
      AND SessionDate = p_session_date
      AND Status IN ('BOOKED', 'COMPLETED');

    IF v_slot_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Trainer already has a session at this time.');
    END IF;

    INSERT INTO TrainingSessions (TrainerID, MemberID, SessionDate, Fee, Status)
    VALUES (p_trainer_id, p_member_id, p_session_date, v_fee, 'BOOKED');
END;
/


-- 5. Views

-- Run as GYM_DEVELOPER. Show each session with the trainer and member names.
CREATE OR REPLACE VIEW V_TrainingSessions_DETAILS AS
SELECT s.SessionID,
       s.TrainerID,
       t.Name AS TrainerName,
       t.Specialty,
       s.MemberID,
       m.Name AS MemberName,
       s.SessionDate,
       s.Fee,
       s.Status
FROM TrainingSessions s
JOIN Trainers t ON t.TrainerID = s.TrainerID
JOIN Members m ON m.MemberID = s.MemberID;

-- Run as GYM_DEVELOPER. Show the session count and total fees per specialty.
CREATE OR REPLACE VIEW V_TrainingSessions_SUMMARY AS
SELECT t.Specialty,
       COUNT(*) AS SessionCount,
       SUM(s.Fee) AS TotalFees
FROM TrainingSessions s
JOIN Trainers t ON t.TrainerID = s.TrainerID
GROUP BY t.Specialty;


-- 6. Session log trigger

-- Run as GYM_DEVELOPER. Log each session insert or update.
CREATE OR REPLACE TRIGGER trg_training_sessions_log
AFTER INSERT OR UPDATE ON TrainingSessions
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO TrainingSessions_LOG (SessionID, ActionType)
        VALUES (:NEW.SessionID, 'INSERT');
    ELSIF UPDATING THEN
        INSERT INTO TrainingSessions_LOG (SessionID, ActionType)
        VALUES (:NEW.SessionID, 'UPDATE');
    END IF;
END;
/


-- 7. Staff privileges

-- Run as GYM_DEVELOPER. Let staff read the project tables.
GRANT SELECT ON Trainers TO GYM_STAFF WITH GRANT OPTION;
GRANT SELECT ON Members TO GYM_STAFF;
GRANT SELECT ON TrainingSessions TO GYM_STAFF;
GRANT SELECT ON TrainingSessions_LOG TO GYM_STAFF;

-- Run as GYM_DEVELOPER. Let staff add and update sessions and run bookings.
GRANT INSERT, UPDATE ON TrainingSessions TO GYM_STAFF;
GRANT EXECUTE ON BOOK_SESSION TO GYM_STAFF;

-- Run as GYM_DEVELOPER. Allow trainer updates for the Phase 3 demo.
GRANT UPDATE ON Trainers TO GYM_STAFF;


